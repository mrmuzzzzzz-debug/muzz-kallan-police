import 'package:flutter/material.dart';

class PlayerShirtIcon extends StatelessWidget {
  final Color color;
  final double size;
  const PlayerShirtIcon({super.key, required this.color, this.size = 32});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _ShirtPainter(color),
    );
  }
}

class _ShirtPainter extends CustomPainter {
  final Color color;
  _ShirtPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final path = Path()
      ..moveTo(8, 3)
      ..lineTo(3, 6)
      ..relativeLineTo(2, 4)
      ..relativeLineTo(3, -1)
      ..relativeLineTo(0, 11)
      ..relativeLineTo(8, 0)
      ..lineTo(16, 9)
      ..relativeLineTo(3, 1)
      ..relativeLineTo(2, -4)
      ..relativeLineTo(-5, -3)
      ..relativeCubicTo(-1, 2, -5, 2, -6, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _ShirtPainter oldDelegate) =>
      oldDelegate.color != color;
}
