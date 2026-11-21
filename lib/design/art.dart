import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// The TOVI mark: a sprout on a green tile.
class Mark extends StatelessWidget {
  const Mark({super.key, this.size = 44, this.inverted = false});
  final double size;
  final bool inverted;
  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size, child: CustomPaint(painter: _MarkPainter(inverted)));
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.inverted);
  final bool inverted;
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 48;
    canvas.scale(s);
    final tile = RRect.fromRectAndRadius(const Rect.fromLTWH(0, 0, 48, 48), const Radius.circular(15));
    canvas.drawRRect(tile, Paint()..color = inverted ? Colors.white : B.green);
    final stem = Paint()
      ..color = inverted ? B.green : B.greenInk
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(24, 37), const Offset(24, 22), stem);
    final left = Path()
      ..moveTo(24, 24)
      ..cubicTo(23, 17.5, 17.6, 14.4, 12, 15.3)
      ..cubicTo(12.6, 21.5, 17.8, 24.9, 24, 24)
      ..close();
    canvas.drawPath(left, Paint()..color = inverted ? B.greenSoft.withValues(alpha: 1) : B.greenSoft);
    final right = Path()
      ..moveTo(24, 21)
      ..cubicTo(25.2, 13.6, 31.2, 10, 37.4, 11.1)
      ..cubicTo(36.7, 18.1, 30.8, 22, 24, 21)
      ..close();
    canvas.drawPath(right, Paint()..color = inverted ? B.green : Colors.white);
  }

  @override
  bool shouldRepaint(covariant _MarkPainter old) => old.inverted != inverted;
}

enum Mood { happy, wave, think, cheer }

/// The sprout mascot. Breathes gently unless the person prefers reduced motion.
class Sprout extends StatefulWidget {
  const Sprout({super.key, this.size = 160, this.mood = Mood.happy});
  final double size;
  final Mood mood;
  @override
  State<Sprout> createState() => _SproutState();
}

class _SproutState extends State<Sprout> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = Curves.easeInOut.transform(_c.value);
          return SizedBox(
            width: widget.size,
            height: widget.size * 200 / 220,
            child: CustomPaint(painter: _SproutPainter(widget.mood, t)),
          );
        },
      ),
    );
  }
}

class _SproutPainter extends CustomPainter {
  _SproutPainter(this.mood, this.t);
  final Mood mood;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 220);
    final fill = Paint();
    canvas.drawOval(const Rect.fromLTWH(48, 176, 124, 18), fill..color = B.navy.withValues(alpha: 0.12));
    // Pot
    final pot = Path()
      ..moveTo(62, 128)
      ..lineTo(158, 128)
      ..lineTo(148, 178)
      ..quadraticBezierTo(146, 184, 140, 184)
      ..lineTo(80, 184)
      ..quadraticBezierTo(74, 184, 72, 178)
      ..close();
    canvas.drawPath(pot, fill..color = B.coral);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(50, 118, 120, 18), const Radius.circular(6)), fill..color = B.coralLip);
    // Stem and leaves sway with t
    canvas.save();
    canvas.translate(110, 120);
    canvas.rotate((t - 0.5) * 0.06);
    canvas.translate(-110, -120);
    canvas.drawLine(const Offset(110, 120), const Offset(110, 84), Paint()
      ..color = B.greenLip
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round);
    final leftLeaf = Path()
      ..moveTo(108, 92)
      ..cubicTo(100, 62, 72, 50, 46, 58)
      ..cubicTo(52, 86, 80, 100, 108, 92)
      ..close();
    canvas.drawPath(leftLeaf, fill..color = B.green);
    final rightLeaf = Path()
      ..moveTo(112, 84)
      ..cubicTo(120, 50, 152, 36, 182, 46)
      ..cubicTo(176, 78, 144, 94, 112, 84)
      ..close();
    canvas.drawPath(rightLeaf, fill..color = const Color(0xFF7BDB33));
    canvas.restore();
    // Face
    final eye = Paint()..color = B.navy;
    final blink = mood == Mood.cheer ? 0.0 : 1.0;
    if (blink > 0) {
      canvas.drawCircle(const Offset(94, 152), 5, eye);
      canvas.drawCircle(const Offset(126, 152), 5, eye);
      canvas.drawCircle(const Offset(96, 150), 1.6, Paint()..color = Colors.white);
      canvas.drawCircle(const Offset(128, 150), 1.6, Paint()..color = Colors.white);
    }
    final mouth = Paint()
      ..color = B.navy
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    if (mood == Mood.cheer) {
      canvas.drawArc(const Rect.fromLTWH(86, 144, 14, 12), math.pi, math.pi, false, mouth);
      canvas.drawArc(const Rect.fromLTWH(120, 144, 14, 12), math.pi, math.pi, false, mouth);
      canvas.drawArc(const Rect.fromLTWH(98, 154, 24, 18), 0, math.pi, true, Paint()..color = B.navy);
    } else if (mood == Mood.think) {
      canvas.drawLine(const Offset(102, 168), const Offset(118, 168), mouth);
    } else {
      canvas.drawArc(const Rect.fromLTWH(100, 156, 20, 12), 0.2, math.pi - 0.4, false, mouth);
    }
    canvas.drawCircle(const Offset(84, 162), 5, fill..color = const Color(0xFFFFB3C0));
    canvas.drawCircle(const Offset(136, 162), 5, fill..color = const Color(0xFFFFB3C0));
    if (mood == Mood.wave || mood == Mood.cheer) {
      final arm = Paint()
        ..color = B.coralLip
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round;
      final lift = (t - 0.5) * 8;
      canvas.drawPath(Path()
        ..moveTo(166, 128)
        ..quadraticBezierTo(182, 110 - lift, 184, 92 - lift), arm);
    }
    _sparkle(canvas, Offset(186, 30 + t * 4), 7, B.yellow);
    _sparkle(canvas, Offset(36, 94 - t * 4), 5, B.sky);
  }

  @override
  bool shouldRepaint(covariant _SproutPainter old) => old.t != t || old.mood != mood;
}

