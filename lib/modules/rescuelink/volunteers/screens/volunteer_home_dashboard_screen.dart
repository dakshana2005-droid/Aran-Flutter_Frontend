import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../disaster_info/screens/disaster_updates_screen.dart';
import '../l10n/volunteer_registration_l10n.dart';
import '../models/volunteer_registration_models.dart';
import '../widgets/volunteer_availability_card.dart';
import '../widgets/volunteer_bottom_nav_bar.dart';
import '../widgets/volunteer_emergency_sos_popup.dart';
import '../widgets/volunteer_registration_chrome.dart';
import '../widgets/volunteer_sos_countdown_sheet.dart'
    show VolunteerSosPersistOfflineCallback, VolunteerSosSubmitCallback;
import 'volunteer_application_approved_screen.dart'
    show VolunteerRoleAuthorizationCheck;
import 'volunteer_active_delivery_screen.dart';
import 'volunteer_collection_confirmed_screen.dart'
    show VolunteerStartDeliveryCallback;
import 'volunteer_confirm_delivery_screen.dart';
import 'volunteer_donor_pickup_screen.dart';
import 'volunteer_hub_handover_screen.dart'
    show
        VolunteerRequestCoordinatorRecoveryCallback,
        VolunteerVerifyHubHandoverCallback;
import 'volunteer_incident_report_screen.dart';
import 'volunteer_live_map_screen.dart';
import 'volunteer_my_tasks_screen.dart';
import 'volunteer_notifications_screen.dart';
import 'volunteer_profile_screen.dart';
import 'volunteer_emergency_sos_screen.dart' show VolunteerSosGpsDetector;
import 'volunteer_offline_sos_screen.dart' show VolunteerSmsComposerCallback;
import 'volunteer_sos_sent_screen.dart';
import 'volunteer_task_details_screen.dart';
import 'volunteer_verify_pickup_screen.dart'
    show
        VolunteerRequestDonorCodeRecoveryCallback,
        VolunteerVerifyPickupCodeCallback;

/// Async callback to persist volunteer availability change (`true` = online,
/// `false` = offline) with backend/service confirmation.
typedef VolunteerAvailabilityChangeCallback = Future<bool> Function(
  bool goOnline,
);

/// Async callback to accept a nearby free humanitarian task after backend confirmation.
typedef VolunteerAcceptTaskCallback = Future<VolunteerTaskItem?> Function(
  VolunteerTaskItem task,
);

/// VOL-09: Volunteer Home Dashboard (supporting Screen 10 & Screen 11 availability).
///
/// Strictly gated behind [VolunteerApplicationRecord.canAccessVolunteerDashboard]
/// (approved application + verified Volunteer role). Does not expose hardcoded
/// alerts, completed counts, duration, coordinator visibility, live location
/// sharing claims, or unverified volunteer tasks in production state.
class VolunteerHomeDashboardScreen extends StatefulWidget {
  final VolunteerApplicationRecord applicationRecord;
  final VolunteerLanguage initialLanguage;
  final VolunteerDashboardState initialState;
  final VolunteerRoleAuthorizationCheck? onVerifyVolunteerRole;
  final VolunteerAvailabilityChangeCallback? onAvailabilityChangeRequested;
  final Future<bool> Function()? onRequestLiveLocationSharing;
  final VolunteerAcceptTaskCallback? onAcceptTask;
  final ValueChanged<VolunteerTaskItem>? onViewTask;
  final VoidCallback? onReportGroundIncident;

  /// The "Report Ground Incident" card is removed from the dashboard; tests
  /// of the existing incident flow can still show it.
  final bool showReportGroundIncident;
  final ValueChanged<VolunteerAlertSummary>? onAlertTap;
  final VoidCallback? onNotificationsPressed;
  final VoidCallback? onSosTriggered;
  final VolunteerSosGpsDetector? onDetectSosGpsLocation;
  final VolunteerSosSubmitCallback? onSubmitSos;
  final VolunteerSosPersistOfflineCallback? onPersistOfflineSos;
  final VolunteerPhoneDialCallback? onCallHotline;
  final VolunteerSosCancelCallback? onCancelSos;
  final VolunteerSmsComposerCallback? onSendSms;
  final String? verifiedSosSmsRecipient;
  final bool isCoordinatorNotifiedForSos;
  final bool isMatchingActiveForSos;
  final VolunteerTaskProblemReportCallback? onReportTaskProblem;
  final ValueChanged<VolunteerTaskItem>? onTaskAcceptedNavigate;
  final VolunteerPickupLocationDetector? onDetectPickupLocation;
  final ValueListenable<VolunteerPickupLocationSample?>?
      simulatedPickupLocationListenable;
  final VolunteerPickupNavigateCallback? onNavigateToPickup;
  final VolunteerPickupArrivedCallback? onMarkArrived;
  final VolunteerPhoneDialCallback? onCallDonor;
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
  final bool hasDurableOfflineSync;
  final Uint8List? volunteerPhotoBytes;
  final ValueChanged<VolunteerNavTab>? onTabSelected;
  final VoidCallback? onExitUnauthorized;
  final DateTime Function()? nowProvider;
  final VolunteerDetectIncidentLocationCallback? onDetectIncidentLocation;
  final VolunteerPickIncidentPhotoCallback? onPickIncidentPhoto;
  final VolunteerSubmitIncidentReportCallback? onSubmitIncidentReport;
  final VolunteerLiveMapSnapshot? liveMapSnapshot;
  final List<VolunteerTaskItem> completedTasks;
  final List<VolunteerCancelledTaskRecord> cancelledTasks;
  final VolunteerNotificationFeedState? notificationFeedState;
  final VolunteerProfileStats? profileStats;
  final int emergencyContactsCount;
  final VolunteerCheckModeSwitchCallback? onCheckModeSwitchEligibility;
  final VolunteerConfirmModeSwitchCallback? onConfirmSwitchToUser;
  final VoidCallback? onSwitchedToUserMode;
  final VolunteerMarkNotificationReadCallback? onMarkNotificationAsRead;
  final VolunteerMarkAllNotificationsReadCallback? onMarkAllNotificationsAsRead;

