import 'package:flutter/material.dart';
import 'package:aran/l10n/nearfix_localizations.dart';
import '../../bookings/models/booking_model.dart';
import 'nearfix_palette.dart';
import 'nearfix_service_icons.dart';
import 'nearfix_tap_spotlight.dart';

/// Section showing the upcoming confirmed bookings or empty state matching Image 2 target design.
class UpcomingScheduleCard extends StatelessWidget {
  final List<BookingModel>? bookings;
  final String? jobTitle;
  final String? location;
  final String? statusText;
  final VoidCallback? onTap;
  final VoidCallback onViewAllTap;

  const UpcomingScheduleCard({
    super.key,
    this.bookings,
    this.jobTitle,
    this.location,
    this.statusText,
    this.onTap,
    required this.onViewAllTap,
  });

  Widget _buildJobItem({
    required BuildContext context,
    required String title,
    required String loc,
    required String status,
    VoidCallback? onTapItem,
  }) {
    final Widget card = Container(
      decoration: BoxDecoration(
        color: NearFixPalette.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: NearFixPalette.cardShadow,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Row(
        children: [
          // Circular cream service-specific icon tile
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              color: NearFixPalette.peachCream,
              shape: BoxShape.circle,
            ),
            child: Icon(
              NearFixServiceIcons.getServiceIcon(title),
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
                  title,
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
                        loc,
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
                      status,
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
    );

    if (onTapItem != null) {
      return NearFixTapSpotlightTarget(
        onTap: onTapItem,
        borderRadius: 18,
        child: card,
      );
    }
    return card;
  }

  Widget _buildEmptyState(BuildContext context, NearFixLocalizations l10n) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: NearFixPalette.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: NearFixPalette.cardShadow,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              color: NearFixPalette.peachCream,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.calendar_today_outlined,
              size: 20,
              color: NearFixPalette.vividOrange,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              l10n.noUpcomingJobsToday,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: NearFixPalette.slate,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = NearFixLocalizations.of(context);

    Widget content;
    if (bookings != null) {
      if (bookings!.isEmpty) {
        content = _buildEmptyState(context, l10n);
      } else {
        content = Column(
          children: [
            for (int i = 0; i < bookings!.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              _buildJobItem(
                context: context,
                title: bookings![i].serviceNames.isNotEmpty
                    ? bookings![i].serviceNames.first
                    : bookings![i].category,
                loc: bookings![i].location,
                status: l10n.statusConfirmed,
                onTapItem: onTap,
              ),
            ],
          ],
        );
      }
    } else {
      if (jobTitle != null && jobTitle!.isNotEmpty) {
        content = _buildJobItem(
          context: context,
          title: jobTitle!,
          loc: location ?? 'Colombo, Sri Lanka',
          status: statusText ?? l10n.statusConfirmed,
          onTapItem: onTap,
        );
      } else {
        content = _buildEmptyState(context, l10n);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                l10n.upcomingToday,
                style: const TextStyle(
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
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.viewAll,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: NearFixPalette.vividOrange,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(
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

        // Content: list of jobs or empty state
        content,
      ],
    );
  }
}
