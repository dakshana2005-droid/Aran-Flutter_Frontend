import 'package:flutter/material.dart';

import 'nearfix_palette.dart';

/// Paints the crisp, layered orange-and-gold wave decorations matching Image 2:
/// 1. Low, layered wave starting near the profile card's top edge, rising
///    smoothly toward the right, staying behind content and leaving header clear.
/// 2. Short, shallow two-layer wave tucked behind the bottom bar's left edge.
class DashboardWavePainter extends CustomPainter {
  const DashboardWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    // -------------------------------------------------------------
    // TOP-RIGHT LOW LAYERED WAVE (Image 2)
    // Starts near profile card top edge, rises smoothly to the right,
    // leaving logo, bell, avatar, title, and subtitle on clear ivory.
    // -------------------------------------------------------------

    // Layer 1: Soft Gold Wave
    final goldPaint = Paint()
      ..shader =
          const LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [NearFixPalette.gold, NearFixPalette.lightGold],
          ).createShader(
            Rect.fromLTWH(size.width * 0.72, 120, size.width * 0.28, 110),
          )
      ..style = PaintingStyle.fill;

    final goldPath = Path()
      ..moveTo(size.width, 125)
      ..cubicTo(
        size.width * 0.94,
        135,
        size.width * 0.84,
        160,
        size.width * 0.74,
        195,
      )
      ..lineTo(size.width * 0.85, 230)
      ..lineTo(size.width, 230)
      ..close();

    canvas.drawPath(goldPath, goldPaint);

    // Layer 2: Vivid Orange Wave
    final orangePaint = Paint()
      ..shader =
          const LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [NearFixPalette.vividOrange, NearFixPalette.gold],
          ).createShader(
            Rect.fromLTWH(size.width * 0.78, 145, size.width * 0.22, 95),
          )
      ..style = PaintingStyle.fill;

    final orangePath = Path()
      ..moveTo(size.width, 150)
      ..cubicTo(
        size.width * 0.94,
        160,
        size.width * 0.86,
        180,
        size.width * 0.80,
        205,
      )
      ..lineTo(size.width, 240)
      ..close();

    canvas.drawPath(orangePath, orangePaint);

    // -------------------------------------------------------------
    // BOTTOM-LEFT SHORT, SHALLOW TWO-LAYER WAVE (Image 2)
    // Tucked behind the bottom bar's left edge
    // -------------------------------------------------------------

    // Layer 1: Soft Gold Wave
    final bottomGoldPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
        colors: [NearFixPalette.gold, NearFixPalette.lightGold],
      ).createShader(Rect.fromLTWH(0, size.height - 35, size.width * 0.25, 35))
      ..style = PaintingStyle.fill;

    final bottomGoldPath = Path()
      ..moveTo(0, size.height - 32)
      ..cubicTo(
        size.width * 0.07,
        size.height - 30,
        size.width * 0.15,
        size.height - 18,
        size.width * 0.24,
        size.height,
      )
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(bottomGoldPath, bottomGoldPaint);

    // Layer 2: Vivid Orange Foreground Wave
    final bottomOrangePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
        colors: [NearFixPalette.vividOrange, NearFixPalette.gold],
      ).createShader(Rect.fromLTWH(0, size.height - 22, size.width * 0.18, 22))
      ..style = PaintingStyle.fill;

    final bottomOrangePath = Path()
      ..moveTo(0, size.height - 20)
      ..cubicTo(
        size.width * 0.05,
        size.height - 18,
        size.width * 0.11,
        size.height - 10,
        size.width * 0.17,
        size.height,
      )
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(bottomOrangePath, bottomOrangePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
