import 'dart:convert';
import '../../core/widgets/nebula_holo_ui.dart';
import '../../core/theme/app_theme.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../api_config.dart';

/// Link undangan grup Telegram khusus SATU username dan satu kesempatan per
/// akun X-ONXY. Semua kuota, izin, dan ACC divalidasi di API, bukan di UI.
class LinkGbPage extends StatefulWidget {
  final String sessionKey;
  final String username;
  final String role;
  const LinkGbPage({super.key,required this.sessionKey,required this.username,required this.role});

  @override
  State<LinkGbPage> createState() => _LinkGbPageState();
}

class _LinkGbPageState extends State<LinkGbPage> {
  static const _bg=Color(0xFF090E21);
  static const _panel=Color(0xFF151E35);
  static const _violet=Color(0xFF7465FA);
  static const _cyan=Color(0xFF55DCE9);
  static const _muted=Color(0xFF9EAAC8);
  final _username=TextEditingController();
  final _picker=ImagePicker();
  Map<String,dynamic>? _state;
  XFile? _photo;
  bool _loading=true;
  bool _busy=false;
  String? _error;
  String? _success;

  @override
  void initState(){super.initState();_load();}
  @override
  void dispose(){_username.dispose();super.dispose();}

  bool get _usernameValid=>RegExp(r'^@[A-Za-z][A-Za-z0-9_]{4,31}$').hasMatch(_username.text.trim());
  bool get _canGenerate=>_state?['canGenerate']==true;
  bool get _canRecover=>_state?['canRequestRecovery']==true;
  bool get _allowed=>_state?['allowed']==true;
  String get _latestStatus=>_state?['request'] is Map ? '${_state!['request']['status']??''}' : '';

  Future<void> _load({bool preserveMessage=false}) async {
    if(mounted)setState((){_loading=true;if(!preserveMessage)_error=null;});
    try {
      final response=await http.get(Uri.parse('$baseUrl/api/linkgb/me'),
        headers:{'x-xonxy-key':widget.sessionKey}).timeout(const Duration(seconds:20));
      final data=jsonDecode(response.body);
      if(data is! Map<String,dynamic>)throw const FormatException('Respons API tidak sesuai');
      if(!mounted)return;
      setState((){
        if(response.statusCode==200 && data['valid']==true){_state=data;if(!preserveMessage)_error=null;}
        else{_state=null;_error=data['message']?.toString()??'Sesi tidak valid. Login ulang.';}
      });
    }catch(_){if(mounted)setState(()=>_error='Tidak dapat terhubung ke API. Periksa koneksi atau server.');}
    finally{if(mounted)setState(()=>_loading=false);}
  }

  Future<void> _generate() async {
    if(_busy||!_canGenerate||!_usernameValid)return;
    setState((){_busy=true;_error=null;_success=null;});
    try{
      final response=await http.post(Uri.parse('$baseUrl/api/linkgb/generate'),
        headers:{'x-xonxy-key':widget.sessionKey,'Content-Type':'application/json'},
        body:jsonEncode({'telegramUsername':_username.text.trim()}))
        .timeout(const Duration(seconds:35));
      final data=jsonDecode(response.body);
      if(!mounted)return;
      if(data is Map<String,dynamic> && response.statusCode==201 && data['valid']==true){
        setState((){_state=data;_success='Link berhasil dibuat. Hanya username tersebut yang akan diizinkan masuk.';_username.clear();});
      }else{
        setState(()=>_error=data is Map?data['message']?.toString()??'Generate gagal':'Respons API tidak valid');
        await _load(preserveMessage:true);
      }
    }catch(_){if(mounted){setState(()=>_error='Koneksi terputus. Tekan REFRESH sebelum mencoba kembali agar tidak membuat link ganda.');await _load(preserveMessage:true);}}
    finally{if(mounted)setState(()=>_busy=false);}
  }

  Future<void> _pickPhoto() async {
    if(!_usernameValid){setState(()=>_error='Isi username Telegram yang akan diajukan sebelum memilih foto.');return;}
    try{
      final chosen=await _picker.pickImage(source:ImageSource.gallery,imageQuality:86,maxWidth:1600);
      if(chosen==null||!mounted)return;
      final size=await File(chosen.path).length();
      if(size>5*1024*1024){setState(()=>_error='Foto maksimal 5 MB. Pilih gambar lebih kecil.');return;}
      setState((){_photo=chosen;_error=null;});
    }catch(_){if(mounted)setState(()=>_error='Galeri tidak dapat dibuka. Periksa izin akses foto.');}
  }

