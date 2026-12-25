import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'features.dart';
import 'main.dart';
import 'models.dart';

const violet = Color(0xFF7C4DFF);
const lavender = Color(0xFFC7B6FF);
const grad = LinearGradient(
    begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [violet, purpleDark]);
const _hues = [violet, Color(0xFF0E9F9A), Color(0xFFE0568B), Color(0xFFD98A1F), Color(0xFF3478E5), Color(0xFF5E9E3C)];
Color subjectColor(Jadwal j) => _hues[j.matkulId % _hues.length];

Duration motion(BuildContext c, int ms) =>
    MediaQuery.of(c).disableAnimations ? Duration.zero : Duration(milliseconds: ms);

/// Latar gradasi lembut di belakang setiap halaman.
class Aurora extends StatelessWidget {
  final Widget child;
  const Aurora({super.key, required this.child});
  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
            gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? const [Color(0xFF1B1233), Color(0xFF100C1F), Color(0xFF1D1140)]
                    : const [Color(0xFFE9E1FF), Color(0xFFFBF9FF), Color(0xFFDFD3FF)])),
        child: child,
      );
}

/// Kartu kaca; terangkat saat disorot kursor. blur hanya untuk elemen besar.
class Glass extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final bool blur;
  const Glass({super.key, required this.child, this.onTap, this.padding = const EdgeInsets.all(18), this.blur = false});
  @override
  State<Glass> createState() => _GlassState();
}

class _GlassState extends State<Glass> {
  bool hover = false;
  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(24);
    Widget body = Material(
      color: (isDark ? const Color(0xFF241B40) : Colors.white).withOpacity(widget.blur ? .6 : .82),
      shape: RoundedRectangleBorder(borderRadius: r, side: BorderSide(color: isDark ? const Color(0xFF3B2E66) : Colors.white, width: 1.5)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: widget.onTap, child: Padding(padding: widget.padding, child: widget.child)),
    );
    if (widget.blur) {
      body = ClipRRect(borderRadius: r, child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18), child: body));
    }
    return MouseRegion(
      onEnter: (_) => setState(() => hover = true),
      onExit: (_) => setState(() => hover = false),
      child: AnimatedContainer(
        duration: motion(context, 180),
        transform: Matrix4.translationValues(0, hover && widget.onTap != null ? -4 : 0, 0),
        decoration: BoxDecoration(borderRadius: r, boxShadow: [
          BoxShadow(color: purple.withOpacity(hover ? .22 : .10), blurRadius: hover ? 32 : 22, offset: const Offset(0, 10)),
        ]),
        child: body,
      ),
    );
  }
}

/// Ikon bergaya 3D: gradasi, sisi bawah tebal, dan bayangan.
class Icon3D extends StatelessWidget {
  final IconData icon;
  final Color color;
  const Icon3D(this.icon, {super.key, this.color = violet});
  @override
  Widget build(BuildContext context) => Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color.lerp(color, Colors.white, .4)!, color]),
          boxShadow: [
            BoxShadow(color: Color.lerp(color, Colors.black, .3)!, offset: const Offset(0, 4)),
            BoxShadow(color: color.withOpacity(.4), blurRadius: 16, offset: const Offset(0, 10)),
          ],
        ),
        child: Icon(icon, color: Colors.white),
      );
}

/// Ilustrasi kalender isometrik yang melayang halus sekali saat muncul.
class Calendar3D extends StatelessWidget {
  final double size;
  const Calendar3D({super.key, this.size = 150});
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: motion(context, 900),
          curve: Curves.easeOutBack,
          builder: (_, t, __) => Transform.translate(
            offset: Offset(0, (1 - t) * 18),
            child: CustomPaint(size: Size.square(size), painter: _CalPainter()),
          ),
        ),
      );
}

class _CalPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 150);
    c.translate(75, 75);
    c.rotate(-.12);
    RRect box(double x, double y, double w, double h, double r) =>
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r));
    final p = Paint();
    c.drawOval(const Rect.fromLTWH(-50, 55, 110, 14),
        p..color = const Color(0x55140A3C)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
    p.maskFilter = null;
    c.drawRRect(box(-48, -42, 108, 100, 18), p..color = const Color(0xFF9C85E8));
    c.drawRRect(box(-56, -50, 108, 100, 18), p..color = Colors.white);
    c.drawRRect(
        RRect.fromRectAndCorners(const Rect.fromLTWH(-56, -50, 108, 30),
            topLeft: const Radius.circular(18), topRight: const Radius.circular(18)),
        p..color = violet);
    for (final x in [-32.0, 24.0]) {
      c.drawRRect(box(x, -60, 8, 22, 4), p..color = gold);
    }
    for (var row = 0; row < 3; row++) {
      for (var col = 0; col < 4; col++) {
        c.drawRRect(box(-44 + col * 22, -10 + row * 18, 14, 11, 4),
            p..color = (row == 1 && col == 2) ? gold : lavender);
      }
    }
  }

  @override
  bool shouldRepaint(_) => false;
}

/// Placeholder berdenyut saat data dimuat.
class Skeleton extends StatefulWidget {
  const Skeleton({super.key});
  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final a = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))..repeat(reverse: true);
  @override
  void dispose() {
    a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: Tween(begin: .35, end: 1.0).animate(a),
        child: ListView(padding: const EdgeInsets.all(20), children: [
          for (final h in [170.0, 100.0, 90.0, 90.0])
            Container(
                height: h,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(color: lavender.withOpacity(.45), borderRadius: BorderRadius.circular(24))),
        ]),
      );
}

/// Satu pelajaran pada timeline, dengan garis penghubung.
class TimelineItem extends StatelessWidget {
  final Jadwal j;
  final VoidCallback? onTap;
  final Widget? actions;
  const TimelineItem({super.key, required this.j, this.onTap, this.actions});
  @override
  Widget build(BuildContext context) {
    final c = subjectColor(j);
    return Stack(children: [
      Positioned(left: 9, top: 0, bottom: 0, child: Container(width: 2, color: lavender)),
      Positioned(
          left: 2,
          top: 24,
          child: Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 3)))),
      Padding(
        padding: const EdgeInsets.only(left: 30, bottom: 14),
        child: Glass(
          onTap: onTap,
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${j.jamMulai} – ${j.jamSelesai}', style: heading(13, color: c)),
              const SizedBox(height: 4),
              Row(children: [Expanded(child: Text(j.matkul, style: heading(16))), FavStar(j.id)]),
              const SizedBox(height: 6),
              Text('Ruang ${j.ruang}  |  Kelas ${j.kelas}  |  ${j.sks} SKS'),
              Text(j.dosen, style: const TextStyle(color: muted)),
              if (actions != null) actions!,
            ]),
          ),
        ),
      ),
    ]);
  }
}
