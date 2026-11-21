import 'package:flutter/material.dart';
import 'nearfix_palette.dart';
import 'nearfix_tap_spotlight.dart';

/// Section showing the upcoming confirmed booking matching Image 2 target design.
class UpcomingScheduleCard extends StatelessWidget {
  final String jobTitle;
  final String location;
  final String statusText;
  final VoidCallback onTap;
  final VoidCallback onViewAllTap;

  const UpcomingScheduleCard({
    super.key,
    this.jobTitle = 'Tap Repair',
    this.location = 'Colombo, Sri Lanka',
    this.statusText = 'Confirmed',
    required this.onTap,
    required this.onViewAllTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Text(
                'Upcoming Today',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: NearFixPalette.navy,
                  letterSpacing: -0.4,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            NearFixTapSpotlightTarget(
              onTap: onViewAllTap,
              borderRadius: 6,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'View All',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: NearFixPalette.vividOrange,
                      ),
                    ),
                    SizedBox(width: 2),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 19,
                      color: NearFixPalette.vividOrange,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Compact Job Card
        NearFixTapSpotlightTarget(
          onTap: onTap,
          borderRadius: 18,
          child: Container(
            decoration: BoxDecoration(
              color: NearFixPalette.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: NearFixPalette.cardShadow,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
                children: [
                  // Circular cream house-icon tile matching Image 2
                  Container(
                    width: 42,
                    height: 42,
                    decoration: const BoxDecoration(
                      color: NearFixPalette.peachCream,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.home_outlined,
                      size: 22,
                      color: NearFixPalette.vividOrange,
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Slim vertical divider
                  Container(
                    width: 1,
                    height: 28,
                    color: const Color(0xFFE2E8F0),
                  ),
                  const SizedBox(width: 10),

                  // Job & Location Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          jobTitle,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: NearFixPalette.navy,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on,
                              size: 13,
                              color: NearFixPalette.vividOrange,
                            ),
                            const SizedBox(width: 3),
                            Expanded(
                              child: Text(
                                location,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                  color: NearFixPalette.slate,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),

                  // Confirmed Pill Badge (right-aligned)
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: NearFixPalette.peachCream,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.check_circle_rounded,
                              size: 14,
                              color: NearFixPalette.vividOrange,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              statusText,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: NearFixPalette.deepOrange,
                              ),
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
      ],
    );
  }
}
