import 'package:flutter/material.dart';

class JivanaLogoBox extends StatelessWidget {
  final double size;
  final double iconSize;
  final double borderRadius;
  final bool isHeaderBadge;

  const JivanaLogoBox({
    super.key,
    this.size = 64,
    this.iconSize = 38,
    this.borderRadius = 18,
    this.isHeaderBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: isHeaderBadge ? Colors.white.withOpacity(0.18) : null,
        gradient: isHeaderBadge
            ? null
            : const LinearGradient(
                colors: [Color(0xFF6EA7D4), Color(0xFF5290C2)],
              ),
        borderRadius: BorderRadius.circular(borderRadius),
        border: isHeaderBadge
            ? Border.all(color: Colors.white.withOpacity(0.35))
            : null,
      ),
      child: Center(
        child: CustomPaint(
          size: Size(iconSize, iconSize),
          painter: JivanaLogoPainter(),
        ),
      ),
    );
  }
}

class JivanaLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paintDot = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
      Offset(size.width * 0.67, size.height * 0.34),
      size.width * 0.095,
      paintDot,
    );

    final paintCurve = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.13
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(size.width * 0.31, size.height * 0.61)
      ..cubicTo(
        size.width * 0.44, size.height * 0.68,
        size.width * 0.62, size.height * 0.63,
        size.width * 0.67, size.height * 0.48,
      );

    canvas.drawPath(path, paintCurve);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
