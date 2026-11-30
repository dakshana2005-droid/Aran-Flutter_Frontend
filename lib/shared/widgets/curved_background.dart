import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';

/// Custom clipper generating an elegant modern asymmetrical curve for screen headers.
class CurvedHeaderClipper extends CustomClipper<Path> {
  const CurvedHeaderClipper();

  @override
  Path getClip(Size size) {
    final Path path = Path();
    path.lineTo(0, size.height - 48);

    final firstControlPoint = Offset(size.width * 0.25, size.height);
    final firstEndPoint = Offset(size.width * 0.55, size.height - 24);
    path.quadraticBezierTo(
      firstControlPoint.dx,
      firstControlPoint.dy,
      firstEndPoint.dx,
      firstEndPoint.dy,
    );

    final secondControlPoint = Offset(size.width * 0.85, size.height - 48);
    final secondEndPoint = Offset(size.width, size.height - 16);
    path.quadraticBezierTo(
      secondControlPoint.dx,
      secondControlPoint.dy,
      secondEndPoint.dx,
      secondEndPoint.dy,
    );

    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// A decorative curved header with the ARAN dark navy and blue gradient,
/// accented with subtle geometric or gradient glow elements.
class CurvedHeaderBackground extends StatelessWidget {
  final double height;
  final Widget? child;

  const CurvedHeaderBackground({super.key, this.height = 240.0, this.child});

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: const CurvedHeaderClipper(),
      child: Container(
        height: height,
        width: double.infinity,
        decoration: const BoxDecoration(gradient: AppColors.headerGradient),
        child: Stack(
          children: [
            // Subtle glowing decorative circles for modern visual depth
            Positioned(
              top: -40,
              right: -30,
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primaryBlue.withValues(alpha: 0.25),
                ),
              ),
            ),
            Positioned(
              bottom: 10,
              left: -40,
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.orange.withValues(alpha: 0.18),
                ),
              ),
            ),
            if (child != null) SafeArea(child: child!),
          ],
        ),
      ),
    );
  }
}

/// Painter for the Welcome Screen decorative curves matching the visual design:
/// - Top-left smooth Blue, Orange and Gold curved shapes
/// - Bottom smooth Blue, Orange and Gold curved shapes and crest
class WelcomeCurvedBackgroundPainter extends CustomPainter {
  const WelcomeCurvedBackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    _drawTopCurves(canvas, size);
    _drawBottomCurves(canvas, size);
  }

  void _drawTopCurves(Canvas canvas, Size size) {
    // 1. Smooth Blue curve accent in top area
    final Paint blueCurvePaint = Paint()
      ..shader = LinearGradient(
        colors: [
          AppColors.primaryBlue.withValues(alpha: 0.22),
          AppColors.actionBlue.withValues(alpha: 0.08),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, 0, size.width * 0.70, size.height * 0.25))
      ..style = PaintingStyle.fill;

    final Path bluePath = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * 0.65, 0)
      ..quadraticBezierTo(
        size.width * 0.35,
        size.height * 0.08,
        size.width * 0.14,
        size.height * 0.14,
      )
      ..quadraticBezierTo(
        size.width * 0.02,
        size.height * 0.18,
        0,
        size.height * 0.22,
      )
      ..close();

    canvas.drawPath(bluePath, blueCurvePaint);

    // 2. Top-left Orange to Gold curved shape
    final Paint topGradientPaint = Paint()
      ..shader = const LinearGradient(
        colors: [AppColors.orange, AppColors.gold],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, 0, size.width * 0.50, size.height * 0.20))
      ..style = PaintingStyle.fill;

    final Path topPath = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * 0.44, 0)
      ..quadraticBezierTo(
        size.width * 0.20,
        size.height * 0.05,
        0,
        size.height * 0.16,
      )
      ..close();

    canvas.drawPath(topPath, topGradientPaint);

    // 3. Inner Gold accent highlight arc
    final Paint goldAccentPaint = Paint()
      ..color = AppColors.gold.withValues(alpha: 0.35)
      ..style = PaintingStyle.fill;

    final Path accentPath = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * 0.28, 0)
      ..quadraticBezierTo(
        size.width * 0.12,
        size.height * 0.035,
        0,
        size.height * 0.10,
      )
      ..close();

    canvas.drawPath(accentPath, goldAccentPaint);
  }

  void _drawBottomCurves(Canvas canvas, Size size) {
    // 1. Smooth Blue wave layer in the lower portion
    final Paint bottomBluePaint = Paint()
      ..shader = LinearGradient(
        colors: [
          AppColors.primaryBlue.withValues(alpha: 0.22),
          AppColors.actionBlue.withValues(alpha: 0.10),
        ],
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
      ).createShader(
        Rect.fromLTWH(0, size.height * 0.68, size.width, size.height * 0.32),
      )
      ..style = PaintingStyle.fill;

    final Path blueWavePath = Path()
      ..moveTo(0, size.height * 0.70)
      ..quadraticBezierTo(
        size.width * 0.30,
        size.height * 0.78,
        size.width * 0.65,
        size.height * 0.72,
      )
      ..quadraticBezierTo(
        size.width * 0.86,
        size.height * 0.69,
        size.width,
        size.height * 0.65,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(blueWavePath, bottomBluePaint);

    // 2. Orange to Gold flowing wave
    final Paint waveGradientPaint = Paint()
      ..shader = const LinearGradient(
        colors: [AppColors.orange, AppColors.gold],
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
      ).createShader(
        Rect.fromLTWH(0, size.height * 0.72, size.width, size.height * 0.28),
      )
      ..style = PaintingStyle.fill;

    final Path wavePath = Path()
      ..moveTo(0, size.height * 0.74)
      ..quadraticBezierTo(
        size.width * 0.28,
        size.height * 0.82,
        size.width * 0.65,
        size.height * 0.76,
      )
      ..quadraticBezierTo(
        size.width * 0.88,
        size.height * 0.72,
        size.width,
        size.height * 0.68,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(wavePath, waveGradientPaint);

    // 3. Crisp white surface curve creating the crest where actions sit
    final Paint surfaceCrestPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final Path crestPath = Path()
      ..moveTo(0, size.height * 0.78)
      ..quadraticBezierTo(
        size.width * 0.36,
        size.height * 0.85,
        size.width * 0.72,
        size.height * 0.80,
      )
      ..quadraticBezierTo(
        size.width * 0.90,
        size.height * 0.78,
        size.width,
        size.height * 0.82,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(crestPath, surfaceCrestPaint);

    // 4. Bottom-left Orange to Gold corner sweep matching reference image
    final Paint bottomLeftPaint = Paint()
      ..shader = const LinearGradient(
        colors: [AppColors.orange, AppColors.gold],
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
      ).createShader(
        Rect.fromLTWH(0, size.height * 0.86, size.width * 0.38, size.height * 0.14),
      )
      ..style = PaintingStyle.fill;

    final Path cornerPath = Path()
      ..moveTo(0, size.height * 0.88)
      ..quadraticBezierTo(
        size.width * 0.16,
        size.height * 0.94,
        size.width * 0.34,
        size.height,
      )
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(cornerPath, bottomLeftPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// A composite background widget rendering the Welcome Screen decorative curves.
class WelcomeCurvedBackground extends StatelessWidget {
  final Widget child;

  const WelcomeCurvedBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const WelcomeCurvedBackgroundPainter(),
      child: child,
    );
  }
}
