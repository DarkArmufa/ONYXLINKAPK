// X-ONXY • Setor akun melalui saldo + wajib unggah foto + ACC Owner Telegram.
// Ditolak = refund 100% ke saldo aplikasi (bukan refund transaksi QRIS).
import 'dart:convert';
import '../../core/widgets/nebula_holo_ui.dart';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../api_config.dart';
import '../../core/theme/app_theme.dart';
import '../accounts/wallet_page.dart';
import '../../core/config/vip_role_permission.dart';
import '../../core/config/xonxy_role_labels.dart';

class SetorAkunRolePage extends StatefulWidget {
  final String sessionKey, username, password, role, creatorRole;
  final int days;
  const SetorAkunRolePage({super.key, required this.sessionKey,
    required this.username, required this.password, required this.role,
    required this.creatorRole, required this.days});
  @override
  State<SetorAkunRolePage> createState() => _SetorAkunRolePageState();
}

class _SetorAkunRolePageState extends State<SetorAkunRolePage> {
  final money = NumberFormat.currency(locale:'id_ID', symbol:'Rp ', decimalDigits:0);
  final picker = ImagePicker();
  late String requestId;
  XFile? proof;
  int balance = 0, charge = 0;
  bool exempt = false, busy = false, loading = true, done = false;
  String? error, ticket, status;
  List<dynamic> history = [];
  bool get vipForbidden => widget.role.toLowerCase() == 'vip' && !canCreateVip(widget.creatorRole);

  @override
  void initState() {
    super.initState();
    requestId = _newRequestId();
    _load();
  }

  String _newRequestId() {
    final rnd=Random.secure();
    return 'apk_${DateTime.now().microsecondsSinceEpoch}_${List.generate(16, (_) => rnd.nextInt(16).toRadixString(16)).join()}';
  }

  Future<void> _load() async {
    if (vipForbidden) {
      if (mounted) setState(() {loading=false; error='Hanya Developer, Staff, dan High Admin yang dapat membuat VIP';});
      return;
    }
    try {
      final responses = await Future.wait([
        http.get(Uri.parse('$baseUrl/api/wallet/me'),headers:{'x-xonxy-key':widget.sessionKey}),
        http.get(Uri.parse('$baseUrl/api/wallet/account-requests'),headers:{'x-xonxy-key':widget.sessionKey}),
      ]).timeout(const Duration(seconds:20));
      final d = jsonDecode(responses.first.body) as Map<String,dynamic>;
      final h = jsonDecode(responses.last.body) as Map<String,dynamic>;
      if (!mounted) return;
      setState(() {
        loading=false;
        error=d['valid']==true?null:d['message']?.toString()??'Gagal mengambil saldo';
        balance=(d['balance'] as num?)?.toInt()??0;
        charge=(d['perCreate'] as num?)?.toInt()??0;
        exempt=d['exempt']==true;
        if(h['valid']==true){
          history=h['requests'] is List?h['requests'] as List<dynamic>:[];
          if(ticket!=null){
            for(final item in history){
              if(item is Map && item['id']==ticket){status=item['status']?.toString();break;}
            }
          }
        }
      });
    }catch(_){if(mounted)setState((){loading=false;error='Tidak dapat mengambil status saldo/ACC dari API';});}
  }

  Future<void> _chooseProof() async {
    if(busy||done)return;
    try {
      final file=await picker.pickImage(source:ImageSource.gallery,imageQuality:85,maxWidth:1800);
      if(file==null||!mounted)return;
      if(await file.length()>5*1024*1024){
        setState(()=>error='Ukuran foto maksimal 5 MB');return;
      }
      setState((){proof=file;error=null;});
    }catch(_){if(mounted)setState(()=>error='Tidak bisa membuka galeri. Periksa izin akses foto.');}
  }

  Future<void> _submit() async {
    if(busy||done||vipForbidden||proof==null)return;
    setState((){busy=true;error=null;});
    try {
      final req=http.MultipartRequest('POST',Uri.parse('$baseUrl/api/wallet/create-account/submit'));
      req.headers['x-xonxy-key']=widget.sessionKey;
      req.fields.addAll({'username':widget.username,'password':widget.password,
        'role':widget.role,'days':widget.days.toString(),'requestId':requestId});
      req.files.add(await http.MultipartFile.fromPath('proof',proof!.path,filename:proof!.name));
      final stream=await req.send().timeout(const Duration(seconds:45));
      final response=await http.Response.fromStream(stream);
      final d=jsonDecode(response.body) as Map<String,dynamic>;
      if(!mounted)return;
      final item=d['request'];
      if(d['submitted']==true && item is Map){
        setState((){
          done=true;ticket=item['id']?.toString();status=item['status']?.toString();
          balance=(d['balance'] as num?)?.toInt()??balance;error=null;
        });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Foto terkirim ke Owner. Menunggu ACC atau Tolak.')));
        await _load();
      }else{
        setState((){
          error=d['message']?.toString()??'Tidak dapat mengirim pengajuan';
          // Server confirms notification failure and full refund. A new ticket may be attempted.
          if(response.statusCode==503 && error!.contains('saldo otomatis dikembalikan')) requestId=_newRequestId();
        });
        await _load();
      }
    }catch(_){
      if(mounted){setState(()=>error='Koneksi terputus. Periksa Riwayat ACC sebelum mengulangi agar saldo tidak terpotong dua kali.');await _load();}
    }finally{if(mounted)setState(()=>busy=false);}
  }

