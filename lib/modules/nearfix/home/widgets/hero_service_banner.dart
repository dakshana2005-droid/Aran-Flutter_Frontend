import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:flutter/material.dart';
import '../../../../app/theme/app_theme.dart';

/// Hero Banner matching NearFix target design (Image A):
/// - Rounded orange-to-gold container with diagonal curved accents
/// - Left: "Find Trusted Service Providers Near You" headline + white "Book a Service →" pill
/// - Right: Technician photo aligned to bottom-right, without covering text
class HeroServiceBanner extends StatelessWidget {
  const HeroServiceBanner({
    super.key,
    required this.onBookService,
  });

  final VoidCallback onBookService;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: AspectRatio(
        aspectRatio: 2.15,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: AppTheme.heroBannerGradient,
            boxShadow: const [
              BoxShadow(
                color: Color(0x22FE5800),
                blurRadius: 16,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final bannerWidth = constraints.maxWidth;
                final bannerHeight = constraints.maxHeight;

                // Technician occupies ~38% of the right width and ~90% height
                final techWidth = bannerWidth * 0.38;
                final techHeight = bannerHeight * 0.90;

                // Left content reserved width
                final leftWidth = bannerWidth * 0.58;

                return Stack(
                  fit: StackFit.expand,
                  children: [
                    // Decorative diagonal gold accent sweeping up toward the right
                    CustomPaint(
                      painter: _BannerAccentPainter(),
                    ),

                    // Right-aligned technician photo aligned to bottom, slightly inset from right
                    Positioned(
                      right: 8,
                      bottom: 0,
                      width: techWidth,
                      height: techHeight,
                      child: Image.asset(
                        'assets/images/nearfix/technician_cutout.png',
                        fit: BoxFit.contain,
                        alignment: Alignment.bottomCenter,
                        errorBuilder: (context, error, stackTrace) {
                          return Image.asset(
                            'assets/images/nearfix/technician_banner_fallback.png',
                            fit: BoxFit.contain,
                            alignment: Alignment.bottomCenter,
                            errorBuilder: (context, error, stackTrace) {
                              return const Align(
                                alignment: Alignment.bottomCenter,
                                child: Icon(
                                  Icons.engineering_rounded,
                                  size: 72,
                                  color: Colors.white70,
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),

                    // Left side: Headline + small Pill CTA directly below with short gap
                    Align(
                      alignment: Alignment.centerLeft,
                      child: SizedBox(
                        width: leftWidth,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 16),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: NearFixCustomerText(
                                  'Find Trusted Service\nProviders Near You',
                                  style: TextStyle(
                                    color: AppTheme.darkNavy,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    height: 1.22,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              GestureDetector(
                                onTap: onBookService,
                                behavior: HitTestBehavior.opaque,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(20),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x18000000),
                                        blurRadius: 6,
                                        offset: Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: const [
                                        NearFixCustomerText(
                                          'Book a Service',
                                          style: TextStyle(
                                            color: AppTheme.primaryOrange,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12,
                                          ),
                                        ),
                                        SizedBox(width: 4),
                                        Icon(
                                          Icons.arrow_forward_rounded,
                                          color: AppTheme.primaryOrange,
                                          size: 13,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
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
        ),
      ),
    );
  }
}

/// Custom painter to draw the warm diagonal curves / accents matching reference
class _BannerAccentPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Soft golden sweep up toward right
    final accentPaint = Paint()
      ..color = const Color(0x35FFC107)
      ..style = PaintingStyle.fill;

    final accentPath = Path()
      ..moveTo(size.width * 0.48, size.height)
      ..quadraticBezierTo(
        size.width * 0.68,
        size.height * 0.60,
        size.width,
        size.height * 0.22,
      )
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(accentPath, accentPaint);

    // Warm white glow accent
    final glowPaint = Paint()
      ..color = const Color(0x1EFFFFFF)
      ..style = PaintingStyle.fill;

    final glowPath = Path()
      ..moveTo(size.width * 0.42, size.height)
      ..quadraticBezierTo(
        size.width * 0.62,
        size.height * 0.50,
        size.width,
        0,
      )
      ..lineTo(size.width * 0.78, 0)
      ..quadraticBezierTo(
        size.width * 0.52,
        size.height * 0.45,
        size.width * 0.35,
        size.height,
      )
      ..close();

    canvas.drawPath(glowPath, glowPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
