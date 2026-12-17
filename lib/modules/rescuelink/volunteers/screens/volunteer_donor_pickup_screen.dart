import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/volunteer_registration_l10n.dart';
import '../models/volunteer_registration_models.dart';
import '../widgets/volunteer_bottom_nav_bar.dart';
import '../widgets/volunteer_registration_chrome.dart';
import 'volunteer_active_delivery_screen.dart';
import 'volunteer_collection_confirmed_screen.dart'
    show VolunteerStartDeliveryCallback;
import 'volunteer_confirm_delivery_screen.dart';
import 'volunteer_hub_handover_screen.dart'
    show
        VolunteerRequestCoordinatorRecoveryCallback,
        VolunteerVerifyHubHandoverCallback;
import 'volunteer_pickup_identity_screen.dart';
import 'volunteer_sos_sent_screen.dart' show VolunteerPhoneDialCallback;
import 'volunteer_task_details_screen.dart'
    show VolunteerTaskProblemReportCallback, showVolunteerTaskProblemDialog;
import 'volunteer_verify_pickup_screen.dart'
    show
        VolunteerRequestDonorCodeRecoveryCallback,
        VolunteerVerifyPickupCodeCallback;

/// Optional location provider returning current volunteer GPS coordinates
/// relative to the authorized donor pickup point.
typedef VolunteerPickupLocationDetector
    = Future<VolunteerPickupLocationSample?> Function();

/// Optional callback to open external map directions to [task]'s pickup point.
typedef VolunteerPickupNavigateCallback = Future<bool> Function(
  VolunteerTaskItem task,
);

/// Optional backend confirmation callback when the volunteer presses "I've arrived".
/// Must return an updated [VolunteerTaskItem] with `pickupStage` at `arrived` or later.
typedef VolunteerPickupArrivedCallback = Future<VolunteerTaskItem?> Function(
  VolunteerTaskItem task,
);

/// Callback to issue a fresh time-limited Volunteer ID QR token for [task].
typedef VolunteerIssuePickupQrTokenCallback = Future<VolunteerPickupQrToken?>
    Function(
  VolunteerApplicationRecord volunteer,
  VolunteerTaskItem task,
);

/// Callback invoked when tapping "Next: Enter donor code" on Screen 20.
typedef VolunteerNextEnterDonorCodeCallback = Future<void> Function(
  BuildContext context,
  VolunteerTaskItem task,
  VolunteerPickupQrToken? activeToken,
);

/// Unified Screens 18 & 19: Donor Pickup (Before Arrival -> Within Pickup Range).
///
/// Renders Screen 18 until valid, recent, and sufficiently accurate location data
/// confirms the volunteer is within 100 m of the authorized pickup coordinates,
/// then transitions seamlessly into Screen 19 ("I've arrived" primary CTA +
/// "Navigate again" secondary button) without duplicating screens or exposing
/// donor info before authorized task acceptance.
class VolunteerDonorPickupScreen extends StatefulWidget {
  final VolunteerApplicationRecord applicationRecord;
  final VolunteerTaskItem task;
  final VolunteerLanguage initialLanguage;
  final int unreadNotificationCount;
  final VolunteerPickupLocationSample? initialLocationSample;
  final ValueListenable<VolunteerPickupLocationSample?>?
      simulatedLocationListenable;
  final VolunteerPickupLocationDetector? onDetectPickupLocation;
  final VolunteerPickupNavigateCallback? onNavigateToPickup;
  final VolunteerPickupArrivedCallback? onMarkArrived;
  final ValueChanged<VolunteerTaskItem>? onTaskUpdated;
  final VolunteerPhoneDialCallback? onCallDonor;
  final VolunteerTaskProblemReportCallback? onReportProblem;
  final VolunteerIssuePickupQrTokenCallback? onIssueQrToken;
  final VolunteerNextEnterDonorCodeCallback? onNextEnterDonorCode;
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
  final bool hasInternetConnection;
  final bool hasDurableOfflineSync;
  final Uint8List? volunteerPhotoBytes;
  final VoidCallback? onNotificationsPressed;
  final ValueChanged<VolunteerNavTab>? onTabSelected;
  final VoidCallback? onSosTriggered;
  final DateTime Function()? nowProvider;

