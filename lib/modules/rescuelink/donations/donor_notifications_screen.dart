import 'package:flutter/material.dart';
import 'donor_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/routes/app_router.dart';
import '../widgets/rescuelink_background.dart';
import '../widgets/rescuelink_donor_bottom_nav.dart';
import 'donation_needs_screen.dart';
import 'pickup_request_status_screen.dart';
import 'pickup_verification_screen.dart';

enum DonorNotificationCategory {
  volunteerAccepted,
  pickupRequestUpdate,
  pickupVerificationReady,
  reliefAlert,
  donationCollected,
  donationDelivered,
}

class DonorNotificationItem {
  DonorNotificationItem({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.timestamp,
    this.isRead = false,
    this.isDemo = false,
    this.area,
    this.referenceId,
  });

  final String id;
  final String title;
  final String description;
  final DonorNotificationCategory category;
  final DateTime timestamp;
  bool isRead;
  final bool isDemo;
  final String? area;
  final String? referenceId;

  DonorNotificationItem copyWith({bool? isRead}) {
    return DonorNotificationItem(
      id: id,
      title: title,
      description: description,
      category: category,
      timestamp: timestamp,
      isRead: isRead ?? this.isRead,
      isDemo: isDemo,
      area: area,
      referenceId: referenceId,
    );
  }
}

/// Shared local notification store for the RescueLink LK donor offline demo.
/// Preserves read/unread state across navigation and updates bell indicators.
class DonorNotificationsStore {
  DonorNotificationsStore._();
  static final DonorNotificationsStore instance = DonorNotificationsStore._();

  final Set<String> _readIds = {};
  final ValueNotifier<int> unreadCountNotifier = ValueNotifier<int>(3);
  String _lastArea = 'Mannar';

  /// RescueLink notifications from the server (live donor mode).
  List<DonorNotificationItem> serverItems = const [];

  /// Called when a signed-in donor opens donor mode: no sample notifications.
  void enterLiveMode() {
    _readIds.clear();
    serverItems = const [];
    unreadCountNotifier.value = 0;
  }

  /// Leaving donor mode restores the preview's sample state.
  void exitLiveMode() {
    serverItems = const [];
    resetForTest();
  }

  /// Loads the donor's RescueLink notifications from the server.
  Future<void> loadServerItems(BuildContext context) async {
    if (!DonorModeSession.isLive) return;
    final ProviderContainer container;
    try {
      container = ProviderScope.containerOf(context, listen: false);
    } catch (_) {
      return;
    }
    try {
      final response = await container
          .read(apiClientProvider)
          .get<List<Map<String, dynamic>>>(
            '/notifications',
            queryParameters: const {'Page': 1, 'PageSize': 50},
            requiresAuth: true,
            decoder: (json) {
              final items = json is Map ? json['items'] : null;
              return items is List
                  ? items
                        .whereType<Map>()
                        .map((e) => Map<String, dynamic>.from(e))
                        .toList()
                  : const <Map<String, dynamic>>[];
            },
          );
      final list = <DonorNotificationItem>[];
      for (final n in response.data ?? const <Map<String, dynamic>>[]) {
        if (n['module'] != 'RescueLink') continue;
        final refId = n['referenceId']?.toString();
        DonationPledge? pledge;
        for (final p in DemonstrationDonationStore.instance.pledges) {
          if (refId != null &&
              (p.deliveryId == refId || p.donationId == refId)) {
            pledge = p;
            break;
          }
        }
        final id = 'srv_${n['notificationId']}';
        if (n['isRead'] == true) _readIds.add(id);
        list.add(
          DonorNotificationItem(
            id: id,
            title: n['title']?.toString() ?? 'Update',
            description: n['message']?.toString() ?? '',
            category: DonorNotificationCategory.pickupRequestUpdate,
            timestamp:
                DateTime.tryParse(n['createdAt']?.toString() ?? '')?.toLocal() ??
                DateTime.now(),
            area: pledge?.area,
            referenceId: pledge?.referenceId,
          ),
        );
      }
      serverItems = list;
    } catch (_) {
      // Offline: keep what we have.
    }
  }

  /// Marks a server notification read on the server too (best effort).
  void markServerRead(BuildContext context, String id) {
    if (!id.startsWith('srv_')) return;
    try {
      ProviderScope.containerOf(context, listen: false)
          .read(apiClientProvider)
          .patch<void>(
            '/notifications/${id.substring(4)}/read',
            requiresAuth: true,
          )
          .ignore();
    } catch (_) {}
  }