  Future<void> _submitProof() async {
    if(!_canRecover||!_usernameValid||_photo==null||_busy)return;
    setState((){_busy=true;_error=null;_success=null;});
    try{
      final request=http.MultipartRequest('POST',Uri.parse('$baseUrl/api/linkgb/recovery'));
      request.headers['x-xonxy-key']=widget.sessionKey;
      request.fields['telegramUsername']=_username.text.trim();
      final fileName=_photo!.name.toLowerCase();
      final subtype=fileName.endsWith('.png')?'png':fileName.endsWith('.webp')?'webp':
        (fileName.endsWith('.jpg')||fileName.endsWith('.jpeg'))?'jpeg':null;
      if(subtype==null){setState(()=>_error='Gunakan foto JPG, PNG, atau WebP.');return;}
      request.files.add(await http.MultipartFile.fromPath('proof',_photo!.path,
        filename:_photo!.name,contentType:MediaType('image',subtype)));
      final raw=await request.send().timeout(const Duration(seconds:45));
      final response=await http.Response.fromStream(raw);
      final data=jsonDecode(response.body);
      if(!mounted)return;
      if(data is Map<String,dynamic> && response.statusCode==201 && data['valid']==true){
        setState((){_state=data;_photo=null;_username.clear();_success='Foto bukti dikirim ke grup. Menunggu ACC/TOLAK Staff atau Owner.';});
      }else{
        setState(()=>_error=data is Map?data['message']?.toString()??'Bukti gagal dikirim':'Respons API tidak valid');
        await _load(preserveMessage:true);
      }
    }catch(_){if(mounted){setState(()=>_error='Koneksi terputus. Tekan REFRESH untuk memeriksa tiket sebelum mengirim foto lagi.');await _load(preserveMessage:true);}}
    finally{if(mounted)setState(()=>_busy=false);}
  }

  Future<void> _openLink(String link) async {
    try {if(!await launchUrl(Uri.parse(link),mode:LaunchMode.externalApplication) && mounted){
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Tidak dapat membuka Telegram. Salin link sebagai alternatif.')));
    }}catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Link tidak dapat dibuka.')));}
  }

