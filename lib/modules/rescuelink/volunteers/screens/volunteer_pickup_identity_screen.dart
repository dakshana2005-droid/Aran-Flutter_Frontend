import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:qr/qr.dart';

import '../../../../core/constants/app_constants.dart' show RescueLinkAssets;
import '../l10n/volunteer_registration_l10n.dart';
import '../models/volunteer_registration_models.dart';
import '../widgets/volunteer_bottom_nav_bar.dart';
import '../widgets/volunteer_registration_chrome.dart';
import 'volunteer_donor_pickup_screen.dart'
    show
        VolunteerHeaderNotificationBell,
        VolunteerIssuePickupQrTokenCallback,
        VolunteerNextEnterDonorCodeCallback,
        VolunteerPickupProgressBar;
import 'volunteer_task_details_screen.dart'
    show VolunteerTaskProblemReportCallback, showVolunteerTaskProblemDialog;

/// Screen 20: Your Volunteer ID.
///
/// Displays the dark teal RescueLink LK volunteer identity card, authorized
/// Verified Volunteer badge, profile portrait/placeholder, Volunteer ID,
/// assigned task ID, dynamic task-bound time-limited QR code, live countdown,
/// and navigation to donor code verification (when available).
class VolunteerPickupIdentityScreen extends StatefulWidget {
  final VolunteerApplicationRecord applicationRecord;
  final VolunteerTaskItem task;
  final VolunteerLanguage initialLanguage;
  final int unreadNotificationCount;
  final VolunteerPickupQrToken? initialQrToken;
  final Uint8List? volunteerPhotoBytes;
  final VolunteerIssuePickupQrTokenCallback? onIssueQrToken;
  final VolunteerNextEnterDonorCodeCallback? onNextEnterDonorCode;
  final VolunteerTaskProblemReportCallback? onReportProblem;
  final VoidCallback? onNotificationsPressed;
  final ValueChanged<VolunteerNavTab>? onTabSelected;
  final VoidCallback? onSosTriggered;
  final DateTime Function()? nowProvider;

  const VolunteerPickupIdentityScreen({
    super.key,
    required this.applicationRecord,
    required this.task,
    this.initialLanguage = VolunteerLanguage.en,
    this.unreadNotificationCount = 0,
    this.initialQrToken,
    this.volunteerPhotoBytes,
    this.onIssueQrToken,
    this.onNextEnterDonorCode,
    this.onReportProblem,
    this.onNotificationsPressed,
    this.onTabSelected,
    this.onSosTriggered,
    this.nowProvider,
  });

  @override
  State<VolunteerPickupIdentityScreen> createState() =>
      _VolunteerPickupIdentityScreenState();
}