  void resetForTest() {
    _readIds.clear();
    _lastArea = 'Mannar';
    unreadCountNotifier.value = 3;
  }

  List<DonorNotificationItem> notificationsForArea(
    String area, {
    DateTime? now,
    List<DonorNotificationItem>? customNotifications,
  }) {
    final currentNow = now ?? DateTime.now();
    final effectiveArea = area.trim().isNotEmpty ? area.trim() : 'Mannar';
    _lastArea = effectiveArea;

    if (customNotifications != null) {
      final seen = <String>{};
      final list = <DonorNotificationItem>[];
      for (final item in customNotifications) {
        if (seen.add(item.id)) {
          list.add(
            item.copyWith(isRead: item.isRead || _readIds.contains(item.id)),
          );
        }
      }
      list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      unreadCountNotifier.value = list.where((n) => !n.isRead).length;
      return list;
    }

    final seen = <String>{};
    final items = <DonorNotificationItem>[];

    void addUnique(DonorNotificationItem item) {
      if (seen.add(item.id)) {
        items.add(item.copyWith(isRead: _readIds.contains(item.id)));
      }
    }

    // Generate notifications from local donation workflow events without
    // exposing OTPs or private contact details.
    for (final pledge in DemonstrationDonationStore.instance.pledges) {
      final ref = pledge.referenceId;
      final statusLower = pledge.submissionStatus.toLowerCase();
      final isDelivered =
          (statusLower.contains('deliver') &&
              !statusLower.contains('not deliver')) ||
          statusLower.contains('complet');

      if (isDelivered) {
        addUnique(
          DonorNotificationItem(
            id: 'delivered_$ref',
            title: 'Donation Delivered',
            description:
                'Donation $ref has been marked delivered to ${pledge.reliefCentre}.',
            category: DonorNotificationCategory.donationDelivered,
            timestamp: pledge.createdAt,
            isDemo: !pledge.isSubmittedToBackend,
            area: pledge.area,
            referenceId: ref,
          ),
        );
        continue;
      }

      if (pledge.fulfillmentType == DonationFulfillmentType.pickup) {
        final pickupState = PickupWorkflowStore.instance.findState(ref);
        if (pickupState != null) {
          switch (pickupState.stage) {
            case PickupStage.pendingConfirmation:
              addUnique(
                DonorNotificationItem(
                  id: 'pending_$ref',
                  title: 'Pickup Request Update',
                  description:
                      'Pickup request $ref is awaiting volunteer confirmation in ${pledge.area}.',
                  category: DonorNotificationCategory.pickupRequestUpdate,
                  timestamp: pledge.createdAt,
                  isDemo: !pledge.isSubmittedToBackend,
                  area: pledge.area,
                  referenceId: ref,
                ),
              );
            case PickupStage.volunteerAccepted:
              addUnique(
                DonorNotificationItem(
                  id: 'accepted_$ref',
                  title: 'Volunteer Accepted',
                  description:
                      'A volunteer has accepted pickup request $ref in ${pledge.area}.',
                  category: DonorNotificationCategory.volunteerAccepted,
                  timestamp: pledge.createdAt.add(const Duration(minutes: 1)),
                  isDemo: !pledge.isSubmittedToBackend,
                  area: pledge.area,
                  referenceId: ref,
                ),
              );
              addUnique(
                DonorNotificationItem(
                  id: 'verify_$ref',
                  title: 'Pickup Verification Ready',
                  description:
                      'Your pickup QR code and verification code are available for $ref.',
                  category: DonorNotificationCategory.pickupVerificationReady,
                  timestamp: pledge.createdAt.add(const Duration(minutes: 2)),
                  isDemo: !pledge.isSubmittedToBackend,
                  area: pledge.area,
                  referenceId: ref,
                ),
              );
            case PickupStage.collected:
              addUnique(
                DonorNotificationItem(
                  id: 'collected_$ref',
                  title: 'Donation Collected',
                  description:
                      'Items for $ref have been collected and are in transit.',
                  category: DonorNotificationCategory.donationCollected,
                  timestamp: pickupState.collectedAt ?? pledge.createdAt,
                  isDemo: !pledge.isSubmittedToBackend,
                  area: pledge.area,
                  referenceId: ref,
                ),
              );
          }
        }
      }
    }

    if (DonorModeSession.isLive) {
      // Real donor: server notifications and live relief needs, no samples.
      for (final item in serverItems) {
        addUnique(item);
      }
      for (final need in DonorModeSession.liveNeeds ?? const []) {
        if (!need.area.toLowerCase().contains(effectiveArea.toLowerCase())) {
          continue;
        }
        final names = need.items.map((i) => i.name).take(3).join(', ');
        addUnique(
          DonorNotificationItem(
            id: 'need_${need.id}',
            title: 'Relief Need in ${need.area}',
            description: names.isEmpty
                ? 'People in ${need.area} need help (${need.urgency} urgency).'
                : '$names needed in ${need.area} (${need.urgency} urgency).',
            category: DonorNotificationCategory.reliefAlert,
            timestamp: need.createdAt ?? currentNow,
            area: need.area,
          ),
        );
      }
      items.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      unreadCountNotifier.value = items.where((n) => !n.isRead).length;
      return items;
    }

    // Offline demo sample notifications
    addUnique(
      DonorNotificationItem(
        id: 'demo_volunteer_accepted',
        title: 'Volunteer Accepted',
        description: 'A volunteer has accepted your donation pickup request.',
        category: DonorNotificationCategory.volunteerAccepted,
        timestamp: currentNow.subtract(const Duration(minutes: 2)),
        isDemo: true,
        area: effectiveArea,
      ),
    );
    addUnique(
      DonorNotificationItem(
        id: 'demo_relief_needs_$effectiveArea',
        title: 'New Relief Needs',
        description:
            'Food packs and drinking water are needed in $effectiveArea.',
        category: DonorNotificationCategory.reliefAlert,
        timestamp: currentNow.subtract(const Duration(minutes: 25)),
        isDemo: true,
        area: effectiveArea,
      ),
    );
    addUnique(
      DonorNotificationItem(
        id: 'demo_verification_ready',
        title: 'Pickup Verification Ready',
        description: 'Your pickup QR code and verification code are available.',
        category: DonorNotificationCategory.pickupVerificationReady,
        timestamp: currentNow.subtract(const Duration(hours: 1)),
        isDemo: true,
        area: effectiveArea,
      ),
    );

    items.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    unreadCountNotifier.value = items.where((n) => !n.isRead).length;
    return items;
  }

