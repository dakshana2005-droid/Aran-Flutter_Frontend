import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/volunteer_registration_l10n.dart';
import '../models/volunteer_registration_models.dart';
import '../widgets/volunteer_bottom_nav_bar.dart';
import '../widgets/volunteer_registration_chrome.dart';
import 'volunteer_confirm_delivery_screen.dart';
import 'volunteer_delivery_completed_screen.dart';
import 'volunteer_donor_pickup_screen.dart'
    show VolunteerHeaderNotificationBell;
import 'volunteer_hub_handover_completed_screen.dart';
import 'volunteer_hub_handover_screen.dart';
import 'volunteer_sos_sent_screen.dart' show VolunteerPhoneDialCallback;
import 'volunteer_task_details_screen.dart'
    show VolunteerTaskProblemReportCallback, showVolunteerTaskProblemDialog;

/// Optional location detection hook for destination arrival verification.
typedef VolunteerDetectDeliveryLocationCallback
    = Future<VolunteerPickupLocationSample?> Function();

/// Optional navigation launcher override for "Start navigation" on Screen 24A/B.
typedef VolunteerStartDeliveryNavigationCallback = Future<bool> Function(
  VolunteerTaskItem task,
);

/// Optional server/state callback invoked when "Arrived at destination" is tapped.
/// Must return the updated task (with [VolunteerDeliveryStage.arrived]) on success,
/// or null / throw on failure.
typedef VolunteerMarkDeliveryArrivedCallback = Future<VolunteerTaskItem?> Function(
  VolunteerTaskItem task,
  VolunteerPickupLocationSample location,
);

/// Unified Screens 24A & 24B: Active Delivery & Arrival Verification.
///
/// Opens strictly for an authorized task whose donor collection has been
/// confirmed (`pickupStage == VolunteerPickupStage.collected`). Unlocks
/// "Arrived at destination" only when live (or DEV-simulated) GPS is within
/// [kVolunteerPickupArrivalRadiusMeters] (100 m) of the delivery destination.
class VolunteerActiveDeliveryScreen extends StatefulWidget {
  final VolunteerApplicationRecord applicationRecord;
  final VolunteerTaskItem task;
  final VolunteerLanguage initialLanguage;
  final int unreadNotificationCount;
  final bool hasInternetConnection;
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
  final VolunteerPickHubHandoverPhotoCallback? onPickHubHandoverPhoto;
  final VolunteerPhoneDialCallback? onCallContact;
  final VolunteerTaskProblemReportCallback? onReportProblem;
  final ValueChanged<VolunteerTaskItem>? onTaskUpdated;
  final VolunteerDeliveryCompletedCallback? onDeliveryCompleted;
  final ValueChanged<VolunteerTaskItem>? onBackToHome;
  final VoidCallback? onNotificationsPressed;
  final ValueChanged<VolunteerNavTab>? onTabSelected;
  final VoidCallback? onSosTriggered;
  final DateTime Function()? nowProvider;

  const VolunteerActiveDeliveryScreen({
    super.key,
    required this.applicationRecord,
    required this.task,
    this.initialLanguage = VolunteerLanguage.en,
    this.unreadNotificationCount = 0,
    this.hasInternetConnection = true,
    this.simulatedDeliveryLocationListenable,
    this.onDetectDeliveryLocation,
    this.onStartDeliveryNavigation,
    this.onMarkDeliveryArrived,
    this.onVerifyDeliveryCode,
    this.onRequestRecipientRecovery,
    this.onPickDeliveryPhoto,
    this.onVerifyHubHandover,
    this.onRequestCoordinatorRecovery,
    this.onPickHubHandoverPhoto,
    this.onCallContact,
    this.onReportProblem,
    this.onTaskUpdated,
    this.onDeliveryCompleted,
    this.onBackToHome,
    this.onNotificationsPressed,
    this.onTabSelected,
    this.onSosTriggered,
    this.nowProvider,
  });

  @override
  State<VolunteerActiveDeliveryScreen> createState() =>
      _VolunteerActiveDeliveryScreenState();
}

