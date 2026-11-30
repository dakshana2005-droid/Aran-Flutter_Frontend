import 'package:flutter/material.dart';
import 'package:aran/l10n/nearfix_localizations.dart';
import '../../bookings/models/booking_model.dart';
import '../../bookings/repositories/booking_repository.dart';
import '../../bookings/screens/job_details_screen.dart';
import '../../bookings/screens/new_requests_screen.dart';
import '../widgets/nearfix_palette.dart';
import '../widgets/nearfix_service_icons.dart';
import '../widgets/nearfix_tap_spotlight.dart';

/// Dedicated screen displaying all confirmed upcoming service jobs for today.
class UpcomingTodayScreen extends StatelessWidget {
  const UpcomingTodayScreen({super.key});

  String _formatTodayDate(BuildContext context) {
    final slNow = BookingRepository.getSriLankaNow();
    final l10n = NearFixLocalizations.of(context);

    if (l10n.isTamil) {
      const weekdaysTa = [
        'திங்கள்',
        'செவ்வாய்',
        'புதன்',
        'வியாழன்',
        'வெள்ளி',
        'சனி',
        'ஞாயிறு'
      ];
      const monthsTa = [
        'ஜனவரி',
        'பிப்ரவரி',
        'மார்ச்',
        'ஏப்ரல்',
        'மே',
        'ஜூன்',
        'ஜூலை',
        'ஆகஸ்ட்',
        'செப்டம்பர்',
        'அக்டோபர்',
        'நவம்பர்',
        'டிசம்பர்'
      ];
      final weekday = weekdaysTa[slNow.weekday - 1];
      final month = monthsTa[slNow.month - 1];
      return '$weekday, $month ${slNow.day}, ${slNow.year}';
    }

    const weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday'
    ];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    final weekday = weekdays[slNow.weekday - 1];
    final month = months[slNow.month - 1];
    return '$weekday, ${slNow.day} $month ${slNow.year}';
  }

  void _openJobDetails(BuildContext context, BookingModel booking) {
    DemoRequest request;
    final existing = DemoRequest.findById(booking.id);
    if (existing != null) {
      request = existing.copyWith(
        isAccepted: true,
        location: booking.location,
        time: booking.timeSlot,
      );
    } else {
      request = DemoRequest(
        id: booking.id,
        title: booking.serviceNames.isNotEmpty
            ? booking.serviceNames.first
            : booking.category,
        service: booking.category,
        badge: 'Confirmed',
        badgeBg: const Color(0xFFE8F7ED),
        badgeColor: const Color(0xFF166534),
        location: booking.location,
        time: booking.timeSlot,
        description: booking.otherServiceDescription ??
            'Confirmed service appointment for today.',
        isAccepted: true,
      );
    }

    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => JobDetailsScreen(
          request: request,
          booking: booking,
        ),
      ),
    );
  }

  Widget _buildJobCard(
    BuildContext context,
    BookingModel booking,
    NearFixLocalizations l10n,
  ) {
    final title = booking.serviceNames.isNotEmpty
        ? booking.serviceNames.first
        : booking.category;
    final icon = NearFixServiceIcons.getServiceIcon(title);
    final hasTime = booking.timeSlot.trim().isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: NearFixPalette.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: NearFixPalette.cardShadow,
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Service Icon, Title, and Confirmed Pill
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Circular light-orange container with service-specific icon
              Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(
                  color: NearFixPalette.peachCream,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 24,
                  color: NearFixPalette.vividOrange,
                ),
              ),
              const SizedBox(width: 12),

              // Title and Category
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: NearFixPalette.navy,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      booking.category,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: NearFixPalette.slate,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              // Confirmed Status Badge
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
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
                      l10n.statusConfirmed,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: NearFixPalette.deepOrange,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 12),

          // Scheduled Time (if available)
          if (hasTime) ...[
            Row(
              children: [
                const Icon(
                  Icons.access_time_rounded,
                  size: 15,
                  color: NearFixPalette.vividOrange,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    booking.timeSlot.replaceAll(';', ','),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: NearFixPalette.navy,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],

          // Location
          Row(
            children: [
              const Icon(
                Icons.location_on_rounded,
                size: 15,
                color: NearFixPalette.vividOrange,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  booking.location,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: NearFixPalette.slate,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // View Details Button
          NearFixTapSpotlightTarget(
            borderRadius: 14,
            isNavigation: true,
            onTap: () => _openJobDetails(context, booking),
            child: Container(
              width: double.infinity,
              height: 44,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    NearFixPalette.vividOrange,
                    NearFixPalette.gold,
                  ],
                ),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: NearFixPalette.vividOrange.withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    l10n.viewDetails,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(NearFixLocalizations l10n) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      decoration: BoxDecoration(
        color: NearFixPalette.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: NearFixPalette.cardShadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: NearFixPalette.peachCream,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.calendar_today_outlined,
              size: 28,
              color: NearFixPalette.vividOrange,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            l10n.noUpcomingJobsToday,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: NearFixPalette.navy,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          const Text(
            'Accepted and confirmed jobs scheduled for today will appear here.',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: NearFixPalette.slate,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = NearFixLocalizations.of(context);
    final todayFormatted = _formatTodayDate(context);

    return NearFixTapSpotlight(
      child: Scaffold(
        backgroundColor: NearFixPalette.offWhite,
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Stack(
              children: [
                // Top-right subtle decorative wave accent
                const Positioned(
                  top: 0,
                  right: 0,
                  width: 170,
                  height: 105,
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _UpcomingScreenCornerWavePainter(),
                    ),
                  ),
                ),

                SafeArea(
                  child: Column(
                    children: [
                      // Top Bar: Back Button & Screen Title
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Semantics(
                              label: l10n.back,
                              button: true,
                              child: NearFixTapSpotlightTarget(
                                isCircle: true,
                                isNavigation: true,
                                onTap: () => Navigator.of(context).pop(),
                                child: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: NearFixPalette.vividOrange
                                          .withValues(alpha: 0.6),
                                      width: 1.5,
                                    ),
                                  ),
                                  child: const Center(
                                    child: Icon(
                                      Icons.arrow_back_rounded,
                                      color: NearFixPalette.navy,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: Center(
                                child: Text(
                                  l10n.upcomingToday,
                                  style: const TextStyle(
                                    fontSize: 21,
                                    fontWeight: FontWeight.w900,
                                    color: NearFixPalette.navy,
                                    letterSpacing: -0.4,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 40),
                          ],
                        ),
                      ),

                      // Scrollable Body
                      Expanded(
                        child: AnimatedBuilder(
                          animation: BookingRepository.bookingsNotifier,
                          builder: (context, _) {
                            final bookings =
                                BookingRepository.getUpcomingTodayBookings(
                              providerId: 'ravi_ac_01',
                            );

                            return SingleChildScrollView(
                              physics: const BouncingScrollPhysics(),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 8,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Date & Total Upcoming Jobs Summary Banner
                                  Container(
                                    margin: const EdgeInsets.only(bottom: 16),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 14,
                                    ),
                                    decoration: BoxDecoration(
                                      color: NearFixPalette.white,
                                      borderRadius: BorderRadius.circular(18),
                                      boxShadow: NearFixPalette.cardShadow,
                                      border: Border.all(
                                        color: NearFixPalette.peachCream,
                                        width: 1.5,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 40,
                                          height: 40,
                                          decoration: BoxDecoration(
                                            color: NearFixPalette.peachCream,
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: const Icon(
                                            Icons.calendar_today_rounded,
                                            size: 19,
                                            color: NearFixPalette.vividOrange,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                todayFormatted,
                                                style: const TextStyle(
                                                  fontSize: 14.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: NearFixPalette.navy,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                '${l10n.totalUpcomingJobs}: ${bookings.length}',
                                                style: const TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: NearFixPalette.slate,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: NearFixPalette.peachCream,
                                            borderRadius:
                                                BorderRadius.circular(14),
                                          ),
                                          child: Text(
                                            '${bookings.length}',
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w900,
                                              color: NearFixPalette.deepOrange,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  // List of Today's Confirmed Jobs or Empty State
                                  if (bookings.isEmpty)
                                    _buildEmptyState(l10n)
                                  else
                                    for (final booking in bookings)
                                      _buildJobCard(context, booking, l10n),
                                  const SizedBox(height: 24),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _UpcomingScreenCornerWavePainter extends CustomPainter {
  const _UpcomingScreenCornerWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final wavePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          Color(0x33FEBA35),
          Color(0x18FE5800),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(size.width, 0)
      ..lineTo(size.width * 0.25, 0)
      ..cubicTo(
        size.width * 0.45,
        size.height * 0.4,
        size.width * 0.6,
        size.height * 0.8,
        size.width,
        size.height,
      )
      ..close();

    canvas.drawPath(path, wavePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