  const VolunteerDonorPickupScreen({
    super.key,
    required this.applicationRecord,
    required this.task,
    this.initialLanguage = VolunteerLanguage.en,
    this.unreadNotificationCount = 0,
    this.initialLocationSample,
    this.simulatedLocationListenable,
    this.onDetectPickupLocation,
    this.onNavigateToPickup,
    this.onMarkArrived,
    this.onTaskUpdated,
    this.onCallDonor,
    this.onReportProblem,
    this.onIssueQrToken,
    this.onNextEnterDonorCode,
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
    this.hasInternetConnection = true,
    this.hasDurableOfflineSync = false,
    this.volunteerPhotoBytes,
    this.onNotificationsPressed,
    this.onTabSelected,
    this.onSosTriggered,
    this.nowProvider,
  });

  @override
  State<VolunteerDonorPickupScreen> createState() =>
      _VolunteerDonorPickupScreenState();
}

class _VolunteerDonorPickupScreenState
    extends State<VolunteerDonorPickupScreen> {
  late VolunteerTaskItem _task;
  VolunteerPickupLocationSample? _locationSample;
  Timer? _gpsTimeoutTimer;
  bool _isSubmittingArrival = false;
  bool _isReportingProblem = false;
  bool _isRefreshingLocation = false;

  VolunteerRegistrationL10n get _l10n =>
      VolunteerRegistrationL10n(widget.initialLanguage);

  DateTime _now() => widget.nowProvider?.call() ?? DateTime.now();

  bool get _isAuthorized =>
      widget.applicationRecord.canAccessVolunteerDashboard && _task.isAssigned;

  bool get _isWithinArrivalRange {
    if (!_isAuthorized) return false;
    return isWithinPickupArrivalRange(
      task: _task,
      sample: _locationSample,
      now: _now(),
    );
  }

  bool get _hasAlreadyArrived =>
      _task.pickupStage.index >= VolunteerPickupStage.arrived.index;

  bool get _isLocationStale {
    final sample = _locationSample;
    if (sample == null || !sample.hasCoordinates) return false;
    final recordedAt = sample.recordedAt;
    if (recordedAt == null) return true;
    final age = _now().difference(recordedAt);
    return age < const Duration(seconds: -5) ||
        age > kVolunteerPickupMaxGpsAge;
  }

  int? _currentDistanceMeters() {
    final sample = _locationSample;
    if (!_task.hasPickupCoordinates || sample == null || !sample.hasCoordinates) {
      return null;
    }
    return calculateDistanceMeters(
      sample.latitude!,
      sample.longitude!,
      _task.pickupLatitude!,
      _task.pickupLongitude!,
    ).round();
  }

  String? _gpsIssueMessage(VolunteerRegistrationL10n l10n) {
    final sample = _locationSample;
    if (sample != null && sample.isPermissionDenied) {
      return l10n.arrivalPermissionDeniedHelper;
    }
    if ((sample != null && sample.isUnavailable) || !_task.hasPickupCoordinates) {
      return l10n.arrivalLocationUnavailableHelper;
    }
    if (_isLocationStale) {
      return l10n.arrivalLocationStaleHelper;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _task = widget.task;
    _locationSample =
        widget.initialLocationSample ?? widget.simulatedLocationListenable?.value;
    widget.simulatedLocationListenable?.addListener(_handleSimulatedLocation);
    if (_locationSample == null && _isAuthorized) {
      unawaited(_refreshPickupLocation());
    }
  }

  @override
  void didUpdateWidget(covariant VolunteerDonorPickupScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.simulatedLocationListenable !=
        widget.simulatedLocationListenable) {
      oldWidget.simulatedLocationListenable
          ?.removeListener(_handleSimulatedLocation);
      widget.simulatedLocationListenable
          ?.addListener(_handleSimulatedLocation);
    }
    if (oldWidget.task != widget.task) {
      _task = widget.task;
    }
    if (oldWidget.initialLocationSample != widget.initialLocationSample &&
        widget.initialLocationSample != null) {
      _locationSample = widget.initialLocationSample;
    }
  }

  @override
  void dispose() {
    _gpsTimeoutTimer?.cancel();
    _gpsTimeoutTimer = null;
    widget.simulatedLocationListenable?.removeListener(_handleSimulatedLocation);
    super.dispose();
  }

  void _handleSimulatedLocation() {
    final sim = widget.simulatedLocationListenable?.value;
    if (!mounted) return;
    setState(() {
      _locationSample = sim;
    });
    if (sim == null && _isAuthorized && widget.initialLocationSample == null) {
      unawaited(_refreshPickupLocation());
    }
  }

  Future<T?> _awaitWithCancelableTimeout<T>(
    Future<T> future,
    Duration duration,
  ) {
    final completer = Completer<T?>();
    _gpsTimeoutTimer?.cancel();
    _gpsTimeoutTimer = Timer(duration, () {
      if (!completer.isCompleted) {
        completer.complete(null);
      }
    });
    future.then(
      (value) {
        _gpsTimeoutTimer?.cancel();
        if (!completer.isCompleted) {
          completer.complete(value);
        }
      },
      onError: (_) {
        _gpsTimeoutTimer?.cancel();
        if (!completer.isCompleted) {
          completer.complete(null);
        }
      },
    );
    return completer.future;
  }

  Future<void> _refreshPickupLocation() async {
    if (!_isAuthorized || _isRefreshingLocation) return;
    setState(() {
      _isRefreshingLocation = true;
    });
    VolunteerPickupLocationSample? detected;
    try {
      if (widget.onDetectPickupLocation != null) {
        detected = await widget.onDetectPickupLocation!();
      } else {
        detected = await _tryDeviceGpsLookup();
      }
    } catch (_) {
      detected = const VolunteerPickupLocationSample(isUnavailable: true);
    }

    if (!mounted) return;
    final activeSimulated = widget.simulatedLocationListenable?.value;
    setState(() {
      _isRefreshingLocation = false;
      _locationSample = activeSimulated ??
          detected ??
          const VolunteerPickupLocationSample(isUnavailable: true);
    });
  }

  Future<VolunteerPickupLocationSample> _tryDeviceGpsLookup() async {
    try {
      final serviceEnabled = await _awaitWithCancelableTimeout(
        Geolocator.isLocationServiceEnabled(),
        const Duration(seconds: 2),
      );
      if (serviceEnabled != true || !mounted) {
        return const VolunteerPickupLocationSample(isUnavailable: true);
      }

      var permission = await _awaitWithCancelableTimeout(
        Geolocator.checkPermission(),
        const Duration(seconds: 2),
      );
      if (permission == LocationPermission.denied && mounted) {
        permission = await _awaitWithCancelableTimeout(
          Geolocator.requestPermission(),
          const Duration(seconds: 5),
        );
      }
      if (permission == null ||
          permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever ||
          !mounted) {
        return const VolunteerPickupLocationSample(isPermissionDenied: true);
      }

      final pos = await _awaitWithCancelableTimeout(
        Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
          ),
        ),
        const Duration(seconds: 3),
      );
      if (pos == null || !mounted) {
        return const VolunteerPickupLocationSample(isUnavailable: true);
      }

      return VolunteerPickupLocationSample(
        latitude: pos.latitude,
        longitude: pos.longitude,
        accuracyMeters: pos.accuracy,
        recordedAt: _now(),
      );
    } catch (_) {
      return const VolunteerPickupLocationSample(isUnavailable: true);
    }
  }

  void _handleBack() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop(_task);
    }
  }

  Future<void> _handleNavigateToPickup() async {
    final l10n = _l10n;
    var opened = false;
    try {
      if (widget.onNavigateToPickup != null) {
        opened = await widget.onNavigateToPickup!(_task);
      } else if (_task.hasPickupCoordinates) {
        final uri = Uri.parse(
          'https://www.google.com/maps/search/?api=1&query=${_task.pickupLatitude},${_task.pickupLongitude}',
        );
        opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      opened = false;
    }

    if (!mounted) return;
    if (!opened) {
      _showSnackBar(l10n.mapNavigationUnavailableError, isError: true);
    }
    // Check updated GPS after navigation handoff without ever fabricating range.
    if (widget.initialLocationSample == null) {
      await _refreshPickupLocation();
    }
  }

  Future<void> _handleCallDonor(String phoneNumber) async {
    final l10n = _l10n;
    final cleaned = phoneNumber.trim();
    if (cleaned.isEmpty) return;

    var opened = false;
    try {
      if (widget.onCallDonor != null) {
        opened = await widget.onCallDonor!(cleaned);
      } else {
        final dialable = cleaned.replaceAll(RegExp(r'[^0-9+*#]'), '');
        final uri = Uri(scheme: 'tel', path: dialable);
        opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      opened = false;
    }

    if (!mounted || opened) return;
    _showSnackBar(l10n.dialerUnsupportedNotice(cleaned), isError: true);
  }

  Future<void> _handleReportProblem() async {
    if (_isReportingProblem) return;
    final l10n = _l10n;

    final reason = await showVolunteerTaskProblemDialog(
      context: context,
      l10n: l10n,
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

  /// Demo flow for the live app: "Navigate to pickup" opens the next pickup
  /// step (volunteer ID / pickup verification) straight away instead of
  /// handing off to a maps app. It does not record an arrival on the server,
  /// so the server's 100 m pickup geofence never blocks it; pickup-code
  /// verification does not need a recorded arrival. Preview mode supplies
  /// [VolunteerDonorPickupScreen.onNavigateToPickup] to simulate GPS, and
  /// keeps that journey.
  Future<void> _handleNavigateAndArrive() async {
    if (widget.onNavigateToPickup != null) {
      await _handleNavigateToPickup();
      return;
    }
    if (!_isAuthorized || _isSubmittingArrival) return;
    await _openVolunteerIdScreen(_task);
  }

  Future<void> _handleIveArrived() async {
    if (!_isAuthorized || _isSubmittingArrival) {
      return;
    }
    final l10n = _l10n;

    if (_hasAlreadyArrived) {
      await _openVolunteerIdScreen(_task);
      return;
    }

    if (!_isWithinArrivalRange) {
      _showSnackBar(
        _gpsIssueMessage(l10n) ?? l10n.arrivalUpdateFailedError,
        isError: true,
      );
      return;
    }

    final arrivedCallback = widget.onMarkArrived;
    if (arrivedCallback == null) {
      _showSnackBar(l10n.arrivalUpdateFailedError, isError: true);
      return;
    }

    setState(() {
      _isSubmittingArrival = true;
    });

    VolunteerTaskItem? updated;
    try {
      updated = await arrivedCallback(_task);
    } catch (_) {
      updated = null;
    }

    if (!mounted) return;
    setState(() {
      _isSubmittingArrival = false;
    });

    if (updated == null ||
        updated.pickupStage.index < VolunteerPickupStage.arrived.index) {
      _showSnackBar(l10n.arrivalUpdateFailedError, isError: true);
      return;
    }

    setState(() {
      _task = updated!;
    });
    widget.onTaskUpdated?.call(updated);
    await _openVolunteerIdScreen(updated);
  }

  Future<void> _openVolunteerIdScreen(VolunteerTaskItem activeTask) async {
    final returned = await Navigator.of(context).push<VolunteerTaskItem>(
      MaterialPageRoute<VolunteerTaskItem>(
        settings: const RouteSettings(name: '/volunteer-pickup-identity'),
        builder: (_) => VolunteerPickupIdentityScreen(
          applicationRecord: widget.applicationRecord,
          task: activeTask,
          initialLanguage: widget.initialLanguage,
          unreadNotificationCount: widget.unreadNotificationCount,
          volunteerPhotoBytes: widget.volunteerPhotoBytes,
          onIssueQrToken: widget.onIssueQrToken,
          onNextEnterDonorCode: widget.onNextEnterDonorCode,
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
          hasInternetConnection: widget.hasInternetConnection,
          hasDurableOfflineSync: widget.hasDurableOfflineSync,
          onTaskUpdated: (updatedTask) {
            if (!mounted) return;
            setState(() {
              _task = updatedTask;
            });
            widget.onTaskUpdated?.call(updatedTask);
          },
          onReportProblem: widget.onReportProblem,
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

  String _taskHeaderSubtitle() {
    final ref = (_task.referenceCode ?? '').trim();
    if (ref.isNotEmpty) {
      return '$ref · ${_task.title}';
    }
    return '${_task.id} · ${_task.title}';
  }

  String _pickupWindowValue(VolunteerRegistrationL10n l10n) {
    final customWindow = (_task.pickupWindowLabel ?? '').trim();
    if (customWindow.isNotEmpty) return customWindow;
    final deadline = (_task.completionDeadlineLabel ?? '').trim();
    if (deadline.isNotEmpty) return deadline;
    if (_task.completionWindow != null) {
      return l10n.completeWithinDurationText(_task.completionWindow!);
    }
    return _task.generalArea;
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
              leadingButtonKey: const Key('volunteer_donor_pickup_back_button'),
              showLeadingButton: true,
              showLanguageSelector: false,
              trailingAction: VolunteerHeaderNotificationBell(
                buttonKey:
                    const Key('volunteer_donor_pickup_notification_button'),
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
                  child: !_isAuthorized
                      ? _buildUnauthorizedView(l10n)
                      : _buildAuthorizedContent(l10n),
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
            Navigator.of(context).pop(_task);
          }
        },
        onSosTriggered: widget.onSosTriggered ?? () {},
        onSosShortTap: () => _showSnackBar(l10n.sosHoldHintMessage),
      ),
    );
  }

  Widget _buildUnauthorizedView(VolunteerRegistrationL10n l10n) {
    return Center(
      key: const Key('volunteer_donor_pickup_unauthorized_view'),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: VolunteerRegPalette.cardBorder),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.lock_outline_rounded,
                size: 40,
                color: VolunteerRegPalette.accentTeal,
              ),
              const SizedBox(height: 12),
              Text(
                l10n.donorPickupUnauthorizedTitle,
                textAlign: TextAlign.center,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: VolunteerRegPalette.navy,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.donorPickupUnauthorizedBody,
                textAlign: TextAlign.center,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 13.5,
                    color: VolunteerRegPalette.mutedSlate,
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _handleBack,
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

  Widget _buildAuthorizedContent(VolunteerRegistrationL10n l10n) {
    final arrivalReady = _isWithinArrivalRange || _hasAlreadyArrived;
    final donorName = (_task.protectedDonorName ?? '').trim();
    final donorPhone = (_task.protectedContactPhone ?? '').trim();
    final collectValue = (_task.quantityAndWeightLabel ?? '').trim().isNotEmpty
        ? _task.quantityAndWeightLabel!.trim()
        : _task.title;
    final deliverToValue = (_task.protectedDropoffAddress ?? '').trim().isNotEmpty
        ? _task.protectedDropoffAddress!.trim()
        : _task.generalArea;
    final showSimulatedBadge =
        widget.applicationRecord.isSimulatedPreview ||
            _task.isSimulatedPreviewData;
    final showSimulatedArrival =
        (_locationSample?.isSimulated ?? false) && arrivalReady;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.donorPickupTitle,
            key: const Key('volunteer_donor_pickup_title'),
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
            key: const Key('volunteer_donor_pickup_task_subtitle'),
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
            activeStage: _task.pickupStage,
          ),
          const SizedBox(height: 16),
          _buildPickupMapPreview(
            l10n,
            showSimulatedBadge: showSimulatedBadge,
            showSimulatedArrival: showSimulatedArrival,
          ),
          if (arrivalReady) ...[
            const SizedBox(height: 10),
            _buildArrivalDistanceBadge(l10n),
          ],
          const SizedBox(height: 14),
          _buildDonorInfoCard(
            l10n,
            donorName: donorName,
            donorPhone: donorPhone,
          ),
          const SizedBox(height: 14),
          _buildCollectionInfoCard(
            l10n,
            collectValue: collectValue,
            pickupWindowValue: _pickupWindowValue(l10n),
            deliverToValue: deliverToValue,
          ),
          const SizedBox(height: 14),
          Center(
            child: InkWell(
              key: const Key('volunteer_donor_pickup_report_problem_link'),
              borderRadius: BorderRadius.circular(8),
              onTap: _isReportingProblem ? null : _handleReportProblem,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Text(
                  l10n.havingTroubleReportProblemLink,
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: VolunteerRegPalette.mutedSlate,
                      decoration: TextDecoration.underline,
                      decorationColor: VolunteerRegPalette.mutedSlate,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (!arrivalReady) ...[
            _buildPrimaryTealButton(
              key: const Key('volunteer_donor_pickup_navigate_button'),
              icon: Icons.near_me_outlined,
              label: l10n.navigateToPickupButton,
              isLoading: _isSubmittingArrival,
              onPressed:
                  _isSubmittingArrival ? null : _handleNavigateAndArrive,
              l10n: l10n,
            ),
            if (_gpsIssueMessage(l10n) case final issueMessage?) ...[
              const SizedBox(height: 10),
              Text(
                issueMessage,
                key: const Key('volunteer_donor_pickup_gps_issue_text'),
                textAlign: TextAlign.center,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 12.5,
                    color: VolunteerRegPalette.mutedSlate,
                  ),
                ),
              ),
              Center(
                child: TextButton.icon(
                  key: const Key('volunteer_donor_pickup_retry_gps_button'),
                  onPressed:
                      _isRefreshingLocation ? null : _refreshPickupLocation,
                  icon: const Icon(Icons.refresh_rounded, size: 17),
                  label: Text(l10n.retryNowButton),
                ),
              ),
            ],
          ] else ...[
            _buildPrimaryTealButton(
              key: const Key('volunteer_donor_pickup_arrived_button'),
              icon: Icons.check_rounded,
              label: l10n.iveArrivedButton,
              isLoading: _isSubmittingArrival,
              onPressed: _isSubmittingArrival ? null : _handleIveArrived,
              l10n: l10n,
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              key: const Key('volunteer_donor_pickup_navigate_button'),
              onPressed: _isSubmittingArrival ? null : _handleNavigateToPickup,
              style: OutlinedButton.styleFrom(
                foregroundColor: VolunteerRegPalette.accentTeal,
                backgroundColor: Colors.white,
                side: const BorderSide(
                  color: VolunteerRegPalette.accentTeal,
                  width: 1.3,
                ),
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
              child: Text(
                l10n.navigateAgainButton,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildArrivalDistanceBadge(VolunteerRegistrationL10n l10n) {
    final meters = _currentDistanceMeters();
    final label = meters != null
        ? l10n.withinPickupDistanceBadge(meters)
        : l10n.within100mPickupBadge;
    return Container(
      key: const Key('volunteer_donor_pickup_arrival_badge'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFE6F4EA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFBBF7D0)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.check_circle_rounded,
            size: 18,
            color: Color(0xFF15803D),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: l10n.applyStyle(
                const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF166534),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrimaryTealButton({
    required Key key,
    required IconData icon,
    required String label,
    required VoidCallback? onPressed,
    required VolunteerRegistrationL10n l10n,
    bool isLoading = false,
  }) {
    return ElevatedButton.icon(
      key: key,
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        elevation: 0,
        backgroundColor: VolunteerRegPalette.accentTeal,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
        ),
      ),
      icon: isLoading
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Icon(icon, size: 19),
      label: Text(
        label,
        style: l10n.applyStyle(
          const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  Widget _buildPickupMapPreview(
    VolunteerRegistrationL10n l10n, {
    required bool showSimulatedBadge,
    required bool showSimulatedArrival,
  }) {
    final hasCoords = _task.hasPickupCoordinates;
    return ClipRRect(
      key: const Key('volunteer_donor_pickup_map_preview'),
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: 112,
        child: Stack(
          alignment: Alignment.center,
          children: [
            const Positioned.fill(
              child: CustomPaint(painter: _PickupMapPreviewPainter()),
            ),
            if (hasCoords)
              Align(
                alignment: const Alignment(0.16, -0.04),
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: VolunteerRegPalette.accentTeal.withValues(alpha: 0.20),
                  ),
                  child: Center(
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: VolunteerRegPalette.accentTeal,
                        border: Border.all(color: Colors.white, width: 2.5),
                      ),
                    ),
                  ),
                ),
              )
            else
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.location_off_outlined,
                  size: 20,
                  color: VolunteerRegPalette.mutedSlate,
                ),
              ),
            if (showSimulatedBadge || showSimulatedArrival)
              Positioned(
                left: 10,
                bottom: 8,
                child: Container(
                  key: const Key('volunteer_donor_pickup_simulated_map_badge'),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFFD8A8)),
                  ),
                  child: Text(
                    showSimulatedArrival
                        ? l10n.simulatedArrivalNotice
                        : l10n.simulatedMapPreviewBadge,
                    style: l10n.applyStyle(
                      const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFC05621),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDonorInfoCard(
    VolunteerRegistrationL10n l10n, {
    required String donorName,
    required String donorPhone,
  }) {
    final displayDonorName = donorName.isNotEmpty
        ? donorName
        : (_task.protectedPickupAddress ?? _task.generalArea);
    return Container(
      key: const Key('volunteer_donor_pickup_donor_card'),
      padding: const EdgeInsets.all(14),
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
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: const Color(0xFFE5F6F4),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.person_outline_rounded,
              color: VolunteerRegPalette.accentTeal,
              size: 23,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.donorSectionEyebrow,
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.7,
                      color: VolunteerRegPalette.stepMuted,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  displayDonorName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: VolunteerRegPalette.navy,
                    ),
                  ),
                ),
                if (donorPhone.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    donorPhone,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: VolunteerRegPalette.mutedSlate,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                if (donorName.isNotEmpty &&
                    (_task.protectedPickupAddress ?? '').trim().isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 1.5),
                        child: Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: VolunteerRegPalette.accentTeal,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          _task.protectedPickupAddress!.trim(),
                          maxLines: 2,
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
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          OutlinedButton.icon(
            key: const Key('volunteer_donor_pickup_call_button'),
            onPressed:
                donorPhone.isEmpty ? null : () => _handleCallDonor(donorPhone),
            style: OutlinedButton.styleFrom(
              foregroundColor: VolunteerRegPalette.accentTeal,
              side: const BorderSide(
                color: VolunteerRegPalette.accentTeal,
                width: 1.2,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
            icon: const Icon(Icons.phone_outlined, size: 17),
            label: Text(
              l10n.callButtonLabel,
              style: l10n.applyStyle(
                const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCollectionInfoCard(
    VolunteerRegistrationL10n l10n, {
    required String collectValue,
    required String pickupWindowValue,
    required String deliverToValue,
  }) {
    return Container(
      key: const Key('volunteer_donor_pickup_collection_card'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
          _buildInfoRow(
            l10n,
            label: l10n.collectFieldLabel,
            value: collectValue,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 11),
            child: Divider(height: 1, color: VolunteerRegPalette.cardBorder),
          ),
          _buildInfoRow(
            l10n,
            label: l10n.pickupWindowFieldLabel,
            value: pickupWindowValue,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 11),
            child: Divider(height: 1, color: VolunteerRegPalette.cardBorder),
          ),
          _buildInfoRow(
            l10n,
            label: l10n.thenDeliverToFieldLabel,
            value: deliverToValue,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(
    VolunteerRegistrationL10n l10n, {
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 4,
          child: Text(
            label,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 13,
                color: VolunteerRegPalette.mutedSlate,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 6,
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: VolunteerRegPalette.navy,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Shared 4-step pickup workflow progress bar:
/// Accepted -> Arrived -> Verified -> Collected.
class VolunteerPickupProgressBar extends StatelessWidget {
  final VolunteerRegistrationL10n l10n;
  final VolunteerPickupStage activeStage;
  final bool allCompleted;

  const VolunteerPickupProgressBar({
    super.key,
    required this.l10n,
    required this.activeStage,
    this.allCompleted = false,
  });

  @override
  Widget build(BuildContext context) {
    const stages = VolunteerPickupStage.values;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < stages.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: _ProgressStageSegment(
              label: l10n.pickupStageLabel(stages[i]),
              l10n: l10n,
              isActive: !allCompleted && stages[i] == activeStage,
              isCompleted: allCompleted || stages[i].index < activeStage.index,
            ),
          ),
        ],
      ],
    );
  }
}

class _ProgressStageSegment extends StatelessWidget {
  final String label;
  final VolunteerRegistrationL10n l10n;
  final bool isActive;
  final bool isCompleted;

  const _ProgressStageSegment({
    required this.label,
    required this.l10n,
    required this.isActive,
    required this.isCompleted,
  });

  @override
  Widget build(BuildContext context) {
    final highlightedBar = isActive || isCompleted;
    final textColor = isActive
        ? VolunteerRegPalette.accentTeal
        : (isCompleted
            ? VolunteerRegPalette.navy
            : VolunteerRegPalette.stepMuted);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 4,
          decoration: BoxDecoration(
            color: highlightedBar
                ? VolunteerRegPalette.accentTeal
                : const Color(0xFFDDE5EC),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            label,
            maxLines: 1,
            softWrap: false,
            style: l10n.applyStyle(
              TextStyle(
                fontSize: 12,
                fontWeight: highlightedBar ? FontWeight.w700 : FontWeight.w500,
                color: textColor,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Reusable notification bell button for Volunteer sub-screens.
class VolunteerHeaderNotificationBell extends StatelessWidget {
  final Key? buttonKey;
  final int unreadCount;
  final String tooltip;
  final VoidCallback onTap;

  const VolunteerHeaderNotificationBell({
    super.key,
    this.buttonKey,
    required this.unreadCount,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      child: InkWell(
        key: buttonKey,
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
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
              if (unreadCount > 0)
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
                      unreadCount > 99 ? '99+' : '$unreadCount',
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
}

class _PickupMapPreviewPainter extends CustomPainter {
  const _PickupMapPreviewPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = const Color(0xFFE6F3EE);
    canvas.drawRect(Offset.zero & size, bgPaint);

    final waterPaint = Paint()..color = const Color(0xFFCEE8EE);
    final path = Path()
      ..moveTo(0, size.height * 0.72)
      ..quadraticBezierTo(
        size.width * 0.45,
        size.height * 0.50,
        size.width,
        size.height * 0.80,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, waterPaint);

    final roadPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.88)
      ..strokeWidth = 4.5
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(0, size.height * 0.44),
      Offset(size.width * 0.82, 0),
      roadPaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.34, 0),
      Offset(size.width * 0.48, size.height),
      roadPaint,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.28),
      Offset(size.width, size.height * 0.48),
      roadPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