  const VolunteerHomeDashboardScreen({
    super.key,
    required this.applicationRecord,
    this.initialLanguage = VolunteerLanguage.en,
    this.initialState = const VolunteerDashboardState(),
    this.onVerifyVolunteerRole,
    this.onAvailabilityChangeRequested,
    this.onRequestLiveLocationSharing,
    this.onAcceptTask,
    this.onViewTask,
    this.onReportGroundIncident,
    this.showReportGroundIncident = false,
    this.onAlertTap,
    this.onNotificationsPressed,
    this.onSosTriggered,
    this.onDetectSosGpsLocation,
    this.onSubmitSos,
    this.onPersistOfflineSos,
    this.onCallHotline,
    this.onCancelSos,
    this.onSendSms,
    this.verifiedSosSmsRecipient,
    this.isCoordinatorNotifiedForSos = false,
    this.isMatchingActiveForSos = false,
    this.onReportTaskProblem,
    this.onTaskAcceptedNavigate,
    this.onDetectPickupLocation,
    this.simulatedPickupLocationListenable,
    this.onNavigateToPickup,
    this.onMarkArrived,
    this.onCallDonor,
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
    this.hasDurableOfflineSync = false,
    this.volunteerPhotoBytes,
    this.onTabSelected,
    this.onExitUnauthorized,
    this.nowProvider,
    this.onDetectIncidentLocation,
    this.onPickIncidentPhoto,
    this.onSubmitIncidentReport,
    this.liveMapSnapshot,
    this.completedTasks = const [],
    this.cancelledTasks = const [],
    this.notificationFeedState,
    this.profileStats,
    this.emergencyContactsCount = 0,
    this.onCheckModeSwitchEligibility,
    this.onConfirmSwitchToUser,
    this.onSwitchedToUserMode,
    this.onMarkNotificationAsRead,
    this.onMarkAllNotificationsAsRead,
  });

  @override
  State<VolunteerHomeDashboardScreen> createState() =>
      _VolunteerHomeDashboardScreenState();
}

