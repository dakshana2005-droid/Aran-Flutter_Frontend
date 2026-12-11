import '../../bookings/repositories/booking_repository.dart';
import '../../provider_application/provider_application_repository.dart';
import '../../provider_application/provider_application_screen.dart';
import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_theme.dart';
import '../../bookings/repositories/customer_chat_repository.dart';
import '../../bookings/screens/booking_summary_screen.dart';
import '../../bookings/screens/customer_booking_chat_screen.dart';
import '../models/customer_notification.dart';
import '../repositories/customer_notification_repository.dart';

/// Notifications screen for NearFix Customer module.
///
/// Features:
/// - Header with back button, centered "Notifications" title, and "Mark All Read" action
/// - 4 category filter tabs: All, Bookings, Updates, Reminders
/// - Grouped sections by date: TODAY and YESTERDAY
/// - Unread notification badge beside date headings
/// - Orange unread indicators on unread cards
/// - "All caught up!" banner when all notifications are read
/// - Empty state when no notifications match selected filter
/// - Navigation to booking summary or services on notification tap
/// - Fully responsive for mobile and web viewports
class CustomerNotificationsScreen extends StatefulWidget {
  const CustomerNotificationsScreen({
    super.key,
    this.initialFilter = NotificationFilter.all,
  });

  final NotificationFilter initialFilter;

  @override
  State<CustomerNotificationsScreen> createState() =>
      _CustomerNotificationsScreenState();
}