  void markAsRead(
    String id, {
    String? area,
    List<DonorNotificationItem>? customNotifications,
  }) {
    _readIds.add(id);
    notificationsForArea(
      area ?? _lastArea,
      customNotifications: customNotifications,
    );
  }

  void markAllAsRead(
    List<DonorNotificationItem> currentItems, {
    String? area,
    List<DonorNotificationItem>? customNotifications,
  }) {
    for (final item in currentItems) {
      _readIds.add(item.id);
    }
    notificationsForArea(
      area ?? _lastArea,
      customNotifications: customNotifications,
    );
  }
}

class DonorNotificationsScreen extends StatefulWidget {
  const DonorNotificationsScreen({
    super.key,
    this.area = 'Mannar',
    this.customNotifications,
  });

  final String area;
  final List<DonorNotificationItem>? customNotifications;

  @override
  State<DonorNotificationsScreen> createState() =>
      _DonorNotificationsScreenState();
}

class _DonorNotificationsScreenState extends State<DonorNotificationsScreen> {
  static const Color _navy = Color(0xFF081344);
  static const Color _teal = Color(0xFF007C80);
  static const Color _secondary = Color(0xFF4A5568);
  static const Color _iconMint = Color(0xFFE8F7F6);

  int _selectedTab = 0; // 0 = All, 1 = Unread, 2 = Relief Alerts

  List<DonorNotificationItem> get _allNotifications =>
      DonorNotificationsStore.instance.notificationsForArea(
        widget.area,
        customNotifications: widget.customNotifications,
      );

  List<DonorNotificationItem> get _filteredNotifications {
    final all = _allNotifications;
    return switch (_selectedTab) {
      1 => all.where((n) => !n.isRead).toList(),
      2 =>
        all
            .where((n) => n.category == DonorNotificationCategory.reliefAlert)
            .toList(),
      _ => all,
    };
  }

