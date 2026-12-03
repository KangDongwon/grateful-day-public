import 'package:flutter/material.dart';

/// Hand-painted dew-drop. Used as the in-app-currency mark.
class DewDropIcon extends StatelessWidget {
  const DewDropIcon({super.key, this.size = 22});

  /// Width of the canvas. Height auto-scales to ~1.3 × width.
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: const CustomPaint(painter: _DewDropPainter()),
    );
  }
}

class _DewDropPainter extends CustomPainter {
  const _DewDropPainter();

  static const _dropTop = Color(0xFFC6EAF7);
  static const _dropMid = Color(0xFF6FB8DA);
  static const _dropBottom = Color(0xFF3D8FB9);
  static const _dropOutline = Color(0xFF2F6C90);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;

    final path = Path()
      ..moveTo(w * 0.5, h * 0.04)
      ..cubicTo(w * 0.85, h * 0.30, w * 0.95, h * 0.85, w * 0.5, h * 0.96)
      ..cubicTo(w * 0.05, h * 0.85, w * 0.15, h * 0.30, w * 0.5, h * 0.04)
      ..close();

    final fillPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [_dropTop, _dropMid, _dropBottom],
        stops: [0.0, 0.55, 1.0],
      ).createShader(rect);
    canvas.drawPath(path, fillPaint);

    final outlinePaint = Paint()
      ..color = _dropOutline.withValues(alpha: 0.4)
      ..strokeWidth = w * 0.05
      ..style = PaintingStyle.stroke;
    canvas.drawPath(path, outlinePaint);

    // Glossy highlight on upper-left.
    final highlight = Paint()..color = Colors.white.withValues(alpha: 0.75);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.36, h * 0.42),
        width: w * 0.22,
        height: h * 0.14,
      ),
      highlight,
    );
  }

  @override
  bool shouldRepaint(covariant _DewDropPainter oldDelegate) => false;
}
