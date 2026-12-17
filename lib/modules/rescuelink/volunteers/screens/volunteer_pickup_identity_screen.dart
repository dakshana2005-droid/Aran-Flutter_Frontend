import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:qr/qr.dart';

import '../../../../core/constants/app_constants.dart' show RescueLinkAssets;
import '../l10n/volunteer_registration_l10n.dart';
import '../models/volunteer_registration_models.dart';
import '../widgets/volunteer_bottom_nav_bar.dart';
import '../widgets/volunteer_registration_chrome.dart';
import 'volunteer_active_delivery_screen.dart';
import 'volunteer_collection_confirmed_screen.dart';
import 'volunteer_confirm_delivery_screen.dart';
import 'volunteer_donor_pickup_screen.dart'
    show
        VolunteerHeaderNotificationBell,
        VolunteerIssuePickupQrTokenCallback,
        VolunteerNextEnterDonorCodeCallback,
        VolunteerPickupProgressBar;
import 'volunteer_hub_handover_screen.dart'
    show
        VolunteerRequestCoordinatorRecoveryCallback,
        VolunteerVerifyHubHandoverCallback;
import 'volunteer_task_details_screen.dart'
    show VolunteerTaskProblemReportCallback, showVolunteerTaskProblemDialog;
import 'volunteer_verify_pickup_screen.dart';

/// Optional callback to scan a donor's pickup verification QR code.
typedef VolunteerScanDonorQrCallback = Future<String?> Function(
  BuildContext context,
  VolunteerTaskItem task,
);

