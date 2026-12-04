import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../sos/models/rescue_request_model.dart';
import '../../sos/repositories/rescue_request_repository.dart';
import '../l10n/volunteer_registration_l10n.dart';
import '../models/volunteer_registration_models.dart';
import '../widgets/volunteer_bottom_nav_bar.dart';
import '../widgets/volunteer_registration_chrome.dart';

/// Optional async callback invoked when the volunteer confirms "False alarm? Cancel SOS".
/// Must return a server-acknowledged updated [RescueRequestModel] (keeping the original
/// record logged rather than deleting it).
typedef VolunteerSosCancelCallback = Future<RescueRequestModel?> Function(
  RescueRequestModel currentRequest,
);

/// Optional phone call launcher (for testing or custom platform dialer handling).
typedef VolunteerPhoneDialCallback = Future<bool> Function(String phoneNumber);

/// Screen 15: SOS Sent status screen.
///
/// Only renders confirmed SOS sent state when [sosRequest.isReceived] is true
/// (server-acknowledged). Does not equate receipt with rescue dispatch unless
/// [isMatchingActive] is backed by an authorized service.
class VolunteerSosSentScreen extends StatefulWidget {
  final VolunteerApplicationRecord applicationRecord;
  final RescueRequestModel sosRequest;
  final VolunteerLanguage initialLanguage;
  final bool hasInternetConnection;
  final bool isCoordinatorNotified;
  final bool isMatchingActive;
  final int unreadNotificationCount;
  final VolunteerPhoneDialCallback? onCallHotline;
  final VolunteerSosCancelCallback? onCancelSos;
  final VoidCallback? onNotificationsPressed;
  final ValueChanged<VolunteerNavTab>? onTabSelected;

  const VolunteerSosSentScreen({
    super.key,
    required this.applicationRecord,
    required this.sosRequest,
    this.initialLanguage = VolunteerLanguage.en,
    this.hasInternetConnection = true,
    this.isCoordinatorNotified = false,
    this.isMatchingActive = false,
    this.unreadNotificationCount = 0,
    this.onCallHotline,
    this.onCancelSos,
    this.onNotificationsPressed,
    this.onTabSelected,
  });

  @override
  State<VolunteerSosSentScreen> createState() => _VolunteerSosSentScreenState();
}

class _VolunteerSosSentScreenState extends State<VolunteerSosSentScreen> {
  late RescueRequestModel _request;
  bool _isCancelling = false;

  VolunteerRegistrationL10n get _l10n =>
      VolunteerRegistrationL10n(widget.initialLanguage);

  bool get _isCancelledByServer =>
      _request.transmissionStatus.toLowerCase() == 'cancelled';

  @override
  void initState() {
    super.initState();
    _request = widget.sosRequest;
  }

