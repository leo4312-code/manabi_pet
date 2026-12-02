import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// Closed eyelids over the existing normal illustration, preserving the asset.
class SleepingFacePainter extends CustomPainter {
  const SleepingFacePainter();

  @override
  void paint(Canvas canvas, Size size) {
    // Match Fuwamaru's centered 220 x 195 BoxFit.contain image. Coordinates
    // below refer to the normal illustration's original 724 x 724 canvas.
    final side = min(min(size.width, 220.0), min(size.height, 195.0));
    final scale = side / 724;
    final origin = Offset((size.width - side) / 2, (size.height - side) / 2);
    final lid = Paint()
      ..color = const Color(0xFF513521)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 11 * scale;
    for (final sourceX in [284.0, 448.0]) {
      final center = origin + Offset(sourceX * scale, 307 * scale);
      final cover = Rect.fromCenter(
          center: center, width: 68 * scale, height: 88 * scale);
      canvas.drawOval(cover, Paint()..color = const Color(0xFFFCFCFE));
      final path = Path()
        ..moveTo(center.dx - 25 * scale, center.dy)
        ..quadraticBezierTo(center.dx, center.dy + 20 * scale,
            center.dx + 25 * scale, center.dy);
      canvas.drawPath(path, lid);
    }
  }

  @override
  bool shouldRepaint(covariant SleepingFacePainter oldDelegate) => false;
}