  bool _isToday(DateTime dt) {
    final now = DateTime.now();
    return dt.year == now.year && dt.month == now.month && dt.day == now.day;
  }

  String _relativeTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes == 1) return '1 minute ago';
    if (diff.inMinutes < 60) return '${diff.inMinutes} minutes ago';
    if (diff.inHours == 1) return '1 hour ago';
    if (diff.inHours < 24) return '${diff.inHours} hours ago';
    if (diff.inDays == 1) return 'Yesterday';
    return '${diff.inDays} days ago';
  }

  IconData _iconForCategory(DonorNotificationCategory category) {
    return switch (category) {
      DonorNotificationCategory.volunteerAccepted => Icons.how_to_reg_outlined,
      DonorNotificationCategory.pickupRequestUpdate =>
        Icons.local_shipping_outlined,
      DonorNotificationCategory.pickupVerificationReady =>
        Icons.qr_code_2_rounded,
      DonorNotificationCategory.reliefAlert => Icons.inventory_2_outlined,
      DonorNotificationCategory.donationCollected =>
        Icons.check_circle_outline_rounded,
      DonorNotificationCategory.donationDelivered =>
        Icons.volunteer_activism_outlined,
    };
  }

  void _markAllAsRead() {
    final items = _allNotifications;
    if (DonorModeSession.isLive) {
      try {
        ProviderScope.containerOf(context, listen: false)
            .read(apiClientProvider)
            .patch<void>('/notifications/read-all', requiresAuth: true)
            .ignore();
      } catch (_) {}
    }
    setState(() {
      DonorNotificationsStore.instance.markAllAsRead(
        items,
        area: widget.area,
        customNotifications: widget.customNotifications,
      );
    });
  }

  @override
  void initState() {
    super.initState();
    if (DonorModeSession.isLive && widget.customNotifications == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        final store = DonorNotificationsStore.instance;
        await Future.wait([
          store.loadServerItems(context),
          if (DonorModeSession.liveNeeds == null)
            DonorModeSession.loadNeeds(context),
        ]);
        if (mounted) setState(() {});
      });
    }
  }

  void _onTapNotification(DonorNotificationItem item) {
    DonorNotificationsStore.instance.markServerRead(context, item.id);
    setState(() {
      DonorNotificationsStore.instance.markAsRead(
        item.id,
        area: widget.area,
        customNotifications: widget.customNotifications,
      );
    });

    final targetArea = (item.area ?? widget.area).trim().isNotEmpty
        ? (item.area ?? widget.area).trim()
        : 'Mannar';

    switch (item.category) {
      case DonorNotificationCategory.reliefAlert:
        Navigator.of(context).push(
          instantDonorRoute((context) => DonationNeedsScreen(area: targetArea)),
        );
      case DonorNotificationCategory.donationCollected:
        Navigator.of(context).push(
          instantDonorRoute(
            (context) =>
                MyDonationsScreen(area: targetArea, initialTabIndex: 1),
          ),
        );
      case DonorNotificationCategory.donationDelivered:
        Navigator.of(context).push(
          instantDonorRoute(
            (context) =>
                MyDonationsScreen(area: targetArea, initialTabIndex: 2),
          ),
        );
      case DonorNotificationCategory.pickupRequestUpdate:
      case DonorNotificationCategory.volunteerAccepted:
      case DonorNotificationCategory.pickupVerificationReady:
        final pledge = _findMatchingPledge(item.referenceId);
        if (pledge == null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: DText(
                  DonorModeSession.isLive
                      ? 'Open My Donations to see the latest status.'
                      : 'Demo notification — create a pickup donation to open live verification.',
                ),
                behavior: SnackBarBehavior.floating,
              ),
            );
          return;
        }
        final state = PickupWorkflowStore.instance.stateFor(pledge);
        final screen = state.stage == PickupStage.pendingConfirmation
            ? PickupRequestStatusScreen(pledge: pledge)
            : PickupVerificationScreen(pledge: pledge);
        Navigator.of(context).push(instantDonorRoute((context) => screen));
    }
  }

  DonationPledge? _findMatchingPledge(String? referenceId) {
    if (referenceId == null || referenceId.trim().isEmpty) return null;
    for (final pledge in DemonstrationDonationStore.instance.pledges) {
      if (pledge.referenceId == referenceId) return pledge;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final visible = _filteredNotifications;
    final todayItems = visible.where((n) => _isToday(n.timestamp)).toList();
    final earlierItems = visible.where((n) => !_isToday(n.timestamp)).toList();

    return DonorModuleTheme(
      child: Scaffold(
        backgroundColor: const Color(0xFFD6F0FC),
        body: RescueLinkSecondaryBackground(
          child: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: _buildHeader(context),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                      child: _buildFilterTabs(),
                    ),
                    Expanded(
                      child: visible.isEmpty
                          ? _buildEmptyState()
                          : SingleChildScrollView(
                              physics: const BouncingScrollPhysics(),
                              padding: EdgeInsets.fromLTRB(
                                16,
                                4,
                                16,
                                24 + MediaQuery.paddingOf(context).bottom,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (todayItems.isNotEmpty) ...[
                                    _buildGroupHeading('TODAY'),
                                    const SizedBox(height: 8),
                                    for (
                                      int i = 0;
                                      i < todayItems.length;
                                      i++
                                    ) ...[
                                      _buildNotificationCard(todayItems[i]),
                                      if (i < todayItems.length - 1)
                                        const SizedBox(height: 10),
                                    ],
                                  ],
                                  if (earlierItems.isNotEmpty) ...[
                                    if (todayItems.isNotEmpty)
                                      const SizedBox(height: 18),
                                    _buildGroupHeading('EARLIER'),
                                    const SizedBox(height: 8),
                                    for (
                                      int i = 0;
                                      i < earlierItems.length;
                                      i++
                                    ) ...[
                                      _buildNotificationCard(earlierItems[i]),
                                      if (i < earlierItems.length - 1)
                                        const SizedBox(height: 10),
                                    ],
                                  ],
                                ],
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Tooltip(
              message: 'Back',
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => Navigator.of(context).pop(),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: _navy.withValues(alpha: 0.1),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.arrow_back_rounded,
                      color: _navy,
                      size: 22,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: RescueLinkHeaderLogo(),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Expanded(
              child: DText(
                'Notifications',
                style: TextStyle(
                  color: _navy,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.4,
                ),
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: _markAllAsRead,
              style: TextButton.styleFrom(
                foregroundColor: _teal,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const DText(
                'Mark all as read',
                style: TextStyle(
                  color: _teal,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFilterTabs() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFD6EEF0), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0E081344),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          _buildTabButton('All', 0),
          _buildTabButton('Unread', 1),
          _buildTabButton('Relief Alerts', 2),
        ],
      ),
    );
  }

  Widget _buildTabButton(String label, int index) {
    final isSelected = _selectedTab == index;
    return Expanded(
      child: Material(
        color: isSelected ? _teal : Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            if (_selectedTab != index) {
              setState(() => _selectedTab = index);
            }
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            child: DText(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: isSelected ? Colors.white : _navy,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGroupHeading(String title) {
    return DText(
      title,
      style: const TextStyle(
        color: _secondary,
        fontSize: 11.5,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.7,
      ),
    );
  }

  Widget _buildNotificationCard(DonorNotificationItem item) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _onTapNotification(item),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE1F1F0)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0C0A6D78),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: _iconMint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _iconForCategory(item.category),
                  color: _teal,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              DText(
                                item.title,
                                style: const TextStyle(
                                  color: _navy,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              if (item.isDemo)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFEF3C7),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const DText(
                                    'Demo',
                                    style: TextStyle(
                                      color: Color(0xFFD97706),
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (!item.isRead) ...[
                          const SizedBox(width: 8),
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: _teal,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    DText(
                      item.description,
                      style: const TextStyle(
                        color: _secondary,
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 6),
                    DText(
                      _relativeTime(item.timestamp),
                      style: const TextStyle(
                        color: _teal,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final isUnreadTab = _selectedTab == 1;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE1F1F0)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x100A6D78),
                blurRadius: 16,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: const BoxDecoration(
                  color: _iconMint,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.notifications_none_rounded,
                  color: _teal,
                  size: 36,
                ),
              ),
              const SizedBox(height: 14),
              DText(
                isUnreadTab ? "You're all caught up!" : 'No notifications yet',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _navy,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (!isUnreadTab) ...[
                const SizedBox(height: 6),
                const DText(
                  'Your donation updates and relief alerts will appear here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _secondary,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
