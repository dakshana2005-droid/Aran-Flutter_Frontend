import 'package:flutter/material.dart';

import '../l10n/volunteer_registration_l10n.dart';
import '../models/volunteer_registration_models.dart';
import '../widgets/volunteer_bottom_nav_bar.dart';
import '../widgets/volunteer_emergency_sos_popup.dart';
import '../widgets/volunteer_registration_chrome.dart';
import 'volunteer_delivery_completed_screen.dart'
    show VolunteerDeliveryConnectivityPill;
import 'volunteer_donor_pickup_screen.dart'
    show VolunteerHeaderNotificationBell;

/// Screens 41 & 42: Volunteer My Tasks management screen.
///
/// Displays Active, Completed, and Cancelled task tabs with actual counts,
/// continuation routing based on confirmed task stage, My incident reports
/// summary, and the Screen 42 empty cancelled-tasks state with "Find new tasks".
class VolunteerMyTasksScreen extends StatefulWidget {
  final VolunteerApplicationRecord applicationRecord;
  final List<VolunteerTaskItem> activeTasks;
  final List<VolunteerTaskItem> completedTasks;
  final List<VolunteerCancelledTaskRecord> cancelledTasks;
  final Map<String, VolunteerTaskSyncState> syncStatesByTaskId;
  final int sentIncidentCount;
  final int pendingIncidentCount;
  final VolunteerMyTasksTab initialTab;
  final VolunteerLanguage initialLanguage;
  final int unreadNotificationCount;
  final bool hasInternetConnection;
  final ValueChanged<VolunteerTaskItem>? onContinueTask;
  final VoidCallback? onFindNewTasks;
  final VoidCallback? onOpenIncidentHistory;
  final VoidCallback? onNotificationsPressed;
  final ValueChanged<VolunteerNavTab>? onTabSelected;
  final Future<void> Function()? onSosTriggered;

  const VolunteerMyTasksScreen({
    super.key,
    required this.applicationRecord,
    this.activeTasks = const [],
    this.completedTasks = const [],
    this.cancelledTasks = const [],
    this.syncStatesByTaskId = const {},
    this.sentIncidentCount = 0,
    this.pendingIncidentCount = 0,
    this.initialTab = VolunteerMyTasksTab.active,
    this.initialLanguage = VolunteerLanguage.en,
    this.unreadNotificationCount = 0,
    this.hasInternetConnection = true,
    this.onContinueTask,
    this.onFindNewTasks,
    this.onOpenIncidentHistory,
    this.onNotificationsPressed,
    this.onTabSelected,
    this.onSosTriggered,
  });

  @override
  State<VolunteerMyTasksScreen> createState() => _VolunteerMyTasksScreenState();
}

class _VolunteerMyTasksScreenState extends State<VolunteerMyTasksScreen> {
  late VolunteerMyTasksTab _activeTab;
  bool _isOpeningSos = false;

  VolunteerRegistrationL10n get _l10n =>
      VolunteerRegistrationL10n(widget.initialLanguage);

  bool get _isAuthorized => widget.applicationRecord.canAccessVolunteerDashboard;

  @override
  void initState() {
    super.initState();
    _activeTab = widget.initialTab;
  }

  int get _syncingCount => widget.activeTasks
      .where(
        (t) =>
            widget.syncStatesByTaskId[t.id] ==
                VolunteerTaskSyncState.savedSyncing ||
            widget.syncStatesByTaskId[t.id] ==
                VolunteerTaskSyncState.pendingSync,
      )
      .length;

  String _taskStatusLabel(
    VolunteerRegistrationL10n l10n,
    VolunteerTaskItem task,
    VolunteerTaskSyncState syncState,
  ) {
    if (syncState == VolunteerTaskSyncState.savedSyncing) {
      return l10n.taskStatusSavedSyncing;
    }
    if (syncState == VolunteerTaskSyncState.pendingSync) {
      return l10n.taskStatusPendingSync;
    }
    if (task.pickupStage == VolunteerPickupStage.collected ||
        task.collectionConfirmation != null) {
      return switch (task.deliveryStage) {
        VolunteerDeliveryStage.collected => l10n.taskStatusCollected,
        VolunteerDeliveryStage.onTheWay => l10n.taskStatusOnTheWay,
        VolunteerDeliveryStage.arrived ||
        VolunteerDeliveryStage.delivered =>
          l10n.taskStatusArrived,
      };
    }
    if (task.pickupStage == VolunteerPickupStage.arrived) {
      return l10n.taskStatusArrivedPickup;
    }
    return l10n.taskStatusAccepted;
  }