void _sparkle(Canvas canvas, Offset c, double r, Color color) {
  final p = Path()
    ..moveTo(c.dx, c.dy - r)
    ..quadraticBezierTo(c.dx + r * 0.18, c.dy - r * 0.18, c.dx + r, c.dy)
    ..quadraticBezierTo(c.dx + r * 0.18, c.dy + r * 0.18, c.dx, c.dy + r)
    ..quadraticBezierTo(c.dx - r * 0.18, c.dy + r * 0.18, c.dx - r, c.dy)
    ..quadraticBezierTo(c.dx - r * 0.18, c.dy - r * 0.18, c.dx, c.dy - r)
    ..close();
  canvas.drawPath(p, Paint()..color = color);
}

enum Scene { books, people, calendar, search, error, inbox, ticket, trophy, lock, live }

/// Small scenes for empty, locked, and error states.
class SceneArt extends StatelessWidget {
  const SceneArt(this.scene, {super.key, this.size = 150});
  final Scene scene;
  final double size;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(child: SizedBox(width: size, height: size * 0.75, child: CustomPaint(painter: _ScenePainter(scene))));
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.scene);
  final Scene scene;

  RRect _r(double x, double y, double w, double h, double r) => RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r));

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 160);
    final p = Paint();
    canvas.drawOval(const Rect.fromLTWH(24, 103, 112, 14), p..color = B.navy.withValues(alpha: 0.08));
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    switch (scene) {
      case Scene.books:
        canvas.drawRRect(_r(34, 34, 22, 70, 5), p..color = B.green);
        canvas.drawRRect(_r(58, 24, 24, 80, 5), p..color = B.sky);
        canvas.drawRRect(_r(84, 40, 20, 64, 5), p..color = B.yellow);
        canvas.save();
        canvas.translate(112, 75);
        canvas.rotate(0.21);
        canvas.drawRRect(_r(-10, -31, 20, 62, 5), p..color = B.purple);
        canvas.restore();
        stroke
          ..color = Colors.white
          ..strokeWidth = 4;
        canvas.drawLine(const Offset(40, 50), const Offset(50, 50), stroke);
        canvas.drawLine(const Offset(64, 40), const Offset(76, 40), stroke);
        canvas.drawLine(const Offset(89, 56), const Offset(99, 56), stroke);
      case Scene.people:
        canvas.drawCircle(const Offset(58, 50), 15, p..color = B.yellow);
        canvas.drawPath(Path()
          ..moveTo(30, 100)
          ..cubicTo(32, 80, 44, 70, 58, 70)
          ..cubicTo(72, 70, 84, 80, 86, 100)
          ..close(), p..color = B.sky);
        canvas.drawCircle(const Offset(104, 56), 12, p..color = B.coral);
        canvas.drawPath(Path()
          ..moveTo(82, 100)
          ..cubicTo(84, 84, 93, 76, 104, 76)
          ..cubicTo(115, 76, 124, 84, 126, 100)
          ..close(), p..color = B.green);
      case Scene.calendar:
        canvas.drawRRect(_r(36, 26, 88, 78, 14), p..color = Colors.white);
        canvas.drawRRect(_r(36, 26, 88, 78, 14), Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = B.line);
        canvas.drawRRect(RRect.fromRectAndCorners(const Rect.fromLTWH(36, 26, 88, 22), topLeft: const Radius.circular(14), topRight: const Radius.circular(14)), p..color = B.coral);
        stroke
          ..color = B.navy
          ..strokeWidth = 5;
        canvas.drawLine(const Offset(58, 18), const Offset(58, 34), stroke);
        canvas.drawLine(const Offset(102, 18), const Offset(102, 34), stroke);
        for (var i = 0; i < 3; i++) {
          canvas.drawRRect(_r(52 + i * 22.0, 60, 14, 12, 4), p..color = i == 1 ? B.green : B.line);
          if (i < 2) canvas.drawRRect(_r(52 + i * 22.0, 80, 14, 12, 4), p..color = B.line);
        }
      case Scene.search:
        canvas.drawCircle(const Offset(72, 56), 28, p..color = B.skySoft);
        canvas.drawCircle(const Offset(72, 56), 28, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8
          ..color = B.sky);
        stroke
          ..color = B.navy
          ..strokeWidth = 10;
        canvas.drawLine(const Offset(92, 76), const Offset(112, 96), stroke);
      case Scene.error:
        canvas.drawPath(Path()
          ..moveTo(80, 18)
          ..lineTo(132, 106)
          ..lineTo(28, 106)
          ..close(), p..color = B.yellow);
        stroke
          ..color = B.navy
          ..strokeWidth = 8;
        canvas.drawLine(const Offset(80, 50), const Offset(80, 76), stroke);
        canvas.drawCircle(const Offset(80, 90), 5, p..color = B.navy);
      case Scene.ticket:
        canvas.drawPath(Path()
          ..moveTo(30, 40)
          ..lineTo(130, 40)
          ..lineTo(130, 54)
          ..arcToPoint(const Offset(130, 74), radius: const Radius.circular(10), clockwise: false)
          ..lineTo(130, 88)
          ..lineTo(30, 88)
          ..lineTo(30, 74)
          ..arcToPoint(const Offset(30, 54), radius: const Radius.circular(10), clockwise: false)
          ..close(), p..color = B.yellow);
        stroke
          ..color = B.yellowText
          ..strokeWidth = 5;
        canvas.drawLine(const Offset(44, 58), const Offset(80, 58), stroke);
        canvas.drawLine(const Offset(44, 70), const Offset(68, 70), stroke);
        for (var y = 44.0; y < 86; y += 10) {
          canvas.drawLine(Offset(98, y), Offset(98, y + 5), Paint()
            ..color = Colors.white
            ..strokeWidth = 3);
        }
      case Scene.trophy:
        canvas.drawPath(Path()
          ..moveTo(54, 28)
          ..lineTo(106, 28)
          ..lineTo(102, 62)
          ..quadraticBezierTo(80, 80, 58, 62)
          ..close(), p..color = B.yellow);
        canvas.drawRRect(_r(72, 70, 16, 18, 3), p..color = B.yellowLip);
        canvas.drawRRect(_r(58, 88, 44, 12, 4), p..color = B.navy);
        _sparkle(canvas, const Offset(120, 30), 7, B.sky);
        _sparkle(canvas, const Offset(40, 46), 5, B.coral);
      case Scene.lock:
        canvas.drawRRect(_r(48, 50, 64, 52, 12), p..color = B.purple);
        canvas.drawArc(const Rect.fromLTWH(60, 24, 40, 50), math.pi, math.pi, false, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9
          ..color = B.navy);
        canvas.drawCircle(const Offset(80, 74), 7, p..color = Colors.white);
        canvas.drawRRect(_r(77, 76, 6, 14, 3), p..color = Colors.white);
      case Scene.live:
        canvas.drawRRect(_r(26, 30, 80, 62, 14), p..color = B.navyMid);
        canvas.drawPath(Path()
          ..moveTo(106, 52)
          ..lineTo(134, 36)
          ..lineTo(134, 86)
          ..lineTo(106, 70)
          ..close(), p..color = B.coral);
        canvas.drawCircle(const Offset(66, 56), 12, p..color = B.green);
        canvas.drawPath(Path()
          ..moveTo(46, 84)
          ..quadraticBezierTo(66, 64, 86, 84)
          ..close(), p..color = B.green);
      case Scene.inbox:
        canvas.drawPath(Path()
          ..moveTo(30, 60)
          ..lineTo(46, 30)
          ..lineTo(114, 30)
          ..lineTo(130, 60)
          ..lineTo(130, 98)
          ..quadraticBezierTo(130, 106, 122, 106)
          ..lineTo(38, 106)
          ..quadraticBezierTo(30, 106, 30, 98)
          ..close(), p..color = Colors.white);
        canvas.drawPath(Path()
          ..moveTo(30, 60)
          ..lineTo(62, 60)
          ..lineTo(68, 72)
          ..lineTo(92, 72)
          ..lineTo(98, 60)
          ..lineTo(130, 60), Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeJoin = StrokeJoin.round
          ..color = B.sky);
        canvas.drawCircle(const Offset(118, 26), 10, p..color = B.green);
    }
  }

  @override
  bool shouldRepaint(covariant _ScenePainter old) => old.scene != scene;
}

