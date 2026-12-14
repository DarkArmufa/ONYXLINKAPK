import 'dart:math' as math;
import 'package:flutter/material.dart';

const _gold = Color(0xFFFFD675);

class RamadanBackdrop extends StatefulWidget {
  const RamadanBackdrop({super.key});
  @override
  State<RamadanBackdrop> createState() => _RamadanBackdropState();
}
class _RamadanBackdropState extends State<RamadanBackdrop> with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(vsync: this, duration: const Duration(seconds: 12));
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) { _motion.stop(); _motion.value = 0; }
    else if (!_motion.isAnimating) { _motion.repeat(); }
  }
  @override
  void dispose() { _motion.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => IgnorePointer(child: RepaintBoundary(child: CustomPaint(
    painter: _NightPainter(_motion), child: const SizedBox.expand(),
  )));
}

void _halo(Canvas c, Offset center, double radius, Color color) {
  final rect = Rect.fromCircle(center: center, radius: radius);
  c.drawRect(rect, Paint()..shader = RadialGradient(colors: [color, color.withOpacity(0)]).createShader(rect));
}
void _moon(Canvas c, Offset center, double r, double opacity) {
  _halo(c, center, r*2.7, _gold.withOpacity(.13*opacity));
  final path = Path.combine(PathOperation.difference,
    Path()..addOval(Rect.fromCircle(center:center,radius:r)),
    Path()..addOval(Rect.fromCircle(center:center+Offset(r*.53,-r*.25),radius:r*.91)));
  c.drawPath(path, Paint()..color = _gold.withOpacity(opacity));
}
void _star(Canvas c, Offset at, double r, double opacity) {
  final p = Path()..moveTo(at.dx,at.dy-r)..quadraticBezierTo(at.dx+r*.18,at.dy-r*.18,at.dx+r,at.dy)
    ..quadraticBezierTo(at.dx+r*.18,at.dy+r*.18,at.dx,at.dy+r)
    ..quadraticBezierTo(at.dx-r*.18,at.dy+r*.18,at.dx-r,at.dy)
    ..quadraticBezierTo(at.dx-r*.18,at.dy-r*.18,at.dx,at.dy-r)..close();
  c.drawPath(p, Paint()..color=_gold.withOpacity(opacity));
}
void _lantern(Canvas c, Offset origin, double drop, double scale, double swing) {
  c.save(); c.translate(origin.dx,origin.dy); c.rotate(swing); c.scale(scale);
  final p=Paint()..color=_gold.withOpacity(.48)..strokeWidth=.8;
  c.drawLine(Offset.zero,Offset(0,drop),p);
  _halo(c,Offset(0,drop+24),43,_gold.withOpacity(.30));
  final body=Path()..moveTo(0,drop)..lineTo(13,drop+11)..lineTo(10,drop+40)..lineTo(0,drop+48)..lineTo(-10,drop+40)..lineTo(-13,drop+11)..close();
  p.color=const Color(0xFF8D7037); c.drawPath(body,p);
  final glass=Rect.fromLTWH(-8,drop+14,16,23);
  p.shader=const LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[Color(0xFFFFF0B0),Color(0xFFB67823)]).createShader(glass);
  c.drawRRect(RRect.fromRectAndRadius(glass,const Radius.circular(3)),p); p.shader=null;
  p.color=const Color(0xFF624A22); c.drawLine(Offset(0,drop+13),Offset(0,drop+38),p);
  c.drawLine(Offset(-8,drop+26),Offset(8,drop+26),p);
  p.color=_gold.withOpacity(.65); c.drawLine(Offset(0,drop+48),Offset(0,drop+54),p);
  c.restore();
}
class _NightPainter extends CustomPainter {
  _NightPainter(this.phase):super(repaint:phase);
  final Animation<double> phase;
  @override
  void paint(Canvas c, Size s) {
    if(s.isEmpty)return;
    final rect=Offset.zero&s;
    c.drawRect(rect,Paint()..shader=const LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomRight,
      colors:[Color(0xFF071610),Color(0xFF0C241A),Color(0xFF102C20)]).createShader(rect));
    _halo(c,Offset(s.width*.86,s.height*.10),s.width*.57,const Color(0xFF9C823A).withOpacity(.15));
    _halo(c,Offset(s.width*.04,s.height*.78),s.width*.58,const Color(0xFF2B865E).withOpacity(.13));
    final t=phase.value*math.pi*2;
    final p=Paint();
    for(int i=0;i<57;i++) {
      final x=s.width*((i*37+11)%101)/101;
      final y=s.height*((i*53+7)%103)/103+3*math.sin(t+i);
      final o=.08+.25*(.5+.5*math.sin(t+i));
      if(i%7==0){_star(c,Offset(x,y),2.8+i%3,o);}
      else {p.color=(i%3==0?_gold:Colors.white).withOpacity(o*.72);c.drawCircle(Offset(x,y),i%4==0?1.8:.8,p);}
    }
    _moon(c,Offset(s.width*.87,s.height*.095),math.min(26.0,s.width*.068),.88);
    _moon(c,Offset(s.width*.075,s.height*.18),math.min(16.0,s.width*.045),.58);
    _moon(c,Offset(s.width*.90,s.height*.72),math.min(13.0,s.width*.038),.42);
    _lantern(c,Offset(s.width*.045,0),38,.65,.06*math.sin(t));
    _lantern(c,Offset(s.width*.96,0),84,.55,.07*math.sin(t+2));
  }
  @override
  bool shouldRepaint(covariant _NightPainter oldDelegate)=>oldDelegate.phase!=phase;
}

