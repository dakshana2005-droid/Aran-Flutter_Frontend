import 'package:flutter/material.dart';

import '../l10n/volunteer_registration_l10n.dart';
import '../models/volunteer_registration_models.dart';
import 'volunteer_registration_chrome.dart';

/// Four-state availability card on VOL-09 Volunteer Home Dashboard:
/// 1. Offline ("Go Online" circular button)
/// 2. Go Online confirmation ("Swipe to Go Online")
/// 3. Online ("Online" green circular button)
/// 4. Go Offline confirmation ("Swipe to Go Offline")
///
/// Maintains identical card dimensions across all four states so there is no
/// visual jump while transitioning, and waits for backend/network confirmation
/// when going online or offline rather than switching blindly.
class VolunteerAvailabilityCard extends StatelessWidget {
  final VolunteerAvailabilityStatus availability;
  final bool hasInternetConnection;
  final bool isCoordinatorVisible;
  final bool isSharingLiveLocation;
  final Duration? onlineDuration;
  final bool isUpdating;
  final VolunteerRegistrationL10n l10n;
  final VoidCallback onPrimaryCircleTap;
  final VoidCallback onSwipeConfirmed;
  final VoidCallback onCancelConfirmation;

  const VolunteerAvailabilityCard({
    super.key,
    required this.availability,
    required this.hasInternetConnection,
    this.isCoordinatorVisible = false,
    this.isSharingLiveLocation = false,
    this.onlineDuration,
    required this.isUpdating,
    required this.l10n,
    required this.onPrimaryCircleTap,
    required this.onSwipeConfirmed,
    required this.onCancelConfirmation,
  });

