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
    final secondaryWaveColor =
        waveColors.length > 1 ? waveColors[1] : waveColors[0];

    // Layer 1: Soft Outer Wave
    final outerPaint = Paint()
      ..color = secondaryWaveColor
      ..style = PaintingStyle.fill;

    final outerPath = Path()
      ..moveTo(0, size.height * 0.45)
      ..cubicTo(
        size.width * 0.18,
        size.height * 0.45,
        size.width * 0.35,
        size.height * 0.75,
        size.width * 0.45,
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
      ..moveTo(0, size.height * 0.65)
      ..cubicTo(
        size.width * 0.12,
        size.height * 0.65,
        size.width * 0.22,
        size.height * 0.85,
        size.width * 0.30,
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
/// Used for both RescueLink LK and NearFix cards, providing clean logo presentation,
/// informative service description, responsive action button, and subtle corner waves.
class AranServiceCard extends StatelessWidget {
  final String heading;
  final String description;
  final String logoAsset;
  final String buttonLabel;
  final VoidCallback onButtonPressed;
  final Color borderColor;
  final double borderWidth;
  final Gradient buttonGradient;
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
    this.borderWidth = 3.0,
    required this.buttonGradient,
    this.buttonTextColor = Colors.white,
    required this.waveColors,
    this.buttonKey,
    this.contentPadding = const EdgeInsets.symmetric(
      horizontal: 12.0,
      vertical: 10.0,
    ),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(
        minHeight: 165,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: borderColor,
          width: borderWidth,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C173B60),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: borderColor,
          width: borderWidth,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Decorative corner waves in bottom-left
            Positioned(
              left: 0,
              bottom: 0,
              width: 120,
              height: 90,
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
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Left: Rounded Logo Container
                  Container(
                    width: 64,
                    height: 64,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFEEF2F6),
                        width: 1,
                      ),
                    ),
                    child: Center(
                      child: Image.asset(
                        logoAsset,
                        fit: BoxFit.contain,
                        excludeFromSemantics: true,
                        errorBuilder: (context, error, stackTrace) {
                          return Icon(
                            Icons.business_center_rounded,
                            size: 36,
                            color: AppColors.actionBlue.withValues(alpha: 0.5),
                          );
                        },
                      ),
                    ),
                  ),

                  // Middle: Subtle vertical separator
                  Container(
                    width: 1,
                    height: 74,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    color: const Color(0xFFE8EEF5),
                  ),

                  // Right: Heading, Description, and Action Button
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          heading,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: AppColors.darkNavy,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          description,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.secondaryText,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 8),

                        // Action button with gradient pill
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: buttonGradient,
                              borderRadius: BorderRadius.circular(AppRadius.pill),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x1F173B60),
                                  blurRadius: 6,
                                  offset: Offset(0, 2),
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
                                  horizontal: 8,
                                  vertical: 8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.pill),
                                ),
                                minimumSize: const Size(0, 44),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      buttonLabel,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: buttonTextColor,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Icon(
                                    Icons.arrow_forward_rounded,
                                    color: buttonTextColor,
                                    size: 14,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