class _VolunteerPickupIdentityScreenState
    extends State<VolunteerPickupIdentityScreen> {
  VolunteerPickupQrToken? _qrToken;
  Timer? _countdownTimer;
  bool _isLoadingQr = false;
  bool _isReportingProblem = false;
  String? _qrErrorMessage;

  VolunteerRegistrationL10n get _l10n =>
      VolunteerRegistrationL10n(widget.initialLanguage);

  DateTime _now() => widget.nowProvider?.call() ?? DateTime.now();

  bool get _isAuthorized =>
      widget.applicationRecord.canAccessVolunteerDashboard &&
      widget.task.isAssigned &&
      (widget.applicationRecord.volunteerId?.trim().isNotEmpty ?? false);

  @override
  void initState() {
    super.initState();
    final initial = widget.initialQrToken;
    final volunteerId = widget.applicationRecord.volunteerId?.trim() ?? '';
    if (_isAuthorized &&
        initial != null &&
        initial.isValidFor(
          activeTaskId: widget.task.id,
          activeVolunteerId: volunteerId,
          now: _now(),
        )) {
      _qrToken = initial;
      _startCountdownTicker();
    } else if (_isAuthorized) {
      unawaited(_issueOrRefreshQrToken());
    } else {
      _qrErrorMessage = _l10n.donorPickupUnauthorizedBody;
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    super.dispose();
  }

  void _startCountdownTicker() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) {
        _countdownTimer?.cancel();
        return;
      }
      final token = _qrToken;
      if (token == null) return;
      final remaining = token.expiresAt.difference(_now());
      if (remaining <= Duration.zero || token.isRedeemed) {
        _countdownTimer?.cancel();
        _countdownTimer = null;
        if (!_isLoadingQr) {
          unawaited(_issueOrRefreshQrToken());
        }
      } else {
        setState(() {});
      }
    });
  }

  Future<void> _issueOrRefreshQrToken() async {
    if (_isLoadingQr || !_isAuthorized) return;
    final l10n = _l10n;
    final volunteerId = widget.applicationRecord.volunteerId!.trim();

    setState(() {
      _isLoadingQr = true;
      _qrErrorMessage = null;
    });

    VolunteerPickupQrToken? issued;
    if (widget.onIssueQrToken != null) {
      try {
        issued = await widget.onIssueQrToken!(
          widget.applicationRecord,
          widget.task,
        );
      } catch (_) {
        issued = null;
      }
    } else if (widget.applicationRecord.isSimulatedPreview ||
        widget.task.isSimulatedPreviewData) {
      final now = _now();
      issued = VolunteerPickupQrToken(
        qrPayload:
            'RESCUELINK:PREVIEW:VOL:$volunteerId:TASK:${widget.task.id}:${now.millisecondsSinceEpoch}',
        taskId: widget.task.id,
        volunteerId: volunteerId,
        issuedAt: now,
        expiresAt: now.add(const Duration(seconds: 45)),
        isSimulated: true,
      );
    }

    if (!mounted) return;
    final now = _now();
    final valid = issued != null &&
        issued.isValidFor(
          activeTaskId: widget.task.id,
          activeVolunteerId: volunteerId,
          now: now,
        );

    setState(() {
      _isLoadingQr = false;
      if (valid) {
        _qrToken = issued;
        _qrErrorMessage = null;
      } else {
        _qrToken = null;
        _qrErrorMessage = l10n.qrUnavailableError;
      }
    });

    if (valid) {
      _startCountdownTicker();
    }
  }

  Duration get _remainingDuration {
    final token = _qrToken;
    if (token == null || token.isRedeemed) return Duration.zero;
    final diff = token.expiresAt.difference(_now());
    return diff.isNegative ? Duration.zero : diff;
  }

  String _formatCountdown(Duration remaining) {
    final totalSeconds = remaining.inSeconds.clamp(0, 3599);
    final mins = totalSeconds ~/ 60;
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  String _cleanTaskCode() {
    final raw = (widget.task.referenceCode ?? '').trim();
    if (raw.isEmpty) return widget.task.id;
    return raw.replaceFirst(RegExp(r'^Task\s+', caseSensitive: false), '').trim();
  }

  String _taskHeaderSubtitle() {
    final ref = (widget.task.referenceCode ?? '').trim();
    if (ref.isNotEmpty) {
      return '$ref · ${widget.task.title}';
    }
    return '${widget.task.id} · ${widget.task.title}';
  }

  void _handleBack() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop(widget.task);
    }
  }

  Future<void> _handleNextEnterDonorCode() async {
    final l10n = _l10n;
    if (widget.onNextEnterDonorCode != null) {
      await widget.onNextEnterDonorCode!(context, widget.task, _qrToken);
      return;
    }
    _showSnackBar(l10n.donorCodeScreenMissingNotice);
  }

  Future<void> _handleDonorNotHere() async {
    if (_isReportingProblem) return;
    final l10n = _l10n;

    final reason = await showVolunteerTaskProblemDialog(
      context: context,
      l10n: l10n,
      initialReason: l10n.donorNotHereLink,
    );
    if (reason == null || !mounted) return;

    if (widget.onReportProblem == null) {
      _showSnackBar(l10n.reportProblemUnavailableError, isError: true);
      return;
    }

    setState(() {
      _isReportingProblem = true;
    });

    var ok = false;
    try {
      ok = await widget.onReportProblem!(widget.task, reason);
    } catch (_) {
      ok = false;
    }

    if (!mounted) return;
    setState(() {
      _isReportingProblem = false;
    });
    _showSnackBar(
      ok ? l10n.reportProblemSuccessMessage : l10n.reportProblemUnavailableError,
      isError: !ok,
    );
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
              onLeadingPressed: _handleBack,
              leadingIcon: Icons.arrow_back_rounded,
              leadingTooltip: l10n.backTooltip,
              leadingButtonKey:
                  const Key('volunteer_pickup_identity_back_button'),
              showLeadingButton: true,
              showLanguageSelector: false,
              trailingAction: VolunteerHeaderNotificationBell(
                buttonKey:
                    const Key('volunteer_pickup_identity_notification_button'),
                unreadCount: widget.unreadNotificationCount,
                tooltip: l10n.notificationsHeading,
                onTap: _handleNotificationsTap,
              ),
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
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.yourVolunteerIdTitle,
                          key: const Key('volunteer_pickup_identity_title'),
                          style: l10n.applyStyle(
                            const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: VolunteerRegPalette.navy,
                              letterSpacing: -0.4,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _taskHeaderSubtitle(),
                          key: const Key(
                            'volunteer_pickup_identity_task_subtitle',
                          ),
                          style: l10n.applyStyle(
                            const TextStyle(
                              fontSize: 13.5,
                              color: VolunteerRegPalette.mutedSlate,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        VolunteerPickupProgressBar(
                          l10n: l10n,
                          activeStage: VolunteerPickupStage.arrived,
                        ),
                        const SizedBox(height: 18),
                        _buildIdentityCard(l10n),
                        const SizedBox(height: 16),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 1),
                              child: Icon(
                                Icons.info_outline_rounded,
                                size: 18,
                                color: VolunteerRegPalette.accentTeal,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                l10n.showVolunteerIdToDonorInfo,
                                style: l10n.applyStyle(
                                  const TextStyle(
                                    fontSize: 13,
                                    color: VolunteerRegPalette.mutedSlate,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        ElevatedButton(
                          key: const Key(
                            'volunteer_pickup_next_enter_code_button',
                          ),
                          onPressed: _isAuthorized
                              ? _handleNextEnterDonorCode
                              : null,
                          style: ElevatedButton.styleFrom(
                            elevation: 0,
                            backgroundColor: VolunteerRegPalette.accentTeal,
                            foregroundColor: Colors.white,
                            minimumSize: const Size.fromHeight(52),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(26),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Flexible(
                                child: Text(
                                  l10n.nextEnterDonorCodeButton,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: l10n.applyStyle(
                                    const TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Icon(Icons.arrow_forward_rounded, size: 19),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Center(
                          child: InkWell(
                            key: const Key('volunteer_pickup_donor_not_here_link'),
                            borderRadius: BorderRadius.circular(8),
                            onTap: _isReportingProblem
                                ? null
                                : _handleDonorNotHere,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              child: Text(
                                l10n.donorNotHereLink,
                                style: l10n.applyStyle(
                                  const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: VolunteerRegPalette.mutedSlate,
                                    decoration: TextDecoration.underline,
                                    decorationColor:
                                        VolunteerRegPalette.mutedSlate,
                                  ),
                                ),
                              ),
                            ),
                          ),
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
        activeTab: VolunteerNavTab.myTasks,
        isSosActive: false,
        l10n: l10n,
        onTabSelected: (tab) {
          if (widget.onTabSelected != null) {
            widget.onTabSelected!(tab);
            return;
          }
          if (tab == VolunteerNavTab.home) {
            Navigator.of(context).popUntil((route) => route.isFirst);
          }
        },
        onSosTriggered: widget.onSosTriggered ?? () {},
        onSosShortTap: () => _showSnackBar(l10n.sosHoldHintMessage),
      ),
    );
  }

  Widget _buildIdentityCard(VolunteerRegistrationL10n l10n) {
    final record = widget.applicationRecord;
    final volunteerId = record.volunteerId?.trim() ?? '';
    final isVerified = record.canAccessVolunteerDashboard;
    final token = _qrToken;
    final remaining = _remainingDuration;
    final hasValidQr = _isAuthorized &&
        token != null &&
        token.isValidFor(
          activeTaskId: widget.task.id,
          activeVolunteerId: volunteerId,
          now: _now(),
        );
    final showSimulatedQr =
        (token?.isSimulated ?? false) || record.isSimulatedPreview;

    return Container(
      key: const Key('volunteer_pickup_identity_card'),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0E6463),
            Color(0xFF074548),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF074548).withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -34,
            top: -26,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          RescueLinkAssets.logo,
                          width: 22,
                          height: 22,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.cloud_done_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'RescueLink LK',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    if (isVerified)
                      Container(
                        key: const Key('volunteer_pickup_verified_badge'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: VolunteerRegPalette.verifiedPillBg,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.check_rounded,
                              size: 13.5,
                              color: VolunteerRegPalette.verifiedPillInk,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                l10n.verifiedVolunteerBadge,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: l10n.applyStyle(
                                  const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: VolunteerRegPalette.verifiedPillInk,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildVolunteerPortrait(),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            record.applicantName,
                            key: const Key('volunteer_pickup_volunteer_name'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 4),
                          if (volunteerId.isNotEmpty)
                            Text(
                              l10n.volunteerIdLine(volunteerId),
                              key: const Key('volunteer_pickup_volunteer_id'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: l10n.applyStyle(
                                TextStyle(
                                  fontSize: 12.5,
                                  color: Colors.white.withValues(alpha: 0.88),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          const SizedBox(height: 10),
                          Text(
                            l10n.assignedTaskEyebrow,
                            style: l10n.applyStyle(
                              TextStyle(
                                fontSize: 10.5,
                                letterSpacing: 0.7,
                                fontWeight: FontWeight.w700,
                                color: Colors.white.withValues(alpha: 0.72),
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _cleanTaskCode(),
                            key: const Key('volunteer_pickup_assigned_task_id'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Divider(
                    height: 1,
                    color: Colors.white.withValues(alpha: 0.18),
                  ),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _buildQrBox(hasValidQr: hasValidQr, qrData: token?.qrPayload),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.qrValidForThisTaskOnly,
                            style: l10n.applyStyle(
                              const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          if (hasValidQr) ...[
                            Text(
                              l10n.codeRefreshesInText(
                                _formatCountdown(remaining),
                              ),
                              key: const Key(
                                'volunteer_pickup_qr_countdown_text',
                              ),
                              style: l10n.applyStyle(
                                TextStyle(
                                  fontSize: 12.5,
                                  color: Colors.white.withValues(alpha: 0.90),
                                  height: 1.35,
                                ),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              l10n.expiredOrUsedCodesNote,
                              style: l10n.applyStyle(
                                TextStyle(
                                  fontSize: 12,
                                  color: Colors.white.withValues(alpha: 0.80),
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ] else ...[
                            Text(
                              _qrErrorMessage ?? l10n.qrUnavailableError,
                              key: const Key('volunteer_pickup_qr_error_text'),
                              style: l10n.applyStyle(
                                const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFFFDE68A),
                                  height: 1.35,
                                ),
                              ),
                            ),
                            if (_isAuthorized && !_isLoadingQr) ...[
                              const SizedBox(height: 6),
                              TextButton(
                                key: const Key(
                                  'volunteer_pickup_qr_refresh_button',
                                ),
                                onPressed: _issueOrRefreshQrToken,
                                style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  minimumSize: const Size(0, 28),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  foregroundColor:
                                      VolunteerRegPalette.verifiedPillBg,
                                ),
                                child: Text(
                                  l10n.refreshQrButton,
                                  style: l10n.applyStyle(
                                    const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      decoration: TextDecoration.underline,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                          if (showSimulatedQr) ...[
                            const SizedBox(height: 8),
                            Container(
                              key: const Key(
                                'volunteer_pickup_simulated_qr_badge',
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF4EC),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                l10n.simulatedQrPreviewBadge,
                                style: l10n.applyStyle(
                                  const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFFC05621),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVolunteerPortrait() {
    final bytes = widget.volunteerPhotoBytes;
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Container(
        key: const Key('volunteer_pickup_portrait_box'),
        width: 82,
        height: 92,
        color: const Color(0xFFD5EFEA),
        child: bytes != null && bytes.isNotEmpty
            ? Image.memory(
                bytes,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const _PortraitPlaceholderIcon(),
              )
            : const _PortraitPlaceholderIcon(),
      ),
    );
  }

  Widget _buildQrBox({
    required bool hasValidQr,
    String? qrData,
  }) {
    return Container(
      key: const Key('volunteer_pickup_qr_container'),
      width: 114,
      height: 114,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: _isLoadingQr
          ? const Center(
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: VolunteerRegPalette.accentTeal,
              ),
            )
          : (hasValidQr && qrData != null)
              ? CustomPaint(
                  key: const Key('volunteer_pickup_qr_paint'),
                  painter: _VolunteerQrPainter(data: qrData),
                )
              : const Center(
                  child: Icon(
                    Icons.qr_code_2_rounded,
                    size: 46,
                    color: VolunteerRegPalette.stepMuted,
                  ),
                ),
    );
  }
}

class _PortraitPlaceholderIcon extends StatelessWidget {
  const _PortraitPlaceholderIcon();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Icon(
        Icons.person_rounded,
        size: 52,
        color: Color(0xFF0A4D48),
      ),
    );
  }
}

class _VolunteerQrPainter extends CustomPainter {
  final String data;

  const _VolunteerQrPainter({required this.data});

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;
    final qrCode = QrCode.fromData(
      data: data,
      errorCorrectLevel: QrErrorCorrectLevel.M,
    );
    final qrImage = QrImage(qrCode);
    final moduleCount = qrImage.moduleCount;
    final cellSize = size.width / moduleCount;
    final paint = Paint()..color = VolunteerRegPalette.navy;

    for (var r = 0; r < moduleCount; r++) {
      for (var c = 0; c < moduleCount; c++) {
        if (qrImage.isDark(r, c)) {
          canvas.drawRect(
            Rect.fromLTWH(c * cellSize, r * cellSize, cellSize, cellSize),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _VolunteerQrPainter oldDelegate) =>
      oldDelegate.data != data;
}
