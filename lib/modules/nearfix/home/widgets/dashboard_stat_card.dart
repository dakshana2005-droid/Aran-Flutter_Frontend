import 'package:flutter/material.dart';
import 'card_corner_wave_painter.dart';
import 'nearfix_palette.dart';
import 'nearfix_tap_spotlight.dart';

/// Reusable 2x2 metric card for Provider Dashboard matching Image 2 target design.
class DashboardStatCard extends StatelessWidget {
  final IconData icon;
  final String? badgeText;
  final String valueText;
  final String? subValueText;
  final String label;
  final VoidCallback onTap;
  final bool isNavigation;

  const DashboardStatCard({
    super.key,
    required this.icon,
    this.badgeText,
    required this.valueText,
    this.subValueText,
    required this.label,
    required this.onTap,
    this.isNavigation = false,
  });

  @override
  Widget build(BuildContext context) {
    return NearFixTapSpotlightTarget(
      onTap: onTap,
      borderRadius: 20,
      isNavigation: isNavigation,
      child: Container(
        decoration: BoxDecoration(
          color: NearFixPalette.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: NearFixPalette.cardShadow,
        ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              // Small, smooth, layered curves tucked into bottom-right corner
              const Positioned.fill(
                child: CustomPaint(
                  painter: CardCornerWavePainter(),
                ),
              ),

              // Orange chevron clearly visible around middle-right, above wave
              const Positioned(
                right: 14,
                top: 0,
                bottom: 0,
                child: Center(
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: 22,
                    color: NearFixPalette.vividOrange,
                  ),
                ),
              ),

              // Main Card Content
              Padding(
                padding: const EdgeInsets.all(13.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Top Row: Larger Icon tile + compact top-right badge pill
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: NearFixPalette.peachCream,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            icon,
                            size: 22,
                            color: NearFixPalette.vividOrange,
                          ),
                        ),
                        if (badgeText != null && badgeText!.isNotEmpty)
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2.5,
                              ),
                              decoration: BoxDecoration(
                                color: NearFixPalette.peachCream,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  badgeText!,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: NearFixPalette.vividOrange,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Value Row (stronger vivid orange numbers)
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            valueText,
                            style: const TextStyle(
                              fontSize: 25,
                              fontWeight: FontWeight.w900,
                              color: NearFixPalette.vividOrange,
                              letterSpacing: -0.5,
                            ),
                          ),
                          if (subValueText != null &&
                              subValueText!.isNotEmpty) ...[
                            const SizedBox(width: 4),
                            Text(
                              subValueText!,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: NearFixPalette.slate,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),

                    // Bottom Label (bold navy labels)
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        label,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: NearFixPalette.navy,
                        ),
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
