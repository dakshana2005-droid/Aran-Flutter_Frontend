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
import 'volunteer_task_details_screen.dart';

typedef VolunteerMarkNotificationReadCallback = Future<bool> Function(
  String notificationId,
);
typedef VolunteerMarkAllNotificationsReadCallback = Future<bool> Function();

/// Screens 46–49: Volunteer Notifications screen.
///
/// Supports All and Unread primary tabs combined with All / Tasks / Alerts /
/// System category filters, live unread counts, Mark all as read, Offline
/// cached mode (Screen 48), and the Screen 49 empty unread state ("0 unread"
/// + "You're all caught up").
class VolunteerNotificationsScreen extends StatefulWidget {
  final VolunteerApplicationRecord applicationRecord;
  final VolunteerNotificationFeedState initialFeedState;
  final VolunteerLanguage initialLanguage;
  final bool hasInternetConnection;
  final VolunteerNotificationPrimaryTab initialPrimaryTab;
  final VolunteerMarkNotificationReadCallback? onMarkAsRead;
  final VolunteerMarkAllNotificationsReadCallback? onMarkAllAsRead;
  final ValueChanged<VolunteerNotificationItem>? onViewAffectedArea;
  final ValueChanged<VolunteerTaskItem>? onViewTask;
  final ValueChanged<VolunteerNotificationItem>? onReportSecurityConcern;
  final ValueChanged<int>? onUnreadCountChanged;
  final ValueChanged<VolunteerNavTab>? onTabSelected;
  final Future<void> Function()? onSosTriggered;

  const VolunteerNotificationsScreen({
    super.key,
    required this.applicationRecord,
    required this.initialFeedState,
    this.initialLanguage = VolunteerLanguage.en,
    this.hasInternetConnection = true,
    this.initialPrimaryTab = VolunteerNotificationPrimaryTab.all,
    this.onMarkAsRead,
    this.onMarkAllAsRead,
    this.onViewAffectedArea,
    this.onViewTask,
    this.onReportSecurityConcern,
    this.onUnreadCountChanged,
    this.onTabSelected,
    this.onSosTriggered,
  });

  @override
  State<VolunteerNotificationsScreen> createState() =>
      _VolunteerNotificationsScreenState();
}