  @override
  void didUpdateWidget(covariant VolunteerSosSentScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sosRequest != widget.sosRequest) {
      _request = widget.sosRequest;
    }
  }

  void _handleExitToDashboard() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    }
  }

  Future<void> _handleCallHotline(String hotline) async {
    final l10n = _l10n;
    var opened = false;
    try {
      if (widget.onCallHotline != null) {
        opened = await widget.onCallHotline!(hotline);
      } else {
        final uri = Uri(scheme: 'tel', path: hotline);
        opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      opened = false;
    }

    if (!mounted || opened) return;
    _showSnackBar(l10n.dialerUnsupportedNotice(hotline), isError: true);
  }

  Future<void> _handleFalseAlarmCancel() async {
    if (_isCancelling || _isCancelledByServer) return;
    final l10n = _l10n;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Text(
            l10n.cancelSosDialogTitle,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: VolunteerRegPalette.navy,
              ),
            ),
          ),
          content: Text(
            l10n.cancelSosDialogBody,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 13.5,
                color: VolunteerRegPalette.mutedSlate,
                height: 1.4,
              ),
            ),
          ),
          actions: [
            TextButton(
              key: const Key('volunteer_sos_keep_dialog_button'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.keepSosAction),
            ),
            ElevatedButton(
              key: const Key('volunteer_sos_confirm_cancel_dialog_button'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: VolunteerRegPalette.requiredRed,
                foregroundColor: Colors.white,
              ),
              child: Text(l10n.confirmCancelSosAction),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;
    if (widget.onCancelSos == null) {
      _showSnackBar(l10n.sosCancelFailedError, isError: true);
      return;
    }

    setState(() {
      _isCancelling = true;
    });

    RescueRequestModel? updated;
    try {
      updated = await widget.onCancelSos!(_request);
    } catch (_) {
      updated = null;
    }

    if (!mounted) return;
    setState(() {
      _isCancelling = false;
    });

    if (updated == null ||
        updated.transmissionStatus.toLowerCase() != 'cancelled') {
      _showSnackBar(l10n.sosCancelFailedError, isError: true);
      return;
    }

    // Preserve the original record logged in RescueRequestRepository while updating status.
    RescueRequestRepository.instance.updateRequest(updated);
    setState(() {
      _request = updated!;
    });
    _showSnackBar(l10n.sosCancelledSuccessMessage);
  }

  void _handleNotificationsTap() {
    if (widget.onNotificationsPressed != null) {
      widget.onNotificationsPressed!();
      return;
    }
    final l10n = _l10n;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(l10n.notificationsHeading),
        content: Text(l10n.noNotificationsMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.closeTooltip),
          ),
        ],
      ),
    );
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError ? VolunteerRegPalette.requiredRed : null,
          duration: const Duration(seconds: 3),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = _l10n;
    final sosType = volunteerSosTypeFromWire(_request.emergencyCategory);
    final hotline = resolveVerifiedSosHotline(sosType);
    final acknowledgedAt = _request.acknowledgedAt ?? _request.createdAt;
    final isServerConfirmed = _request.isReceived || _isCancelledByServer;
    final areaLabel = _request.location.trim().isNotEmpty
        ? l10n.areaOrLocationDisplayName(_request.location.trim())
        : l10n.districtDisplayName(widget.applicationRecord.district);

    return Scaffold(
      backgroundColor: VolunteerRegPalette.headerTeal,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            VolunteerTopHeaderBar(
              l10n: l10n,
              activeLanguage: widget.initialLanguage,
              onLanguageChanged: (_) {},
              onLeadingPressed: _handleExitToDashboard,
              leadingIcon: Icons.arrow_back_rounded,
              leadingTooltip: l10n.backTooltip,
              leadingButtonKey: const Key('volunteer_sos_sent_back_button'),
              showLeadingButton: true,
              showLanguageSelector: false,
              trailingAction: _buildNotificationBell(l10n),
            ),
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
                child: Container(
                  color: VolunteerRegPalette.sheetBg,
                  child: !isServerConfirmed
                      ? _buildUnacknowledgedGuardView(l10n)
                      : SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      l10n.emergencySosTitle,
                                      style: l10n.applyStyle(
                                        const TextStyle(
                                          fontSize: 23.5,
                                          fontWeight: FontWeight.w800,
                                          color: VolunteerRegPalette.navy,
                                          letterSpacing: -0.4,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  _buildNetworkPill(
                                    l10n,
                                    widget.hasInternetConnection,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                widget.isCoordinatorNotified
                                    ? l10n.sosWithCoordinatorsSubtitle
                                    : l10n.sosReceivedSubtitleFallback,
                                style: l10n.applyStyle(
                                  const TextStyle(
                                    fontSize: 13.5,
                                    color: VolunteerRegPalette.mutedSlate,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                              if (widget.applicationRecord.isSimulatedPreview) ...[
                                const SizedBox(height: 12),
                                Container(
                                  key: const Key(
                                    'volunteer_sos_sent_simulated_badge',
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFF4EC),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: const Color(0xFFFFD8A8),
                                    ),
                                  ),
                                  child: Text(
                                    l10n.simulatedPreviewSosLabel,
                                    style: l10n.applyStyle(
                                      const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFFC05621),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 16),
                              _buildStatusCard(l10n, areaLabel),
                              const SizedBox(height: 14),
                              _buildTimelineCard(l10n, acknowledgedAt),
                              const SizedBox(height: 14),
                              _buildEmergencyDetailCard(l10n, sosType),
                              const SizedBox(height: 18),
                              _buildHotlineButton(l10n, hotline),
                              if (!_isCancelledByServer) ...[
                                const SizedBox(height: 10),
                                Center(
                                  child: TextButton(
                                    key: const Key(
                                      'volunteer_sos_false_alarm_cancel_button',
                                    ),
                                    onPressed: _isCancelling
                                        ? null
                                        : _handleFalseAlarmCancel,
                                    style: TextButton.styleFrom(
                                      foregroundColor:
                                          VolunteerRegPalette.requiredRed,
                                    ),
                                    child: _isCancelling
                                        ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : Text(
                                            l10n.falseAlarmCancelSosButton,
                                            style: l10n.applyStyle(
                                              const TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: VolunteerBottomNavBar(
        activeTab: VolunteerNavTab.home,
        isSosActive: true,
        l10n: l10n,
        onTabSelected: (tab) {
          if (widget.onTabSelected != null) {
            widget.onTabSelected!(tab);
            return;
          }
          if (tab == VolunteerNavTab.home) {
            _handleExitToDashboard();
          }
        },
        onSosTriggered: () {},
      ),
    );
  }

  Widget _buildUnacknowledgedGuardView(VolunteerRegistrationL10n l10n) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          key: const Key('volunteer_sos_unacknowledged_guard'),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: VolunteerRegPalette.cardBorder),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.schedule_rounded,
                size: 36,
                color: Color(0xFFD97706),
              ),
              const SizedBox(height: 12),
              Text(
                l10n.retryStillOfflineError,
                textAlign: TextAlign.center,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: VolunteerRegPalette.navy,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: _handleExitToDashboard,
                style: ElevatedButton.styleFrom(
                  backgroundColor: VolunteerRegPalette.accentTeal,
                  foregroundColor: Colors.white,
                ),
                child: Text(l10n.backTooltip),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationBell(VolunteerRegistrationL10n l10n) {
    final unread = widget.unreadNotificationCount;
    return Semantics(
      button: true,
      label: l10n.notificationsHeading,
      child: InkWell(
        key: const Key('volunteer_sos_sent_notification_button'),
        borderRadius: BorderRadius.circular(20),
        onTap: _handleNotificationsTap,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              const Icon(
                Icons.notifications_none_rounded,
                size: 24,
                color: VolunteerRegPalette.navy,
              ),
              if (unread > 0)
                Positioned(
                  top: -2,
                  right: -2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 1,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    decoration: BoxDecoration(
                      color: VolunteerRegPalette.requiredRed,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      unread > 99 ? '99+' : '$unread',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        height: 1,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNetworkPill(VolunteerRegistrationL10n l10n, bool online) {
    final bgColor =
        online ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7);
    final dotColor =
        online ? const Color(0xFF16A34A) : const Color(0xFFD97706);
    final textColor =
        online ? const Color(0xFF15803D) : const Color(0xFF92400E);

    return Container(
      key: const Key('volunteer_sos_sent_connectivity_pill'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(shape: BoxShape.circle, color: dotColor),
          ),
          const SizedBox(width: 6),
          Text(
            online ? l10n.onlineStatusLabel : l10n.offlineStatusLabel,
            style: l10n.applyStyle(
              TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusCard(VolunteerRegistrationL10n l10n, String areaLabel) {
    final bgColor = _isCancelledByServer
        ? const Color(0xFFF1F5F9)
        : const Color(0xFFE8F7EE);
    final ringColor = _isCancelledByServer
        ? const Color(0xFFE2E8F0)
        : const Color(0xFFCDEEE0);
    final circleColor = _isCancelledByServer
        ? VolunteerRegPalette.stepMuted
        : const Color(0xFF16A34A);
    final titleColor = _isCancelledByServer
        ? VolunteerRegPalette.navy
        : const Color(0xFF14532D);

    final headingText = _isCancelledByServer
        ? l10n.sosCancelledStageBadge
        : l10n.sosSentHeading;
    final bodyText = _isCancelledByServer
        ? l10n.sosCancelledSuccessMessage
        : (widget.isCoordinatorNotified
            ? l10n.sosCoordinatorsNotifiedBody(areaLabel)
            : l10n.sosReceivedSubtitleFallback);

    return Container(
      key: const Key('volunteer_sos_sent_status_card'),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: ringColor,
            ),
            child: Center(
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: circleColor,
                ),
                child: Icon(
                  _isCancelledByServer
                      ? Icons.close_rounded
                      : Icons.check_rounded,
                  size: 28,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            headingText,
            style: l10n.applyStyle(
              TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: titleColor,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            bodyText,
            textAlign: TextAlign.center,
            style: l10n.applyStyle(
              TextStyle(
                fontSize: 13.5,
                color: _isCancelledByServer
                    ? VolunteerRegPalette.mutedSlate
                    : const Color(0xFF166534),
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            key: const Key('volunteer_sos_sent_reference_pill'),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              l10n.sosRefPillText(
                _request.serverRequestId ?? _request.displayRequestId,
              ),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: VolunteerRegPalette.navy,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineCard(
    VolunteerRegistrationL10n l10n,
    DateTime acknowledgedAt,
  ) {
    final secondStageLabel = _isCancelledByServer
        ? l10n.sosCancelledStageBadge
        : (widget.isMatchingActive
            ? l10n.sosMatchingActiveLabel
            : l10n.sosAwaitingCoordinatorLabel);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: VolunteerRegPalette.cardBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x090A2248),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFF16A34A),
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      size: 15,
                      color: Colors.white,
                    ),
                  ),
                  Container(
                    width: 2,
                    height: 22,
                    color: const Color(0xFF16A34A),
                  ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.sosReceivedStageLabel,
                      style: l10n.applyStyle(
                        const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: VolunteerRegPalette.navy,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.formatSubmittedDateTime(acknowledgedAt),
                      style: l10n.applyStyle(
                        const TextStyle(
                          fontSize: 12.5,
                          color: VolunteerRegPalette.mutedSlate,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _isCancelledByServer
                        ? VolunteerRegPalette.stepMuted
                        : VolunteerRegPalette.accentTeal,
                    width: 2,
                  ),
                ),
                child: Center(
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _isCancelledByServer
                          ? VolunteerRegPalette.stepMuted
                          : VolunteerRegPalette.accentTeal,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  secondStageLabel,
                  key: const Key('volunteer_sos_sent_coordination_stage'),
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: VolunteerRegPalette.navy,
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

  Widget _buildEmergencyDetailCard(
    VolunteerRegistrationL10n l10n,
    VolunteerSosType sosType,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: VolunteerRegPalette.cardBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x090A2248),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            l10n.emergencyFieldLabel,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 13.5,
                color: VolunteerRegPalette.mutedSlate,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              l10n.sosTypeLabel(sosType),
              key: const Key('volunteer_sos_sent_emergency_type'),
              style: l10n.applyStyle(
                const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: VolunteerRegPalette.navy,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHotlineButton(VolunteerRegistrationL10n l10n, String hotline) {
    return ElevatedButton.icon(
      key: const Key('volunteer_sos_sent_hotline_button'),
      onPressed: () => _handleCallHotline(hotline),
      style: ElevatedButton.styleFrom(
        elevation: 0,
        backgroundColor: VolunteerRegPalette.accentTeal,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
        ),
      ),
      icon: const Icon(Icons.phone_outlined, size: 19),
      label: Text(
        l10n.callHotlineLabel(hotline),
        style: l10n.applyStyle(
          const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}
