import 'package:flutter/material.dart';
import 'nearfix_palette.dart';

/// Small, smooth, layered curves tucked tightly into the bottom-right corner
/// of each metric card, matching Image 2 target design.
class CardCornerWavePainter extends CustomPainter {
  const CardCornerWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    // Layer 1: Soft Gold Upper Curve
    final goldPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          NearFixPalette.lightGold,
          NearFixPalette.gold,
        ],
      ).createShader(Rect.fromLTWH(
        size.width * 0.65,
        size.height * 0.60,
        size.width * 0.35,
        size.height * 0.40,
      ))
      ..style = PaintingStyle.fill;

    final goldPath = Path()
      ..moveTo(size.width * 0.66, size.height)
      ..cubicTo(
        size.width * 0.78,
        size.height * 0.97,
        size.width * 0.90,
        size.height * 0.86,
        size.width,
        size.height * 0.65,
      )
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(goldPath, goldPaint);

    // Layer 2: Vivid Orange Lower Curve
    final orangePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          NearFixPalette.vividOrange,
          NearFixPalette.gold,
        ],
      ).createShader(Rect.fromLTWH(
        size.width * 0.75,
        size.height * 0.72,
        size.width * 0.25,
        size.height * 0.28,
      ))
      ..style = PaintingStyle.fill;

    final orangePath = Path()
      ..moveTo(size.width * 0.75, size.height)
      ..cubicTo(
        size.width * 0.84,
        size.height * 0.98,
        size.width * 0.93,
        size.height * 0.90,
        size.width,
        size.height * 0.75,
      )
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(orangePath, orangePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