class _VolunteerNotificationsScreenState
    extends State<VolunteerNotificationsScreen> {
  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  late VolunteerNotificationFeedState _feedState;
  late VolunteerNotificationPrimaryTab _primaryTab;
  VolunteerNotificationCategory _category = VolunteerNotificationCategory.all;
  bool _isMarkingAll = false;
  bool _isOpeningSos = false;

  VolunteerRegistrationL10n get _l10n =>
      VolunteerRegistrationL10n(widget.initialLanguage);

  bool get _isAuthorized => widget.applicationRecord.canAccessVolunteerDashboard;

  @override
  void initState() {
    super.initState();
    _feedState = widget.initialFeedState;
    _primaryTab = widget.initialPrimaryTab;
  }

  String _formatTime(DateTime dt) {
    final hour24 = dt.hour;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = hour24 == 0 ? 12 : (hour24 > 12 ? hour24 - 12 : hour24);
    return '$hour12:$minute $period';
  }

  String _formatDate(DateTime dt) =>
      'Today, ${dt.day} ${_months[dt.month - 1]}';

  List<VolunteerNotificationItem> get _visibleItems {
    return _feedState.items.where((item) {
      if (_primaryTab == VolunteerNotificationPrimaryTab.unread &&
          !item.isUnread) {
        return false;
      }
      if (_category != VolunteerNotificationCategory.all &&
          item.category != _category) {
        return false;
      }
      return true;
    }).toList();
  }

  Future<void> _handleMarkAllAsRead() async {
    if (_isMarkingAll || _feedState.unreadCount == 0) return;
    final l10n = _l10n;
    if (!widget.hasInternetConnection && widget.onMarkAllAsRead == null) {
      _showSnackBar(l10n.verificationNetworkError, isError: true);
      return;
    }
    setState(() => _isMarkingAll = true);
    var ok = true;
    if (widget.onMarkAllAsRead != null) {
      try {
        ok = await widget.onMarkAllAsRead!();
      } catch (_) {
        ok = false;
      }
    } else if (!widget.hasInternetConnection) {
      ok = false;
    }
    if (!mounted) return;
    setState(() {
      _isMarkingAll = false;
      if (ok) {
        _feedState = _feedState.copyWith(
          items: _feedState.items
              .map((e) => e.copyWith(isUnread: false))
              .toList(),
        );
      }
    });
    if (ok) {
      widget.onUnreadCountChanged?.call(_feedState.unreadCount);
    } else {
      _showSnackBar(l10n.verificationNetworkError, isError: true);
    }
  }

  Future<void> _handleMarkItemRead(VolunteerNotificationItem item) async {
    if (!item.isUnread) return;
    var ok = true;
    if (widget.onMarkAsRead != null) {
      try {
        ok = await widget.onMarkAsRead!(item.id);
      } catch (_) {
        ok = false;
      }
    } else if (!widget.hasInternetConnection) {
      ok = false;
    }
    if (!mounted || !ok) return;
    setState(() {
      _feedState = _feedState.copyWith(
        items: _feedState.items
            .map((e) => e.id == item.id ? e.copyWith(isUnread: false) : e)
            .toList(),
      );
    });
    widget.onUnreadCountChanged?.call(_feedState.unreadCount);
  }

  void _handleViewTask(VolunteerNotificationItem item) {
    final l10n = _l10n;
    if (!item.isTaskAvailable || item.taskItem == null) {
      _showSnackBar(l10n.taskUnavailableNotice, isError: true);
      return;
    }
    if (widget.onViewTask != null) {
      widget.onViewTask!(item.taskItem!);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/volunteer-task-details'),
        builder: (_) => VolunteerTaskDetailsScreen(
          applicationRecord: widget.applicationRecord,
          task: item.taskItem!,
          initialLanguage: widget.initialLanguage,
          unreadNotificationCount: _feedState.unreadCount,
          hasInternetConnection: widget.hasInternetConnection,
          onTabSelected: widget.onTabSelected,
          onSosTriggered: widget.onSosTriggered,
          isVolunteerAvailable: true,
        ),
      ),
    );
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
    final visible = _visibleItems;
    final unreadCount = _feedState.unreadCount;
    final lastUpdatedText = _feedState.lastUpdated != null
        ? _formatTime(_feedState.lastUpdated!)
        : null;
    final subtitleText = !widget.hasInternetConnection
        ? (_feedState.isSavedOnPhone
            ? l10n.notificationsSavedOnPhone
            : l10n.notificationsInMemoryOffline)
        : (_feedState.lastUpdated != null
            ? _formatDate(_feedState.lastUpdated!)
            : null);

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
              leadingButtonKey:
                  const Key('volunteer_notifications_back_button'),
              showLeadingButton: true,
              alignLeadingInTitleRow: true,
              showLanguageSelector: false,
              trailingAction: VolunteerHeaderNotificationBell(
                buttonKey: const Key('volunteer_notifications_bell_button'),
                unreadCount: unreadCount,
                tooltip: l10n.notificationsHeading,
                onTap: () {},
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
                                          l10n.notificationsTitle,
                                          key: const Key(
                                            'volunteer_notifications_title',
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
                                        if (subtitleText != null) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            subtitleText,
                                            key: const Key(
                                              'volunteer_notifications_subtitle',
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
                              _buildPrimaryTabs(l10n, unreadCount),
                              const SizedBox(height: 12),
                              _buildCategoryFilters(l10n),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(
                                    child: Text(
                                      l10n.notificationsUnreadCount(
                                        unreadCount,
                                      ),
                                      key: const Key(
                                        'volunteer_notifications_unread_count_label',
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: l10n.applyStyle(
                                        const TextStyle(
                                          fontSize: 12.5,
                                          color: VolunteerRegPalette.mutedSlate,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (unreadCount > 0) ...[
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: InkWell(
                                        key: const Key(
                                          'volunteer_notifications_mark_all_read',
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                        onTap: _isMarkingAll
                                            ? null
                                            : _handleMarkAllAsRead,
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 4,
                                            vertical: 2,
                                          ),
                                          child: Text(
                                            l10n.markAllAsReadAction,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            textAlign: TextAlign.right,
                                            style: l10n.applyStyle(
                                              const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w700,
                                                color: VolunteerRegPalette
                                                    .accentTeal,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              if (!widget.hasInternetConnection) ...[
                                const SizedBox(height: 12),
                                Container(
                                  key: const Key(
                                    'volunteer_notifications_offline_banner',
                                  ),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFFBEB),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: const Color(0xFFFDE68A),
                                    ),
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Icon(
                                        Icons.info_outline_rounded,
                                        size: 18,
                                        color: Color(0xFFD97706),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          l10n.notificationsOfflineBanner(
                                            lastUpdatedText,
                                          ),
                                          style: l10n.applyStyle(
                                            const TextStyle(
                                              fontSize: 12.5,
                                              color: Color(0xFF78350F),
                                              height: 1.35,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              const SizedBox(height: 14),
                              if (visible.isEmpty)
                                _buildEmptyState(l10n)
                              else
                                for (var i = 0; i < visible.length; i++) ...[
                                  if (i > 0) const SizedBox(height: 12),
                                  _buildNotificationCard(l10n, visible[i]),
                                ],
                            ],
                          ),
                        ),
                ),
              ),
            ),
            VolunteerBottomNavBar(
              l10n: l10n,
              activeTab: VolunteerNavTab.home,
              onTabSelected: (tab) {
                if (widget.onTabSelected != null) {
                  widget.onTabSelected!(tab);
                  return;
                }
                if (tab == VolunteerNavTab.home) {
                  Navigator.of(context).maybePop();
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

  Widget _buildPrimaryTabs(VolunteerRegistrationL10n l10n, int unreadCount) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFE9EEF2),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              key: const Key('volunteer_notifications_tab_all'),
              onTap: () => setState(
                () => _primaryTab = VolunteerNotificationPrimaryTab.all,
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: _primaryTab == VolunteerNotificationPrimaryTab.all
                      ? Colors.white
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  l10n.notificationsAllTab,
                  textAlign: TextAlign.center,
                  style: l10n.applyStyle(
                    TextStyle(
                      fontSize: 13,
                      fontWeight:
                          _primaryTab == VolunteerNotificationPrimaryTab.all
                              ? FontWeight.w800
                              : FontWeight.w600,
                      color:
                          _primaryTab == VolunteerNotificationPrimaryTab.all
                              ? VolunteerRegPalette.navy
                              : VolunteerRegPalette.mutedSlate,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              key: const Key('volunteer_notifications_tab_unread'),
              onTap: () => setState(
                () => _primaryTab = VolunteerNotificationPrimaryTab.unread,
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: _primaryTab == VolunteerNotificationPrimaryTab.unread
                      ? Colors.white
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  l10n.notificationsUnreadTab(unreadCount),
                  textAlign: TextAlign.center,
                  style: l10n.applyStyle(
                    TextStyle(
                      fontSize: 13,
                      fontWeight:
                          _primaryTab == VolunteerNotificationPrimaryTab.unread
                              ? FontWeight.w800
                              : FontWeight.w600,
                      color:
                          _primaryTab == VolunteerNotificationPrimaryTab.unread
                              ? VolunteerRegPalette.navy
                              : VolunteerRegPalette.mutedSlate,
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

  Widget _buildCategoryFilters(VolunteerRegistrationL10n l10n) {
    final cats = [
      (VolunteerNotificationCategory.all, l10n.notificationsCatAll),
      (VolunteerNotificationCategory.tasks, l10n.notificationsCatTasks),
      (VolunteerNotificationCategory.alerts, l10n.notificationsCatAlerts),
      (VolunteerNotificationCategory.system, l10n.notificationsCatSystem),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < cats.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            ChoiceChip(
              key: Key('volunteer_notifications_cat_${cats[i].$1.name}'),
              selected: _category == cats[i].$1,
              showCheckmark: false,
              onSelected: (_) => setState(() => _category = cats[i].$1),
              backgroundColor: Colors.white,
              selectedColor: VolunteerRegPalette.accentTeal,
              side: BorderSide(
                color: _category == cats[i].$1
                    ? VolunteerRegPalette.accentTeal
                    : VolunteerRegPalette.cardBorder,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_category == cats[i].$1) ...[
                    const Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    cats[i].$2,
                    style: l10n.applyStyle(
                      TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _category == cats[i].$1
                            ? Colors.white
                            : VolunteerRegPalette.navy,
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

  Widget _buildEmptyState(VolunteerRegistrationL10n l10n) {
    return Container(
      key: const Key('volunteer_notifications_empty_card'),
      padding: const EdgeInsets.fromLTRB(20, 30, 20, 30),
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
            child: const Icon(
              Icons.notifications_none_rounded,
              color: VolunteerRegPalette.accentTeal,
              size: 26,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            l10n.allCaughtUpTitle,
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
            l10n.allCaughtUpSubtitle,
            textAlign: TextAlign.center,
            style: l10n.applyStyle(
              const TextStyle(
                fontSize: 13.5,
                color: VolunteerRegPalette.mutedSlate,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationCard(
    VolunteerRegistrationL10n l10n,
    VolunteerNotificationItem item,
  ) {
    if (item.kind == VolunteerNotificationKind.disasterAlert) {
      return Container(
        key: Key('volunteer_notification_card_${item.id}'),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBEB),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFFCD34D)),
        ),
        child: InkWell(
          onTap: () => _handleMarkItemRead(item),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.warning_amber_rounded,
                      color: Color(0xFFD97706),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                l10n.disasterAlertEyebrow,
                                style: l10n.applyStyle(
                                  const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF92400E),
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ),
                            ),
                            Text(
                              item.timeLabel,
                              style: const TextStyle(
                                fontSize: 12,
                                color: VolunteerRegPalette.mutedSlate,
                              ),
                            ),
                            if (item.isUnread) ...[
                              const SizedBox(width: 6),
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: VolunteerRegPalette.accentTeal,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.title,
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
                          item.body,
                          style: l10n.applyStyle(
                            const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF78350F),
                              height: 1.35,
                            ),
                          ),
                        ),
                        if ((item.officialSource ?? '').isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            item.officialSource!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: VolunteerRegPalette.mutedSlate,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                        if (item.isSimulated) ...[
                          const SizedBox(height: 4),
                          const Text(
                            'DEV PREVIEW · Simulated alert',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF92400E),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              if (widget.onViewAffectedArea != null) ...[
                const SizedBox(height: 10),
                InkWell(
                  key: Key('volunteer_notification_view_area_${item.id}'),
                  onTap: () => widget.onViewAffectedArea!(item),
                  child: Text(
                    l10n.viewAffectedAreaAction,
                    style: l10n.applyStyle(
                      const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: VolunteerRegPalette.accentTeal,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    final (iconData, iconBg, iconColor) = switch (item.kind) {
      VolunteerNotificationKind.accountSecurity => (
          Icons.security_rounded,
          const Color(0xFFFEF2F2),
          VolunteerRegPalette.requiredRed,
        ),
      VolunteerNotificationKind.newDonationTask => (
          Icons.inventory_2_outlined,
          const Color(0xFFE5F6F4),
          VolunteerRegPalette.accentTeal,
        ),
      VolunteerNotificationKind.deliveryCompleted => (
          Icons.check_rounded,
          const Color(0xFFECFDF5),
          const Color(0xFF15803D),
        ),
      VolunteerNotificationKind.savedItemsSynced => (
          Icons.sync_rounded,
          const Color(0xFFF3F6F8),
          VolunteerRegPalette.navy,
        ),
      VolunteerNotificationKind.taskCancelled => (
          Icons.cancel_outlined,
          const Color(0xFFF3F6F8),
          VolunteerRegPalette.mutedSlate,
        ),
      VolunteerNotificationKind.disasterAlert => (
          Icons.warning_amber_rounded,
          const Color(0xFFFEF3C7),
          const Color(0xFFD97706),
        ),
    };

    return Container(
      key: Key('volunteer_notification_card_${item.id}'),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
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
        onTap: () => _handleMarkItemRead(item),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(iconData, color: iconColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          style: l10n.applyStyle(
                            const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: VolunteerRegPalette.navy,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        item.timeLabel,
                        style: const TextStyle(
                          fontSize: 12,
                          color: VolunteerRegPalette.mutedSlate,
                        ),
                      ),
                      if (item.isUnread) ...[
                        const SizedBox(width: 6),
                        Container(
                          margin: const EdgeInsets.only(top: 4),
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: VolunteerRegPalette.accentTeal,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.body,
                    style: l10n.applyStyle(
                      const TextStyle(
                        fontSize: 13,
                        color: VolunteerRegPalette.mutedSlate,
                        height: 1.35,
                      ),
                    ),
                  ),
                  if (item.kind == VolunteerNotificationKind.accountSecurity &&
                      item.supportsNotMeAction &&
                      widget.onReportSecurityConcern != null) ...[
                    const SizedBox(height: 8),
                    InkWell(
                      key: Key('volunteer_notification_not_me_${item.id}'),
                      onTap: () => widget.onReportSecurityConcern!(item),
                      child: Text(
                        l10n.itsNotMeAction,
                        style: l10n.applyStyle(
                          const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: VolunteerRegPalette.requiredRed,
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (item.kind ==
                      VolunteerNotificationKind.newDonationTask) ...[
                    const SizedBox(height: 10),
                    OutlinedButton(
                      key: Key('volunteer_notification_view_task_${item.id}'),
                      onPressed: () => _handleViewTask(item),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: VolunteerRegPalette.accentTeal,
                        side: const BorderSide(
                          color: VolunteerRegPalette.accentTeal,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 8,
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
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