/// Generated artwork for a course without an uploaded cover. Stable for the same seed.
class CoverArt extends StatelessWidget {
  const CoverArt({super.key, required this.seed});
  final String seed;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(child: CustomPaint(painter: _CoverPainter(seed), child: const SizedBox.expand()));
}

class _CoverPainter extends CustomPainter {
  _CoverPainter(this.seed);
  final String seed;

  @override
  void paint(Canvas canvas, Size size) {
    var hash = 0;
    for (final unit in seed.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    final tone = Tone.all[hash % Tone.all.length];
    final p = Paint();
    canvas.drawRect(Offset.zero & size, p..color = tone.soft);
    final w = size.width, h = size.height;
    canvas.drawCircle(Offset(w * (0.7 + (hash % 20) / 100), h * 0.05), h * 0.62, p..color = tone.solid.withValues(alpha: 0.32));
    final shape = (hash >> 4) % 3;
    final x = w * (0.12 + (hash % 30) / 100);
    if (shape == 0) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, h * 0.26, h * 0.46, h * 0.6), Radius.circular(h * 0.08)), p..color = tone.solid);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x + h * 0.14, h * 0.36, h * 0.46, h * 0.6), Radius.circular(h * 0.08)), p..color = tone.lip);
    } else if (shape == 1) {
      canvas.drawCircle(Offset(x + h * 0.3, h * 0.58), h * 0.29, p..color = tone.solid);
      final check = Path()
        ..moveTo(x + h * 0.17, h * 0.58)
        ..lineTo(x + h * 0.27, h * 0.68)
        ..lineTo(x + h * 0.45, h * 0.48);
      canvas.drawPath(check, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = h * 0.07
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.white);
    } else {
      canvas.drawPath(Path()
        ..moveTo(x, h * 0.88)
        ..lineTo(x + h * 0.3, h * 0.3)
        ..lineTo(x + h * 0.6, h * 0.88)
        ..close(), p..color = tone.solid);
      canvas.drawCircle(Offset(x + h * 0.72, h * 0.48), h * 0.17, p..color = tone.lip);
    }
    _sparkle(canvas, Offset(w * 0.08, h * 0.2), h * 0.06, Colors.white);
  }

  @override
  bool shouldRepaint(covariant _CoverPainter old) => old.seed != seed;
}