class RamadanPill extends StatelessWidget {
  const RamadanPill({super.key,required this.label,required this.color,this.icon=Icons.nightlight_round,this.filled=false});
  final String label;
  final Color color;
  final IconData icon;
  final bool filled;
  @override
  Widget build(BuildContext context)=>Container(padding:const EdgeInsets.symmetric(horizontal:13,vertical:8),
    decoration:BoxDecoration(color:filled?color:const Color(0xFF15241E),borderRadius:BorderRadius.circular(100),
      border:Border.all(color:color.withOpacity(.55)),boxShadow:[BoxShadow(color:color.withOpacity(.13),blurRadius:12)]),
    child:Row(mainAxisSize:MainAxisSize.min,children:[Icon(icon,color:filled?const Color(0xFF092117):color,size:15),const SizedBox(width:7),
      Text(label,style:TextStyle(color:filled?const Color(0xFF092117):color,fontSize:11,fontWeight:FontWeight.w800,letterSpacing:.5))]));
}

class RamadanBanner extends StatelessWidget {
  const RamadanBanner({super.key,this.horizontalMargin=14});
  final double horizontalMargin;
  @override
  Widget build(BuildContext context)=>Container(height:218,margin:EdgeInsets.symmetric(horizontal:horizontalMargin),
    decoration:BoxDecoration(borderRadius:BorderRadius.circular(23),border:Border.all(color:const Color(0xFF817247)),
      boxShadow:const [BoxShadow(color:Color(0x331C9A60),blurRadius:20)]),clipBehavior:Clip.antiAlias,
    child:Stack(fit:StackFit.expand,children:[
      Image.asset('assets/images/ramadhanb.jpg', fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const CustomPaint(painter: _BannerArt())),
      const DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,
        colors:[Color(0x15000000),Color(0x00000000),Color(0xD908130F)],stops:[0,.40,1]))),
      const Positioned(top:16,left:16,right:16,child:Wrap(alignment:WrapAlignment.spaceBetween,spacing:6,runSpacing:6,children:[RamadanPill(label:'Ramadan Kareem',color:_gold,filled:true),RamadanPill(label:'EDISI KHUSUS',color:Color(0xFF8FECC0),icon:Icons.auto_awesome_rounded)])),
      const Positioned(left:18,right:14,bottom:21,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text('X-ONXY RAMADHAN',style:TextStyle(color:Colors.white,fontSize:25,height:1.08,fontWeight:FontWeight.w900,shadows:[Shadow(color:Color(0xAA000000),blurRadius:9)])),
        SizedBox(height:8),Text('Emerald Midnight Edition',style:TextStyle(color:_gold,fontSize:14,fontWeight:FontWeight.w600)),
      ])),
    ]));
}
class _BannerArt extends CustomPainter {
  const _BannerArt();
  @override
  void paint(Canvas c,Size s){
    final rect=Offset.zero&s;
    c.drawRect(rect,Paint()..shader=const LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,
      colors:[Color(0xFF081D25),Color(0xFF174D49),Color(0xFFB68F4B),Color(0xFF0D211B)],stops:[0,.53,.82,1]).createShader(rect));
    _halo(c,Offset(s.width*.47,s.height*.77),s.width*.42,const Color(0xFFFFD17B).withOpacity(.43));
    _moon(c,Offset(s.width*.23,s.height*.29),s.height*.13,.78);
    for(int i=0;i<48;i++){final at=Offset(s.width*((i*61+13)%101)/101,s.height*.68*((i*39+5)%103)/103);_star(c,at,i%5==0?3:1.2,.20+(i%5)*.12);}
    final p=Paint();
    for(int i=0;i<6;i++){
      final x=s.width*(.10+i*.17),base=s.height+4,h=s.height*(.22+(i%3)*.085),w=s.width*(.08+(i%2)*.04);
      p.color=Color.lerp(const Color(0xFF132F29),const Color(0xFF061712),i%2*.6)!;
      c.drawRect(Rect.fromLTWH(x-w/2,base-h,w,h),p);
      final dome=Path()..moveTo(x-w*.62,base-h)..cubicTo(x-w*.68,base-h-w*.48,x-w*.12,base-h-w*.52,x,base-h-w*.92)
        ..cubicTo(x+w*.12,base-h-w*.52,x+w*.68,base-h-w*.48,x+w*.62,base-h)..close();c.drawPath(dome,p);
      p.color=_gold.withOpacity(.32);c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x-2,base-h+8,4,12),const Radius.circular(2)),p);
    }
    _lantern(c,Offset(s.width*.08,0),43,1.1,-.04);
    _lantern(c,Offset(s.width*.87,0),45,1.3,.04);
    _lantern(c,Offset(s.width*.69,0),80,.65,-.04);
  }
  @override
  bool shouldRepaint(covariant _BannerArt oldDelegate)=>false;
}

class RamadanCrescent extends StatelessWidget {
  const RamadanCrescent({super.key,this.size=86});
  final double size;
  @override
  Widget build(BuildContext context)=>SizedBox.square(dimension:size,child:const CustomPaint(painter:_CrescentArt()));
}
class _CrescentArt extends CustomPainter {
  const _CrescentArt();
  @override
  void paint(Canvas c,Size s)=>_moon(c,s.center(Offset.zero),s.shortestSide*.43,1);
  @override
  bool shouldRepaint(covariant _CrescentArt oldDelegate)=>false;
}
