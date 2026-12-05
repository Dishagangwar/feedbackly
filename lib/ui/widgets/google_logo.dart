import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Four-colour "G" drawn in code so no image asset is needed.
class GoogleLogo extends StatelessWidget {
  const GoogleLogo({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _GooglePainter());
}

class _GooglePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.2;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;

    void arc(Color color, double from, double sweep) => canvas.drawArc(
      rect,
      from * math.pi / 180,
      sweep * math.pi / 180,
      false,
      paint..color = color,
    );

    arc(const Color(0xFF4285F4), 0, 45);
    arc(const Color(0xFF34A853), 45, 105);
    arc(const Color(0xFFFBBC05), 150, 60);
    arc(const Color(0xFFEA4335), 210, 105);
    canvas.drawRect(
      Rect.fromLTWH(
        size.width / 2,
        size.height / 2 - stroke / 2,
        size.width / 2,
        stroke,
      ),
      Paint()..color = const Color(0xFF4285F4),
    );
  }

  @override
  bool shouldRepaint(_GooglePainter oldDelegate) => false;
}