/// Optional backend/service callback validating a scanned donor pickup QR code.
typedef VolunteerVerifyDonorQrCallback
    = Future<VolunteerDonorQrVerificationResult> Function(
  VolunteerApplicationRecord volunteer,
  VolunteerTaskItem task,
  String scannedQrPayload,
);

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
  final VolunteerScanDonorQrCallback? onScanDonorQr;
  final VolunteerVerifyDonorQrCallback? onVerifyDonorQr;
  final VolunteerVerifyPickupCodeCallback? onVerifyPickupCode;
  final VolunteerRequestDonorCodeRecoveryCallback? onRequestDonorCodeRecovery;
  final VolunteerStartDeliveryCallback? onStartDelivery;
  final ValueListenable<VolunteerPickupLocationSample?>?
      simulatedDeliveryLocationListenable;
  final VolunteerDetectDeliveryLocationCallback? onDetectDeliveryLocation;
  final VolunteerStartDeliveryNavigationCallback? onStartDeliveryNavigation;
  final VolunteerMarkDeliveryArrivedCallback? onMarkDeliveryArrived;
  final VolunteerVerifyDeliveryCodeCallback? onVerifyDeliveryCode;
  final VolunteerRequestRecipientRecoveryCallback? onRequestRecipientRecovery;
  final VolunteerPickDeliveryPhotoCallback? onPickDeliveryPhoto;
  final VolunteerVerifyHubHandoverCallback? onVerifyHubHandover;
  final VolunteerRequestCoordinatorRecoveryCallback?
      onRequestCoordinatorRecovery;
  final VolunteerDeliveryCompletedCallback? onDeliveryCompleted;
  final ValueChanged<VolunteerTaskItem>? onBackToHome;
  final ValueChanged<VolunteerTaskItem>? onTaskUpdated;
  final bool hasInternetConnection;
  final bool hasDurableOfflineSync;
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
    this.onScanDonorQr,
    this.onVerifyDonorQr,
    this.onVerifyPickupCode,
    this.onRequestDonorCodeRecovery,
    this.onStartDelivery,
    this.simulatedDeliveryLocationListenable,
    this.onDetectDeliveryLocation,
    this.onStartDeliveryNavigation,
    this.onMarkDeliveryArrived,
    this.onVerifyDeliveryCode,
    this.onRequestRecipientRecovery,
    this.onPickDeliveryPhoto,
    this.onVerifyHubHandover,
    this.onRequestCoordinatorRecovery,
    this.onDeliveryCompleted,
    this.onBackToHome,
    this.onTaskUpdated,
    this.hasInternetConnection = true,
    this.hasDurableOfflineSync = false,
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
  late VolunteerTaskItem _task;
  VolunteerPickupQrToken? _qrToken;
  Timer? _countdownTimer;
  final ValueNotifier<int> _qrUiTick = ValueNotifier<int>(0);
  bool _isLoadingQr = false;
  bool _isVerifyingQr = false;
  bool _isReportingProblem = false;
  String? _qrErrorMessage;

  VolunteerRegistrationL10n get _l10n =>
      VolunteerRegistrationL10n(widget.initialLanguage);

  DateTime _now() => widget.nowProvider?.call() ?? DateTime.now();

  bool get _isAuthorized =>
      widget.applicationRecord.canAccessVolunteerDashboard &&
      _task.isAssigned &&
      (widget.applicationRecord.volunteerId?.trim().isNotEmpty ?? false);

  @override
  void initState() {
    super.initState();
    _task = widget.task;
    final initial = widget.initialQrToken;
    final volunteerId = widget.applicationRecord.volunteerId?.trim() ?? '';
    if (_isAuthorized &&
        initial != null &&
        initial.isValidFor(
          activeTaskId: _task.id,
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
  void didUpdateWidget(covariant VolunteerPickupIdentityScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.task != widget.task) {
      _task = widget.task;
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    _qrUiTick.dispose();
    super.dispose();
  }

  void _notifyQrUiChanged() {
    if (!mounted) return;
    _qrUiTick.value++;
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
        _notifyQrUiChanged();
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
    _notifyQrUiChanged();

    VolunteerPickupQrToken? issued;
    if (widget.onIssueQrToken != null) {
      try {
        issued = await widget.onIssueQrToken!(
          widget.applicationRecord,
          _task,
        );
      } catch (_) {
        issued = null;
      }
    } else {
      // The volunteer ID QR is bound to this volunteer and task and is
      // refreshed when it expires. Pickup itself is still verified by the
      // server through the donor's pickup QR / OTP.
      final isPreview = widget.applicationRecord.isSimulatedPreview ||
          _task.isSimulatedPreviewData;
      final now = _now();
      issued = VolunteerPickupQrToken(
        qrPayload: isPreview
            ? 'RESCUELINK:PREVIEW:VOL:$volunteerId:TASK:${_task.id}:${now.millisecondsSinceEpoch}'
            : 'RESCUELINK:VOL:$volunteerId:TASK:${_task.id}:${now.millisecondsSinceEpoch}',
        taskId: _task.id,
        volunteerId: volunteerId,
        issuedAt: now,
        expiresAt: now.add(const Duration(seconds: 45)),
        isSimulated: isPreview,
      );
    }

    if (!mounted) return;
    final now = _now();
    final valid = issued != null &&
        issued.isValidFor(
          activeTaskId: _task.id,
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
    _notifyQrUiChanged();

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
    final raw = (_task.referenceCode ?? '').trim();
    if (raw.isEmpty) return _task.id;
    return raw.replaceFirst(RegExp(r'^Task\s+', caseSensitive: false), '').trim();
  }

  String _taskHeaderSubtitle() {
    final ref = (_task.referenceCode ?? '').trim();
    if (ref.isNotEmpty) {
      return '$ref · ${_task.title}';
    }
    return '${_task.id} · ${_task.title}';
  }

  void _handleBack() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop(_task);
    }
  }

  Future<void> _handleNextEnterDonorCode() async {
    if (widget.onNextEnterDonorCode != null) {
      await widget.onNextEnterDonorCode!(context, _task, _qrToken);
      return;
    }

    if (_task.pickupStage == VolunteerPickupStage.collected &&
        _task.collectionConfirmation != null) {
      await Navigator.of(context).push<VolunteerTaskItem>(
        MaterialPageRoute<VolunteerTaskItem>(
          settings: const RouteSettings(name: '/volunteer-collection-confirmed'),
          builder: (_) => VolunteerCollectionConfirmedScreen(
            applicationRecord: widget.applicationRecord,
            task: _task,
            confirmation: _task.collectionConfirmation!,
            initialLanguage: widget.initialLanguage,
            unreadNotificationCount: widget.unreadNotificationCount,
            onStartDelivery: widget.onStartDelivery,
            hasInternetConnection: widget.hasInternetConnection,
            simulatedDeliveryLocationListenable:
                widget.simulatedDeliveryLocationListenable,
            onDetectDeliveryLocation: widget.onDetectDeliveryLocation,
            onStartDeliveryNavigation: widget.onStartDeliveryNavigation,
            onMarkDeliveryArrived: widget.onMarkDeliveryArrived,
            onVerifyDeliveryCode: widget.onVerifyDeliveryCode,
            onRequestRecipientRecovery: widget.onRequestRecipientRecovery,
            onPickDeliveryPhoto: widget.onPickDeliveryPhoto,
            onVerifyHubHandover: widget.onVerifyHubHandover,
            onRequestCoordinatorRecovery: widget.onRequestCoordinatorRecovery,
            onDeliveryCompleted: widget.onDeliveryCompleted,
            onBackToHome: widget.onBackToHome,
            nowProvider: widget.nowProvider,
            onReportProblem: widget.onReportProblem,
            onTaskUpdated: (updated) {
              if (!mounted) return;
              setState(() {
                _task = updated;
              });
              widget.onTaskUpdated?.call(updated);
            },
            onNotificationsPressed: widget.onNotificationsPressed,
            onTabSelected: widget.onTabSelected,
            onSosTriggered: widget.onSosTriggered,
          ),
        ),
      );
      return;
    }

    final returned = await Navigator.of(context).push<VolunteerTaskItem>(
      MaterialPageRoute<VolunteerTaskItem>(
        settings: const RouteSettings(name: '/volunteer-verify-pickup'),
        builder: (_) => VolunteerVerifyPickupScreen(
          applicationRecord: widget.applicationRecord,
          task: _task,
          initialLanguage: widget.initialLanguage,
          unreadNotificationCount: widget.unreadNotificationCount,
          hasInternetConnection: widget.hasInternetConnection,
          hasDurableOfflineSync: widget.hasDurableOfflineSync,
          activeQrToken: _qrToken,
          onVerifyPickupCode: widget.onVerifyPickupCode,
          onRequestDonorCodeRecovery: widget.onRequestDonorCodeRecovery,
          onStartDelivery: widget.onStartDelivery,
          simulatedDeliveryLocationListenable:
              widget.simulatedDeliveryLocationListenable,
          onDetectDeliveryLocation: widget.onDetectDeliveryLocation,
          onStartDeliveryNavigation: widget.onStartDeliveryNavigation,
          onMarkDeliveryArrived: widget.onMarkDeliveryArrived,
          onVerifyDeliveryCode: widget.onVerifyDeliveryCode,
          onRequestRecipientRecovery: widget.onRequestRecipientRecovery,
          onPickDeliveryPhoto: widget.onPickDeliveryPhoto,
          onVerifyHubHandover: widget.onVerifyHubHandover,
          onRequestCoordinatorRecovery: widget.onRequestCoordinatorRecovery,
          onDeliveryCompleted: widget.onDeliveryCompleted,
          onBackToHome: widget.onBackToHome,
          onReportProblem: widget.onReportProblem,
          onTaskUpdated: (updated) {
            if (!mounted) return;
            setState(() {
              _task = updated;
            });
            widget.onTaskUpdated?.call(updated);
          },
          onNotificationsPressed: widget.onNotificationsPressed,
          onTabSelected: widget.onTabSelected,
          onSosTriggered: widget.onSosTriggered,
          nowProvider: widget.nowProvider,
        ),
      ),
    );
    if (!mounted || returned == null) return;
    setState(() {
      _task = returned;
    });
    widget.onTaskUpdated?.call(returned);
  }

  Future<void> _handleScanQrCode() async {
    if (!_isAuthorized || _isVerifyingQr) return;
    final l10n = _l10n;

    if (_task.pickupStage == VolunteerPickupStage.collected &&
        _task.collectionConfirmation != null) {
      await _handleNextEnterDonorCode();
      return;
    }

    String? scannedPayload;
    if (widget.onScanDonorQr != null) {
      scannedPayload = await widget.onScanDonorQr!(context, _task);
    } else {
      scannedPayload = await _openCameraQrScanner(l10n);
    }

    if (!mounted || scannedPayload == null) {
      return;
    }
    if (scannedPayload == VolunteerDonorQrScannerScreen.manualEntryResult) {
      await _handleNextEnterDonorCode();
      return;
    }
    if (scannedPayload.trim().isEmpty) {
      return;
    }

    final verifyQrCallback = widget.onVerifyDonorQr;
    if (verifyQrCallback == null) {
      _showSnackBar(l10n.qrVerificationServiceUnavailableError, isError: true);
      return;
    }

    setState(() {
      _isVerifyingQr = true;
    });

    VolunteerDonorQrVerificationResult result;
    try {
      result = await verifyQrCallback(
        widget.applicationRecord,
        _task,
        scannedPayload.trim(),
      );
    } catch (_) {
      result = VolunteerDonorQrVerificationResult(
        status: VolunteerDonorQrVerificationStatus.networkError,
        errorMessage: l10n.verificationNetworkError,
      );
    }

    if (!mounted) return;
    setState(() {
      _isVerifyingQr = false;
    });

    switch (result.status) {
      case VolunteerDonorQrVerificationStatus.verified:
        final returned = await Navigator.of(context).push<VolunteerTaskItem>(
          MaterialPageRoute<VolunteerTaskItem>(
            settings: const RouteSettings(name: '/volunteer-verify-pickup'),
            builder: (_) => VolunteerVerifyPickupScreen(
              applicationRecord: widget.applicationRecord,
              task: _task,
              initialLanguage: widget.initialLanguage,
              unreadNotificationCount: widget.unreadNotificationCount,
              hasInternetConnection: widget.hasInternetConnection,
              hasDurableOfflineSync: widget.hasDurableOfflineSync,
              activeQrToken: _qrToken,
              isQrVerified: true,
              prefilledVerifiedCode: result.verifiedCode,
              onVerifyPickupCode: widget.onVerifyPickupCode,
              onRequestDonorCodeRecovery: widget.onRequestDonorCodeRecovery,
              onStartDelivery: widget.onStartDelivery,
              simulatedDeliveryLocationListenable:
                  widget.simulatedDeliveryLocationListenable,
              onDetectDeliveryLocation: widget.onDetectDeliveryLocation,
              onStartDeliveryNavigation: widget.onStartDeliveryNavigation,
              onMarkDeliveryArrived: widget.onMarkDeliveryArrived,
              onVerifyDeliveryCode: widget.onVerifyDeliveryCode,
              onRequestRecipientRecovery: widget.onRequestRecipientRecovery,
              onPickDeliveryPhoto: widget.onPickDeliveryPhoto,
              onVerifyHubHandover: widget.onVerifyHubHandover,
              onRequestCoordinatorRecovery: widget.onRequestCoordinatorRecovery,
              onDeliveryCompleted: widget.onDeliveryCompleted,
              onBackToHome: widget.onBackToHome,
              onReportProblem: widget.onReportProblem,
              onTaskUpdated: (updated) {
                if (!mounted) return;
                setState(() {
                  _task = updated;
                });
                widget.onTaskUpdated?.call(updated);
              },
              onNotificationsPressed: widget.onNotificationsPressed,
              onTabSelected: widget.onTabSelected,
              onSosTriggered: widget.onSosTriggered,
              nowProvider: widget.nowProvider,
            ),
          ),
        );
        if (!mounted || returned == null) return;
        setState(() {
          _task = returned;
        });
        widget.onTaskUpdated?.call(returned);
        return;
      case VolunteerDonorQrVerificationStatus.invalid:
        _showSnackBar(
          result.errorMessage ?? l10n.donorQrInvalidError,
          isError: true,
        );
        return;
      case VolunteerDonorQrVerificationStatus.expired:
        _showSnackBar(
          result.errorMessage ?? l10n.donorQrExpiredError,
          isError: true,
        );
        return;
      case VolunteerDonorQrVerificationStatus.unrelatedTask:
        _showSnackBar(
          result.errorMessage ?? l10n.donorQrUnrelatedTaskError,
          isError: true,
        );
        return;
      case VolunteerDonorQrVerificationStatus.alreadyUsed:
        _showSnackBar(
          result.errorMessage ?? l10n.donorQrAlreadyUsedError,
          isError: true,
        );
        return;
      case VolunteerDonorQrVerificationStatus.unauthorized:
        _showSnackBar(
          result.errorMessage ?? l10n.donorPickupUnauthorizedBody,
          isError: true,
        );
        return;
      case VolunteerDonorQrVerificationStatus.networkError:
        _showSnackBar(
          result.errorMessage ?? l10n.verificationNetworkError,
          isError: true,
        );
        return;
      case VolunteerDonorQrVerificationStatus.serviceUnavailable:
        _showSnackBar(
          result.errorMessage ?? l10n.qrVerificationServiceUnavailableError,
          isError: true,
        );
        return;
    }
  }

  Future<String?> _openCameraQrScanner(VolunteerRegistrationL10n l10n) async {
    try {
      if (!kIsWeb) {
        var status = await Permission.camera.status;
        if (!status.isGranted) {
          status = await Permission.camera.request();
        }
        if (!status.isGranted) {
          if (mounted) {
            _showSnackBar(l10n.qrScannerPermissionDeniedError, isError: true);
          }
          return null;
        }
      }
      if (!mounted) return null;
      return await Navigator.of(context).push<String>(
        MaterialPageRoute<String>(
          fullscreenDialog: true,
          settings: const RouteSettings(name: '/volunteer-scan-donor-qr'),
          builder: (_) => VolunteerDonorQrScannerScreen(l10n: l10n),
        ),
      );
    } catch (_) {
      if (mounted) {
        _showSnackBar(l10n.qrScannerUnavailableError, isError: true);
      }
      return null;
    }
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
      ok = await widget.onReportProblem!(_task, reason);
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
              alignLeadingInTitleRow: true,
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
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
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
                          activeStage: _task.pickupStage ==
                                  VolunteerPickupStage.collected
                              ? VolunteerPickupStage.collected
                              : VolunteerPickupStage.arrived,
                          allCompleted:
                              _task.pickupStage == VolunteerPickupStage.collected,
                        ),
                        const SizedBox(height: 16),
                        _buildIdentityCard(l10n),
                        const SizedBox(height: 14),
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
                        const SizedBox(height: 18),
                        ElevatedButton.icon(
                          key: const Key(
                            'volunteer_pickup_next_enter_code_button',
                          ),
                          onPressed: _isAuthorized && !_isVerifyingQr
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
                          icon: const Icon(Icons.dialpad_rounded, size: 19),
                          label: Text(
                            l10n.enterDonorCodeButton,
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
                        const SizedBox(height: 12),
                        Row(
                          key: const Key('volunteer_pickup_or_separator'),
                          children: [
                            const Expanded(
                              child: Divider(
                                height: 1,
                                color: VolunteerRegPalette.cardBorder,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              child: Text(
                                l10n.orDividerLabel,
                                style: l10n.applyStyle(
                                  const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                    color: VolunteerRegPalette.mutedSlate,
                                  ),
                                ),
                              ),
                            ),
                            const Expanded(
                              child: Divider(
                                height: 1,
                                color: VolunteerRegPalette.cardBorder,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          key: const Key('volunteer_pickup_scan_qr_button'),
                          onPressed: _isAuthorized && !_isVerifyingQr
                              ? _handleScanQrCode
                              : null,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: VolunteerRegPalette.accentTeal,
                            backgroundColor: Colors.white,
                            side: const BorderSide(
                              color: VolunteerRegPalette.accentTeal,
                              width: 1.4,
                            ),
                            minimumSize: const Size.fromHeight(52),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(26),
                            ),
                          ),
                          icon: _isVerifyingQr
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: VolunteerRegPalette.accentTeal,
                                  ),
                                )
                              : const Icon(
                                  Icons.qr_code_scanner_rounded,
                                  size: 19,
                                ),
                          label: Text(
                            l10n.scanQrCodeButton,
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

  void _openQrModalPopup() {
    final l10n = _l10n;
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.56),
      builder: (dialogContext) => Dialog(
        key: const Key('volunteer_pickup_qr_dialog'),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            child: ValueListenableBuilder<int>(
              valueListenable: _qrUiTick,
              builder: (_, _, _) => _buildQrModalContent(dialogContext, l10n),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQrModalContent(
    BuildContext dialogContext,
    VolunteerRegistrationL10n l10n,
  ) {
    final record = widget.applicationRecord;
    final volunteerId = record.volunteerId?.trim() ?? '';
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

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: VolunteerRegPalette.sectionIconBadgeBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.qr_code_2_rounded,
                size: 20,
                color: VolunteerRegPalette.accentTeal,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                l10n.volunteerQrCodeTitle,
                key: const Key('volunteer_pickup_qr_dialog_title'),
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: VolunteerRegPalette.navy,
                  ),
                ),
              ),
            ),
            IconButton(
              key: const Key('volunteer_pickup_qr_dialog_close_button'),
              onPressed: () => Navigator.of(dialogContext).pop(),
              tooltip: l10n.closeTooltip,
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              icon: const Icon(
                Icons.close_rounded,
                size: 22,
                color: VolunteerRegPalette.mutedSlate,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Center(
          child: _buildQrBox(
            hasValidQr: hasValidQr,
            qrData: token?.qrPayload,
            boxSize: 184,
            showBorder: true,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          l10n.qrValidForThisTaskOnly,
          textAlign: TextAlign.center,
          style: l10n.applyStyle(
            const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: VolunteerRegPalette.navy,
            ),
          ),
        ),
        const SizedBox(height: 6),
        if (hasValidQr) ...[
          Text(
            l10n.codeRefreshesInText(_formatCountdown(remaining)),
            key: const Key('volunteer_pickup_qr_countdown_text'),
            textAlign: TextAlign.center,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: VolunteerRegPalette.accentTeal,
                height: 1.35,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.expiredOrUsedCodesNote,
            textAlign: TextAlign.center,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 12.5,
                color: VolunteerRegPalette.mutedSlate,
                height: 1.35,
              ),
            ),
          ),
        ] else ...[
          Text(
            _qrErrorMessage ?? l10n.qrUnavailableError,
            key: const Key('volunteer_pickup_qr_error_text'),
            textAlign: TextAlign.center,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: VolunteerRegPalette.stillNeededWarningInk,
                height: 1.35,
              ),
            ),
          ),
          if (_isAuthorized && !_isLoadingQr) ...[
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                key: const Key('volunteer_pickup_qr_refresh_button'),
                onPressed: _issueOrRefreshQrToken,
                style: TextButton.styleFrom(
                  foregroundColor: VolunteerRegPalette.accentTeal,
                ),
                child: Text(
                  l10n.refreshQrButton,
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
        if (showSimulatedQr) ...[
          const SizedBox(height: 12),
          Center(
            child: Container(
              key: const Key('volunteer_pickup_simulated_qr_badge'),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF4EC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFFD8A8)),
              ),
              child: Text(
                l10n.simulatedQrPreviewBadge,
                textAlign: TextAlign.center,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFC05621),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildIdentityCard(VolunteerRegistrationL10n l10n) {
    final record = widget.applicationRecord;
    final volunteerId = record.volunteerId?.trim() ?? '';
    final isVerified = record.canAccessVolunteerDashboard;

    return Container(
      key: const Key('volunteer_pickup_identity_card'),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Color(0xFF00566F),
            Color(0xFF007E8A),
            Color(0xFF009FA0),
          ],
          stops: [0.0, 0.5, 1.0],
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
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (context, headerConstraints) {
                    const brandStyle = TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    );
                    final badgeStyle = l10n.applyStyle(
                      const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: VolunteerRegPalette.verifiedPillInk,
                      ),
                    );
                    final textDirection = Directionality.of(context);
                    final textScaler = MediaQuery.textScalerOf(context);

                    final brandPainter = TextPainter(
                      text: const TextSpan(
                        text: 'RescueLink LK',
                        style: brandStyle,
                      ),
                      maxLines: 1,
                      textDirection: textDirection,
                      textScaler: textScaler,
                    )..layout();
                    final brandWidth = 22.0 + 8.0 + brandPainter.width;

                    var badgeWidth = 0.0;
                    if (isVerified) {
                      final badgePainter = TextPainter(
                        text: TextSpan(
                          text: l10n.verifiedVolunteerBadge,
                          style: badgeStyle,
                        ),
                        maxLines: 1,
                        textDirection: textDirection,
                        textScaler: textScaler,
                      )..layout();
                      badgeWidth = 20.0 + 13.5 + 4.0 + badgePainter.width + 2.0;
                    }

                    const qrSize = 36.0;
                    final fitsSingleRow = !isVerified ||
                        (brandWidth + 10.0 + badgeWidth + 8.0 + qrSize <=
                            headerConstraints.maxWidth);

                    final brandWidget = Row(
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
                        const Flexible(
                          child: Text(
                            'RescueLink LK',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: brandStyle,
                          ),
                        ),
                      ],
                    );

                    final badgeWidget = isVerified
                        ? Container(
                            key: const Key(
                              'volunteer_pickup_verified_badge',
                            ),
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
                                    style: badgeStyle,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : null;

                    final qrButtonWidget = Semantics(
                      button: true,
                      label: l10n.volunteerQrCodeTitle,
                      child: Tooltip(
                        message: l10n.volunteerQrCodeTitle,
                        child: Material(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(11),
                          child: InkWell(
                            key: const Key(
                              'volunteer_pickup_open_qr_button',
                            ),
                            onTap: _openQrModalPopup,
                            borderRadius: BorderRadius.circular(11),
                            child: Container(
                              width: qrSize,
                              height: qrSize,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(11),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.30),
                                ),
                              ),
                              child: const Icon(
                                Icons.qr_code_2_rounded,
                                size: 20,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );

                    if (fitsSingleRow) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          brandWidget,
                          const Spacer(),
                          if (badgeWidget != null) ...[
                            badgeWidget,
                            const SizedBox(width: 8),
                          ],
                          qrButtonWidget,
                        ],
                      );
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(child: brandWidget),
                            const SizedBox(width: 8),
                            qrButtonWidget,
                          ],
                        ),
                        if (badgeWidget != null) ...[
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth: headerConstraints.maxWidth,
                              ),
                              child: badgeWidget,
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  key: const Key('volunteer_pickup_profile_row'),
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _buildVolunteerPortrait(),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        key: const Key('volunteer_pickup_profile_info_column'),
                        mainAxisSize: MainAxisSize.min,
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
                          if (volunteerId.isNotEmpty) ...[
                            const SizedBox(height: 4),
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
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  key: const Key('volunteer_pickup_assigned_task_container'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.16),
                    ),
                  ),
                  child: LayoutBuilder(
                    builder: (context, rowConstraints) {
                      final taskLabel =
                          widget.initialLanguage == VolunteerLanguage.en
                              ? 'Assigned task'
                              : l10n.assignedTaskEyebrow;
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.assignment_outlined,
                            key: const Key('volunteer_pickup_assigned_task_icon'),
                            size: 17,
                            color: Colors.white.withValues(alpha: 0.84),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              taskLabel,
                              key: const Key(
                                'volunteer_pickup_assigned_task_label',
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: l10n.applyStyle(
                                TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white.withValues(alpha: 0.86),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: rowConstraints.maxWidth * 0.48,
                            ),
                            child: Text(
                              _cleanTaskCode(),
                              key: const Key('volunteer_pickup_assigned_task_id'),
                              textAlign: TextAlign.right,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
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
    double boxSize = 114,
    bool showBorder = false,
  }) {
    return Container(
      key: const Key('volunteer_pickup_qr_container'),
      width: boxSize,
      height: boxSize,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: showBorder
            ? Border.all(color: VolunteerRegPalette.cardBorder, width: 1.2)
            : null,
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
                    size: 52,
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

class VolunteerDonorQrScannerScreen extends StatefulWidget {
  static const String manualEntryResult = '__MANUAL_ENTRY__';

  final VolunteerRegistrationL10n l10n;
  @visibleForTesting
  final WidgetBuilder? scannerFeedOverride;

  const VolunteerDonorQrScannerScreen({
    super.key,
    required this.l10n,
    this.scannerFeedOverride,
  });

  @override
  State<VolunteerDonorQrScannerScreen> createState() =>
      _VolunteerDonorQrScannerScreenState();
}

class _VolunteerDonorQrScannerScreenState
    extends State<VolunteerDonorQrScannerScreen> {
  MobileScannerController? _controller;
  bool _hasPopped = false;

  @override
  void initState() {
    super.initState();
    if (widget.scannerFeedOverride == null) {
      _controller = MobileScannerController(
        facing: CameraFacing.back,
        detectionSpeed: DetectionSpeed.noDuplicates,
      );
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _handleBarcodeCapture(BarcodeCapture capture) {
    if (_hasPopped || !mounted) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue?.trim();
      if (raw != null && raw.isNotEmpty) {
        _hasPopped = true;
        Navigator.of(context).pop(raw);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: VolunteerRegPalette.navy,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          key: const Key('volunteer_donor_qr_scanner_back_button'),
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: l10n.backTooltip,
          onPressed: () {
            if (_hasPopped) return;
            _hasPopped = true;
            Navigator.of(context).pop();
          },
        ),
        title: Text(
          l10n.scanDonorQrTitle,
          style: l10n.applyStyle(
            const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (widget.scannerFeedOverride != null)
                  widget.scannerFeedOverride!(context)
                else
                  MobileScanner(
                    controller: _controller!,
                    onDetect: _handleBarcodeCapture,
                    errorBuilder: (_, error) {
                      final message =
                          error.errorCode ==
                              MobileScannerErrorCode.permissionDenied
                          ? l10n.qrScannerPermissionDeniedError
                          : l10n.qrScannerUnavailableError;
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            message,
                            textAlign: TextAlign.center,
                            style: l10n.applyStyle(
                              const TextStyle(
                                fontSize: 14.5,
                                color: Colors.white,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                const IgnorePointer(
                  child: CustomPaint(
                    key: Key('volunteer_donor_qr_scanner_frame'),
                    painter: _DonorQrFramePainter(),
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            color: VolunteerRegPalette.navy,
            padding: EdgeInsets.fromLTRB(
              20,
              16,
              20,
              20 + MediaQuery.paddingOf(context).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.scanDonorQrInstruction,
                  key: const Key('volunteer_donor_qr_scanner_instruction'),
                  textAlign: TextAlign.center,
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 13.5,
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                OutlinedButton(
                  key: const Key('volunteer_donor_qr_scanner_manual_button'),
                  onPressed: () {
                    if (_hasPopped) return;
                    _hasPopped = true;
                    Navigator.of(context).pop(
                      VolunteerDonorQrScannerScreen.manualEntryResult,
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(
                      color: VolunteerRegPalette.accentTeal,
                      width: 1.4,
                    ),
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  child: Text(
                    l10n.enterDonorCodeManuallyButton,
                    style: l10n.applyStyle(
                      const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DonorQrFramePainter extends CustomPainter {
  const _DonorQrFramePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final frameSize = (size.shortestSide * 0.64).clamp(180.0, 260.0);
    final frameRect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: frameSize,
      height: frameSize,
    );

    final scrimPath = Path()
      ..addRect(Offset.zero & size)
      ..addRRect(RRect.fromRectAndRadius(frameRect, const Radius.circular(18)))
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(
      scrimPath,
      Paint()..color = Colors.black.withValues(alpha: 0.45),
    );

    final cornerPaint = Paint()
      ..color = VolunteerRegPalette.accentTeal
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    const cornerLen = 28.0;
    const r = 16.0;
    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(frameRect.left, frameRect.top + cornerLen)
        ..lineTo(frameRect.left, frameRect.top + r)
        ..quadraticBezierTo(
          frameRect.left,
          frameRect.top,
          frameRect.left + r,
          frameRect.top,
        )
        ..lineTo(frameRect.left + cornerLen, frameRect.top),
      cornerPaint,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(frameRect.right - cornerLen, frameRect.top)
        ..lineTo(frameRect.right - r, frameRect.top)
        ..quadraticBezierTo(
          frameRect.right,
          frameRect.top,
          frameRect.right,
          frameRect.top + r,
        )
        ..lineTo(frameRect.right, frameRect.top + cornerLen),
      cornerPaint,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(frameRect.left, frameRect.bottom - cornerLen)
        ..lineTo(frameRect.left, frameRect.bottom - r)
        ..quadraticBezierTo(
          frameRect.left,
          frameRect.bottom,
          frameRect.left + r,
          frameRect.bottom,
        )
        ..lineTo(frameRect.left + cornerLen, frameRect.bottom),
      cornerPaint,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(frameRect.right - cornerLen, frameRect.bottom)
        ..lineTo(frameRect.right - r, frameRect.bottom)
        ..quadraticBezierTo(
          frameRect.right,
          frameRect.bottom,
          frameRect.right,
          frameRect.bottom - r,
        )
        ..lineTo(frameRect.right, frameRect.bottom - cornerLen),
      cornerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _DonorQrFramePainter oldDelegate) => false;
}