class _CustomerNotificationsScreenState
    extends State<CustomerNotificationsScreen> {
  late NotificationFilter _selectedFilter = widget.initialFilter;
  final _initialFilterChip = GlobalKey();

  @override
  void initState() {
    super.initState();
    CustomerNotificationRepository.instance
        .syncFromBackend()
        .then((_) {}, onError: (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Notifications could not be loaded. Please try again.'),
        ));
      }
    });
    if (widget.initialFilter == NotificationFilter.all) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final chipContext = _initialFilterChip.currentContext;
      if (mounted && chipContext != null) {
        Scrollable.ensureVisible(chipContext);
      }
    });
  }

  Future<void> _onNotificationTap(CustomerNotification notification) async {
    // 1. Provider Chat Message Notification
    if (notification.primaryCategory == NotificationFilter.messages ||
        notification.targetRoute == '/nearfix/bookings/chat') {
      final bookingId = notification.bookingId ?? notification.conversationId;
      final chat = CustomerChatRepository.instance.conversationForBooking(bookingId);
      if (chat == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: NearFixCustomerText(
              'You are not authorized to access this conversation.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
      CustomerBookingChatScreen.open(context, chat.booking.id);
      return;
    }

    try {
      await CustomerNotificationRepository.instance.markBackendRead(notification.id);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Notification could not be updated. Please try again.'),
        ));
      }
      return;
    }
    if (!mounted) return;
    if (notification.id.startsWith('customer-lifecycle:')) {
      final route = CustomerNotificationRepository.instance.currentLifecycleRoute(notification);
      if (route != null) _navigateToRoute(route);
      return;
    }
    if (notification.id.startsWith('provider-application:')) {
      final id = notification.id.substring('provider-application:'.length);
      if (ProviderApplicationRepository.instance.find(id) != null) {
        openProviderApplication(context, applicationId: id);
      }
      return;
    }
    // 2. Booking Notification
    if (notification.bookingId != null) {
      _navigateToBooking(notification.bookingId!);
    } else if (notification.targetRoute != null) {
      _navigateToRoute(notification.targetRoute!,
          category: notification.serviceCategory);
    }
  }

  void _navigateToBooking(String bookingId) {
    try {
      context.push('/nearfix/bookings/summary?bookingId=$bookingId');
    } catch (_) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => BookingSummaryScreen(bookingId: bookingId),
        ),
      );
    }
  }

  void _navigateToRoute(String route, {String? category}) {
    try {
      if (category != null) {
        context.push('$route?category=${Uri.encodeComponent(category)}',
            extra: category);
      } else {
        context.push(route);
      }
    } catch (_) {
      // Fallback in case GoRouter is not available in standalone tests
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF7F2), // NearFix off-white
      appBar: _buildHeader(context),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: Column(
            children: [
              _buildFilterTabs(),
              Expanded(
                child: ValueListenableBuilder<List<CustomerNotification>>(
                  valueListenable: CustomerNotificationRepository
                      .instance.notificationsNotifier,
                  builder: (context, allNotifications, _) {
                    final filtered = CustomerNotificationRepository.instance
                        .getNotificationsForFilter(_selectedFilter);

                    if (filtered.isEmpty) {
                      return _buildEmptyState();
                    }

                    final todayItems = filtered
                        .where((n) =>
                            n.dateGroup == NotificationDateGroup.today)
                        .toList();
                    final yesterdayItems = filtered
                        .where((n) =>
                            n.dateGroup == NotificationDateGroup.yesterday)
                        .toList();
                    final earlierItems = filtered
                        .where((n) =>
                            n.dateGroup == NotificationDateGroup.earlier)
                        .toList();

                    final totalUnread =
                        filtered.where((n) => !n.isRead).length;

                    return ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                      physics: const BouncingScrollPhysics(),
                      children: [
                        if (totalUnread == 0) _buildAllCaughtUpBanner(),
                        if (todayItems.isNotEmpty) ...[
                          _buildDateHeader(
                            title: 'TODAY',
                            unreadCount: todayItems
                                .where((n) => !n.isRead)
                                .length,
                          ),
                          const SizedBox(height: 8),
                          ...todayItems.map(_buildNotificationCard),
                          const SizedBox(height: 20),
                        ],
                        if (yesterdayItems.isNotEmpty) ...[
                          _buildDateHeader(
                            title: 'YESTERDAY',
                            unreadCount: yesterdayItems
                                .where((n) => !n.isRead)
                                .length,
                          ),
                          const SizedBox(height: 8),
                          ...yesterdayItems.map(_buildNotificationCard),
                          const SizedBox(height: 20),
                        ],
                        if (earlierItems.isNotEmpty) ...[
                          _buildDateHeader(
                            title: 'EARLIER',
                            unreadCount: earlierItems
                                .where((n) => !n.isRead)
                                .length,
                          ),
                          const SizedBox(height: 8),
                          ...earlierItems.map(_buildNotificationCard),
                        ],
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildHeader(BuildContext context) {
    return AppBar(
      backgroundColor: const Color(0xFFFAF7F2),
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        icon: const Icon(
          Icons.arrow_back_ios_new_rounded,
          color: AppTheme.darkNavy,
          size: 20,
        ),
        tooltip: context.customerLabel('Back'),
        onPressed: () {
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          } else {
            try {
              context.go('/nearfix/home');
            } catch (_) {}
          }
        },
      ),
      centerTitle: true,
      title: const NearFixCustomerText(
        'Notifications',
        style: TextStyle(
          color: AppTheme.darkNavy,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () async {
            try {
              await CustomerNotificationRepository.instance.markVisibleAsRead();
            } catch (_) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Notifications could not be updated. Please try again.'),
                ));
              }
            }
          },
          child: const NearFixCustomerText(
            'Mark All Read',
            style: TextStyle(
              color: Color(0xFFFE5800), // NearFix Orange
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        IconButton(
          key: const ValueKey('customer_notifications_clear_all'),
          tooltip: 'Clear all',
          icon: const Icon(Icons.delete_sweep_outlined, color: AppTheme.darkNavy),
          onPressed: () async {
            final confirm = await showDialog<bool>(
              context: context,
              builder: (dialogContext) => AlertDialog(
                title: const NearFixCustomerText('Clear all notifications?'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(false),
                    child: const NearFixCustomerText('Cancel'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(true),
                    child: const NearFixCustomerText('Clear'),
                  ),
                ],
              ),
            );
            if (confirm != true) return;
            try {
              await CustomerNotificationRepository.instance.clearAll();
            } catch (_) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Notifications could not be cleared. Please try again.'),
                ));
              }
            }
          },
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  Widget _buildFilterTabs() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildFilterChip('All', NotificationFilter.all),
          const SizedBox(width: 6),
          _buildFilterChip('Bookings', NotificationFilter.bookings),
          const SizedBox(width: 6),
          _buildFilterChip('Updates', NotificationFilter.updates),
          const SizedBox(width: 6),
          _buildFilterChip('Reminders', NotificationFilter.reminders),
          const SizedBox(width: 6),
          _buildFilterChip('Messages', NotificationFilter.messages),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, NotificationFilter filter) {
    final isSelected = _selectedFilter == filter;

    final chip = GestureDetector(
      key: ValueKey('filter_${filter.name}'),
      onTap: () {
        setState(() {
          _selectedFilter = filter;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          gradient: isSelected
              ? const LinearGradient(
                  colors: [
                    Color(0xFFFE5800), // Vivid Orange
                    Color(0xFFFEBA35), // Warm Gold
                  ],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                )
              : null,
          color: isSelected ? null : const Color(0xFFE2E8F0),
          borderRadius: BorderRadius.circular(22),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFFFE5800).withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Center(
          child: NearFixCustomerText(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : const Color(0xFF475569),
              fontSize: 12.5,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
              letterSpacing: -0.2,
            ),
          ),
        ),
      ),
    );
    return filter == widget.initialFilter
        ? KeyedSubtree(key: _initialFilterChip, child: chip)
        : chip;
  }

  Widget _buildDateHeader({required String title, required int unreadCount}) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 4, top: 4),
      child: Row(
        children: [
          NearFixCustomerText(
            title,
            style: const TextStyle(
              color: Color(0xFF64748B),
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
          if (unreadCount > 0) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFFE5800).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$unreadCount',
                style: const TextStyle(
                  color: Color(0xFFFE5800),
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNotificationCard(CustomerNotification notification) {
    final lifecycle = notification.id.startsWith('customer-lifecycle:');
    final start = lifecycle && notification.id.contains(':start:');
    final completion = lifecycle && notification.id.contains(':completion:');
    final milestone = start || completion;
    final booking = milestone
        ? BookingRepository.getBookingById(notification.bookingId ?? '')
        : null;
    final title = start ? 'Provider Has Arrived'
        : completion ? 'Service Completion Requested' : notification.title;
    final description = start
        ? 'Your service provider has requested to start the job. Please confirm that the provider has arrived at your service location.'
        : completion
          ? 'Your service provider has marked the work as finished. Please review the completed service and confirm whether the work is satisfactory.'
          : notification.description;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        elevation: 0,
        child: InkWell(
          onTap: () => _onNotificationTap(notification),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: notification.isRead
                    ? const Color(0xFFF1F5F9)
                    : const Color(0xFFFED7AA).withValues(alpha: 0.6),
                width: 1,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x080F172A),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icon tile
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: milestone ? const Color(0xFFFFEDD5) : notification.iconBackgroundColor,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Icon(
                      start ? Icons.location_on_outlined : completion ? Icons.assignment_turned_in_outlined : notification.icon,
                      color: milestone ? AppTheme.primaryOrange : notification.iconColor,
                      size: 22,
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Text(
                              notification.primaryCategory == NotificationFilter.messages
                                  ? title
                                  : context.customerLabel(title),
                              style: TextStyle(
                                color: AppTheme.darkNavy,
                                fontSize: 14.5,
                                fontWeight: notification.isRead
                                    ? FontWeight.w600
                                    : FontWeight.w700,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            notification.time,
                            style: const TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (!notification.isRead) ...[
                            const SizedBox(width: 8),
                            Container(
                              key: ValueKey('unread_dot_${notification.id}'),
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Color(0xFFFE5800), // Orange unread dot
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        notification.primaryCategory == NotificationFilter.messages
                            ? description
                            : context.customerLabel(description),
                        maxLines: milestone ? null : 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: notification.isRead
                              ? const Color(0xFF64748B)
                              : const Color(0xFF334155),
                          fontSize: 12.8,
                          height: 1.35,
                          fontWeight: notification.isRead
                              ? FontWeight.w400
                              : FontWeight.w500,
                        ),
                      ),
                      if (notification.id.startsWith('customer-lifecycle:'))
                        Text(
                          '${notification.bookingId} · ${notification.providerName}',
                          style: const TextStyle(color: Color(0xFF475569), fontSize: 12),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      if (booking != null) Text(booking.serviceNames.join(', ')),
                      if (milestone)
                        TextButton(
                          onPressed: () => _onNotificationTap(notification),
                          child: const NearFixCustomerText('View Details'),
                        ),
                      if (notification.id.startsWith('provider-application:'))
                        const NearFixCustomerText('View Details'),
                      if (notification.isDemoMessage)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: NearFixCustomerText(
                            notification.id.startsWith('provider-application:')
                                ? 'Demo Provider Application' : 'Demo message',
                            style: TextStyle(
                              color: Color(0xFF9A3412),
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAllCaughtUpBanner() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4), // Emerald tint
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFBBF7D0)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(5),
            decoration: const BoxDecoration(
              color: Color(0xFF22C55E),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.done_all_rounded,
              color: Colors.white,
              size: 15,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NearFixCustomerText(
                  'All caught up!',
                  style: TextStyle(
                    color: Color(0xFF14532D),
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
                SizedBox(height: 1),
                NearFixCustomerText(
                  'No unread notifications at this time.',
                  style: TextStyle(
                    color: Color(0xFF15803D),
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.notifications_none_rounded,
                color: Color(0xFF94A3B8),
                size: 36,
              ),
            ),
            const SizedBox(height: 16),
            const NearFixCustomerText(
              'No Notifications',
              style: TextStyle(
                color: AppTheme.darkNavy,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            const NearFixCustomerText(
              'You have no notifications matching this filter right now.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFF64748B),
                fontSize: 13.5,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
