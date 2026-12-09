import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';

/// Decorative smooth corner waves painter for the bottom-left of service cards.
class _ServiceCardCornerWavePainter extends CustomPainter {
  final List<Color> waveColors;

  const _ServiceCardCornerWavePainter({required this.waveColors});

  @override
  void paint(Canvas canvas, Size size) {
    if (waveColors.isEmpty) return;

    final primaryWaveColor = waveColors[0];
    final secondaryWaveColor = waveColors.length > 1
        ? waveColors[1]
        : waveColors[0];

    // Layer 1: Soft Outer Wave
    final outerPaint = Paint()
      ..color = secondaryWaveColor
      ..style = PaintingStyle.fill;

    final outerPath = Path()
      ..moveTo(0, size.height * 0.32)
      ..cubicTo(
        size.width * 0.24,
        size.height * 0.34,
        size.width * 0.48,
        size.height * 0.68,
        size.width * 0.68,
        size.height,
      )
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(outerPath, outerPaint);

    // Layer 2: Deeper Inner Wave
    final innerPaint = Paint()
      ..color = primaryWaveColor
      ..style = PaintingStyle.fill;

    final innerPath = Path()
      ..moveTo(0, size.height * 0.56)
      ..cubicTo(
        size.width * 0.16,
        size.height * 0.58,
        size.width * 0.32,
        size.height * 0.80,
        size.width * 0.46,
        size.height,
      )
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(innerPath, innerPaint);
  }

  @override
  bool shouldRepaint(covariant _ServiceCardCornerWavePainter oldDelegate) {
    return oldDelegate.waveColors != waveColors;
  }
}

/// Reusable modular service card for the ARAN Home hub.
///
/// Used for both RescueLink LK and NearFix cards, featuring a horizontal
/// logo + copy row, subtle vertical separator, bottom-left decorative waves,
/// and a right-aligned wide gradient pill action button.
class AranServiceCard extends StatelessWidget {
  final String heading;
  final String description;
  final String logoAsset;
  final String buttonLabel;
  final VoidCallback onButtonPressed;
  final Color borderColor;
  final double borderWidth;
  final Gradient buttonGradient;
  final Gradient? backgroundGradient;
  final Color? shadowColor;
  final Color logoBackgroundColor;
  final Color dividerColor;
  final Color buttonTextColor;
  final List<Color> waveColors;
  final Key? buttonKey;
  final EdgeInsetsGeometry contentPadding;

  const AranServiceCard({
    super.key,
    required this.heading,
    required this.description,
    required this.logoAsset,
    required this.buttonLabel,
    required this.onButtonPressed,
    required this.borderColor,
    this.borderWidth = 2.5,
    required this.buttonGradient,
    this.backgroundGradient,
    this.shadowColor,
    this.logoBackgroundColor = const Color(0xFFF5F8FC),
    this.dividerColor = const Color(0xFFE3ECF5),
    this.buttonTextColor = Colors.white,
    required this.waveColors,
    this.buttonKey,
    this.contentPadding = const EdgeInsets.fromLTRB(14.0, 12.0, 14.0, 12.0),
  });

  @override
  Widget build(BuildContext context) {
    final effectiveRadius = 24.0;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        gradient: backgroundGradient,
        borderRadius: BorderRadius.circular(effectiveRadius),
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: [
          BoxShadow(
            color: shadowColor ?? const Color(0x14173B60),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(effectiveRadius - borderWidth),
        child: Stack(
          children: [
            // Decorative corner waves in bottom-left
            Positioned(
              left: 0,
              bottom: 0,
              width: 175,
              height: 115,
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _ServiceCardCornerWavePainter(
                    waveColors: waveColors,
                  ),
                ),
              ),
            ),

            // Card content
            Padding(
              padding: contentPadding,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final innerWidth = constraints.maxWidth;
                  final isNarrow = innerWidth < 290;
                  final isVeryNarrow = innerWidth < 220;
                  final logoSize = (innerWidth * 0.255).clamp(72.0, 96.0);
                  final separatorMargin = isNarrow ? 8.0 : 12.0;
                  final buttonWidth = (innerWidth * 0.72).clamp(
                    170.0,
                    innerWidth,
                  );

                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Main horizontal content row: Logo | Divider | Heading + Description
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          if (!isVeryNarrow)
                            Container(
                              width: logoSize,
                              height: logoSize,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: logoBackgroundColor,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  width: 1.2,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x14173B60),
                                    blurRadius: 10,
                                    offset: Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Image.asset(
                                  logoAsset,
                                  fit: BoxFit.contain,
                                  excludeFromSemantics: true,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Icon(
                                      Icons.business_center_rounded,
                                      size: 40,
                                      color: AppColors.actionBlue.withValues(
                                        alpha: 0.5,
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                          if (!isVeryNarrow)
                            Container(
                              width: 1.2,
                              height: logoSize * 0.85,
                              margin: EdgeInsets.symmetric(
                                horizontal: separatorMargin,
                              ),
                              color: dividerColor,
                            ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  heading,
                                  style: TextStyle(
                                    fontSize: isNarrow ? 19.0 : 22.0,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.darkNavy,
                                    letterSpacing: -0.3,
                                    height: 1.15,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  description,
                                  style: TextStyle(
                                    fontSize: isNarrow ? 12.0 : 13.0,
                                    color: AppColors.secondaryText,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 10),

                      // Wide right-aligned gradient pill action button
                      Align(
                        alignment: Alignment.centerRight,
                        child: Container(
                          width: buttonWidth,
                          decoration: BoxDecoration(
                            gradient: buttonGradient,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            boxShadow: [
                              BoxShadow(
                                color: shadowColor ?? const Color(0x26173B60),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ElevatedButton(
                            key: buttonKey,
                            onPressed: onButtonPressed,
                            style: ElevatedButton.styleFrom(
                              elevation: 0,
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              foregroundColor: buttonTextColor,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppRadius.pill,
                                ),
                              ),
                              minimumSize: const Size(0, 46),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: Text(
                                    buttonLabel,
                                    textAlign: TextAlign.center,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: buttonTextColor,
                                      fontWeight: FontWeight.w700,
                                      fontSize: isNarrow ? 14.0 : 15.0,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  Icons.arrow_forward_rounded,
                                  color: buttonTextColor,
                                  size: 18,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
