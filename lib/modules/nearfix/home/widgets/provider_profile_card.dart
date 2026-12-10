import 'package:flutter/material.dart';
import 'package:aran/l10n/nearfix_localizations.dart';
import '../../bookings/repositories/booking_repository.dart';
import '../../home/screens/availability_screen.dart';
import 'nearfix_assets.dart';
import 'nearfix_palette.dart';
import 'nearfix_tap_spotlight.dart';

/// Provider profile summary card matching Image 2 target design.
///
/// Features a larger circular provider photo with single orange ring,
/// thin vertical divider, bold name with orange check badge,
/// green verification status, and trade category labels.
class ProviderProfileCard extends StatelessWidget {
  final String providerName;
  final String trades;
  final bool isVerified;
  final VoidCallback? onTap;

  const ProviderProfileCard({
    super.key,
    this.providerName = 'Rahul Kumar',
    this.trades = 'Plumbing • Electrical • Home Repair',
    this.isVerified = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = NearFixLocalizations.of(context);
    final Widget cardContent = AnimatedBuilder(
      animation: Listenable.merge([
        BookingRepository.bookingsNotifier,
        DemoAvailabilityStore.notifier,
      ]),
      builder: (context, _) {
        // Demo seed data only; live availability is decided by the backend.
        final hasActive = BookingRepository.isDemoMode &&
            BookingRepository.hasActiveBookingForProvider('ravi_ac_01');
        final isManuallyUnavailable =
            DemoAvailabilityStore.vacationMode ||
                DemoAvailabilityStore.emergencyPause;

        // Status indicator values
        final Color statusDotColor;
        final String statusText;
        if (hasActive) {
          statusDotColor = const Color(0xFFEA580C); // orange-red = Busy
          statusText = 'Busy — Active Booking';
        } else if (isManuallyUnavailable) {
          statusDotColor = const Color(0xFF64748B); // slate = Unavailable
          statusText = 'Unavailable';
        } else {
          statusDotColor = NearFixPalette.verifiedGreen;
          statusText = 'Available';
        }

        return Container(
          decoration: BoxDecoration(
            color: NearFixPalette.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: NearFixPalette.profileCardShadow,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
              children: [
                // Clean circular photo with complete single orange ring (no cutoffs/stray arcs)
                SizedBox(
                  width: 78,
                  height: 78,
                  child: Image.asset(
                    NearFixAssets.providerAvatar,
                    width: 78,
                    height: 78,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) =>
                        _buildFallbackAvatar(),
                  ),
                ),

                // Thin vertical divider line matching Image 2
                Container(
                  width: 1,
                  height: 56,
                  margin: const EdgeInsets.symmetric(horizontal: 14),
                  color: const Color(0xFFE2E8F0),
                ),

                // Provider Information
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Name & Orange Verified Check Badge
                      Row(
                        children: [
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                providerName,
                                style: const TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.w900,
                                  color: NearFixPalette.navy,
                                  letterSpacing: -0.4,
                                ),
                              ),
                            ),
                          ),
                          if (isVerified) ...[
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.verified,
                              color: NearFixPalette.vividOrange,
                              size: 21,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 5),

                      // Green Verified Provider row (always shown)
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: NearFixPalette.verifiedGreen,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                l10n.verifiedProvider,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: NearFixPalette.verifiedGreen,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),

                      // Dynamic availability status row (Busy / Unavailable / Available)
                      Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: statusDotColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                statusText,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: statusDotColor,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),

                      // Trade Category Labels (slate-grey)
                      Text(
                        trades,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: NearFixPalette.slate,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
      },
    );

    if (onTap == null) {
      return cardContent;
    }

    return NearFixTapSpotlightTarget(
      onTap: onTap,
      borderRadius: 20,
      isNavigation: false,
      child: cardContent,
    );
  }

  Widget _buildFallbackAvatar() {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: NearFixPalette.orange,
          width: 2.5,
        ),
        color: NearFixPalette.cream,
      ),
      child: const Center(
        child: Icon(
          Icons.engineering_rounded,
          size: 42,
          color: NearFixPalette.deepOrange,
        ),
      ),
    );
  }
}
