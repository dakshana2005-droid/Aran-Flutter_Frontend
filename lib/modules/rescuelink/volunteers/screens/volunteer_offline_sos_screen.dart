import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../sos/models/rescue_request_model.dart';
import '../../sos/repositories/rescue_request_repository.dart';
import '../l10n/volunteer_registration_l10n.dart';
import '../models/volunteer_registration_models.dart';
import '../widgets/volunteer_bottom_nav_bar.dart';
import '../widgets/volunteer_registration_chrome.dart';
import '../widgets/volunteer_sos_countdown_sheet.dart'
    show VolunteerSosSubmitCallback;
import 'volunteer_sos_sent_screen.dart';

/// Callback to open an SMS composer for a verified recipient without auto-sending.
typedef VolunteerSmsComposerCallback = Future<bool> Function(
  String verifiedRecipient,
  String messageBody,
);

/// Screen 16: Offline / Unacknowledged SOS status screen.
///
/// Reuses [RescueRequestRepository.instance] waiting queue counts, displays "Not sent yet"
/// until server acknowledgement succeeds, supports safe SMS fallback only when a verified
/// recipient is configured, supports Retry without creating duplicate SOS entries, and
/// launches the device dialer without auto-calling.
class VolunteerOfflineSosScreen extends StatefulWidget {
  final VolunteerApplicationRecord applicationRecord;
  final RescueRequestModel sosRequest;
  final VolunteerSosLocationSnapshot? locationSnapshot;
  final VolunteerLanguage initialLanguage;
  final bool hasInternetConnection;
  final bool isSavedLocally;
  final int unreadNotificationCount;
  final String? verifiedSmsRecipient;
  final VolunteerSosSubmitCallback? onRetrySubmitSos;
  final VolunteerPhoneDialCallback? onCallHotline;
  final VolunteerSmsComposerCallback? onSendSms;
  final VoidCallback? onNotificationsPressed;
  final ValueChanged<VolunteerNavTab>? onTabSelected;

  const VolunteerOfflineSosScreen({
    super.key,
    required this.applicationRecord,
    required this.sosRequest,
    this.locationSnapshot,
    this.initialLanguage = VolunteerLanguage.en,
    this.hasInternetConnection = false,
    this.isSavedLocally = true,
    this.unreadNotificationCount = 0,
    this.verifiedSmsRecipient,
    this.onRetrySubmitSos,
    this.onCallHotline,
    this.onSendSms,
    this.onNotificationsPressed,
    this.onTabSelected,
  });

  @override
  State<VolunteerOfflineSosScreen> createState() =>
      _VolunteerOfflineSosScreenState();
}

class _VolunteerOfflineSosScreenState extends State<VolunteerOfflineSosScreen> {
  late RescueRequestModel _request;
  bool _isRetrying = false;

  VolunteerRegistrationL10n get _l10n =>
      VolunteerRegistrationL10n(widget.initialLanguage);

  int get _waitingCount {
    final repoCount = RescueRequestRepository.instance.requests
        .where((r) => r.isNotSent)
        .length;
    if (repoCount > 0) return repoCount;
    return widget.isSavedLocally ? 1 : 0;
  }

  @override
  void initState() {
    super.initState();
    _request = widget.sosRequest;
  }

  @override
  void didUpdateWidget(covariant VolunteerOfflineSosScreen oldWidget) {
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

  String _formatClockOnly(BuildContext context, DateTime dateTime) {
    return MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(dateTime.toLocal()),
    );
  }