  Widget _box({required Widget child,EdgeInsets padding=const EdgeInsets.all(18)})=>Container(
    width:double.infinity,padding:padding,
    decoration:BoxDecoration(color:_panel,borderRadius:BorderRadius.circular(22),
      border:Border.all(color:const Color(0xFF303E60),width:1),
      boxShadow:[BoxShadow(color:Colors.black.withOpacity(.19),blurRadius:18,offset:const Offset(0,7))]),child:child);
  Widget _sectionTitle(IconData icon,String heading,String sub)=>Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Container(padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:_violet.withOpacity(.16),borderRadius:BorderRadius.circular(12)),
      child:Icon(icon,color:_cyan,size:23)),const SizedBox(width:12),
    Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(heading,style:const TextStyle(color:Colors.white,fontSize:16,fontWeight:FontWeight.w900)),
      const SizedBox(height:4),Text(sub,style:const TextStyle(color:_muted,fontSize:12,height:1.45))]))]);
  Widget _usernameField()=>TextField(
    controller:_username,enabled:!_busy,style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w700),
    keyboardType:TextInputType.text,textCapitalization:TextCapitalization.none,
    onChanged:(_)=>setState((){_error=null;_photo=null;}),
    decoration:InputDecoration(hintText:'@username_telegram',hintStyle:const TextStyle(color:_muted),
      prefixIcon:const Icon(Icons.alternate_email_rounded,color:_cyan),
      filled:true,fillColor:const Color(0xFF0B1328),
      enabledBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(15),borderSide:const BorderSide(color:Color(0xFF425478))),
      focusedBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(15),borderSide:const BorderSide(color:_cyan,width:1.8)),
      contentPadding:const EdgeInsets.symmetric(vertical:17,horizontal:12)));
  Widget _action(String label,IconData icon,VoidCallback? fn,{bool secondary=false})=>SizedBox(
    width:double.infinity,child:FilledButton.icon(onPressed:fn,icon:Icon(icon,size:19),label:Text(label,maxLines:2,textAlign:TextAlign.center),
      style:FilledButton.styleFrom(backgroundColor:secondary?const Color(0xFF2B3755):_violet,
        foregroundColor:Colors.white,disabledBackgroundColor:const Color(0xFF3B4560),
        padding:const EdgeInsets.symmetric(horizontal:14,vertical:15),
        shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14)))));
  Widget _statusPill(String text,Color color)=>Container(
    padding:const EdgeInsets.symmetric(horizontal:11,vertical:7),
    decoration:BoxDecoration(color:color.withOpacity(.14),borderRadius:BorderRadius.circular(40),
      border:Border.all(color:color.withOpacity(.52))),
    child:Text(text,style:TextStyle(color:color,fontWeight:FontWeight.w800,fontSize:11)));

  Widget _header()=>Container(width:double.infinity,
    padding:const EdgeInsets.fromLTRB(21,23,21,21),
    decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFF5D50D7),Color(0xFF17456B),Color(0xFF14203D)],
      begin:Alignment.topLeft,end:Alignment.bottomRight),borderRadius:BorderRadius.circular(24),
      border:Border.all(color:const Color(0xFF777BF6).withOpacity(.7))),
    child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[Container(padding:const EdgeInsets.all(11),
        decoration:BoxDecoration(color:Colors.white.withOpacity(.17),borderRadius:BorderRadius.circular(14)),
        child:Icon(Icons.send_rounded,color:AppThemeController.current.card,size:32)),
        const Spacer(),_statusPill('1 AKUN • 1 LINK',_cyan)]),
      const SizedBox(height:17),const Text('X-ONXY  |  LINKGB',style:TextStyle(color:Colors.white,fontSize:24,fontWeight:FontWeight.w900,letterSpacing:.7)),
      const SizedBox(height:6),const Text('Undangan Telegram eksklusif. Setiap akun memiliki satu kesempatan generate sebelum perlu persetujuan ulang.',
        style:TextStyle(color:Color(0xFFE0E8FF),height:1.5,fontSize:13)),
      const SizedBox(height:14),Row(children:[const Icon(Icons.person_rounded,color:_cyan,size:15),const SizedBox(width:6),
        Expanded(child:Text('${widget.username}  •  ${widget.role.toUpperCase()}',
          maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w700,fontSize:12)))])
    ]));

  Widget _statusCard(){
    final used=(_state?['issuedCount'] as num?)?.toInt()??0;
    final request=_state?['request'];
    final status=_latestStatus;
    Color statusColor=status=='approved'?const Color(0xFF69E5A2):status=='rejected'?const Color(0xFFFF8C9D):_cyan;
    return _box(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      _sectionTitle(Icons.shield_outlined,'STATUS AKUN','Kuota LINKGB tersimpan di server dan tidak akan reset saat ganti HP.'),
      const SizedBox(height:16),Row(children:[
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          const Text('TOTAL GENERATE',style:TextStyle(color:_muted,fontSize:10,fontWeight:FontWeight.w800)),
          Text('$used×',style:const TextStyle(color:Colors.white,fontSize:27,fontWeight:FontWeight.w900))])),
        _statusPill(_canGenerate?'1 KESEMPATAN TERSEDIA':'KESEMPATAN HABIS',
          _canGenerate?const Color(0xFF69E5A2):const Color(0xFFFFC073))]),
      if((_state?['telegramUsername']??'').toString().isNotEmpty)...[
        const Divider(height:25,color:Color(0xFF344361)),
        Text('Username terakhir: ${_state!['telegramUsername']}',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w700,fontSize:13))],
      if(request is Map)...[
        const SizedBox(height:12),Wrap(spacing:8,runSpacing:6,children:[
          _statusPill(status=='pending'?'MENUNGGU ACC / TOLAK':status=='approved'?'DISETUJUI':
            status=='rejected'?'DITOLAK':status=='notification_failed'?'PENGIRIMAN GAGAL':status.toUpperCase(),statusColor),
          _statusPill('TIKET: ${request['id']??'-'}',_muted)])],
    ]));
  }

  Widget _linkCard(){
    final link=(_state?['link']??'').toString();
    final inviteStatus=(_state?['inviteStatus']??'unknown').toString();
    final active=inviteStatus=='active';
    if(link.isEmpty)return const SizedBox.shrink();
    return _box(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      _sectionTitle(Icons.link_rounded,'LINK UNDANGAN','Hanya username yang ditentukan yang dapat disetujui oleh bot.'),
      const SizedBox(height:14),_statusPill(active?'LINK AKTIF':inviteStatus=='used'?'LINK SUDAH DIPAKAI':
        inviteStatus=='expired'?'LINK KEDALUWARSA':'LINK TIDAK AKTIF',active?const Color(0xFF69E5A2):const Color(0xFFFFC073)),
      const SizedBox(height:10),SelectableText(link,style:const TextStyle(color:_cyan,fontWeight:FontWeight.w700,fontSize:13,height:1.4)),
      const SizedBox(height:8),if((_state?['expiresAt']??'').toString().isNotEmpty)
        Text('Kedaluwarsa: ${_state!['expiresAt']}',style:const TextStyle(color:_muted,fontSize:11)),
      const SizedBox(height:13),Row(children:[
        Expanded(child:OutlinedButton.icon(onPressed:()=>Clipboard.setData(ClipboardData(text:link)).then((_){
          if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Link disalin')));
        }),icon:const Icon(Icons.copy_rounded,size:16),label:const Text('SALIN'),
          style:OutlinedButton.styleFrom(foregroundColor:_cyan,side:const BorderSide(color:_cyan)))),
        const SizedBox(width:10),Expanded(child:OutlinedButton.icon(onPressed:active?()=>_openLink(link):null,
          icon:const Icon(Icons.open_in_new,size:16),label:const Text('BUKA'),
          style:OutlinedButton.styleFrom(foregroundColor:Colors.white,side:const BorderSide(color:_violet))))]),
      const SizedBox(height:5),const Text('Link dicabut setelah satu akun sesuai username berhasil masuk. Link kedaluwarsa tidak bisa di-generate ulang tanpa ACC.',
        style:TextStyle(color:_muted,height:1.5,fontSize:11))
    ]));
  }

  Widget _generateCard()=>_box(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    _sectionTitle(Icons.bolt_rounded,'GENERATE LINK','Isi username Telegram tujuan. Hanya boleh satu kali per akun aplikasi.'),
    const SizedBox(height:17),_usernameField(),
    const SizedBox(height:11),_action(_busy?'SEDANG MEMBUAT LINK...':'GENERATE LINK SEKARANG',
      Icons.auto_awesome_rounded,_busy||!_usernameValid?null:_generate),
    const SizedBox(height:10),const Text('Pastikan username benar sebelum generate. Kuota terpakai ketika link berhasil dibuat.',
      style:TextStyle(color:_muted,fontSize:11,height:1.5))
  ]));

  Widget _recoveryCard()=>_box(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    _sectionTitle(Icons.verified_user_outlined,'PENGAJUAN LINK ULANG',
      'Akun Telegram terhapus? Masukkan username lebih dulu, baru unggah foto bukti untuk ACC/TOLAK.'),
    const SizedBox(height:17),const Text('1  •  USERNAME TELEGRAM',
      style:TextStyle(color:_cyan,fontSize:12,fontWeight:FontWeight.w900)),
    const SizedBox(height:9),_usernameField(),
    const SizedBox(height:13),const Text('2  •  FOTO BUKTI WAJIB',
      style:TextStyle(color:_cyan,fontSize:12,fontWeight:FontWeight.w900)),
    const SizedBox(height:9),if(_photo!=null)...[
      ClipRRect(borderRadius:BorderRadius.circular(14),child:Image.file(File(_photo!.path),height:175,
        width:double.infinity,fit:BoxFit.contain)),
      const SizedBox(height:6),Text(_photo!.name,overflow:TextOverflow.ellipsis,style:const TextStyle(color:_muted,fontSize:11)),
      const SizedBox(height:10),
    ],
    _action(_photo==null?'PILIH FOTO BUKTI':'GANTI FOTO',Icons.add_photo_alternate_outlined,
      _busy||!_usernameValid?null:_pickPhoto,secondary:true),
    const SizedBox(height:8),const Text('JPG / PNG / WebP • Maksimal 5 MB • Foto disimpan di grup Telegram.',
      style:TextStyle(color:_muted,fontSize:11)),
    const SizedBox(height:15),_action(_busy?'MENGIRIM PENGAJUAN...':'KIRIM FOTO • MINTA ACC / TOLAK',
      Icons.send_rounded,_busy||!_usernameValid||_photo==null?null:_submitProof),
    const SizedBox(height:10),const Text('Hanya Staff Telegram atau ID Owner boleh memutuskan. Jika ACC, satu kesempatan generate baru dibuka.',
      style:TextStyle(color:_muted,fontSize:11,height:1.5))
  ]));

  @override
  Widget build(BuildContext context){
    return Scaffold(backgroundColor:const Color(0xD9141A27),appBar:AppBar(backgroundColor:_bg,foregroundColor:Colors.white,
      title:const Text('LINKGB TELEGRAM',style:TextStyle(fontWeight:FontWeight.w900,letterSpacing:.6,fontSize:17)),
      actions:[IconButton(tooltip:'Refresh status ACC/Tolak',onPressed:_busy?null:_load,icon:const Icon(Icons.refresh_rounded))]),
      body:NebulaPageBody(child: RefreshIndicator(color:_violet,onRefresh:_load,child:ListView(
        padding:const EdgeInsets.fromLTRB(16,12,16,40),children:[
        _header(),const SizedBox(height:16),
        if(_loading)const Padding(padding:EdgeInsets.symmetric(vertical:26),child:Center(child:CircularProgressIndicator(color:_cyan))),
        if(_error!=null)...[Container(margin:const EdgeInsets.only(bottom:13),padding:const EdgeInsets.all(13),
          decoration:BoxDecoration(color:const Color(0xFF593044),borderRadius:BorderRadius.circular(13)),
          child:Row(children:[const Icon(Icons.error_outline,color:Color(0xFFFF9DAE)),const SizedBox(width:9),
            Expanded(child:Text(_error!,style:const TextStyle(color:Colors.white,fontSize:12)))]))],
        if(_success!=null)...[Container(margin:const EdgeInsets.only(bottom:13),padding:const EdgeInsets.all(13),
          decoration:BoxDecoration(color:const Color(0xFF154B49),borderRadius:BorderRadius.circular(13)),
          child:Text(_success!,style:const TextStyle(color:Colors.white,fontSize:12,fontWeight:FontWeight.w700)))],
        if(_state!=null)...[
          _statusCard(),const SizedBox(height:16),
          _linkCard(),if((_state?['link']??'').toString().isNotEmpty)const SizedBox(height:16),
          if(!_allowed)_box(child:const Text('Role akun tidak memiliki akses LINKGB. Hubungi admin untuk memeriksa data akun.',
            style:TextStyle(color:Color(0xFFFFB5A3),fontWeight:FontWeight.w700)))
          else if(_canGenerate)_generateCard()
          else if(_canRecover)_recoveryCard()
          else _box(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            _sectionTitle(Icons.hourglass_top_rounded,'MENUNGGU KEPUTUSAN',
              'Foto sudah terkirim. Buka kembali halaman ini atau tekan refresh setelah ACC/Tolak.'),
            const SizedBox(height:12),_action('REFRESH STATUS',Icons.refresh_rounded,_busy?null:_load,secondary:true)
          ])),
          const SizedBox(height:16),_box(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            _sectionTitle(Icons.info_outline,'ATURAN LINKGB','Keamanan undangan Telegram X-ONXY'),
            const SizedBox(height:12),const Text('• Satu akun aplikasi mendapat satu kesempatan generate.\n'
              '• Link hanya menerima satu username Telegram yang benar.\n'
              '• Bila akun Telegram terhapus, ajukan username dan foto bukti.\n'
              '• ACC membuka satu kesempatan baru; TOLAK tidak membuka kuota.\n'
              '• Foto bukti tidak dihapus: caption diedit setelah keputusan.',
              style:TextStyle(color:Color(0xFFCED7F0),fontSize:12,height:1.85))
          ])),
        ],
      ]))),
    );
  }
}