  @override
  Widget build(BuildContext context) {
    final isOnlineOrConfirmingOffline =
        availability == VolunteerAvailabilityStatus.online ||
        availability == VolunteerAvailabilityStatus.confirmGoOffline;
    final isConfirming =
        availability == VolunteerAvailabilityStatus.confirmGoOnline ||
        availability == VolunteerAvailabilityStatus.confirmGoOffline;

    final Color statusDotColor;
    final Color statusTextColor;
    final String statusLabel;

    if (isOnlineOrConfirmingOffline) {
      statusDotColor = const Color(0xFF16A34A);
      statusTextColor = const Color(0xFF15803D);
      statusLabel = isCoordinatorVisible
          ? '${l10n.onlineAvailabilityBanner} · ${l10n.visibleToCoordinatorsSuffix}'
          : l10n.onlineAvailabilityBanner;
    } else {
      statusDotColor = VolunteerRegPalette.stepMuted;
      statusTextColor = const Color(0xFF475569);
      statusLabel = l10n.youreOfflineLabel;
    }

    return Container(
      key: const Key('volunteer_dashboard_availability_card'),
      constraints: const BoxConstraints(minHeight: 248),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isOnlineOrConfirmingOffline
              ? const Color(0xFFB7E4C7)
              : VolunteerRegPalette.cardBorder,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D0A2248),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                key: const Key('volunteer_dashboard_status_dot'),
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: statusDotColor,
                ),
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  statusLabel,
                  key: const Key(
                    'volunteer_dashboard_availability_status_text',
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: l10n.applyStyle(
                    TextStyle(
                      fontSize: 13.5,
                      fontWeight: isOnlineOrConfirmingOffline
                          ? FontWeight.w700
                          : FontWeight.w600,
                      color: statusTextColor,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 136,
            child: Center(
              child: isConfirming
                  ? _SwipeConfirmSection(
                      isGoingOnline:
                          availability ==
                          VolunteerAvailabilityStatus.confirmGoOnline,
                      isUpdating: isUpdating,
                      l10n: l10n,
                      onConfirmed: onSwipeConfirmed,
                      onCancel: onCancelConfirmation,
                    )
                  : _CircularAvailabilityButton(
                      isOnline:
                          availability == VolunteerAvailabilityStatus.online,
                      isUpdating: isUpdating,
                      l10n: l10n,
                      label: availability == VolunteerAvailabilityStatus.online
                          ? l10n.onlineStatusLabel
                          : l10n.goOnlineLabel,
                      onTap: onPrimaryCircleTap,
                    ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 36,
            child: Center(
              child: _buildBottomFooter(
                availability: availability,
                isOnlineOrConfirmingOffline: isOnlineOrConfirmingOffline,
              ),
            ),
          ),
          if (!hasInternetConnection) ...[
            const SizedBox(height: 8),
            Container(
              key: const Key('volunteer_dashboard_network_warning'),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF6ED),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFF2C69B)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.cloud_off_rounded,
                    size: 14,
                    color: Color(0xFFB45309),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      l10n.internetDisconnectedNotice,
                      style: l10n.applyStyle(
                        const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF92400E),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBottomFooter({
    required VolunteerAvailabilityStatus availability,
    required bool isOnlineOrConfirmingOffline,
  }) {
    if (availability == VolunteerAvailabilityStatus.offline) {
      return Text(
        l10n.goOnlineToReceiveHelper,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: l10n.applyStyle(
          const TextStyle(
            fontSize: 12.5,
            color: VolunteerRegPalette.mutedSlate,
            fontWeight: FontWeight.w500,
            height: 1.35,
          ),
        ),
      );
    }

    if (availability == VolunteerAvailabilityStatus.confirmGoOnline) {
      return const SizedBox.shrink();
    }

    if (availability == VolunteerAvailabilityStatus.confirmGoOffline) {
      return Text(
        l10n.swipeToGoOfflineHelper,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: l10n.applyStyle(
          const TextStyle(
            fontSize: 12,
            color: VolunteerRegPalette.mutedSlate,
            fontWeight: FontWeight.w500,
            height: 1.35,
          ),
        ),
      );
    }

    // Online state (Screen 11): live calculated duration + optional live location status.
    final durationLabel = l10n.onlineForDurationText(
      onlineDuration ?? Duration.zero,
    );
    final statusSuffix = isSharingLiveLocation
        ? ' · ${l10n.sharingLiveLocationText}'
        : '';

    return Row(
      key: const Key('volunteer_dashboard_online_footer'),
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.location_on_outlined,
          size: 15,
          color: isSharingLiveLocation
              ? const Color(0xFF15803D)
              : VolunteerRegPalette.mutedSlate,
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            '$durationLabel$statusSuffix',
            key: const Key('volunteer_dashboard_online_duration_text'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 12.5,
                color: VolunteerRegPalette.mutedSlate,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CircularAvailabilityButton extends StatelessWidget {
  final bool isOnline;
  final bool isUpdating;
  final VolunteerRegistrationL10n l10n;
  final String label;
  final VoidCallback onTap;

  const _CircularAvailabilityButton({
    required this.isOnline,
    required this.isUpdating,
    required this.l10n,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final outerBg = isOnline
        ? const Color(0xFFDCFCE7)
        : const Color(0xFFECEFF3);
    final innerBg = isOnline
        ? const Color(0xFF16A34A)
        : const Color(0xFF64748B);

    return Material(
      color: outerBg,
      shape: const CircleBorder(),
      child: InkWell(
        key: const Key('volunteer_dashboard_availability_circle_button'),
        customBorder: const CircleBorder(),
        onTap: isUpdating ? null : onTap,
        child: Container(
          width: 136,
          height: 136,
          padding: const EdgeInsets.all(8),
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: innerBg,
              boxShadow: [
                BoxShadow(
                  color: innerBg.withValues(alpha: 0.25),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Center(
              child: isUpdating
                  ? const SizedBox(
                      width: 26,
                      height: 26,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.power_settings_new_rounded,
                          size: 30,
                          color: Colors.white,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          label,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: l10n.applyStyle(
                            const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SwipeConfirmSection extends StatefulWidget {
  final bool isGoingOnline;
  final bool isUpdating;
  final VolunteerRegistrationL10n l10n;
  final VoidCallback onConfirmed;
  final VoidCallback onCancel;

  const _SwipeConfirmSection({
    required this.isGoingOnline,
    required this.isUpdating,
    required this.l10n,
    required this.onConfirmed,
    required this.onCancel,
  });

  @override
  State<_SwipeConfirmSection> createState() => _SwipeConfirmSectionState();
}

class _SwipeConfirmSectionState extends State<_SwipeConfirmSection> {
  double _dragOffset = 0;

  @override
  void didUpdateWidget(covariant _SwipeConfirmSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isGoingOnline != widget.isGoingOnline) {
      _dragOffset = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    final trackColor = widget.isGoingOnline
        ? const Color(0xFFD5F0ED)
        : const Color(0xFFFEE2E2);
    final thumbColor = widget.isGoingOnline
        ? VolunteerRegPalette.accentTeal
        : VolunteerRegPalette.requiredRed;
    final labelColor = widget.isGoingOnline
        ? VolunteerRegPalette.accentTeal
        : const Color(0xFF991B1B);
    final promptText = widget.isGoingOnline
        ? l10n.swipeToGoOnlinePrompt
        : l10n.swipeToGoOfflinePrompt;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            const thumbSize = 50.0;
            const horizontalPad = 5.0;
            final trackWidth = constraints.maxWidth
                .clamp(180.0, 360.0)
                .toDouble();
            final maxDrag = (trackWidth - thumbSize - horizontalPad * 2).clamp(
              1.0,
              400.0,
            );
            final clampedOffset = _dragOffset.clamp(0.0, maxDrag);

            return Semantics(
              button: true,
              label: promptText,
              onTap: widget.isUpdating ? null : widget.onConfirmed,
              child: Container(
                key: const Key('volunteer_dashboard_swipe_track'),
                width: trackWidth,
                height: 60,
                padding: const EdgeInsets.all(horizontalPad),
                decoration: BoxDecoration(
                  color: trackColor,
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 58, right: 14),
                        child: Text(
                          promptText,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: l10n.applyStyle(
                            TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: labelColor,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: clampedOffset,
                      child: GestureDetector(
                        key: const Key('volunteer_dashboard_swipe_thumb'),
                        onHorizontalDragUpdate: widget.isUpdating
                            ? null
                            : (details) {
                                setState(() {
                                  _dragOffset = (_dragOffset + details.delta.dx)
                                      .clamp(0.0, maxDrag);
                                });
                              },
                        onHorizontalDragCancel: () {
                          if (mounted) {
                            setState(() {
                              _dragOffset = 0;
                            });
                          }
                        },
                        onHorizontalDragEnd: widget.isUpdating
                            ? null
                            : (_) {
                                if (_dragOffset >= maxDrag * 0.72) {
                                  setState(() {
                                    _dragOffset = maxDrag;
                                  });
                                  widget.onConfirmed();
                                } else {
                                  setState(() {
                                    _dragOffset = 0;
                                  });
                                }
                              },
                        child: Container(
                          width: thumbSize,
                          height: thumbSize,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: thumbColor,
                            boxShadow: [
                              BoxShadow(
                                color: thumbColor.withValues(alpha: 0.28),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: widget.isUpdating
                              ? const Padding(
                                  padding: EdgeInsets.all(12),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(
                                  Icons.arrow_forward_rounded,
                                  color: Colors.white,
                                  size: 22,
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 16),
        InkWell(
          key: const Key('volunteer_dashboard_swipe_cancel_button'),
          borderRadius: BorderRadius.circular(8),
          onTap: widget.isUpdating ? null : widget.onCancel,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Text(
              l10n.availabilityCancelAction,
              style: l10n.applyStyle(
                const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: VolunteerRegPalette.navy,
                  decoration: TextDecoration.underline,
                  decorationColor: VolunteerRegPalette.navy,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