class _VolunteerHomeDashboardScreenState
    extends State<VolunteerHomeDashboardScreen> {
  final ScrollController _scrollController = ScrollController();
  Timer? _durationTicker;
  late VolunteerDashboardState _dashboardState;
  VolunteerNavTab _activeTab = VolunteerNavTab.home;
  bool _isUpdatingAvailability = false;
  bool _isOpeningSos = false;
  late bool _isRoleVerified;
  bool _isVerifyingRole = false;

  VolunteerRegistrationL10n get _l10n =>
      VolunteerRegistrationL10n(widget.initialLanguage);

  bool get _hasAccess =>
      widget.applicationRecord.canAccessVolunteerDashboard && _isRoleVerified;

  DateTime _now() => widget.nowProvider?.call() ?? DateTime.now();

  Duration? get _currentOnlineDuration {
    final startedAt = _dashboardState.onlineSessionStartedAt;
    if (!_dashboardState.isAvailableForTasks || startedAt == null) {
      return null;
    }
    final elapsed = _now().difference(startedAt);
    return elapsed.isNegative ? Duration.zero : elapsed;
  }

  @override
  void initState() {
    super.initState();
    _dashboardState = widget.initialState;
    _isRoleVerified = widget.applicationRecord.canAccessVolunteerDashboard &&
        widget.onVerifyVolunteerRole == null;
    if (widget.applicationRecord.canAccessVolunteerDashboard &&
        widget.onVerifyVolunteerRole != null) {
      _verifyRole();
    }
    _syncDurationTicker();
  }

  @override
  void didUpdateWidget(covariant VolunteerHomeDashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialState != widget.initialState) {
      _dashboardState = widget.initialState;
      _syncDurationTicker();
    }
    if (oldWidget.applicationRecord != widget.applicationRecord) {
      if (!widget.applicationRecord.canAccessVolunteerDashboard) {
        _isRoleVerified = false;
      } else if (widget.onVerifyVolunteerRole == null) {
        _isRoleVerified = true;
      } else {
        _verifyRole();
      }
    }
  }

  @override
  void dispose() {
    _durationTicker?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  void _syncDurationTicker() {
    if (_dashboardState.isAvailableForTasks) {
      _durationTicker ??= Timer.periodic(
        const Duration(seconds: 30),
        (_) {
          if (mounted && _dashboardState.isAvailableForTasks) {
            setState(() {});
          }
        },
      );
    } else {
      _durationTicker?.cancel();
      _durationTicker = null;
    }
  }

  Future<void> _verifyRole() async {
    final checker = widget.onVerifyVolunteerRole;
    if (checker == null) return;
    setState(() {
      _isVerifyingRole = true;
    });
    var allowed = false;
    try {
      allowed = await checker(widget.applicationRecord);
    } catch (_) {
      allowed = false;
    }
    if (!mounted) return;
    setState(() {
      _isVerifyingRole = false;
      _isRoleVerified =
          allowed && widget.applicationRecord.canAccessVolunteerDashboard;
    });
  }

  void _handleExitUnauthorized() {
    if (widget.onExitUnauthorized != null) {
      widget.onExitUnauthorized!();
      return;
    }
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _handlePrimaryCircleTap() {
    if (_isUpdatingAvailability) return;
    setState(() {
      if (_dashboardState.availability == VolunteerAvailabilityStatus.offline) {
        _dashboardState = _dashboardState.copyWith(
          availability: VolunteerAvailabilityStatus.confirmGoOnline,
        );
      } else if (_dashboardState.availability ==
          VolunteerAvailabilityStatus.online) {
        _dashboardState = _dashboardState.copyWith(
          availability: VolunteerAvailabilityStatus.confirmGoOffline,
        );
      }
    });
  }

  void _handleCancelConfirmation() {
    if (_isUpdatingAvailability) return;
    setState(() {
      if (_dashboardState.availability ==
          VolunteerAvailabilityStatus.confirmGoOnline) {
        _dashboardState = _dashboardState.copyWith(
          availability: VolunteerAvailabilityStatus.offline,
        );
      } else if (_dashboardState.availability ==
          VolunteerAvailabilityStatus.confirmGoOffline) {
        _dashboardState = _dashboardState.copyWith(
          availability: VolunteerAvailabilityStatus.online,
        );
      }
    });
  }

  Future<void> _handleSwipeConfirmed() async {
    if (_isUpdatingAvailability) return;
    final l10n = _l10n;
    final current = _dashboardState.availability;
    if (current != VolunteerAvailabilityStatus.confirmGoOnline &&
        current != VolunteerAvailabilityStatus.confirmGoOffline) {
      return;
    }

    final targetOnline =
        current == VolunteerAvailabilityStatus.confirmGoOnline;
    final fallbackState = targetOnline
        ? VolunteerAvailabilityStatus.offline
        : VolunteerAvailabilityStatus.online;

    if (!_dashboardState.hasInternetConnection) {
      setState(() {
        _dashboardState = _dashboardState.copyWith(availability: fallbackState);
      });
      _showSnackBar(l10n.internetDisconnectedNotice, isError: true);
      return;
    }

    setState(() {
      _isUpdatingAvailability = true;
    });

    var confirmed = true;
    if (widget.onAvailabilityChangeRequested != null) {
      try {
        confirmed = await widget.onAvailabilityChangeRequested!(targetOnline);
      } catch (_) {
        confirmed = false;
      }
    }

    var liveLocationActive = false;
    var locationPermissionGranted = _dashboardState.hasLocationPermission;
    if (confirmed && targetOnline) {
      if (widget.onRequestLiveLocationSharing != null) {
        try {
          final allowed = await widget.onRequestLiveLocationSharing!();
          locationPermissionGranted = allowed;
          liveLocationActive = allowed;
        } catch (_) {
          locationPermissionGranted = false;
          liveLocationActive = false;
        }
      } else {
        liveLocationActive = _dashboardState.hasLocationPermission &&
            _dashboardState.isLiveLocationSharingActive;
      }
    }

    if (!mounted) return;
    setState(() {
      _isUpdatingAvailability = false;
      if (!confirmed) {
        _dashboardState = _dashboardState.copyWith(availability: fallbackState);
      } else if (targetOnline) {
        _dashboardState = _dashboardState.copyWith(
          availability: VolunteerAvailabilityStatus.online,
          onlineSessionStartedAt:
              _dashboardState.onlineSessionStartedAt ?? _now(),
          isCoordinatorServiceConnected:
              widget.onAvailabilityChangeRequested != null
                  ? true
                  : _dashboardState.isCoordinatorServiceConnected,
          hasLocationPermission: locationPermissionGranted,
          isLiveLocationSharingActive: liveLocationActive,
        );
      } else {
        _dashboardState = _dashboardState.copyWith(
          availability: VolunteerAvailabilityStatus.offline,
          clearOnlineSessionStartedAt: true,
          isCoordinatorServiceConnected: false,
          isLiveLocationSharingActive: false,
        );
      }
    });
    _syncDurationTicker();

    if (!confirmed) {
      _showSnackBar(l10n.availabilityUpdateFailedError, isError: true);
    }
  }

  void _handleReportGroundIncident() {
    if (widget.onReportGroundIncident != null) {
      widget.onReportGroundIncident!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/volunteer-incident-report'),
        builder: (_) => VolunteerIncidentReportScreen(
          applicationRecord: widget.applicationRecord,
          initialLanguage: widget.initialLanguage,
          unreadNotificationCount: _dashboardState.unreadNotificationCount,
          hasInternetConnection: _dashboardState.hasInternetConnection,
          hasDurableOfflineSync: widget.hasDurableOfflineSync,
          onDetectIncidentLocation: widget.onDetectIncidentLocation,
          onPickIncidentPhoto: widget.onPickIncidentPhoto,
          onSubmitIncidentReport: widget.onSubmitIncidentReport,
          onNotificationsPressed: widget.onNotificationsPressed,
          onTabSelected: (tab) {
            if (tab == VolunteerNavTab.map) {
              _openLiveMapScreen();
              return;
            }
            widget.onTabSelected?.call(tab);
          },
          onSosTriggered: widget.onSosTriggered != null
              ? () async => widget.onSosTriggered!()
              : null,
          nowProvider: widget.nowProvider,
        ),
      ),
    );
  }

  VolunteerLiveMapSnapshot _buildDefaultMapSnapshot() {
    final items = <VolunteerLiveMapItem>[
      for (final task in _dashboardState.nearbyTasks)
        if (task.hasPickupCoordinates)
          VolunteerLiveMapItem(
            id: task.id,
            kind: VolunteerMapLocationKind.donation,
            title: task.title,
            approximateArea: task.generalArea,
            subtitle:
                '${task.quantityAndWeightLabel} · ${task.generalArea}',
            latitude: task.pickupLatitude!,
            longitude: task.pickupLongitude!,
            isUrgent: task.priority == VolunteerTaskPriority.urgent,
            taskItem: task,
            isSimulated: task.isSimulatedPreviewData,
          ),
    ];
    return VolunteerLiveMapSnapshot(
      items: items,
      isFromCache: !_dashboardState.hasInternetConnection,
      isSimulated: widget.applicationRecord.isSimulatedPreview,
    );
  }

  void _openLiveMapScreen() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/volunteer-live-map'),
        builder: (_) => VolunteerLiveMapScreen(
          applicationRecord: widget.applicationRecord,
          snapshot: widget.liveMapSnapshot ?? _buildDefaultMapSnapshot(),
          initialLanguage: widget.initialLanguage,
          unreadNotificationCount: _dashboardState.unreadNotificationCount,
          hasInternetConnection: _dashboardState.hasInternetConnection,
          showBackButton: true,
          onOpenDonationDetails: (item) {
            if (item.taskItem != null) {
              _handleViewTask(_l10n, item.taskItem!);
            }
          },
          onNotificationsPressed: widget.onNotificationsPressed,
          onTabSelected: (tab) {
            if (tab == VolunteerNavTab.home) {
              Navigator.of(context).maybePop();
              return;
            }
            widget.onTabSelected?.call(tab);
          },
          onSosTriggered: widget.onSosTriggered != null
              ? () async => widget.onSosTriggered!()
              : null,
        ),
      ),
    ).then((_) {
      if (mounted) {
        setState(() {
          _activeTab = VolunteerNavTab.home;
        });
      }
    });
  }

  void _handleAlertTap(VolunteerAlertSummary alert) {
    if (widget.onAlertTap != null) {
      widget.onAlertTap!(alert);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const DisasterUpdatesScreen(),
      ),
    );
  }

  void _handleNotificationsTap() {
    if (widget.onNotificationsPressed != null) {
      widget.onNotificationsPressed!();
      return;
    }
    final feed = widget.notificationFeedState ??
        VolunteerNotificationFeedState(
          items: const [],
          lastUpdated: widget.nowProvider?.call(),
          isSavedOnPhone: widget.hasDurableOfflineSync,
        );
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/volunteer-notifications'),
        builder: (_) => VolunteerNotificationsScreen(
          applicationRecord: widget.applicationRecord,
          initialFeedState: feed,
          initialLanguage: widget.initialLanguage,
          hasInternetConnection: _dashboardState.hasInternetConnection,
          onMarkAsRead: widget.onMarkNotificationAsRead,
          onMarkAllAsRead: widget.onMarkAllNotificationsAsRead,
          onViewAffectedArea: (_) => _openLiveMapScreen(),
          onViewTask: (task) => _handleViewTask(_l10n, task),
          onUnreadCountChanged: (newCount) {
            if (!mounted) return;
            setState(() {
              _dashboardState = _dashboardState.copyWith(
                unreadNotificationCount: newCount,
              );
            });
          },
          onTabSelected: (tab) {
            Navigator.of(context).pop();
            _handleTabSelected(tab);
          },
          onSosTriggered: widget.onSosTriggered != null
              ? () async => widget.onSosTriggered!()
              : null,
        ),
      ),
    );
  }

  void _openMyTasksScreen() {
    final activeList = <VolunteerTaskItem>[
      if (_dashboardState.activeTask != null) _dashboardState.activeTask!,
    ];
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/volunteer-my-tasks'),
        builder: (_) => VolunteerMyTasksScreen(
          applicationRecord: widget.applicationRecord,
          activeTasks: activeList,
          completedTasks: widget.completedTasks,
          cancelledTasks: widget.cancelledTasks,
          initialLanguage: widget.initialLanguage,
          unreadNotificationCount: _dashboardState.unreadNotificationCount,
          hasInternetConnection: _dashboardState.hasInternetConnection,
          onContinueTask: (task) {
            Navigator.of(context).pop();
            if (task.pickupStage == VolunteerPickupStage.collected ||
                task.collectionConfirmation != null) {
              _openActiveDeliveryScreen(task);
            } else {
              _openDonorPickupScreen(task);
            }
          },
          onFindNewTasks: () => Navigator.of(context).maybePop(),
          onNotificationsPressed: _handleNotificationsTap,
          onTabSelected: (tab) {
            Navigator.of(context).pop();
            _handleTabSelected(tab);
          },
          onSosTriggered: widget.onSosTriggered != null
              ? () async => widget.onSosTriggered!()
              : null,
        ),
      ),
    ).then((_) {
      if (mounted) {
        setState(() => _activeTab = VolunteerNavTab.home);
      }
    });
  }

  void _openProfileScreen() {
    final activeList = <VolunteerTaskItem>[
      if (_dashboardState.activeTask != null) _dashboardState.activeTask!,
    ];
    final stats = widget.profileStats ??
        VolunteerProfileStats(
          completedCount: widget.completedTasks.length,
          activeCount: activeList.length,
        );
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/volunteer-profile'),
        builder: (_) => VolunteerProfileScreen(
          applicationRecord: widget.applicationRecord,
          stats: stats,
          emergencyContactsCount: widget.emergencyContactsCount,
          activeTasks: activeList,
          volunteerPhotoBytes: widget.volunteerPhotoBytes,
          initialLanguage: widget.initialLanguage,
          unreadNotificationCount: _dashboardState.unreadNotificationCount,
          hasInternetConnection: _dashboardState.hasInternetConnection,
          onCheckModeSwitchEligibility: widget.onCheckModeSwitchEligibility,
          onConfirmSwitchToUser: widget.onConfirmSwitchToUser,
          onSwitchedToUserMode: widget.onSwitchedToUserMode,
          onGoToMyTasks: () {
            Navigator.of(context).pop();
            _openMyTasksScreen();
          },
          onNotificationsPressed: _handleNotificationsTap,
          onTabSelected: (tab) {
            Navigator.of(context).pop();
            _handleTabSelected(tab);
          },
          onSosTriggered: widget.onSosTriggered != null
              ? () async => widget.onSosTriggered!()
              : null,
        ),
      ),
    ).then((_) {
      if (mounted) {
        setState(() => _activeTab = VolunteerNavTab.home);
      }
    });
  }

  void _applyAcceptedTask(VolunteerTaskItem assignedTask) {
    final updatedList = _dashboardState.nearbyTasks
        .where((item) => item.id != assignedTask.id)
        .toList(growable: false);

    setState(() {
      _dashboardState = _dashboardState.copyWith(
        activeTask: assignedTask,
        nearbyTasks: updatedList,
      );
    });
  }

  void _applyDeliveryCompleted(
    VolunteerTaskItem completedTask,
    int? updatedCompletedToday,
  ) {
    if (!mounted) return;
    final currentActive = _dashboardState.activeTask;
    final clearsCurrentActive =
        currentActive == null || currentActive.id == completedTask.id;
    setState(() {
      _dashboardState = _dashboardState.copyWith(
        clearActiveTask: clearsCurrentActive,
        completedToday: updatedCompletedToday ?? _dashboardState.completedToday,
      );
    });
    widget.onDeliveryCompleted?.call(completedTask, updatedCompletedToday);
  }

  Future<void> _handleSosTriggered() async {
    if (_isOpeningSos) return;
    if (widget.onSosTriggered != null) {
      widget.onSosTriggered!();
      return;
    }
    _isOpeningSos = true;
    try {
      final acknowledged = await showVolunteerEmergencySosPopup(
        context: context,
        applicationRecord: widget.applicationRecord,
        l10n: _l10n,
        hasInternetConnection: _dashboardState.hasInternetConnection,
        onDetectGpsLocation: widget.onDetectSosGpsLocation,
        onSubmitSos: widget.onSubmitSos,
        onPersistOfflineSos: widget.onPersistOfflineSos,
        onCallHotline: widget.onCallHotline,
        nowProvider: widget.nowProvider,
      );
      if (!mounted || acknowledged == null || !acknowledged.isReceived) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: '/volunteer-sos-sent'),
          builder: (_) => VolunteerSosSentScreen(
            applicationRecord: widget.applicationRecord,
            sosRequest: acknowledged,
            initialLanguage: widget.initialLanguage,
            hasInternetConnection: _dashboardState.hasInternetConnection,
            isCoordinatorNotified: widget.isCoordinatorNotifiedForSos,
            isMatchingActive: widget.isMatchingActiveForSos,
            unreadNotificationCount: _dashboardState.unreadNotificationCount,
            onCallHotline: widget.onCallHotline,
            onCancelSos: widget.onCancelSos,
            onNotificationsPressed: widget.onNotificationsPressed,
            onTabSelected: widget.onTabSelected,
          ),
        ),
      );
    } finally {
      _isOpeningSos = false;
    }
  }

  void _handleTabSelected(VolunteerNavTab tab) {
    setState(() {
      _activeTab = tab;
    });
    if (widget.onTabSelected != null) {
      widget.onTabSelected!(tab);
      return;
    }
    if (tab == VolunteerNavTab.map) {
      _openLiveMapScreen();
      return;
    }
    if (tab == VolunteerNavTab.myTasks) {
      _openMyTasksScreen();
      return;
    }
    if (tab == VolunteerNavTab.profile) {
      _openProfileScreen();
      return;
    }
    if (tab != VolunteerNavTab.home) {
      final l10n = _l10n;
      final label = switch (tab) {
        VolunteerNavTab.home => l10n.volunteerNavHome,
        VolunteerNavTab.myTasks => l10n.volunteerNavMyTasks,
        VolunteerNavTab.map => l10n.volunteerNavMap,
        VolunteerNavTab.profile => l10n.volunteerNavProfile,
      };
      _showSnackBar(label);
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
    final record = widget.applicationRecord;
    final locationParts = [
      if (record.dsDivision.trim().isNotEmpty)
        l10n.dsDivisionDisplayName(
          record.dsDivision.trim(),
          district: record.district.trim(),
        ),
      if (record.district.trim().isNotEmpty)
        l10n.districtDisplayName(record.district.trim()),
    ];
    final locationText = locationParts.join(', ');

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
              onLeadingPressed: () {},
              leadingTooltip: '',
              showLeadingButton: false,
              showLanguageSelector: false,
              trailingAction: _hasAccess
                  ? _buildNotificationBellButton(l10n)
                  : const SizedBox(width: 24, height: 24),
            ),
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
                child: Container(
                  color: VolunteerRegPalette.sheetBg,
                  child: _isVerifyingRole
                      ? const Center(child: CircularProgressIndicator())
                      : (!_hasAccess
                          ? _buildUnauthorizedGateView(l10n)
                          : SingleChildScrollView(
                              controller: _scrollController,
                              physics: const BouncingScrollPhysics(),
                              padding:
                                  const EdgeInsets.fromLTRB(20, 22, 20, 28),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    l10n.helloVolunteerGreeting(
                                      record.applicantName.trim().isEmpty
                                          ? l10n.volunteerDefaultName
                                          : record.firstName,
                                    ),
                                    key: const Key(
                                      'volunteer_dashboard_greeting_text',
                                    ),
                                    style: l10n.applyStyle(
                                      const TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.w800,
                                        color: VolunteerRegPalette.navy,
                                        letterSpacing: -0.4,
                                      ),
                                    ),
                                  ),
                                  if (locationText.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.location_on_outlined,
                                          size: 15,
                                          color: VolunteerRegPalette.mutedSlate,
                                        ),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            locationText,
                                            key: const Key(
                                              'volunteer_dashboard_location_text',
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: l10n.applyStyle(
                                              const TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w500,
                                                color: VolunteerRegPalette
                                                    .mutedSlate,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                  if (_dashboardState.verifiedAlert != null &&
                                      _dashboardState
                                          .verifiedAlert!.isVerified) ...[
                                    const SizedBox(height: 16),
                                    _buildVerifiedAlertBanner(
                                      l10n,
                                      _dashboardState.verifiedAlert!,
                                    ),
                                  ],
                                  const SizedBox(height: 16),
                                  VolunteerAvailabilityCard(
                                    availability: _dashboardState.availability,
                                    hasInternetConnection:
                                        _dashboardState.hasInternetConnection,
                                    isCoordinatorVisible:
                                        _dashboardState.isVisibleToCoordinators,
                                    isSharingLiveLocation:
                                        _dashboardState.isSharingLiveLocation,
                                    onlineDuration: _currentOnlineDuration,
                                    isUpdating: _isUpdatingAvailability,
                                    l10n: l10n,
                                    onPrimaryCircleTap: _handlePrimaryCircleTap,
                                    onSwipeConfirmed: _handleSwipeConfirmed,
                                    onCancelConfirmation:
                                        _handleCancelConfirmation,
                                  ),
                                  const SizedBox(height: 14),
                                  _buildStatsRow(l10n),
                                  if (widget.showReportGroundIncident) ...[
                                    const SizedBox(height: 14),
                                    _buildReportGroundIncidentCard(l10n),
                                  ],
                                  const SizedBox(height: 20),
                                  Text(
                                    l10n.nearbyTasksHeading,
                                    style: l10n.applyStyle(
                                      const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                        color: VolunteerRegPalette.navy,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  _buildNearbyTasksSection(l10n),
                                ],
                              ),
                            )),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: !_hasAccess
          ? null
          : VolunteerBottomNavBar(
              activeTab: _activeTab,
              l10n: l10n,
              onTabSelected: _handleTabSelected,
              onSosTriggered: _handleSosTriggered,
              onSosShortTap: () => _showSnackBar(l10n.sosHoldHintMessage),
            ),
    );
  }

  Widget _buildNotificationBellButton(VolunteerRegistrationL10n l10n) {
    final unread = _dashboardState.unreadNotificationCount;
    return Semantics(
      button: true,
      label: l10n.notificationsHeading,
      child: InkWell(
        key: const Key('volunteer_dashboard_notification_button'),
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
                    key: const Key('volunteer_dashboard_unread_badge'),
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

  Widget _buildUnauthorizedGateView(VolunteerRegistrationL10n l10n) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          key: const Key('volunteer_dashboard_access_denied_card'),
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
                size: 38,
                color: VolunteerRegPalette.mutedSlate,
              ),
              const SizedBox(height: 12),
              Text(
                l10n.volunteerApprovalRequiredError,
                textAlign: TextAlign.center,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 14,
                    color: VolunteerRegPalette.navy,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _handleExitUnauthorized,
                style: ElevatedButton.styleFrom(
                  backgroundColor: VolunteerRegPalette.accentTeal,
                  foregroundColor: Colors.white,
                ),
                child: Text(l10n.goToHomeButton),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVerifiedAlertBanner(
    VolunteerRegistrationL10n l10n,
    VolunteerAlertSummary alert,
  ) {
    return Material(
      color: const Color(0xFFFFEFEA),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        key: const Key('volunteer_dashboard_verified_alert_card'),
        onTap: () => _handleAlertTap(alert),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFF6C2B5)),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                size: 22,
                color: Color(0xFFB91C1C),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      alert.title,
                      style: l10n.applyStyle(
                        const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF991B1B),
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      alert.subtitle,
                      style: l10n.applyStyle(
                        const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFFB42318),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 22,
                color: Color(0xFF991B1B),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatsRow(VolunteerRegistrationL10n l10n) {
    final activeTask = _dashboardState.activeTask;
    final hasAssignedActiveTask = activeTask != null &&
        activeTask.isAssigned &&
        !activeTask.isDeliveryCompleted;
    final activeTitle =
        hasAssignedActiveTask ? activeTask.title : l10n.noneRightNowLabel;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _buildStatCard(
              key: const Key('volunteer_dashboard_completed_today_card'),
              label: l10n.completedTodayLabel,
              value: '${_dashboardState.completedToday}',
              valueFontSize: 22,
              valueFontWeight: FontWeight.w800,
              l10n: l10n,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: InkWell(
              key: const Key('volunteer_dashboard_active_task_tap_target'),
              borderRadius: BorderRadius.circular(16),
              onTap: hasAssignedActiveTask &&
                      activeTask.category ==
                          VolunteerTaskCategory.donationPickup &&
                      _hasAccess
                  ? () {
                      if (activeTask.pickupStage ==
                              VolunteerPickupStage.collected ||
                          activeTask.collectionConfirmation != null) {
                        _openActiveDeliveryScreen(activeTask);
                      } else {
                        _openDonorPickupScreen(activeTask);
                      }
                    }
                  : null,
              child: _buildStatCard(
                key: const Key('volunteer_dashboard_active_task_card'),
                label: l10n.activeTaskLabel,
                value: activeTitle,
                valueFontSize: 14.5,
                valueFontWeight: FontWeight.w700,
                l10n: l10n,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required Key key,
    required String label,
    required String value,
    required double valueFontSize,
    required FontWeight valueFontWeight,
    required VolunteerRegistrationL10n l10n,
  }) {
    return Container(
      key: key,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: VolunteerRegPalette.mutedSlate,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: l10n.applyStyle(
              TextStyle(
                fontSize: valueFontSize,
                fontWeight: valueFontWeight,
                color: VolunteerRegPalette.navy,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportGroundIncidentCard(VolunteerRegistrationL10n l10n) {
    return Material(
      color: const Color(0xFFFFF7E0),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: const Key('volunteer_dashboard_report_incident_button'),
        onTap: _handleReportGroundIncident,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFF3D58D)),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.outlined_flag_rounded,
                size: 20,
                color: Color(0xFF854D0E),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l10n.reportGroundIncidentLabel,
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF713F12),
                    ),
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 22,
                color: Color(0xFF854D0E),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNearbyTasksSection(VolunteerRegistrationL10n l10n) {
    if (!_dashboardState.isAvailableForTasks) {
      final waitingCount = _dashboardState.nearbyTasks.length;
      final areaLabel = widget.applicationRecord.dsDivision.trim().isNotEmpty
          ? l10n.dsDivisionDisplayName(
              widget.applicationRecord.dsDivision.trim(),
              district: widget.applicationRecord.district.trim(),
            )
          : l10n.districtDisplayName(widget.applicationRecord.district);

      return Container(
        key: const Key('volunteer_dashboard_offline_tasks_card'),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: VolunteerRegPalette.stepInactiveBorder),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.wifi_off_rounded,
              size: 28,
              color: VolunteerRegPalette.stepMuted,
            ),
            const SizedBox(height: 8),
            Text(
              l10n.goOnlineToReceiveNearbyTasksTitle,
              style: l10n.applyStyle(
                const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: VolunteerRegPalette.navy,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              waitingCount > 0 && areaLabel.isNotEmpty
                  ? l10n.nearbyTasksOfflineWaitingPreview(
                      waitingCount,
                      areaLabel,
                    )
                  : l10n.goOnlineToReceiveNearbyTasksSubtitle,
              textAlign: TextAlign.center,
              style: l10n.applyStyle(
                const TextStyle(
                  fontSize: 12.5,
                  color: VolunteerRegPalette.mutedSlate,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (_dashboardState.nearbyTasks.isEmpty) {
      return Container(
        key: const Key('volunteer_dashboard_empty_tasks_card'),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: VolunteerRegPalette.cardBorder),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.task_alt_rounded,
              size: 28,
              color: VolunteerRegPalette.accentTeal,
            ),
            const SizedBox(height: 8),
            Text(
              l10n.noNearbyTasksTitle,
              style: l10n.applyStyle(
                const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: VolunteerRegPalette.navy,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.noNearbyTasksSubtitle,
              textAlign: TextAlign.center,
              style: l10n.applyStyle(
                const TextStyle(
                  fontSize: 12.5,
                  color: VolunteerRegPalette.mutedSlate,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < _dashboardState.nearbyTasks.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          _buildTaskCard(l10n, _dashboardState.nearbyTasks[i]),
        ],
      ],
    );
  }

  Future<void> _handleViewTask(
    VolunteerRegistrationL10n l10n,
    VolunteerTaskItem task,
  ) async {
    if (widget.onViewTask != null) {
      widget.onViewTask!(task);
      return;
    }
    final acceptedTask = await Navigator.of(context).push<VolunteerTaskItem>(
      MaterialPageRoute<VolunteerTaskItem>(
        settings: const RouteSettings(name: '/volunteer-task-details'),
        builder: (_) => VolunteerTaskDetailsScreen(
          applicationRecord: widget.applicationRecord,
          task: task,
          isVolunteerAvailable: _dashboardState.isAvailableForTasks,
          initialLanguage: widget.initialLanguage,
          unreadNotificationCount: _dashboardState.unreadNotificationCount,
          onAcceptTask: widget.onAcceptTask,
          onTaskAcceptedNavigate: widget.onTaskAcceptedNavigate,
          openDonorPickupOnAccept: false,
          onDetectPickupLocation: widget.onDetectPickupLocation,
          simulatedPickupLocationListenable:
              widget.simulatedPickupLocationListenable,
          onNavigateToPickup: widget.onNavigateToPickup,
          onMarkArrived: widget.onMarkArrived,
          onCallDonor: widget.onCallDonor,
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
          onDeliveryCompleted: _applyDeliveryCompleted,
          onBackToHome: widget.onBackToHome,
          hasInternetConnection: _dashboardState.hasInternetConnection,
          hasDurableOfflineSync: widget.hasDurableOfflineSync,
          volunteerPhotoBytes: widget.volunteerPhotoBytes,
          onReportProblem: widget.onReportTaskProblem,
          onNotificationsPressed: widget.onNotificationsPressed,
          onSosTriggered: _handleSosTriggered,
          nowProvider: widget.nowProvider,
        ),
      ),
    );
    if (!mounted || acceptedTask == null || !acceptedTask.isAssigned) return;
    _applyAcceptedTask(acceptedTask);
    if (acceptedTask.category == VolunteerTaskCategory.donationPickup &&
        _hasAccess) {
      await _openDonorPickupScreen(acceptedTask);
    }
  }

  Future<void> _openDonorPickupScreen(VolunteerTaskItem activeTask) async {
    final updated = await Navigator.of(context).push<VolunteerTaskItem>(
      MaterialPageRoute<VolunteerTaskItem>(
        settings: const RouteSettings(name: '/volunteer-donor-pickup'),
        builder: (_) => VolunteerDonorPickupScreen(
          applicationRecord: widget.applicationRecord,
          task: activeTask,
          initialLanguage: widget.initialLanguage,
          unreadNotificationCount: _dashboardState.unreadNotificationCount,
          simulatedLocationListenable: widget.simulatedPickupLocationListenable,
          onDetectPickupLocation: widget.onDetectPickupLocation,
          onNavigateToPickup: widget.onNavigateToPickup,
          onMarkArrived: widget.onMarkArrived,
          onTaskUpdated: (nextTask) {
            if (!mounted) return;
            setState(() {
              _dashboardState = _dashboardState.copyWith(
                activeTask: nextTask,
                clearActiveTask: nextTask.isDeliveryCompleted,
              );
            });
          },
          onCallDonor: widget.onCallDonor,
          onReportProblem: widget.onReportTaskProblem,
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
          onDeliveryCompleted: _applyDeliveryCompleted,
          onBackToHome: widget.onBackToHome,
          hasInternetConnection: _dashboardState.hasInternetConnection,
          hasDurableOfflineSync: widget.hasDurableOfflineSync,
          volunteerPhotoBytes: widget.volunteerPhotoBytes,
          onNotificationsPressed: widget.onNotificationsPressed,
          onTabSelected: widget.onTabSelected,
          onSosTriggered: _handleSosTriggered,
          nowProvider: widget.nowProvider,
        ),
      ),
    );
    if (!mounted || updated == null) return;
    setState(() {
      _dashboardState = _dashboardState.copyWith(
        activeTask: updated,
        clearActiveTask: updated.isDeliveryCompleted,
      );
    });
  }

  Future<void> _openActiveDeliveryScreen(VolunteerTaskItem activeTask) async {
    if (activeTask.isDeliveryCompleted) return;
    final updated = await Navigator.of(context).push<VolunteerTaskItem>(
      MaterialPageRoute<VolunteerTaskItem>(
        settings: const RouteSettings(name: '/volunteer-active-delivery'),
        builder: (_) => VolunteerActiveDeliveryScreen(
          applicationRecord: widget.applicationRecord,
          task: activeTask,
          initialLanguage: widget.initialLanguage,
          unreadNotificationCount: _dashboardState.unreadNotificationCount,
          hasInternetConnection: _dashboardState.hasInternetConnection,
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
          onReportProblem: widget.onReportTaskProblem,
          onTaskUpdated: (nextTask) {
            if (!mounted) return;
            setState(() {
              _dashboardState = _dashboardState.copyWith(
                activeTask: nextTask,
                clearActiveTask: nextTask.isDeliveryCompleted,
              );
            });
          },
          onDeliveryCompleted: _applyDeliveryCompleted,
          onBackToHome: widget.onBackToHome,
          onNotificationsPressed: widget.onNotificationsPressed,
          onTabSelected: widget.onTabSelected,
          onSosTriggered: _handleSosTriggered,
          nowProvider: widget.nowProvider,
        ),
      ),
    );
    if (!mounted || updated == null) return;
    setState(() {
      _dashboardState = _dashboardState.copyWith(
        activeTask: updated,
        clearActiveTask: updated.isDeliveryCompleted,
      );
    });
  }

  Widget _buildTaskCard(
    VolunteerRegistrationL10n l10n,
    VolunteerTaskItem task,
  ) {
    final categoryIcon = switch (task.category) {
      VolunteerTaskCategory.donationPickup => Icons.volunteer_activism_outlined,
      VolunteerTaskCategory.reliefDelivery => Icons.local_shipping_outlined,
      VolunteerTaskCategory.shelterSupport => Icons.night_shelter_outlined,
      VolunteerTaskCategory.fieldAssistance => Icons.support_outlined,
    };
    final relativeTime = task.timeAgoLabel ??
        (task.createdAt != null
            ? l10n.formatRelativeTimeAgo(task.createdAt!, _now())
            : null);

    return Container(
      key: Key('volunteer_dashboard_task_${task.id}'),
      padding: const EdgeInsets.all(14),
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
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: VolunteerRegPalette.sectionIconBadgeBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              categoryIcon,
              size: 20,
              color: VolunteerRegPalette.accentTeal,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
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
                  [
                    l10n.areaOrLocationDisplayName(task.generalArea),
                    ?task.distanceLabel,
                    ?relativeTime,
                  ].join(' · '),
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 12.5,
                      color: VolunteerRegPalette.mutedSlate,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.taskCategoryLabel(task.category),
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: VolunteerRegPalette.accentTeal,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          ElevatedButton(
            key: Key('volunteer_dashboard_view_task_${task.id}'),
            onPressed: () => _handleViewTask(l10n, task),
            style: ElevatedButton.styleFrom(
              elevation: 0,
              backgroundColor: VolunteerRegPalette.accentTeal,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              minimumSize: const Size(70, 38),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              l10n.viewTaskButton,
              style: l10n.applyStyle(
                const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
