import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../services/growth_reaction.dart';
import 'sleeping_face.dart';

/// All coordinates are local to the existing, fitted Fuwamaru art.
Widget paintGrowthMotion(GrowthReaction reaction, double t, Widget art) {
  final arc = sin(pi * t);
  final sway = sin(2 * pi * t);
  var angle = 0.0;
  var offset = Offset.zero;
  var scaleX = 1.0;
  var scaleY = 1.0;
  switch (reaction) {
    case GrowthReaction.blink:
      if (t > .31 && t < .69) {
        art = Stack(fit: StackFit.passthrough, children: [
          art,
          const Positioned.fill(
            child: IgnorePointer(
                child: CustomPaint(painter: SleepingFacePainter())),
          ),
        ]);
      }
    case GrowthReaction.tilt:
      angle = -.18 * arc;
    case GrowthReaction.sit:
      final seated = Curves.easeInOut.transform(min(1.0, arc * 1.65));
      scaleX = 1 + .06 * seated;
      scaleY = 1 - .23 * seated;
    case GrowthReaction.wave:
      angle = .075 * sin(6 * pi * t) * arc;
    case GrowthReaction.jump:
      offset = Offset(0, -19 * arc);
    case GrowthReaction.roll:
      angle = 2 * pi * Curves.easeInOut.transform(t);
      offset = Offset(24 * sway, -6 * arc);
      scaleX = scaleY = 1 - .31 * arc;
    case GrowthReaction.dance:
      angle = .16 * sin(6 * pi * t) * arc;
      offset = Offset(10 * sin(6 * pi * t) * arc, -8 * arc);
    case GrowthReaction.joy:
      final bounce = sin(2 * pi * t).abs() * arc;
      offset = Offset(0, -14 * bounce);
      scaleX = scaleY = 1 + .065 * bounce;
    case GrowthReaction.stars:
      scaleX = scaleY = 1 + .065 * arc;
  }

  final pose = Transform.translate(
    offset: offset,
    child: Transform.rotate(
      angle: angle,
      child: Transform.scale(
        scaleX: scaleX,
        scaleY: scaleY,
        alignment: reaction == GrowthReaction.roll
            ? Alignment.center
            : const Alignment(0, .72),
        child: art,
      ),
    ),
  );
  if (reaction != GrowthReaction.wave && reaction != GrowthReaction.stars) {
    return pose;
  }
  return Stack(fit: StackFit.passthrough, children: [
    pose,
    Positioned.fill(
      child: IgnorePointer(
        child: CustomPaint(painter: _GrowthAccent(reaction, t)),
      ),
    ),
  ]);
}

class _GrowthAccent extends CustomPainter {
  const _GrowthAccent(this.reaction, this.progress);

  final GrowthReaction reaction;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final strength = sin(pi * progress);
    if (reaction == GrowthReaction.wave) {
      canvas.save();
      canvas.translate(size.width * .67, size.height * .60);
      canvas.rotate(-.65 + .43 * sin(progress * 6 * pi));
      final paw = Rect.fromCenter(
          center: Offset(0, -19 * strength), width: 18, height: 29);
      final outline = Path()..addOval(paw);
      canvas.drawPath(outline,
          Paint()..color = const Color(0xFFFCFCFE).withValues(alpha: strength));
      canvas.drawPath(
          outline,
          Paint()
            ..color = const Color(0xFF879EB3).withValues(alpha: strength)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6);
      canvas.restore();
      return;
    }

    const centers = [
      Offset(.19, .35),
      Offset(.30, .18),
      Offset(.50, .17),
      Offset(.72, .20),
      Offset(.82, .38),
      Offset(.78, .57),
    ];
    final origin = size.center(Offset.zero);
    for (var i = 0; i < centers.length; i++) {
      final spot =
          Offset(centers[i].dx * size.width, centers[i].dy * size.height);
      final center = Offset.lerp(origin, spot, .66 + .34 * progress)!;
      final radius = (i.isEven ? 11 : 7) * strength;
      final star = Path();
      for (var tip = 0; tip < 10; tip++) {
        final angle = tip * pi / 5 - pi / 2;
        final distance = tip.isEven ? radius : radius * .46;
        final point = center + Offset(cos(angle), sin(angle)) * distance;
        if (tip == 0) {
          star.moveTo(point.dx, point.dy);
        } else {
          star.lineTo(point.dx, point.dy);
        }
      }
      canvas.drawPath(star..close(),
          Paint()..color = const Color(0xFFF6B747).withValues(alpha: strength));
    }
  }

  @override
  bool shouldRepaint(covariant _GrowthAccent oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.reaction != reaction;
}