  String statusLabel(String? value) {
    switch(value){
      case 'pending':return 'MENUNGGU ACC OWNER';
      case 'notifying':return 'MENGIRIM KE OWNER';
      case 'processing':return 'SEDANG DIPROSES';
      case 'approved':return 'DISETUJUI • AKUN DIBUAT';
      case 'rejected':return 'DITOLAK • REFUND 100%';
      case 'notification_failed':return 'KIRIM FOTO GAGAL • SALDO KEMBALI';
      default:return value?.toUpperCase()??'BELUM ADA';
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<AppThemePreset>(
    valueListenable:AppThemeController.instance,
    builder:(context,t,_) => Scaffold(
      backgroundColor:Colors.transparent,
      appBar:AppBar(title:const Text('SETOR & UPLOAD BUKTI'),
        backgroundColor:AppThemeHelper.isComicPopTheme?t.card:t.primary,
        foregroundColor:AppThemeHelper.isComicPopTheme?t.text:
          (ThemeData.estimateBrightnessForColor(t.primary)==Brightness.dark?Colors.white:Colors.black)),
      body:NebulaPageBody(child: ListView(padding:const EdgeInsets.all(16),children:[
        Card(color:t.card,child:Padding(padding:const EdgeInsets.all(16),child:Column(
          crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text('PENGAJUAN CREATE USER',style:TextStyle(color:t.text,fontSize:18,fontWeight:FontWeight.w900)),
            const SizedBox(height:12),Text('Username: ${widget.username}',style:TextStyle(color:t.text)),
            Text('Role: ${xonxyRoleDisplay(widget.role)}',style:TextStyle(color:t.text)),
            Text('Durasi: ${widget.days>=9999999?'Permanen':'${widget.days} hari'}',style:TextStyle(color:t.text)),
            const Divider(height:26),
            Text('Saldo tersedia: ${money.format(balance)}',style:TextStyle(color:t.text,fontWeight:FontWeight.w800,fontSize:16)),
            const SizedBox(height:6),
            Text(exempt?'Role pembuat bebas biaya (Rp 0)':'Potong saldo saat pengajuan: ${money.format(charge)}',
              style:TextStyle(color:t.text,fontWeight:FontWeight.w700)),
            const SizedBox(height:10),
            Text('Saldo dipotong saat foto dikirim, akun dibuat hanya setelah Owner menekan ACC. Jika ditolak, seluruh saldo yang dipotong otomatis kembali tanpa potongan.',
              style:TextStyle(color:t.muted,fontSize:13)),
          ]))),
        const SizedBox(height:10),
        Card(color:t.card,child:Padding(padding:const EdgeInsets.all(16),child:Column(children:[
          Row(children:[Icon(Icons.image_outlined,color:t.primary),const SizedBox(width:9),
            Expanded(child:Text('UPLOAD FOTO BUKTI (WAJIB)',style:TextStyle(color:t.text,fontWeight:FontWeight.w900)))]),
          const SizedBox(height:12),
          Text('Lampirkan screenshot pembayaran / bukti setoran yang jelas. Foto dikirim ke Owner untuk ACC atau Tolak.',
            style:TextStyle(color:t.muted,fontSize:13)),
          const SizedBox(height:13),
          if(proof!=null)...[
            ClipRRect(borderRadius:BorderRadius.circular(12),child:Image.file(File(proof!.path),height:180,width:double.infinity,fit:BoxFit.contain)),
            const SizedBox(height:8),Text(proof!.name,style:TextStyle(color:t.muted,fontSize:12),overflow:TextOverflow.ellipsis),
          ]else Container(height:110,width:double.infinity,decoration:BoxDecoration(
            border:Border.all(color:t.primary.withOpacity(.45)),borderRadius:BorderRadius.circular(12)),
            child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[Icon(Icons.add_photo_alternate_outlined,size:33,color:t.primary),
              const SizedBox(height:6),Text('Belum memilih foto bukti',style:TextStyle(color:t.muted))])),
          const SizedBox(height:12),
          OutlinedButton.icon(onPressed:busy||done?null:_chooseProof,icon:const Icon(Icons.photo_library_outlined),
            label:Text(proof==null?'PILIH FOTO DARI GALERI':'GANTI FOTO')),
          const SizedBox(height:5),Text('JPG / PNG / WebP • Maksimal 5 MB',style:TextStyle(fontSize:12,color:t.muted)),
        ]))),
        if(error!=null)Padding(padding:const EdgeInsets.symmetric(vertical:10),child:Text(error!,style:TextStyle(color:t.accentRed))),
        if(loading)const Center(child:Padding(padding:EdgeInsets.all(12),child:CircularProgressIndicator())),
        if(done)...[
          const SizedBox(height:10),
          Card(color:t.card,child:Padding(padding:const EdgeInsets.all(14),child:Column(
            crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text('PENGAJUAN BERHASIL DIKIRIM',style:TextStyle(color:t.text,fontWeight:FontWeight.w900)),
              const SizedBox(height:6),Text('Tiket: ${ticket??'-'}',style:TextStyle(color:t.text)),
              Text(statusLabel(status),style:TextStyle(color:t.primary,fontWeight:FontWeight.w700)),
              Text('Refresh untuk melihat hasil ACC atau refund.',style:TextStyle(color:t.muted)),
              // Info LinkGB untuk member/vip dengan durasi permanen
              if ((widget.role.toLowerCase() == 'member' || widget.role.toLowerCase() == 'vip') &&
                  widget.days >= 9999999) ...[
                const SizedBox(height:10),
                Container(
                  padding:const EdgeInsets.all(10),
                  decoration:BoxDecoration(
                    color:Colors.amber.withOpacity(0.1),
                    borderRadius:BorderRadius.circular(8),
                    border:Border.all(color:Colors.amber.withOpacity(0.4)),
                  ),
                  child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                    const Row(children:[
                      Icon(Icons.link_rounded,color:Colors.amber,size:16),
                      SizedBox(width:6),
                      Text('AKUN PERMANEN — DAPAT LINKGB',
                        style:TextStyle(color:Colors.amber,fontWeight:FontWeight.w900,fontSize:12)),
                    ]),
                    const SizedBox(height:4),
                    const Text('Setelah akun di-ACC Owner, kamu berhak mendapatkan link grup Telegram (LinkGB). Buka halaman LinkGB dari menu setelah login.',
                      style:TextStyle(color:Colors.amber,fontSize:11)),
                  ]),
                ),
              ],
          ]))),
        ],
        const SizedBox(height:8),
        SizedBox(width:double.infinity,child:FilledButton.icon(
          onPressed:loading||busy||done||vipForbidden||proof==null||(!exempt&&balance<charge)?null:_submit,
          icon:Icon(done?Icons.hourglass_top:Icons.upload_file),
          label:Text(busy?'MENGIRIM FOTO & MENGAJUKAN...':done?'MENUNGGU KEPUTUSAN OWNER':'KIRIM FOTO • POTONG SALDO • MINTA ACC'))),
        if(!exempt&&balance<charge)...[
          const SizedBox(height:5),Text('Saldo kurang, top up dahulu.',style:TextStyle(color:t.accentRed)),
        ],
        const SizedBox(height:10),
        OutlinedButton.icon(onPressed:() async {
          await Navigator.push(context,MaterialPageRoute(builder:(_)=>SaldoPage(sessionKey:widget.sessionKey)));
          if(mounted){setState(()=>loading=true);await _load();}
        },icon:const Icon(Icons.account_balance_wallet),label:const Text('TOP UP / CEK SALDO')),
        TextButton.icon(onPressed:busy?null:()async{setState(()=>loading=true);await _load();},
          icon:const Icon(Icons.refresh),label:const Text('REFRESH STATUS ACC & REFUND')),
        if(history.isNotEmpty)Card(color:t.card,child:Padding(padding:const EdgeInsets.all(14),child:Column(
          crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text('RIWAYAT PENGAJUAN',style:TextStyle(color:t.text,fontWeight:FontWeight.bold)),
            const SizedBox(height:10),
            for(final entry in history.take(6)) if(entry is Map)...[
              Text('${entry['username']??'-'} • ${xonxyRoleDisplay(entry['role']?.toString()??'member')}',
                style:TextStyle(color:t.text,fontWeight:FontWeight.w700)),
              Text(statusLabel(entry['status']?.toString()),style:TextStyle(color:t.primary,fontSize:12)),
              if(entry['status']=='rejected'||entry['status']=='notification_failed')
                Text('REFUND: ${money.format((entry['refund'] as num?)?.toInt()??0)} (100%)',
                  style:TextStyle(color:t.text,fontSize:12)),
              const Divider(height:15),
            ]
          ]))),
        if(done)OutlinedButton(onPressed:()=>Navigator.pop(context,true),child:const Text('KEMBALI KE DASHBOARD')),
      ])),
    ),
  );
}