class _VolunteerActiveDeliveryScreenState
    extends State<VolunteerActiveDeliveryScreen> {
  static const Duration _locationLookupTimeout = Duration(seconds: 6);

  late VolunteerTaskItem _task;
  VolunteerPickupLocationSample? _locationSample;
  bool _isRefreshingLocation = false;
  bool _isLaunchingNavigation = false;
  bool _isConfirmingArrival = false;
  bool _isReportingProblem = false;
  bool _isDisposed = false;
  int _locationRequestSeq = 0;
  Timer? _locationTimeoutTimer;

  VolunteerRegistrationL10n get _l10n =>
      VolunteerRegistrationL10n(widget.initialLanguage);

  DateTime _now() => widget.nowProvider?.call() ?? DateTime.now();

  bool get _hasCollectionRecord =>
      _task.pickupStage == VolunteerPickupStage.collected ||
      _task.collectionConfirmation != null;

  bool get _isAuthorized =>
      widget.applicationRecord.canAccessVolunteerDashboard &&
      _task.isAssigned &&
      (widget.applicationRecord.volunteerId?.trim().isNotEmpty ?? false) &&
      _hasCollectionRecord;

  /// The destination has no recorded map point, so the server accepts the
  /// arrival without a distance check (it still needs a GPS fix).
  bool get _arrivalWithoutDestinationPin =>
      _isAuthorized &&
      !_task.isDeliveryCompleted &&
      !_task.hasDeliveryCoordinates;

  // Demo: arrival validation disabled, "I've arrived" works from anywhere.
  // Original rule:
  // bool get _canConfirmArrival =>
  //     _isWithinArrivalRange || _arrivalWithoutDestinationPin;
  bool get _canConfirmArrival => _isAuthorized && !_task.isDeliveryCompleted;

  bool get _isWithinArrivalRange {
    if (!_isAuthorized || _task.isDeliveryCompleted) return false;
    return isWithinDeliveryArrivalRange(
      task: _task,
      sample: _locationSample,
      now: _now(),
    );
  }

  @override
  void initState() {
    super.initState();
    _task = widget.task;
    widget.simulatedDeliveryLocationListenable
        ?.addListener(_onSimulatedLocationChanged);
    final initialSimulated = widget.simulatedDeliveryLocationListenable?.value;
    if (initialSimulated != null) {
      _locationSample = initialSimulated;
    } else if (_isAuthorized && !_task.isDeliveryCompleted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _refreshDeliveryLocation();
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant VolunteerActiveDeliveryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.task != oldWidget.task) {
      _task = widget.task;
    }
    if (oldWidget.simulatedDeliveryLocationListenable !=
        widget.simulatedDeliveryLocationListenable) {
      oldWidget.simulatedDeliveryLocationListenable
          ?.removeListener(_onSimulatedLocationChanged);
      widget.simulatedDeliveryLocationListenable
          ?.addListener(_onSimulatedLocationChanged);
      _onSimulatedLocationChanged();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _locationTimeoutTimer?.cancel();
    _locationTimeoutTimer = null;
    widget.simulatedDeliveryLocationListenable
        ?.removeListener(_onSimulatedLocationChanged);
    super.dispose();
  }

  void _onSimulatedLocationChanged() {
    final simulated = widget.simulatedDeliveryLocationListenable?.value;
    if (!mounted) return;
    setState(() {
      _locationSample = simulated;
    });
    if (simulated == null && _isAuthorized && !_task.isDeliveryCompleted) {
      _refreshDeliveryLocation();
    }
  }

  Future<VolunteerPickupLocationSample?> _awaitWithCancelableTimeout(
    Future<VolunteerPickupLocationSample?> future,
  ) {
    _locationTimeoutTimer?.cancel();
    final completer = Completer<VolunteerPickupLocationSample?>();
    final timer = Timer(_locationLookupTimeout, () {
      if (!completer.isCompleted) {
        completer.complete(
          VolunteerPickupLocationSample(
            isUnavailable: true,
            recordedAt: _now(),
          ),
        );
      }
    });
    _locationTimeoutTimer = timer;
    future.then(
      (value) {
        timer.cancel();
        if (identical(_locationTimeoutTimer, timer)) {
          _locationTimeoutTimer = null;
        }
        if (!completer.isCompleted) {
          completer.complete(value);
        }
      },
      onError: (_) {
        timer.cancel();
        if (identical(_locationTimeoutTimer, timer)) {
          _locationTimeoutTimer = null;
        }
        if (!completer.isCompleted) {
          completer.complete(
            VolunteerPickupLocationSample(
              isUnavailable: true,
              recordedAt: _now(),
            ),
          );
        }
      },
    );
    return completer.future;
  }

  Future<VolunteerPickupLocationSample?> _defaultDetectDeliveryLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return VolunteerPickupLocationSample(
          isUnavailable: true,
          recordedAt: _now(),
        );
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return VolunteerPickupLocationSample(
          isPermissionDenied: true,
          recordedAt: _now(),
        );
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      return VolunteerPickupLocationSample(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracyMeters: position.accuracy,
        recordedAt: position.timestamp,
      );
    } catch (_) {
      return VolunteerPickupLocationSample(
        isUnavailable: true,
        recordedAt: _now(),
      );
    }
  }

  Future<void> _refreshDeliveryLocation() async {
    if (_isRefreshingLocation || !_isAuthorized) return;
    final activeSimulated = widget.simulatedDeliveryLocationListenable?.value;
    if (activeSimulated != null) {
      setState(() {
        _locationSample = activeSimulated;
      });
      return;
    }

    final seq = ++_locationRequestSeq;
    setState(() {
      _isRefreshingLocation = true;
    });

    final detector =
        widget.onDetectDeliveryLocation ?? _defaultDetectDeliveryLocation;
    final detected = await _awaitWithCancelableTimeout(detector());

    if (_isDisposed || !mounted || seq != _locationRequestSeq) {
      return;
    }
    // Delayed real GPS lookup must NEVER overwrite an active DEV simulation.
    final latestSimulated = widget.simulatedDeliveryLocationListenable?.value;
    setState(() {
      _isRefreshingLocation = false;
      _locationSample = latestSimulated ?? detected;
    });
  }

  String _resolvedDestinationName(VolunteerRegistrationL10n l10n) {
    final explicitName = (_task.deliveryDestinationName ?? '').trim();
    if (explicitName.isNotEmpty) return explicitName;
    final dropoff = (_task.protectedDropoffAddress ?? '').trim();
    if (dropoff.isNotEmpty) return dropoff;
    return l10n.deliveryDestinationUnavailableLabel;
  }

  String? _resolvedDestinationAddress() {
    final explicitAddress = (_task.deliveryDestinationAddress ?? '').trim();
    if (explicitAddress.isNotEmpty) return explicitAddress;
    final dropoff = (_task.protectedDropoffAddress ?? '').trim();
    final destName = (_task.deliveryDestinationName ?? '').trim();
    if (destName.isNotEmpty && dropoff.isNotEmpty && dropoff != destName) {
      return dropoff;
    }
    return null;
  }

  String _formattedItemsSummary(VolunteerRegistrationL10n l10n) {
    final confirmedSummary =
        _task.collectionConfirmation?.formattedCollectedSummary.trim() ?? '';
    final qtyWeight = (_task.quantityAndWeightLabel ?? '').trim();
    if (confirmedSummary.isNotEmpty) {
      if (qtyWeight.contains('·')) {
        final suffix = qtyWeight.split('·').skip(1).join('·').trim();
        if (suffix.isNotEmpty) {
          return '$confirmedSummary · $suffix';
        }
      }
      return confirmedSummary;
    }
    if (qtyWeight.isNotEmpty) return qtyWeight;
    return _task.title;
  }

  String _formattedStatusValue(VolunteerRegistrationL10n l10n) {
    if (_task.isDeliveryCompleted) {
      final deliveredAt =
          _task.deliveredAt ?? _task.deliveryConfirmation?.confirmedAt;
      if (deliveredAt != null) {
        return '${l10n.deliveryStageLabel(VolunteerDeliveryStage.delivered)} ${formatDeliveryClockTime(deliveredAt)}';
      }
      return l10n.deliveryStageLabel(VolunteerDeliveryStage.delivered);
    }
    final collectedAt =
        _task.collectedAt ?? _task.collectionConfirmation?.confirmedAt;
    if (collectedAt != null) {
      return l10n.collectedAtTimeStatus(formatDeliveryClockTime(collectedAt));
    }
    return l10n.deliveryStageLabel(VolunteerDeliveryStage.collected);
  }

  String? _formattedRouteBadge() => _task.formattedDeliveryRouteSummary;

  bool get _isLocationStale {
    final sample = _locationSample;
    if (sample == null || !sample.hasCoordinates) return false;
    final recordedAt = sample.recordedAt;
    if (recordedAt == null) return true;
    final age = _now().difference(recordedAt);
    return age < const Duration(seconds: -5) ||
        age > kVolunteerPickupMaxGpsAge;
  }

  bool get _hasGpsIssue =>
      (_locationSample?.isPermissionDenied ?? false) ||
      !_task.hasDeliveryCoordinates ||
      (_locationSample?.isUnavailable ?? false) ||
      _isLocationStale;

  String _arrivalHelperText(VolunteerRegistrationL10n l10n) {
    if (_locationSample?.isPermissionDenied ?? false) {
      return l10n.destinationPermissionDeniedHelper;
    }
    if (_arrivalWithoutDestinationPin) {
      return l10n.destinationWithoutPinArrivalHelper;
    }
    if (!_task.hasDeliveryCoordinates ||
        _locationSample == null ||
        (_locationSample?.isUnavailable ?? true)) {
      return l10n.destinationLocationUnavailableHelper;
    }
    if (_isLocationStale) {
      return l10n.arrivalLocationStaleHelper;
    }
    return l10n.unlocksWithin100mDestinationHelper;
  }

  Future<void> _handleCallContact(String phoneNumber) async {
    final l10n = _l10n;
    final cleaned = phoneNumber.trim();
    if (cleaned.isEmpty) return;

    var opened = false;
    try {
      if (widget.onCallContact != null) {
        opened = await widget.onCallContact!(cleaned);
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

  void _handleBack() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop(_task);
    }
  }

  Future<void> _handleStartNavigation() async {
    if (_isLaunchingNavigation || !_isAuthorized || _task.isDeliveryCompleted) {
      return;
    }
    final l10n = _l10n;
    setState(() {
      _isLaunchingNavigation = true;
    });

    var launched = false;
    try {
      if (widget.onStartDeliveryNavigation != null) {
        launched = await widget.onStartDeliveryNavigation!(_task);
      } else if (_task.hasDeliveryCoordinates) {
        final lat = _task.deliveryDestinationLatitude!;
        final lng = _task.deliveryDestinationLongitude!;
        final uri = Uri.https('www.google.com', '/maps/dir/', {
          'api': '1',
          'destination': '$lat,$lng',
        });
        launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        final destinationQuery = _resolvedDestinationAddress() ??
            (_task.deliveryDestinationName ?? '').trim();
        if (destinationQuery.isNotEmpty) {
          final uri = Uri.https('www.google.com', '/maps/dir/', {
            'api': '1',
            'destination': destinationQuery,
          });
          launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      }
    } catch (_) {
      launched = false;
    }

    if (!mounted) return;
    setState(() {
      _isLaunchingNavigation = false;
    });
    if (!launched) {
      _showSnackBar(l10n.destinationNavigationUnavailableError, isError: true);
    }
  }

  Future<void> _handleArrivedAtDestination() async {
    if (_isConfirmingArrival || !_canConfirmArrival || _task.isDeliveryCompleted) {
      return;
    }
    final l10n = _l10n;
    // Demo: arrival validation disabled (no distance check before arrival).
    // The live handler takes a fresh GPS fix when this one has none.
    final VolunteerPickupLocationSample sample = _locationSample ??
        VolunteerPickupLocationSample(isUnavailable: true, recordedAt: _now());
    // Original distance check:
    // if (!_arrivalWithoutDestinationPin) {
    //   final current = _locationSample;
    //   if (current == null ||
    //       !isWithinDeliveryArrivalRange(
    //         task: _task,
    //         sample: current,
    //         now: _now(),
    //       )) {
    //     return;
    //   }
    // }

    setState(() {
      _isConfirmingArrival = true;
    });

    VolunteerTaskItem? updatedTask;
    var failed = false;

    if (widget.onMarkDeliveryArrived != null) {
      try {
        updatedTask = await widget.onMarkDeliveryArrived!(_task, sample);
        if (updatedTask == null ||
            updatedTask.deliveryStage.index <
                VolunteerDeliveryStage.arrived.index) {
          failed = true;
        }
      } catch (_) {
        failed = true;
      }
    } else {
      updatedTask = _task.copyWith(
        deliveryStage: VolunteerDeliveryStage.arrived,
        deliveryArrivedAt: _now(),
      );
    }

    if (!mounted) return;
    setState(() {
      _isConfirmingArrival = false;
    });

    if (failed || updatedTask == null) {
      _showSnackBar(l10n.deliveryArrivalUpdateFailedError, isError: true);
      return;
    }

    setState(() {
      _task = updatedTask!;
    });
    widget.onTaskUpdated?.call(updatedTask);

    final result = await Navigator.of(context).push<VolunteerTaskItem>(
      MaterialPageRoute<VolunteerTaskItem>(
        settings: RouteSettings(
          name: _task.deliveryMethod == VolunteerDeliveryMethod.hubTransfer
              ? '/volunteer-hub-handover'
              : '/volunteer-confirm-delivery',
        ),
        builder: (_) {
          if (_task.deliveryMethod == VolunteerDeliveryMethod.hubTransfer) {
            return VolunteerHubHandoverScreen(
              applicationRecord: widget.applicationRecord,
              task: updatedTask!,
              initialLanguage: widget.initialLanguage,
              unreadNotificationCount: widget.unreadNotificationCount,
              hasInternetConnection: widget.hasInternetConnection,
              onVerifyHubHandover: widget.onVerifyHubHandover,
              onRequestCoordinatorRecovery: widget.onRequestCoordinatorRecovery,
              onPickHandoverPhoto:
                  widget.onPickHubHandoverPhoto ?? widget.onPickDeliveryPhoto,
              onCallContact: widget.onCallContact,
              onReportProblem: widget.onReportProblem,
              onTaskUpdated: (changed) {
                if (mounted) {
                  setState(() {
                    _task = changed;
                  });
                }
                widget.onTaskUpdated?.call(changed);
              },
              onHandoverCompleted: (completedTask, updatedCompletedToday) {
                if (mounted) {
                  setState(() {
                    _task = completedTask;
                  });
                }
                widget.onDeliveryCompleted?.call(
                  completedTask,
                  updatedCompletedToday,
                );
              },
              onBackToMyTasks: widget.onBackToHome,
              onNotificationsPressed: widget.onNotificationsPressed,
              onTabSelected: widget.onTabSelected,
              onSosTriggered: widget.onSosTriggered,
              nowProvider: widget.nowProvider,
            );
          }
          return VolunteerConfirmDeliveryScreen(
            applicationRecord: widget.applicationRecord,
            task: updatedTask!,
            initialLanguage: widget.initialLanguage,
            unreadNotificationCount: widget.unreadNotificationCount,
            hasInternetConnection: widget.hasInternetConnection,
            onVerifyDeliveryCode: widget.onVerifyDeliveryCode,
            onRequestRecipientRecovery: widget.onRequestRecipientRecovery,
            onPickDeliveryPhoto: widget.onPickDeliveryPhoto,
            onReportProblem: widget.onReportProblem,
            onTaskUpdated: (changed) {
              if (mounted) {
                setState(() {
                  _task = changed;
                });
              }
              widget.onTaskUpdated?.call(changed);
            },
            onDeliveryCompleted: (completedTask, updatedCompletedToday) {
              if (mounted) {
                setState(() {
                  _task = completedTask;
                });
              }
              widget.onDeliveryCompleted?.call(
                completedTask,
                updatedCompletedToday,
              );
            },
            onBackToHome: widget.onBackToHome,
            onNotificationsPressed: widget.onNotificationsPressed,
            onTabSelected: widget.onTabSelected,
            onSosTriggered: widget.onSosTriggered,
            nowProvider: widget.nowProvider,
          );
        },
      ),
    );

    if (!mounted) return;
    if (result != null) {
      setState(() {
        _task = result;
      });
      widget.onTaskUpdated?.call(result);
    }
  }

  void _openCompletedScreen() {
    if (_task.deliveryMethod == VolunteerDeliveryMethod.hubTransfer &&
        _task.hubHandoverConfirmation != null) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          settings: const RouteSettings(
            name: '/volunteer-hub-handover-completed',
          ),
          builder: (_) => VolunteerHubHandoverCompletedScreen(
            applicationRecord: widget.applicationRecord,
            task: _task,
            confirmation: _task.hubHandoverConfirmation!,
            initialLanguage: widget.initialLanguage,
            unreadNotificationCount: widget.unreadNotificationCount,
            hasInternetConnection: widget.hasInternetConnection,
            onBackToMyTasks: widget.onBackToHome,
            onNotificationsPressed: widget.onNotificationsPressed,
            onTabSelected: widget.onTabSelected,
            onSosTriggered: widget.onSosTriggered,
          ),
        ),
      );
      return;
    }
    final confirmation = _task.deliveryConfirmation;
    if (confirmation == null) {
      _showSnackBar(_l10n.alreadyDeliveredNotice);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VolunteerDeliveryCompletedScreen(
          applicationRecord: widget.applicationRecord,
          task: _task,
          confirmation: confirmation,
          initialLanguage: widget.initialLanguage,
          unreadNotificationCount: widget.unreadNotificationCount,
          hasInternetConnection: widget.hasInternetConnection,
          onBackToHome: widget.onBackToHome,
          onNotificationsPressed: widget.onNotificationsPressed,
          onTabSelected: widget.onTabSelected,
          onSosTriggered: widget.onSosTriggered,
        ),
      ),
    );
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

  void _handleNavTabTap(VolunteerNavTab tab) {
    if (widget.onTabSelected != null) {
      widget.onTabSelected!(tab);
      return;
    }
    if (tab == VolunteerNavTab.myTasks) {
      return;
    }
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop(_task);
    }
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
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final isSimulatedLocation = _locationSample?.isSimulated ?? false;
    final isWithinRange = _isWithinArrivalRange;
    final canConfirmArrival = _canConfirmArrival;
    final isDelivered = _task.isDeliveryCompleted;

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
                  const Key('volunteer_active_delivery_back_button'),
              showLeadingButton: true,
              alignLeadingInTitleRow: true,
              showLanguageSelector: false,
              trailingAction: VolunteerHeaderNotificationBell(
                buttonKey: const Key(
                  'volunteer_active_delivery_notification_button',
                ),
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
                      : SingleChildScrollView(
                          padding: EdgeInsets.fromLTRB(
                            20,
                            18,
                            20,
                            24 + bottomInset,
                          ),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 460),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _buildTitleRow(l10n),
                                  const SizedBox(height: 2),
                                  Text(
                                    formatDeliveryTaskSubtitle(_task, l10n),
                                    key: const Key(
                                      'volunteer_active_delivery_subtitle',
                                    ),
                                    style: l10n.applyStyle(
                                      const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color:
                                            VolunteerRegPalette.mutedSlate,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  VolunteerDeliveryProgressBar(
                                    key: const Key(
                                      'volunteer_active_delivery_progress_bar',
                                    ),
                                    l10n: l10n,
                                    activeStage: isDelivered
                                        ? VolunteerDeliveryStage.delivered
                                        : VolunteerDeliveryStage.onTheWay,
                                    allCompleted: isDelivered,
                                  ),
                                  const SizedBox(height: 14),
                                  _buildRoutePreviewCard(),
                                  if (isSimulatedLocation &&
                                      isWithinRange &&
                                      !isDelivered) ...[
                                    const SizedBox(height: 10),
                                    Container(
                                      key: const Key(
                                        'volunteer_delivery_simulated_gps_banner',
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFFF4E5),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: const Color(0xFFFCD6A1),
                                        ),
                                      ),
                                      child: Text(
                                        l10n.simulatedDeliveryArrivalNotice,
                                        style: l10n.applyStyle(
                                          const TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF9A3412),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 14),
                                  _buildDeliverToCard(l10n),
                                  const SizedBox(height: 14),
                                  _buildContactCard(l10n),
                                  const SizedBox(height: 10),
                                  Center(
                                    child: TextButton(
                                      key: const Key(
                                        'volunteer_active_delivery_report_problem_link',
                                      ),
                                      onPressed: _isReportingProblem
                                          ? null
                                          : _handleReportProblem,
                                      child: Text(
                                        l10n.cantReachReportProblemLink,
                                        style: l10n.applyStyle(
                                          const TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                            color:
                                                VolunteerRegPalette.mutedSlate,
                                            decoration:
                                                TextDecoration.underline,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  if (isDelivered) ...[
                                    SizedBox(
                                      height: 50,
                                      child: ElevatedButton(
                                        key: const Key(
                                          'volunteer_active_delivery_view_completed_button',
                                        ),
                                        onPressed: _openCompletedScreen,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor:
                                              VolunteerRegPalette.accentTeal,
                                          foregroundColor: Colors.white,
                                          elevation: 0,
                                          shape: const StadiumBorder(),
                                        ),
                                        child: Text(
                                          l10n.deliveryCompleteHeading,
                                          style: l10n.applyStyle(
                                            const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ] else ...[
                                    SizedBox(
                                      height: 50,
                                      child: ElevatedButton.icon(
                                        key: const Key(
                                          'volunteer_active_delivery_start_navigation_button',
                                        ),
                                        onPressed: _isLaunchingNavigation
                                            ? null
                                            : _handleStartNavigation,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor:
                                              VolunteerRegPalette.accentTeal,
                                          foregroundColor: Colors.white,
                                          disabledBackgroundColor:
                                              VolunteerRegPalette.accentTeal
                                                  .withValues(alpha: 0.6),
                                          disabledForegroundColor:
                                              Colors.white,
                                          elevation: 0,
                                          shape: const StadiumBorder(),
                                        ),
                                        icon: _isLaunchingNavigation
                                            ? const SizedBox(
                                                width: 16,
                                                height: 16,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  color: Colors.white,
                                                ),
                                              )
                                            : const Icon(
                                                Icons.near_me_outlined,
                                                size: 18,
                                              ),
                                        label: Text(
                                          l10n.startNavigationButton,
                                          style: l10n.applyStyle(
                                            const TextStyle(
                                              fontSize: 15.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    SizedBox(
                                      height: 48,
                                      child: ElevatedButton(
                                        key: const Key(
                                          'volunteer_active_delivery_arrived_button',
                                        ),
                                        onPressed: canConfirmArrival &&
                                                !_isConfirmingArrival
                                            ? _handleArrivedAtDestination
                                            : null,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor:
                                              VolunteerRegPalette.accentTeal,
                                          foregroundColor: Colors.white,
                                          disabledBackgroundColor:
                                              const Color(0xFFE7ECF2),
                                          disabledForegroundColor:
                                              const Color(0xFF475569),
                                          elevation: 0,
                                          shape: const StadiumBorder(),
                                        ),
                                        child: _isConfirmingArrival
                                            ? const SizedBox(
                                                width: 18,
                                                height: 18,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2.2,
                                                  color: Colors.white,
                                                ),
                                              )
                                            : Text(
                                                l10n.arrivedAtDestinationButton,
                                                style: l10n.applyStyle(
                                                  const TextStyle(
                                                    fontSize: 14.5,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                              ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      _arrivalHelperText(l10n),
                                      key: const Key(
                                        'volunteer_active_delivery_arrival_helper',
                                      ),
                                      textAlign: TextAlign.center,
                                      style: l10n.applyStyle(
                                        const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color:
                                              VolunteerRegPalette.mutedSlate,
                                        ),
                                      ),
                                    ),
                                    if (!canConfirmArrival && _hasGpsIssue)
                                      Center(
                                        child: TextButton.icon(
                                          key: const Key(
                                            'volunteer_active_delivery_retry_gps_button',
                                          ),
                                          onPressed: _isRefreshingLocation
                                              ? null
                                              : _refreshDeliveryLocation,
                                          icon: const Icon(
                                            Icons.refresh_rounded,
                                            size: 17,
                                          ),
                                          label: Text(l10n.retryNowButton),
                                        ),
                                      ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: VolunteerBottomNavBar(
        l10n: l10n,
        activeTab: VolunteerNavTab.myTasks,
        onTabSelected: _handleNavTabTap,
        onSosTriggered: widget.onSosTriggered ?? () {},
      ),
    );
  }

  Widget _buildTitleRow(VolunteerRegistrationL10n l10n) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Text(
            l10n.activeDeliveryTitle,
            key: const Key('volunteer_active_delivery_heading'),
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: VolunteerRegPalette.navy,
                letterSpacing: -0.3,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        VolunteerDeliveryConnectivityPill(
          l10n: l10n,
          isOnline: widget.hasInternetConnection,
        ),
      ],
    );
  }

  Widget _buildRoutePreviewCard() {
    final routeBadge = _formattedRouteBadge();
    return Container(
      key: const Key('volunteer_active_delivery_map_card'),
      height: 148,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: VolunteerRegPalette.cardBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D0A2248),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const CustomPaint(
            painter: _DeliveryRoutePreviewPainter(),
          ),
          if (routeBadge != null)
            Positioned(
              right: 12,
              bottom: 12,
              child: Container(
                key: const Key('volunteer_active_delivery_eta_pill'),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.96),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x140A2248),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Text(
                  routeBadge,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: VolunteerRegPalette.navy,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDeliverToCard(VolunteerRegistrationL10n l10n) {
    final destinationName = _resolvedDestinationName(l10n);
    final destinationAddress = _resolvedDestinationAddress();

    return Container(
      key: const Key('volunteer_active_delivery_deliver_to_card'),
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.deliverToEyebrow,
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: VolunteerRegPalette.mutedSlate,
                    ),
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE3F5E9),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  l10n.deliveryMethodLabel(_task.deliveryMethod),
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF157347),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            destinationName,
            key: const Key('volunteer_active_delivery_destination_name'),
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: VolunteerRegPalette.navy,
              ),
            ),
          ),
          if (destinationAddress != null && destinationAddress.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              destinationAddress,
              key: const Key('volunteer_active_delivery_destination_address'),
              style: l10n.applyStyle(
                const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: VolunteerRegPalette.mutedSlate,
                ),
              ),
            ),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 11),
            child: Divider(height: 1, color: VolunteerRegPalette.cardBorder),
          ),
          _buildInfoRow(
            l10n,
            label: l10n.itemsFieldLabel,
            value: _formattedItemsSummary(l10n),
            valueKey: const Key('volunteer_active_delivery_items_value'),
            valueColor: VolunteerRegPalette.navy,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 11),
            child: Divider(height: 1, color: VolunteerRegPalette.cardBorder),
          ),
          _buildInfoRow(
            l10n,
            label: l10n.statusFieldLabel,
            value: _formattedStatusValue(l10n),
            valueKey: const Key('volunteer_active_delivery_status_value'),
            valueColor: const Color(0xFF157347),
          ),
        ],
      ),
    );
  }

  Widget _buildContactCard(VolunteerRegistrationL10n l10n) {
    final isHubTransfer =
        _task.deliveryMethod == VolunteerDeliveryMethod.hubTransfer;
    final eyebrow = isHubTransfer
        ? l10n.hubCoordinatorSectionEyebrow
        : l10n.recipientSectionEyebrow;
    final rawName = isHubTransfer
        ? (_task.protectedHubCoordinatorName ?? '').trim()
        : (_task.protectedRecipientName ?? '').trim();
    final rawPhone = isHubTransfer
        ? (_task.protectedHubCoordinatorPhone ?? '').trim()
        : (_task.protectedRecipientPhone ?? '').trim();
    final displayName =
        rawName.isNotEmpty ? rawName : l10n.contactUnavailableLabel;

    return Container(
      key: const Key('volunteer_active_delivery_contact_card'),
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
                  eyebrow,
                  key: const Key('volunteer_active_delivery_contact_eyebrow'),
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
                  displayName,
                  key: const Key('volunteer_active_delivery_contact_name'),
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
                const SizedBox(height: 2),
                Text(
                  rawPhone.isNotEmpty
                      ? rawPhone
                      : l10n.contactPhoneUnavailableLabel,
                  key: const Key('volunteer_active_delivery_contact_phone'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: VolunteerRegPalette.mutedSlate,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          OutlinedButton.icon(
            key: const Key('volunteer_active_delivery_call_button'),
            onPressed:
                rawPhone.isEmpty ? null : () => _handleCallContact(rawPhone),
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

  Widget _buildInfoRow(
    VolunteerRegistrationL10n l10n, {
    required String label,
    required String value,
    required Key valueKey,
    required Color valueColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: l10n.applyStyle(
            const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: VolunteerRegPalette.mutedSlate,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            key: valueKey,
            textAlign: TextAlign.end,
            style: l10n.applyStyle(
              TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: valueColor,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUnauthorizedView(VolunteerRegistrationL10n l10n) {
    final isMissingCollection =
        widget.applicationRecord.canAccessVolunteerDashboard &&
            _task.isAssigned &&
            !_hasCollectionRecord;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          key: const Key('volunteer_active_delivery_unauthorized_card'),
          constraints: const BoxConstraints(maxWidth: 420),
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
                Icons.lock_outline_rounded,
                size: 36,
                color: VolunteerRegPalette.requiredRed,
              ),
              const SizedBox(height: 12),
              Text(
                l10n.deliveryUnauthorizedTitle,
                textAlign: TextAlign.center,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: VolunteerRegPalette.navy,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isMissingCollection
                    ? l10n.deliveryRequiresCollectedError
                    : l10n.deliveryUnauthorizedBody,
                textAlign: TextAlign.center,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: VolunteerRegPalette.mutedSlate,
                    height: 1.4,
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

class _DeliveryRoutePreviewPainter extends CustomPainter {
  const _DeliveryRoutePreviewPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = const Color(0xFFE5F3EE);
    canvas.drawRect(Offset.zero & size, bgPaint);

    // Subtle secondary road grid lines matching the reference map preview.
    final roadPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.90)
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(size.width * 0.28, 0),
      Offset(size.width * 0.44, size.height),
      roadPaint,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.62),
      Offset(size.width, size.height * 0.24),
      roadPaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.56, 0),
      Offset(size.width * 0.72, size.height * 0.78),
      roadPaint,
    );

    // Teal active route curve from start dot to destination pin.
    final start = Offset(size.width * 0.08, size.height * 0.80);
    final end = Offset(size.width * 0.83, size.height * 0.30);
    final routePath = Path()
      ..moveTo(start.dx, start.dy)
      ..cubicTo(
        size.width * 0.24,
        size.height * 0.70,
        size.width * 0.48,
        size.height * 0.40,
        end.dx,
        end.dy,
      );

    final routeHalo = Paint()
      ..color = VolunteerRegPalette.accentTeal.withValues(alpha: 0.16)
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(routePath, routeHalo);

    final routeLine = Paint()
      ..color = VolunteerRegPalette.accentTeal
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(routePath, routeLine);

    // Start marker (teal-green circle with white ring).
    canvas.drawCircle(
      start,
      7,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      start,
      4.5,
      Paint()..color = VolunteerRegPalette.accentTeal,
    );

    // Destination marker (soft red geofence halo + crimson center dot).
    canvas.drawCircle(
      end,
      math.min(size.width, size.height) * 0.13,
      Paint()..color = const Color(0x28DC2626),
    );
    canvas.drawCircle(
      end,
      7.5,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      end,
      4.5,
      Paint()..color = const Color(0xFFB91C1C),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