  String _continuationButtonLabel(
    VolunteerRegistrationL10n l10n,
    VolunteerTaskItem task,
  ) {
    if (task.pickupStage == VolunteerPickupStage.collected ||
        task.collectionConfirmation != null) {
      if (task.deliveryStage == VolunteerDeliveryStage.arrived) {
        return task.deliveryMethod == VolunteerDeliveryMethod.hubTransfer
            ? l10n.continueHandoverButton
            : l10n.continueDeliveryButton;
      }
      return l10n.continueDeliveryButton;
    }
    if (task.pickupStage == VolunteerPickupStage.arrived) {
      return l10n.continueVerificationButton;
    }
    return l10n.continuePickupButton;
  }

  String _formatDateTime(DateTime dt) {
    final hour24 = dt.hour;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = hour24 == 0 ? 12 : (hour24 > 12 ? hour24 - 12 : hour24);
    return '$hour12:$minute $period';
  }

  void _handleFindNewTasks() {
    if (widget.onFindNewTasks != null) {
      widget.onFindNewTasks!();
      return;
    }
    Navigator.of(context).popUntil(
      (route) =>
          route.settings.name == '/volunteer-home-dashboard' || route.isFirst,
    );
  }

  void _handleIncidentReportsTap() {
    if (widget.onOpenIncidentHistory != null) {
      widget.onOpenIncidentHistory!();
      return;
    }
    _showSnackBar(_l10n.incidentHistoryUnavailableNotice);
  }

