import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/app_router.dart';

import 'package:aran/l10n/nearfix_localizations.dart';

import '../screens/notifications_screen.dart';
import 'nearfix_assets.dart';
import 'nearfix_brand.dart';
import 'nearfix_palette.dart';
import 'nearfix_tap_spotlight.dart';

/// Top header for NearFix Provider Dashboard featuring crisp NearFix brand logo,
/// unread notification bell with tooltip, slim divider, and circular avatar.
class ProviderHeader extends StatelessWidget {
  final FutureOr<void> Function() onNotificationTap;
  final VoidCallback onAvatarTap;

  const ProviderHeader({
    super.key,
    required this.onNotificationTap,
    required this.onAvatarTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = NearFixLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // NearFix Brand Logo + arrow button to the Aran hub (SOS page)
          Flexible(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: NearFixBrand(),
                  ),
                ),
                const SizedBox(width: 4),
                Tooltip(
                  message: 'SOS',
                  child: NearFixTapSpotlightTarget(
                    key: const Key('provider_header_sos_arrow'),
                    onTap: () => _openSosHub(context),
                    isCircle: true,
                    isNavigation: true,
                    child: const Padding(
                      padding: EdgeInsets.all(6.0),
                      child: Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 20,
                        color: NearFixPalette.vividOrange,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Actions: Larger notification bell + slim divider + circular avatar
          Row(
            children: [
              // Notification Bell with tooltip and unread dot
              Tooltip(
                message: l10n.notifications,
                child: NearFixTapSpotlightTarget(
                  onTap: onNotificationTap,
                  isCircle: true,
                  isNavigation: true,
                  child: Padding(
                    padding: const EdgeInsets.all(6.0),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        const Icon(
                          Icons.notifications_none_rounded,
                          size: 28,
                          color: NearFixPalette.navy,
                        ),
                        ValueListenableBuilder<int>(
                          valueListenable:
                              ProviderNotificationStore.unreadCountNotifier,
                          builder: (context, count, _) {
                            if (count <= 0) return const SizedBox.shrink();
                            return Positioned(
                              top: -2,
                              right: -2,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 1.5,
                                ),
                                constraints: const BoxConstraints(
                                  minWidth: 16,
                                  minHeight: 16,
                                ),
                                decoration: BoxDecoration(
                                  color: NearFixPalette.vividOrange,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Center(
                                  child: RichText(
                                    key: const Key(
                                      'notification_bell_unread_count',
                                    ),
                                    text: TextSpan(
                                      text: count > 9 ? '9+' : '$count',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w800,
                                        height: 1.0,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Slim vertical divider
              Container(width: 1, height: 24, color: const Color(0xFFE2E8F0)),
              const SizedBox(width: 10),

              // Provider Avatar (Clean photo with circle clip and icon fallback)
              Semantics(
                label: l10n.providerProfile,
                button: true,
                child: NearFixTapSpotlightTarget(
                  onTap: onAvatarTap,
                  isCircle: true,
                  isNavigation: true,
                  child: SizedBox(
                    width: 42,
                    height: 42,
                    child: Image.asset(
                      NearFixAssets.providerAvatar,
                      width: 42,
                      height: 42,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) =>
                          _buildFallbackAvatar(),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Opens the Aran hub page that holds the SOS swipe button.
  void _openSosHub(BuildContext context) {
    GoRouter.maybeOf(context)?.go(AppRoutes.aranHome);
  }

  Widget _buildFallbackAvatar() {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: NearFixPalette.orange, width: 2),
        color: NearFixPalette.cream,
      ),
      child: const Center(
        child: Icon(
          Icons.person_rounded,
          size: 24,
          color: NearFixPalette.deepOrange,
        ),
      ),
    );
  }
}