  Future<void> _handleSendBySms() async {
    final l10n = _l10n;
    final recipient = widget.verifiedSmsRecipient?.trim() ?? '';
    if (recipient.isEmpty && widget.onSendSms == null) {
      _showSnackBar(l10n.smsUnavailableNotice, isError: true);
      return;
    }

    final typeLabel =
        l10n.sosTypeLabel(volunteerSosTypeFromWire(_request.emergencyCategory));
    final body = [
      'RescueLink LK SOS ($typeLabel)',
      if (_request.location.trim().isNotEmpty)
        'Location: ${_request.location.trim()}',
      if (_request.description.trim().isNotEmpty)
        'Details: ${_request.description.trim()}',
      'Ref: ${_request.localReferenceId}',
    ].join('\n');

    var opened = false;
    try {
      if (widget.onSendSms != null) {
        opened = await widget.onSendSms!(recipient, body);
      } else {
        final uri = Uri(
          scheme: 'sms',
          path: recipient,
          queryParameters: {'body': body},
        );
        opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      opened = false;
    }

    if (!mounted || opened) return;
    _showSnackBar(l10n.smsUnavailableNotice, isError: true);
  }

  Future<void> _handleRetryNow() async {
    if (_isRetrying) return;
    final l10n = _l10n;

    if (!widget.hasInternetConnection || widget.onRetrySubmitSos == null) {
      _showSnackBar(l10n.retryStillOfflineError, isError: true);
      return;
    }

    setState(() {
      _isRetrying = true;
    });

    RescueRequestModel? result;
    try {
      result = await widget.onRetrySubmitSos!(
        _request.copyWith(transmissionStatus: 'Sending'),
        widget.hasInternetConnection,
      );
    } catch (_) {
      result = null;
    }

    if (!mounted) return;
    setState(() {
      _isRetrying = false;
    });

    if (result != null && result.isReceived) {
      // Update same SOS entry rather than adding a duplicate record.
      RescueRequestRepository.instance.updateRequest(result);
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: '/volunteer-sos-sent'),
          builder: (_) => VolunteerSosSentScreen(
            applicationRecord: widget.applicationRecord,
            sosRequest: result!,
            initialLanguage: widget.initialLanguage,
            hasInternetConnection: widget.hasInternetConnection,
            unreadNotificationCount: widget.unreadNotificationCount,
            onCallHotline: widget.onCallHotline,
            onNotificationsPressed: widget.onNotificationsPressed,
            onTabSelected: widget.onTabSelected,
          ),
        ),
      );
      return;
    }

    _showSnackBar(l10n.retryStillOfflineError, isError: true);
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
    final hasVerifiedSms =
        (widget.verifiedSmsRecipient?.trim().isNotEmpty ?? false) ||
            widget.onSendSms != null;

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
              leadingButtonKey: const Key('volunteer_offline_sos_back_button'),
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
                  child: SingleChildScrollView(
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
                            _buildConnectivityPill(
                              l10n,
                              widget.hasInternetConnection,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          l10n.offlineSosSubtitle,
                          style: l10n.applyStyle(
                            const TextStyle(
                              fontSize: 13.5,
                              color: VolunteerRegPalette.mutedSlate,
                              height: 1.4,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildNotSentStatusCard(l10n),
                        const SizedBox(height: 14),
                        _buildEmergencyLocationCard(context, l10n, sosType),
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 1),
                              child: Icon(
                                Icons.info_outline_rounded,
                                size: 17,
                                color: VolunteerRegPalette.mutedSlate,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                l10n.smsDisclaimerText,
                                style: l10n.applyStyle(
                                  const TextStyle(
                                    fontSize: 12,
                                    color: VolunteerRegPalette.mutedSlate,
                                    height: 1.38,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          key: const Key('volunteer_offline_sos_sms_button'),
                          onPressed: hasVerifiedSms ? _handleSendBySms : null,
                          style: ElevatedButton.styleFrom(
                            elevation: 0,
                            backgroundColor: VolunteerRegPalette.accentTeal,
                            disabledBackgroundColor:
                                VolunteerRegPalette.disabledButtonBg,
                            foregroundColor: Colors.white,
                            disabledForegroundColor:
                                VolunteerRegPalette.disabledButtonFg,
                            minimumSize: const Size.fromHeight(50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(25),
                            ),
                          ),
                          icon: const Icon(
                            Icons.chat_bubble_outline_rounded,
                            size: 18,
                          ),
                          label: Text(
                            l10n.sendBySmsInsteadButton,
                            style: l10n.applyStyle(
                              const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                key: const Key('volunteer_sos_retry_button'),
                                onPressed:
                                    _isRetrying ? null : _handleRetryNow,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor:
                                      VolunteerRegPalette.accentTeal,
                                  backgroundColor: Colors.white,
                                  side: const BorderSide(
                                    color: VolunteerRegPalette.accentTeal,
                                  ),
                                  minimumSize: const Size.fromHeight(46),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(23),
                                  ),
                                ),
                                child: _isRetrying
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Text(
                                        l10n.retryNowButton,
                                        style: l10n.applyStyle(
                                          const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: OutlinedButton(
                                key: const Key(
                                  'volunteer_sos_offline_call_button',
                                ),
                                onPressed: () => _handleCallHotline(hotline),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor:
                                      VolunteerRegPalette.accentTeal,
                                  backgroundColor: Colors.white,
                                  side: const BorderSide(
                                    color: VolunteerRegPalette.accentTeal,
                                  ),
                                  minimumSize: const Size.fromHeight(46),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(23),
                                  ),
                                ),
                                child: Text(
                                  l10n.callShortButtonLabel(hotline),
                                  style: l10n.applyStyle(
                                    const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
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

  Widget _buildNotificationBell(VolunteerRegistrationL10n l10n) {
    final unread = widget.unreadNotificationCount;
    return Semantics(
      button: true,
      label: l10n.notificationsHeading,
      child: InkWell(
        key: const Key('volunteer_offline_sos_notification_button'),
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

  Widget _buildConnectivityPill(VolunteerRegistrationL10n l10n, bool online) {
    final bgColor =
        online ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7);
    final dotColor =
        online ? const Color(0xFF16A34A) : const Color(0xFFD97706);
    final textColor =
        online ? const Color(0xFF15803D) : const Color(0xFF92400E);

    return Container(
      key: const Key('volunteer_offline_sos_connectivity_pill'),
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

  Widget _buildNotSentStatusCard(VolunteerRegistrationL10n l10n) {
    final saved = widget.isSavedLocally;
    return Container(
      key: const Key('volunteer_offline_sos_status_card'),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF6DF),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFFFDE6B8),
            ),
            child: Center(
              child: Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFFD97706),
                ),
                child: const Icon(
                  Icons.wifi_off_rounded,
                  size: 26,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            l10n.notSentYetHeading,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Color(0xFF78350F),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            saved ? l10n.offlineSosSavedBody : l10n.offlineSosSaveFailedBody,
            textAlign: TextAlign.center,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 13.5,
                color: Color(0xFF78350F),
                height: 1.4,
              ),
            ),
          ),
          if (saved) ...[
            const SizedBox(height: 14),
            Container(
              key: const Key('volunteer_offline_sos_waiting_count_pill'),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                l10n.waitingSosCountPill(_waitingCount),
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF78350F),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmergencyLocationCard(
    BuildContext context,
    VolunteerRegistrationL10n l10n,
    VolunteerSosType sosType,
  ) {
    final snapshot = widget.locationSnapshot;
    final String locationMetaText;
    if (snapshot != null &&
        snapshot.updatedAt != null &&
        snapshot.accuracyMeters != null) {
      locationMetaText = l10n.lastGpsFixTimeText(
        _formatClockOnly(context, snapshot.updatedAt!),
      );
    } else if (snapshot != null &&
        snapshot.updatedAt != null &&
        snapshot.isManual) {
      locationMetaText = l10n.lastManualLocationTimeText(
        _formatClockOnly(context, snapshot.updatedAt!),
      );
    } else {
      locationMetaText = l10n.noGpsFixAvailableText;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
      child: Column(
        children: [
          Row(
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
              Text(
                l10n.sosTypeLabel(sosType),
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: VolunteerRegPalette.navy,
                  ),
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: VolunteerRegPalette.cardBorder),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.locationFieldLabel,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 13.5,
                    color: VolunteerRegPalette.mutedSlate,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _request.location.trim().isNotEmpty
                          ? l10n.areaOrLocationDisplayName(_request.location.trim())
                          : l10n.locationNotSetLabel,
                      key: const Key('volunteer_offline_sos_location_text'),
                      textAlign: TextAlign.right,
                      style: l10n.applyStyle(
                        const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: VolunteerRegPalette.navy,
                        ),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      locationMetaText,
                      key: const Key('volunteer_offline_sos_location_meta'),
                      textAlign: TextAlign.right,
                      style: l10n.applyStyle(
                        const TextStyle(
                          fontSize: 12,
                          color: VolunteerRegPalette.mutedSlate,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