  Future<void> _handleSos() async {
    if (_isOpeningSos) return;
    _isOpeningSos = true;
    try {
      if (widget.onSosTriggered != null) {
        await widget.onSosTriggered!();
        return;
      }
      await showVolunteerEmergencySosPopup(
        context: context,
        applicationRecord: widget.applicationRecord,
        l10n: _l10n,
        hasInternetConnection: widget.hasInternetConnection,
      );
    } finally {
      _isOpeningSos = false;
    }
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = _l10n;
    final subtitleText = switch (_activeTab) {
      VolunteerMyTasksTab.active => l10n.myTasksSummary(
          widget.activeTasks.length - _syncingCount,
          _syncingCount,
        ),
      VolunteerMyTasksTab.completed =>
        '${widget.completedTasks.length} ${l10n.statsCompletedLabel.toLowerCase()}',
      VolunteerMyTasksTab.cancelled => widget.cancelledTasks.isEmpty
          ? l10n.myTasksNothingCancelled
          : '${widget.cancelledTasks.length}',
    };

    return Scaffold(
      backgroundColor: VolunteerRegPalette.headerTeal,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            VolunteerTopHeaderBar(
              l10n: l10n,
              activeLanguage: widget.initialLanguage,
              onLanguageChanged: (_) {},
              onLeadingPressed: () => Navigator.of(context).maybePop(),
              leadingIcon: Icons.arrow_back_rounded,
              leadingTooltip: l10n.backTooltip,
              leadingButtonKey: const Key('volunteer_my_tasks_back_button'),
              showLeadingButton: false,
              alignLeadingInTitleRow: false,
              showLanguageSelector: false,
              trailingAction: VolunteerHeaderNotificationBell(
                buttonKey: const Key('volunteer_my_tasks_notification_button'),
                unreadCount: widget.unreadNotificationCount,
                tooltip: l10n.notificationsHeading,
                onTap: widget.onNotificationsPressed ?? () {},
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
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              l10n.donorPickupUnauthorizedBody,
                              textAlign: TextAlign.center,
                              style: l10n.applyStyle(
                                const TextStyle(
                                  fontSize: 14,
                                  color: VolunteerRegPalette.mutedSlate,
                                ),
                              ),
                            ),
                          ),
                        )
                      : SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          l10n.myTasksTitle,
                                          key: const Key(
                                            'volunteer_my_tasks_title',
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
                                        const SizedBox(height: 2),
                                        Text(
                                          subtitleText,
                                          key: const Key(
                                            'volunteer_my_tasks_subtitle',
                                          ),
                                          style: l10n.applyStyle(
                                            const TextStyle(
                                              fontSize: 13.5,
                                              color: VolunteerRegPalette
                                                  .mutedSlate,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  VolunteerDeliveryConnectivityPill(
                                    isOnline: widget.hasInternetConnection,
                                    l10n: l10n,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              _buildTabSwitcher(l10n),
                              const SizedBox(height: 14),
                              if (_activeTab == VolunteerMyTasksTab.active)
                                ..._buildActiveSection(l10n)
                              else if (_activeTab ==
                                  VolunteerMyTasksTab.completed)
                                ..._buildCompletedSection(l10n)
                              else
                                ..._buildCancelledSection(l10n),
                            ],
                          ),
                        ),
                ),
              ),
            ),
            VolunteerBottomNavBar(
              l10n: l10n,
              activeTab: VolunteerNavTab.myTasks,
              onTabSelected: (tab) {
                if (tab == VolunteerNavTab.myTasks) return;
                if (widget.onTabSelected != null) {
                  widget.onTabSelected!(tab);
                  return;
                }
                if (tab == VolunteerNavTab.home) {
                  _handleFindNewTasks();
                }
              },
              onSosTriggered: _handleSos,
              onSosShortTap: () => _showSnackBar(l10n.sosHoldHintMessage),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabSwitcher(VolunteerRegistrationL10n l10n) {
    final tabs = [
      (
        VolunteerMyTasksTab.active,
        l10n.myTasksTabActive(widget.activeTasks.length),
      ),
      (
        VolunteerMyTasksTab.completed,
        l10n.myTasksTabCompleted(widget.completedTasks.length),
      ),
      (
        VolunteerMyTasksTab.cancelled,
        l10n.myTasksTabCancelled(widget.cancelledTasks.length),
      ),
    ];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFE9EEF2),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          for (final entry in tabs)
            Expanded(
              child: GestureDetector(
                key: Key('volunteer_my_tasks_tab_${entry.$1.name}'),
                onTap: () => setState(() => _activeTab = entry.$1),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: _activeTab == entry.$1
                        ? Colors.white
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: _activeTab == entry.$1
                        ? const [
                            BoxShadow(
                              color: Color(0x0D0A2248),
                              blurRadius: 6,
                              offset: Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      entry.$2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: l10n.applyStyle(
                        TextStyle(
                          fontSize: 12.5,
                          fontWeight: _activeTab == entry.$1
                              ? FontWeight.w800
                              : FontWeight.w600,
                          color: _activeTab == entry.$1
                              ? VolunteerRegPalette.navy
                              : VolunteerRegPalette.mutedSlate,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _buildActiveSection(VolunteerRegistrationL10n l10n) {
    return [
      if (widget.activeTasks.isEmpty)
        _EmptyCard(
          icon: Icons.assignment_outlined,
          title: l10n.noActiveTasksTitle,
          body: l10n.noCancelledTasksBody,
          l10n: l10n,
        )
      else
        for (var i = 0; i < widget.activeTasks.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          _buildActiveTaskCard(l10n, widget.activeTasks[i]),
        ],
      const SizedBox(height: 12),
      _buildIncidentReportsCard(l10n),
    ];
  }

  String _destinationLabel(VolunteerTaskItem task) =>
      task.deliveryDestinationName ??
      task.protectedDropoffAddress ??
      task.generalArea;

  Widget _buildActiveTaskCard(
    VolunteerRegistrationL10n l10n,
    VolunteerTaskItem task,
  ) {
    final syncState =
        widget.syncStatesByTaskId[task.id] ?? VolunteerTaskSyncState.synced;
    final isSyncing = syncState == VolunteerTaskSyncState.savedSyncing ||
        syncState == VolunteerTaskSyncState.pendingSync;
    final statusText = _taskStatusLabel(l10n, task, syncState);
    final routeSummary =
        task.pickupStage == VolunteerPickupStage.collected ||
                task.collectionConfirmation != null
            ? '${task.generalArea} → ${_destinationLabel(task)}'
            : task.generalArea;

    return Container(
      key: Key('volunteer_my_tasks_active_card_${task.id}'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      style: l10n.applyStyle(
                        const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: VolunteerRegPalette.navy,
                        ),
                      ),
                    ),
                    if ((task.referenceCode ?? '').isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        task.referenceCode!,
                        style: l10n.applyStyle(
                          const TextStyle(
                            fontSize: 12.5,
                            color: VolunteerRegPalette.mutedSlate,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: isSyncing
                      ? const Color(0xFFFEF3C7)
                      : const Color(0xFFE5F6F4),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  statusText,
                  style: l10n.applyStyle(
                    TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isSyncing
                          ? const Color(0xFF92400E)
                          : VolunteerRegPalette.accentTeal,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 16,
                color: VolunteerRegPalette.mutedSlate,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  routeSummary,
                  style: l10n.applyStyle(
                    const TextStyle(
                      fontSize: 13,
                      color: VolunteerRegPalette.navy,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (isSyncing) ...[
            const SizedBox(height: 10),
            Text(
              l10n.savedOnPhoneSyncBody,
              style: l10n.applyStyle(
                const TextStyle(
                  fontSize: 13,
                  color: VolunteerRegPalette.mutedSlate,
                  height: 1.4,
                ),
              ),
            ),
          ] else ...[
            if ((task.deliveryDistanceLabel ?? '').isNotEmpty ||
                (task.deliveryEtaLabel ?? '').isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF4F7F9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if ((task.deliveryDistanceLabel ?? '').isNotEmpty)
                      Flexible(
                        child: Text(
                          task.deliveryDistanceLabel!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: VolunteerRegPalette.navy,
                          ),
                        ),
                      ),
                    if ((task.deliveryEtaLabel ?? '').isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'ETA ${task.deliveryEtaLabel!}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: VolunteerRegPalette.navy,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            ElevatedButton(
              key: Key('volunteer_my_tasks_continue_${task.id}'),
              onPressed: widget.onContinueTask != null
                  ? () => widget.onContinueTask!(task)
                  : null,
              style: ElevatedButton.styleFrom(
                elevation: 0,
                backgroundColor: VolunteerRegPalette.accentTeal,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(23),
                ),
              ),
              child: Text(
                _continuationButtonLabel(l10n, task),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildIncidentReportsCard(VolunteerRegistrationL10n l10n) {
    return Container(
      key: const Key('volunteer_my_tasks_incident_reports_card'),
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
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: _handleIncidentReportsTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFFE5F6F4),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.bookmark_border_rounded,
                  color: VolunteerRegPalette.accentTeal,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.myIncidentReportsTitle,
                      style: l10n.applyStyle(
                        const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: VolunteerRegPalette.navy,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.myIncidentReportsCounts(
                        widget.sentIncidentCount,
                        widget.pendingIncidentCount,
                      ),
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
              const Icon(
                Icons.chevron_right_rounded,
                color: VolunteerRegPalette.mutedSlate,
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildCompletedSection(VolunteerRegistrationL10n l10n) {
    if (widget.completedTasks.isEmpty) {
      return [
        _EmptyCard(
          icon: Icons.check_circle_outline_rounded,
          title: l10n.noCompletedTasksTitle,
          body: l10n.noCancelledTasksBody,
          l10n: l10n,
        ),
      ];
    }
    return [
      for (var i = 0; i < widget.completedTasks.length; i++) ...[
        if (i > 0) const SizedBox(height: 12),
        Container(
          key: Key('volunteer_my_tasks_completed_card_${widget.completedTasks[i].id}'),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: VolunteerRegPalette.cardBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: Color(0xFF15803D),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.completedTasks[i].title,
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
                      '${widget.completedTasks[i].referenceCode ?? widget.completedTasks[i].id} · ${_destinationLabel(widget.completedTasks[i])}',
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
              if (widget.completedTasks[i].deliveryConfirmation?.confirmedAt !=
                  null)
                Text(
                  _formatDateTime(
                    widget.completedTasks[i].deliveryConfirmation!.confirmedAt,
                  ),
                  style: const TextStyle(
                    fontSize: 12,
                    color: VolunteerRegPalette.mutedSlate,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ),
      ],
    ];
  }

  List<Widget> _buildCancelledSection(VolunteerRegistrationL10n l10n) {
    if (widget.cancelledTasks.isEmpty) {
      return [
        _EmptyCard(
          key: const Key('volunteer_my_tasks_no_cancelled_card'),
          icon: Icons.assignment_outlined,
          title: l10n.noCancelledTasksTitle,
          body: l10n.noCancelledTasksBody,
          l10n: l10n,
        ),
        const SizedBox(height: 22),
        ElevatedButton(
          key: const Key('volunteer_my_tasks_find_new_button'),
          onPressed: _handleFindNewTasks,
          style: ElevatedButton.styleFrom(
            elevation: 0,
            backgroundColor: VolunteerRegPalette.accentTeal,
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(25),
            ),
          ),
          child: Text(
            l10n.findNewTasksButton,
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
      ];
    }
    return [
      for (var i = 0; i < widget.cancelledTasks.length; i++) ...[
        if (i > 0) const SizedBox(height: 12),
        Container(
          key: Key(
            'volunteer_my_tasks_cancelled_card_${widget.cancelledTasks[i].task.id}',
          ),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: VolunteerRegPalette.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.cancelledTasks[i].task.title,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: VolunteerRegPalette.navy,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.cancelledTasks[i].reason,
                style: l10n.applyStyle(
                  const TextStyle(
                    fontSize: 13,
                    color: VolunteerRegPalette.mutedSlate,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ];
  }
}

class _EmptyCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final VolunteerRegistrationL10n l10n;

  const _EmptyCard({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    required this.l10n,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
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
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0xFFE5F6F4),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              icon,
              color: VolunteerRegPalette.accentTeal,
              size: 26,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: VolunteerRegPalette.navy,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            textAlign: TextAlign.center,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 13.5,
                color: VolunteerRegPalette.mutedSlate,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
