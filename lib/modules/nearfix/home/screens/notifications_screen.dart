import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/routes/app_router.dart';
import '../../../../core/errors/app_exception.dart';
import '../../notifications/repositories/notification_api_repository.dart';

import 'package:aran/l10n/nearfix_localizations.dart';
import '../../bookings/models/booking_model.dart';
import '../../bookings/repositories/booking_repository.dart';
import '../../bookings/screens/job_details_screen.dart';
import '../../bookings/screens/new_requests_screen.dart';
import '../../bookings/screens/request_details_screen.dart';
import '../../earnings/models/earnings_models.dart';
import '../../earnings/screens/commission_outstanding_screen.dart';
import '../../earnings/screens/earning_screen.dart';
import '../../earnings/screens/payment_details_screen.dart';
import '../../earnings/screens/pending_payments_screen.dart';
import '../../earnings/services/demo_earnings_store.dart';
import '../models/demo_chat_message.dart';
import '../widgets/nearfix_palette.dart';
import '../widgets/nearfix_tap_spotlight.dart';
import 'demo_chat_screen.dart';

/// Categories for provider notifications.
enum ProviderNotificationCategory {
  bookings,
  messages,
  payments,
  admin,
}

/// Filter tabs for notifications screen.
enum ProviderNotificationFilter {
  all,
  bookings,
  messages,
  payments,
  admin,
}

/// Data model representing a mock notification in the provider preview.
class DemoNotificationItem {
  final String id;
  final String conversationId;
  final String sender;
  final String message;
  final String time;
  final bool isUnread;

  const DemoNotificationItem({
    required this.id,
    required this.conversationId,
    required this.sender,
    required this.message,
    required this.time,
    this.isUnread = false,
  });

  DemoNotificationItem copyWith({
    String? id,
    String? conversationId,
    String? sender,
    String? message,
    String? time,
    bool? isUnread,
  }) {
    return DemoNotificationItem(
      id: id ?? this.id,
      conversationId: conversationId ?? this.conversationId,
      sender: sender ?? this.sender,
      message: message ?? this.message,
      time: time ?? this.time,
      isUnread: isUnread ?? this.isUnread,
    );
  }

  String get initial => sender.isNotEmpty ? sender[0].toUpperCase() : '?';
}

/// Extended notification model supporting all notification categories,
/// routing targets, timestamps, and provider isolation.
class ProviderNotificationItem extends DemoNotificationItem {
  final String? notificationTitle;
  final ProviderNotificationCategory category;
  final DateTime timestamp;
  final String providerId;
  final String? requestId;
  final String? bookingId;
  final String? earningsRecordId;
  final String? adminTitle;
  final String? adminDetails;
  final String? targetRoute;
  final bool isToday;

  const ProviderNotificationItem({
    required super.id,
    super.conversationId = '',
    super.sender = '',
    required super.message,
    super.time = '',
    super.isUnread = false,
    this.notificationTitle,
    required this.category,
    required this.timestamp,
    this.providerId = 'ravi_ac_01',
    this.requestId,
    this.bookingId,
    this.earningsRecordId,
    this.adminTitle,
    this.adminDetails,
    this.targetRoute,
    this.isToday = true,
  });

  @override
  String get time {
    final custom = super.time;
    if (custom.isNotEmpty) return custom;
    return formatRelativeTime();
  }

  String formatRelativeTime([DateTime? now]) =>
      formatRelativeTimestamp(timestamp, now: now);

  static String formatRelativeTimestamp(DateTime dt, {DateTime? now}) {
    final current = now ?? DateTime.now();
    final diff = current.difference(dt);

    if (diff.isNegative || diff.inSeconds < 60) {
      return 'Just now';
    } else if (diff.inMinutes < 60) {
      final mins = diff.inMinutes;
      return '$mins min ago';
    } else if (diff.inHours < 24 &&
        dt.day == current.day &&
        dt.month == current.month &&
        dt.year == current.year) {
      final hrs = diff.inHours;
      return '$hrs ${hrs == 1 ? "hr" : "hrs"} ago';
    } else if (diff.inDays < 2 ||
        (diff.inHours < 48 && current.day - dt.day == 1)) {
      return 'Yesterday';
    } else if (diff.inDays < 7) {
      final days = diff.inDays;
      return '$days ${days == 1 ? "day" : "days"} ago';
    } else {
      const months = [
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
        'Dec'
      ];
      return '${dt.day} ${months[dt.month - 1]}';
    }
  }

  String get displayTitle {
    if (notificationTitle != null && notificationTitle!.isNotEmpty) {
      return notificationTitle!;
    }
    if (sender.isNotEmpty) {
      return sender;
    }
    return 'Notification';
  }

  @override
  ProviderNotificationItem copyWith({
    String? id,
    String? conversationId,
    String? sender,
    String? message,
    String? time,
    bool? isUnread,
    String? notificationTitle,
    ProviderNotificationCategory? category,
    DateTime? timestamp,
    String? providerId,
    String? requestId,
    String? bookingId,
    String? earningsRecordId,
    String? adminTitle,
    String? adminDetails,
    String? targetRoute,
    bool? isToday,
  }) {
    return ProviderNotificationItem(
      id: id ?? this.id,
      conversationId: conversationId ?? this.conversationId,
      sender: sender ?? this.sender,
      message: message ?? this.message,
      time: time ?? this.time,
      isUnread: isUnread ?? this.isUnread,
      notificationTitle: notificationTitle ?? this.notificationTitle,
      category: category ?? this.category,
      timestamp: timestamp ?? this.timestamp,
      providerId: providerId ?? this.providerId,
      requestId: requestId ?? this.requestId,
      bookingId: bookingId ?? this.bookingId,
      earningsRecordId: earningsRecordId ?? this.earningsRecordId,
      adminTitle: adminTitle ?? this.adminTitle,
      adminDetails: adminDetails ?? this.adminDetails,
      targetRoute: targetRoute ?? this.targetRoute,
      isToday: isToday ?? this.isToday,
    );
  }
}

/// In-memory notification store handling seed data, unread counters,
/// marking as read, filtering, and provider isolation.
class ProviderNotificationStore {
  static const String currentProviderId = 'ravi_ac_01';

  static final Set<String> readIds = {};
  static final List<ProviderNotificationItem> _dynamicNotifications = [];

  /// Live mode: only the signed-in provider's real backend notifications.
  static final List<ProviderNotificationItem> _backendNotifications = [];
  static NotificationApiRepository? _api;
  static const String _apiPrefix = 'api:';

  /// Backend "Rating available" notifications: item id -> job id to rate.
  static final Map<String, String> ratingJobIds = {};

  static bool isBackendItem(ProviderNotificationItem item) =>
      item.id.startsWith(_apiPrefix);

  static Future<void> syncFromBackend(NotificationApiRepository api) async {
    _api = api;
    final items = <ProviderNotificationItem>[];
    final ratingJobs = <String, String>{};
    var page = 1;
    while (true) {
      final result = await api.getNotifications(page: page, pageSize: 100);
      for (final dto in result.items.where((n) => n.module == 'NearFix')) {
        final type = dto.notificationType.toLowerCase();
        final category = type.contains('message') || type.contains('chat')
            ? ProviderNotificationCategory.messages
            : type.contains('payment') || type.contains('commission')
            ? ProviderNotificationCategory.payments
            : type.contains('booking')
            ? ProviderNotificationCategory.bookings
            : ProviderNotificationCategory.admin;
        final created = dto.createdAt.toLocal();
        final now = DateTime.now();
        if (dto.notificationType == 'NearFixRatingAvailable' &&
            (dto.referenceId?.isNotEmpty ?? false)) {
          ratingJobs['$_apiPrefix${dto.notificationId}'] = dto.referenceId!;
        }
        items.add(
          ProviderNotificationItem(
            id: '$_apiPrefix${dto.notificationId}',
            notificationTitle: dto.title,
            sender: 'NearFix',
            message: dto.message,
            isUnread: !dto.isRead,
            category: category,
            timestamp: created,
            providerId: currentProviderId,
            adminTitle: dto.title,
            adminDetails: dto.message,
            isToday: created.year == now.year &&
                created.month == now.month &&
                created.day == now.day,
          ),
        );
      }
      if (result.items.isEmpty || page * result.pageSize >= result.totalCount) {
        break;
      }
      page++;
    }
    _backendNotifications
      ..clear()
      ..addAll(items);
    ratingJobIds
      ..clear()
      ..addAll(ratingJobs);
    _updateNotifier();
  }

  /// Deletes all of the provider's notifications (backend too when signed in).
  static Future<void> clearAll() async {
    final api = _api;
    if (api != null && !BookingRepository.isDemoMode) await api.clearAll();
    _backendNotifications.clear();
    _dynamicNotifications.clear();
    readIds.clear();
    _updateNotifier();
  }

  static final ValueNotifier<int> unreadCountNotifier =
      ValueNotifier<int>(_calculateUnreadCount());

  // Message notifications (preserving exact seed IDs, names, and unread states)
  static final List<ProviderNotificationItem> _seedMessages = [
    ProviderNotificationItem(
      id: 'notif_stefani',
      conversationId: 'conv_stefani',
      sender: 'Stefani',
      message: 'Hi, can you come at 10 AM?',
      time: '5 min ago',
      isUnread: true,
      category: ProviderNotificationCategory.messages,
      timestamp: DateTime.now().subtract(const Duration(minutes: 5)),
      isToday: true,
    ),
    ProviderNotificationItem(
      id: 'notif_asha',
      conversationId: 'conv_asha',
      sender: 'Asha',
      message: 'Can you bring a replacement washer for the kitchen tap?',
      time: '12 min ago',
      isUnread: true,
      category: ProviderNotificationCategory.messages,
      timestamp: DateTime.now().subtract(const Duration(minutes: 12)),
      isToday: true,
    ),
    ProviderNotificationItem(
      id: 'notif_kavitha',
      conversationId: 'conv_kavitha',
      sender: 'Kavitha',
      message: 'I’ve sent a photo of the leaking tap.',
      time: '25 min ago',
      isUnread: true,
      category: ProviderNotificationCategory.messages,
      timestamp: DateTime.now().subtract(const Duration(minutes: 25)),
      isToday: true,
    ),
    ProviderNotificationItem(
      id: 'notif_dilshan',
      conversationId: 'conv_dilshan',
      sender: 'Dilshan',
      message: 'I’ll be home after 2 PM for the light installation.',
      time: '45 min ago',
      isUnread: false,
      category: ProviderNotificationCategory.messages,
      timestamp: DateTime.now().subtract(const Duration(minutes: 45)),
      isToday: true,
    ),
    ProviderNotificationItem(
      id: 'notif_suresh',
      conversationId: 'conv_suresh',
      sender: 'Suresh',
      message: 'Thanks, that time works for me.',
      time: '1 hr ago',
      isUnread: false,
      category: ProviderNotificationCategory.messages,
      timestamp: DateTime.now().subtract(const Duration(hours: 1)),
      isToday: false,
    ),
    ProviderNotificationItem(
      id: 'notif_tharushi',
      conversationId: 'conv_tharushi',
      sender: 'Tharushi',
      message: 'The AC is running, but it isn’t cooling the room.',
      time: '3 hr ago',
      isUnread: false,
      category: ProviderNotificationCategory.messages,
      timestamp: DateTime.now().subtract(const Duration(hours: 3)),
      isToday: false,
    ),
    ProviderNotificationItem(
      id: 'notif_nimal',
      conversationId: 'conv_nimal',
      sender: 'Nimal',
      message: 'Please ring the bell when you arrive.',
      time: 'Yesterday',
      isUnread: false,
      category: ProviderNotificationCategory.messages,
      timestamp: DateTime.now().subtract(const Duration(days: 1)),
      isToday: false,
    ),
    ProviderNotificationItem(
      id: 'notif_fathima',
      conversationId: 'conv_fathima',
      sender: 'Fathima',
      message: 'Please message me when you’re on your way.',
      time: 'Yesterday',
      isUnread: false,
      category: ProviderNotificationCategory.messages,
      timestamp: DateTime.now().subtract(const Duration(days: 1)),
      isToday: false,
    ),
  ];

  // Booking notifications
  static final List<ProviderNotificationItem> _seedBookings = [
    ProviderNotificationItem(
      id: 'notif_book_req_1',
      notificationTitle: 'New Service Request',
      sender: 'Praveen',
      message: 'Praveen requested AC Filter Replacement in Wellawatte.',
      time: '2 hrs ago',
      isUnread: false,
      category: ProviderNotificationCategory.bookings,
      timestamp: DateTime.now().subtract(const Duration(hours: 2)),
      requestId: 'req_01',
      isToday: false,
    ),
    ProviderNotificationItem(
      id: 'notif_book_conf_1',
      notificationTitle: 'Booking Confirmed',
      sender: 'Nuwan',
      message: 'Booking #NF-88242 for AC Service has been confirmed by customer.',
      time: '3 hrs ago',
      isUnread: false,
      category: ProviderNotificationCategory.bookings,
      timestamp: DateTime.now().subtract(const Duration(hours: 3)),
      bookingId: 'NF-88242',
      isToday: false,
    ),
    ProviderNotificationItem(
      id: 'notif_book_rem_1',
      notificationTitle: 'Upcoming Service Reminder',
      sender: 'NearFix Dispatch',
      message: 'Reminder: Scheduled AC Maintenance today at 2:00 PM.',
      time: '4 hrs ago',
      isUnread: false,
      category: ProviderNotificationCategory.bookings,
      timestamp: DateTime.now().subtract(const Duration(hours: 4)),
      bookingId: 'NF-88242',
      isToday: false,
    ),
    ProviderNotificationItem(
      id: 'notif_book_comp_1',
      notificationTitle: 'Service Completed',
      sender: 'NearFix System',
      message: 'Job #NF-HIST-COMP-001 has been marked as completed.',
      time: 'Yesterday',
      isUnread: false,
      category: ProviderNotificationCategory.bookings,
      timestamp: DateTime.now().subtract(const Duration(days: 1)),
      bookingId: 'NF-HIST-COMP-001',
      isToday: false,
    ),
    ProviderNotificationItem(
      id: 'notif_book_canc_1',
      notificationTitle: 'Booking Cancelled',
      sender: 'NearFix Support',
      message: 'Booking #NF-HIST-CANC-001 was cancelled by customer.',
      time: 'Yesterday',
      isUnread: false,
      category: ProviderNotificationCategory.bookings,
      timestamp: DateTime.now().subtract(const Duration(days: 1)),
      bookingId: 'NF-HIST-CANC-001',
      isToday: false,
    ),
  ];

  // Payment notifications
  static final List<ProviderNotificationItem> _seedPayments = [
    ProviderNotificationItem(
      id: 'notif_pay_pend_1',
      notificationTitle: 'Customer Payment Pending',
      sender: 'Billing System',
      message: 'Payment of LKR 3,500 is pending for AC Filter Replacement.',
      time: '1 hr ago',
      isUnread: false,
      category: ProviderNotificationCategory.payments,
      timestamp: DateTime.now().subtract(const Duration(hours: 1)),
      targetRoute: 'pending_payments',
      isToday: false,
    ),
    ProviderNotificationItem(
      id: 'notif_pay_recv_1',
      notificationTitle: 'Customer Payment Received',
      sender: 'Billing System',
      message: 'Received LKR 5,000 for AC Full Service from customer.',
      time: '5 hrs ago',
      isUnread: false,
      category: ProviderNotificationCategory.payments,
      timestamp: DateTime.now().subtract(const Duration(hours: 5)),
      targetRoute: 'payment_details',
      isToday: false,
    ),
    ProviderNotificationItem(
      id: 'notif_pay_comm_1',
      notificationTitle: 'Commission Due',
      sender: 'Finance Team',
      message: 'Platform commission of LKR 500 is due for recent completed jobs.',
      time: '1 day ago',
      isUnread: false,
      category: ProviderNotificationCategory.payments,
      timestamp: DateTime.now().subtract(const Duration(days: 1)),
      targetRoute: 'commission_outstanding',
      isToday: false,
    ),
    ProviderNotificationItem(
      id: 'notif_pay_settle_rem_1',
      notificationTitle: 'Commission Settlement Reminder',
      sender: 'Finance Team',
      message: 'Reminder to settle outstanding commission before end of billing cycle.',
      time: '2 days ago',
      isUnread: false,
      category: ProviderNotificationCategory.payments,
      timestamp: DateTime.now().subtract(const Duration(days: 2)),
      targetRoute: 'commission_outstanding',
      isToday: false,
    ),
    ProviderNotificationItem(
      id: 'notif_pay_settle_rec_1',
      notificationTitle: 'Commission Settlement Recorded',
      sender: 'Finance Team',
      message: 'Your commission payment of LKR 1,500 has been verified.',
      time: '3 days ago',
      isUnread: false,
      category: ProviderNotificationCategory.payments,
      timestamp: DateTime.now().subtract(const Duration(days: 3)),
      targetRoute: 'earnings',
      isToday: false,
    ),
  ];

  // Admin notifications
  static final List<ProviderNotificationItem> _seedAdmin = [
    ProviderNotificationItem(
      id: 'notif_adm_ann_1',
      notificationTitle: 'Admin Announcement',
      sender: 'NearFix Admin',
      message: 'Welcome to NearFix! Season bonuses are now active for high ratings.',
      time: '3 hrs ago',
      isUnread: false,
      category: ProviderNotificationCategory.admin,
      timestamp: DateTime.now().subtract(const Duration(hours: 3)),
      adminTitle: 'Seasonal Provider Incentive Program',
      adminDetails:
          'NearFix is pleased to announce special seasonal bonuses for providers who maintain a 4.8+ rating and complete over 10 jobs this month. Keep up the high standard of service!',
      isToday: false,
    ),
    ProviderNotificationItem(
      id: 'notif_adm_verif_1',
      notificationTitle: 'Account Verification',
      sender: 'Compliance Team',
      message: 'Your provider profile and identity documents have been verified.',
      time: '1 day ago',
      isUnread: false,
      category: ProviderNotificationCategory.admin,
      timestamp: DateTime.now().subtract(const Duration(days: 1)),
      adminTitle: 'Identity Verification Completed',
      adminDetails:
          'Congratulations! Your national identity and trade certificates have been reviewed and approved by the NearFix compliance team.',
      isToday: false,
    ),
    ProviderNotificationItem(
      id: 'notif_adm_policy_1',
      notificationTitle: 'Service Policy Update',
      sender: 'Policy Team',
      message: 'Updated safety guidelines and terms of service are now in effect.',
      time: '2 days ago',
      isUnread: false,
      category: ProviderNotificationCategory.admin,
      timestamp: DateTime.now().subtract(const Duration(days: 2)),
      adminTitle: 'Provider Terms of Service Update',
      adminDetails:
          'We have updated our safety protocols and customer cancellation refund terms to better protect providers and customers. Please review them in settings.',
      isToday: false,
    ),
    ProviderNotificationItem(
      id: 'notif_adm_prof_1',
      notificationTitle: 'Profile Update Reminder',
      sender: 'Support Team',
      message: 'Remember to update your service areas and availability for the coming week.',
      time: '3 days ago',
      isUnread: false,
      category: ProviderNotificationCategory.admin,
      timestamp: DateTime.now().subtract(const Duration(days: 3)),
      adminTitle: 'Keep Your Profile Fresh',
      adminDetails:
          'Keeping your working hours, travel areas, and transport fee settings up to date helps customers find you faster and increases job booking rates.',
      isToday: false,
    ),
    ProviderNotificationItem(
      id: 'notif_adm_not_1',
      notificationTitle: 'Account Notice',
      sender: 'NearFix Operations',
      message: 'Routine system maintenance scheduled for this Sunday at 2 AM.',
      time: '4 days ago',
      isUnread: false,
      category: ProviderNotificationCategory.admin,
      timestamp: DateTime.now().subtract(const Duration(days: 4)),
      adminTitle: 'Scheduled System Maintenance',
      adminDetails:
          'Our servers will undergo routine maintenance this Sunday between 2:00 AM and 3:30 AM. Booking features will briefly be read-only during that window.',
      isToday: false,
    ),
  ];

  static List<ProviderNotificationItem> get allNotifications {
    if (!BookingRepository.isDemoMode) {
      final live = List<ProviderNotificationItem>.from(_backendNotifications)
        ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return live;
    }
    final list = [
      ..._dynamicNotifications,
      ..._seedMessages,
      ..._seedBookings,
      ..._seedPayments,
      ..._seedAdmin,
    ];
    list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return list;
  }

  static List<ProviderNotificationItem> get todayMessages =>
      (BookingRepository.isDemoMode ? _seedMessages : _backendNotifications)
          .where((item) =>
              item.isToday &&
              item.category == ProviderNotificationCategory.messages)
          .toList();

  static List<ProviderNotificationItem> get earlierMessages =>
      (BookingRepository.isDemoMode ? _seedMessages : _backendNotifications)
          .where((item) =>
              !item.isToday &&
              item.category == ProviderNotificationCategory.messages)
          .toList();

  static int _calculateUnreadCount({String providerId = currentProviderId}) {
    return allNotifications.where((item) {
      if (item.providerId != providerId) return false;
      return item.isUnread && !readIds.contains(item.id);
    }).length;
  }

  static int getUnreadCount({String providerId = currentProviderId}) {
    return _calculateUnreadCount(providerId: providerId);
  }

  static void _updateNotifier() {
    unreadCountNotifier.value = _calculateUnreadCount();
  }

  static bool isRead(String id) {
    if (readIds.contains(id)) return true;
    final item = findById(id);
    if (item != null && !item.isUnread) return true;
    return false;
  }

  static void markAsRead(String id) {
    readIds.add(id);
    if (id.startsWith(_apiPrefix)) {
      _api
          ?.markAsRead(id.substring(_apiPrefix.length))
          .then((_) {}, onError: (_) {});
    }
    _updateNotifier();
  }

  static void markAllAsRead({String providerId = currentProviderId}) {
    for (final item in allNotifications) {
      if (item.providerId == providerId) {
        readIds.add(item.id);
      }
    }
    if (!BookingRepository.isDemoMode) {
      _api?.markAllAsRead().then((_) {}, onError: (_) {});
    }
    _updateNotifier();
  }

  static void addNotification(
    ProviderNotificationItem item, {
    bool replaceExisting = false,
  }) {
    final normalizedId = item.id.trim().toLowerCase();
    final existingIdx = _dynamicNotifications.indexWhere(
      (n) => n.id.trim().toLowerCase() == normalizedId,
    );
    if (existingIdx != -1) {
      if (!replaceExisting) return;
      _dynamicNotifications[existingIdx] = item;
      _updateNotifier();
      return;
    }
    if (allNotifications.any((n) => n.id.trim().toLowerCase() == normalizedId)) {
      return;
    }
    _dynamicNotifications.insert(0, item);
    _updateNotifier();
  }

  /// Creates/records a booking or payment lifecycle notification safely with deduplication.
  static void recordBookingLifecycleNotification({
    required String id,
    required String title,
    required String message,
    required ProviderNotificationCategory category,
    required String providerId,
    required DateTime timestamp,
    String sender = 'NearFix System',
    String? bookingId,
    String? earningsRecordId,
    String? targetRoute,
    bool replaceExisting = false,
  }) {
    addNotification(
      ProviderNotificationItem(
        id: id,
        notificationTitle: title,
        sender: sender,
        message: message,
        isUnread: true,
        category: category,
        timestamp: timestamp,
        providerId: providerId,
        bookingId: bookingId,
        earningsRecordId: earningsRecordId,
        targetRoute: targetRoute,
        isToday: true,
      ),
      replaceExisting: replaceExisting,
    );
  }

  /// Records a "Customer Payment Received" notification when a pending payment is collected.
  static void addCustomerPaymentReceivedNotification(
    DemoJobEarningsRecord record, {
    DateTime? timestamp,
  }) {
    recordBookingLifecycleNotification(
      id: 'notif_pay_recv_${record.id}',
      title: 'Customer Payment Received',
      sender: 'Billing System',
      message:
          'Received ${record.formattedTotalCustomerCharge} for ${record.serviceTitle} (${record.paymentMethod ?? 'Cash'}).',
      category: ProviderNotificationCategory.payments,
      providerId: record.providerId,
      timestamp: timestamp ?? record.paymentDate ?? DateTime.now(),
      bookingId: record.id,
      earningsRecordId: record.id,
      targetRoute: 'payment_details',
    );
  }

  static ProviderNotificationItem? findById(String id) {
    for (final item in allNotifications) {
      if (item.id == id) return item;
    }
    return null;
  }

  static void resetDemoState() {
    readIds.clear();
    _dynamicNotifications.clear();
    DemoChatStore.clear();
    _updateNotifier();
  }

  static List<ProviderNotificationItem> getFilteredNotifications(
    ProviderNotificationFilter filter, {
    String providerId = currentProviderId,
  }) {
    final list = allNotifications
        .where((item) => item.providerId == providerId)
        .toList();

    switch (filter) {
      case ProviderNotificationFilter.all:
        return list;
      case ProviderNotificationFilter.bookings:
        return list
            .where((n) => n.category == ProviderNotificationCategory.bookings)
            .toList();
      case ProviderNotificationFilter.messages:
        return list
            .where((n) => n.category == ProviderNotificationCategory.messages)
            .toList();
      case ProviderNotificationFilter.payments:
        return list
            .where((n) => n.category == ProviderNotificationCategory.payments)
            .toList();
      case ProviderNotificationFilter.admin:
        return list
            .where((n) => n.category == ProviderNotificationCategory.admin)
            .toList();
    }
  }
}

/// Screen: Notifications (Provider Preview)
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  /// Set of notification IDs marked as read in local demo state.
  static Set<String> get readNotificationIds =>
      ProviderNotificationStore.readIds;

  /// Resets demo state (useful for tests and new sessions).
  static void resetDemoState() {
    ProviderNotificationStore.resetDemoState();
  }

  /// Check if a notification has been marked as read.
  static bool isRead(String id) => ProviderNotificationStore.isRead(id);

  /// Mark a notification as read in local demo state.
  static void markAsRead(String id) {
    ProviderNotificationStore.markAsRead(id);
  }

  static List<DemoNotificationItem> get todayNotifications =>
      ProviderNotificationStore.todayMessages;

  static List<DemoNotificationItem> get earlierNotifications =>
      ProviderNotificationStore.earlierMessages;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  ProviderNotificationFilter _selectedFilter = ProviderNotificationFilter.all;

  @override
  void initState() {
    super.initState();
    _loadLiveNotifications();
  }

  Future<void> _loadLiveNotifications() async {
    if (BookingRepository.isDemoMode) return;
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      if (!container.read(authSessionServiceProvider).state.isAuthenticated) {
        return;
      }
      await ProviderNotificationStore.syncFromBackend(
        container.read(notificationApiRepositoryProvider),
      );
      if (mounted) setState(() {});
    } catch (_) {}
  }

  Future<void> _clearAll() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear all notifications?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await ProviderNotificationStore.clearAll();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Notifications could not be cleared. Please try again.'),
        ));
      }
    }
    if (mounted) setState(() {});
  }

  void _markAllAsRead() {
    ProviderNotificationStore.markAllAsRead();
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _handleNotificationTap(ProviderNotificationItem item) async {
    // Real (backend) notifications never open demo screens.
    if (ProviderNotificationStore.isBackendItem(item)) {
      if (item.category == ProviderNotificationCategory.bookings) {
        NotificationsScreen.markAsRead(item.id);
        if (mounted) setState(() {});
        await Navigator.of(context).push<void>(
          MaterialPageRoute(builder: (_) => const NewRequestsScreen()),
        );
        if (mounted) setState(() {});
      } else {
        await _showAdminDialog(item);
      }
      return;
    }
    switch (item.category) {
      case ProviderNotificationCategory.messages:
        await _openConversation(item);
        break;
      case ProviderNotificationCategory.bookings:
        await _openBookingDetails(item);
        break;
      case ProviderNotificationCategory.payments:
        await _openPaymentDetails(item);
        break;
      case ProviderNotificationCategory.admin:
        await _showAdminDialog(item);
        break;
    }
  }

  Future<void> _openConversation(DemoNotificationItem item) async {
    NotificationsScreen.markAsRead(item.id);
    if (mounted) {
      setState(() {});
    }

    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => DemoChatScreen(notification: item),
      ),
    );

    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _openBookingDetails(ProviderNotificationItem item) async {
    NotificationsScreen.markAsRead(item.id);
    if (mounted) {
      setState(() {});
    }

    if (item.requestId != null) {
      DemoRequest? req = DemoRequest.findById(item.requestId!);
      if (req == null) {
        try {
          req = NewRequestsScreen.mockRequests
              .firstWhere((r) => r.id == item.requestId);
        } catch (_) {
          req = DemoRequest(
            id: item.requestId!,
            title: item.displayTitle,
            service: 'AC Repair',
            badge: 'Standard',
            badgeBg: const Color(0xFFEFF6FF),
            badgeColor: const Color(0xFF2563EB),
            location: 'Wellawatte, Colombo',
            time: 'Today, 2:00 PM',
            description: item.message,
            isAccepted: false,
          );
        }
      }
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => RequestDetailsScreen(request: req!),
        ),
      );
    } else {
      BookingModel? booking;
      if (item.bookingId != null) {
        final candidate = BookingRepository.getBookingById(item.bookingId!);
        if (candidate != null && candidate.providerId == item.providerId) {
          booking = candidate;
        }
      }
      booking ??= BookingRepository.getAllBookings().firstOrNull ??
          BookingModel(
            id: item.bookingId ?? 'NF-88242',
            providerId: item.providerId,
            providerName: 'Ravi Kumar',
            providerAvatar: '',
            customerName: item.sender.isNotEmpty ? item.sender : 'Customer',
            customerPhone: '+94 77 123 4567',
            serviceNames: [item.displayTitle],
            category: 'AC Service',
            location: 'Colombo, Sri Lanka',
            locationLabel: 'Colombo',
            timeSlot: 'Today, 2:00 PM',
            status: BookingStatus.confirmed,
            createdAt: DateTime.now(),
            scheduledDate: DateTime.now(),
            estimatedTotal: 3500.0,
            isQuoteApproved: true,
          );

      final existingReq = DemoRequest.findById(booking.id);
      final isConfirmedOrBeyond = booking.isProviderAccepted;
      final request = existingReq?.copyWith(
            isAccepted: isConfirmedOrBeyond,
            location: booking.location,
            time: booking.timeSlot,
            fullAddress: booking.fullAddress,
            landmark: booking.landmark,
            latitude: booking.latitude,
            longitude: booking.longitude,
            customerName: booking.customerName,
            customerPhone: booking.customerPhone,
            isContactAuthorized: booking.isContactAuthorized,
            isLocationAuthorized: booking.isLocationAuthorized,
            providerId: booking.providerId,
            serviceCharge: booking.serviceCharge?.toDouble(),
          ) ??
          DemoRequest(
            id: booking.id,
            title: booking.serviceNames.isNotEmpty
                ? booking.serviceNames.first
                : item.displayTitle,
            service: booking.category,
            badge: booking.status.name,
            badgeBg: const Color(0xFFECFDF5),
            badgeColor: const Color(0xFF059669),
            location: booking.location,
            time: booking.timeSlot,
            description: booking.otherServiceDescription ?? item.message,
            isAccepted: isConfirmedOrBeyond,
            fullAddress: booking.fullAddress,
            landmark: booking.landmark,
            latitude: booking.latitude,
            longitude: booking.longitude,
            customerName: booking.customerName,
            customerPhone: booking.customerPhone,
            isContactAuthorized: booking.isContactAuthorized,
            isLocationAuthorized: booking.isLocationAuthorized,
            providerId: booking.providerId,
            serviceCharge: booking.serviceCharge?.toDouble(),
          );

      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => JobDetailsScreen(request: request, booking: booking),
        ),
      );
    }

    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _openPaymentDetails(ProviderNotificationItem item) async {
    NotificationsScreen.markAsRead(item.id);
    if (mounted) {
      setState(() {});
    }

    if (item.earningsRecordId != null) {
      final matched = DemoEarningsStore.findById(item.earningsRecordId!);
      if (matched != null && matched.providerId == item.providerId) {
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => PaymentDetailsScreen(record: matched),
          ),
        );
        if (mounted) setState(() {});
        return;
      }
    }

    if (item.targetRoute == 'pending_payments') {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const PendingPaymentsScreen()),
      );
    } else if (item.targetRoute == 'commission_outstanding') {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => const CommissionOutstandingScreen(),
        ),
      );
    } else if (item.targetRoute == 'earnings') {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const EarningScreen()),
      );
    } else {
      final record = DemoEarningsStore.records.firstOrNull ??
          DemoJobEarningsRecord(
            id: item.earningsRecordId ?? 'REC-DEMO-01',
            jobReference: 'NF-88242',
            serviceName: 'AC Filter Replacement',
            serviceCategory: 'AC Service',
            completionDate: DateTime.now(),
            laborAmount: 3000,
            materialsAmount: 500,
            paymentStatus: CustomerPaymentStatus.paid,
            paymentMethod: 'Cash',
            commissionCollected: 350,
            commissionSettlementStatus: CommissionSettlementStatus.settled,
          );
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PaymentDetailsScreen(record: record),
        ),
      );
    }

    if (mounted) {
      setState(() {});
    }
  }

  /// Provider rates the customer of a completed job (POST jobs/{id}/reviews).
  Future<void> _showRateCustomerDialog(String jobId) async {
    final comment = TextEditingController();
    var stars = 0;
    var submitting = false;
    final messenger = ScaffoldMessenger.of(context);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Rate Customer',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: NearFixPalette.navy,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 1; i <= 5; i++)
                    IconButton(
                      key: Key('rate_customer_star_$i'),
                      onPressed: submitting
                          ? null
                          : () => setDialogState(() => stars = i),
                      icon: Icon(
                        i <= stars
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        color: NearFixPalette.vividOrange,
                        size: 32,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: comment,
                maxLength: 2000,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Comment (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: submitting
                  ? null
                  : () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              key: const Key('submit_customer_rating_button'),
              style: ElevatedButton.styleFrom(
                backgroundColor: NearFixPalette.vividOrange,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: stars == 0 || submitting
                  ? null
                  : () async {
                      setDialogState(() => submitting = true);
                      String? error;
                      try {
                        final container =
                            ProviderScope.containerOf(context, listen: false);
                        await container
                            .read(nearFixBookingApiRepositoryProvider)
                            .submitReview(
                              jobId,
                              stars: stars,
                              reviewText: comment.text,
                            );
                      } on AppException catch (e) {
                        error = e.message;
                      } catch (_) {
                        error = 'Rating could not be submitted.';
                      }
                      if (!dialogContext.mounted) return;
                      if (error != null) {
                        setDialogState(() => submitting = false);
                        messenger.showSnackBar(SnackBar(content: Text(error)));
                        return;
                      }
                      Navigator.of(dialogContext).pop();
                      messenger.showSnackBar(
                        const SnackBar(content: Text('Rating submitted.')),
                      );
                    },
              child: Text(
                submitting ? 'Submitting…' : 'Submit',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAdminDialog(ProviderNotificationItem item) async {
    NotificationsScreen.markAsRead(item.id);
    if (mounted) {
      setState(() {});
    }

    final l10n = NearFixLocalizations.of(context);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
          contentPadding: const EdgeInsets.symmetric(horizontal: 24),
          actionsPadding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: NearFixPalette.peachCream,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  l10n.adminNotificationNotice,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: NearFixPalette.vividOrange,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                item.adminTitle ?? item.displayTitle,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: NearFixPalette.navy,
                ),
              ),
            ],
          ),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Divider(color: Color(0xFFE2E8F0)),
              const SizedBox(height: 8),
              Text(
                item.adminDetails ?? item.message,
                style: const TextStyle(
                  fontSize: 14.5,
                  color: NearFixPalette.navy,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(
                    Icons.access_time_rounded,
                    size: 14,
                    color: NearFixPalette.slate,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    item.time,
                    style: const TextStyle(
                      fontSize: 12,
                      color: NearFixPalette.slate,
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            if (ProviderNotificationStore.ratingJobIds[item.id] != null)
              OutlinedButton(
                key: const Key('rate_customer_button'),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: NearFixPalette.vividOrange),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  _showRateCustomerDialog(
                    ProviderNotificationStore.ratingJobIds[item.id]!,
                  );
                },
                child: const Text(
                  'Rate Customer',
                  style: TextStyle(
                    color: NearFixPalette.vividOrange,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: NearFixPalette.vividOrange,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(
                l10n.back,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = NearFixLocalizations.of(context);
    final unreadCount = ProviderNotificationStore.getUnreadCount();

    return NearFixTapSpotlight(
      child: Scaffold(
        backgroundColor: NearFixPalette.offWhite,
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Stack(
              children: [
                // Layered orange-to-gold wave in the top-right corner
                const Positioned(
                  top: 0,
                  right: 0,
                  width: 160,
                  height: 95,
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _NotificationsCornerWavePainter(),
                    ),
                  ),
                ),

                SafeArea(
                  child: Column(
                    children: [
                      // Top Bar: Back Arrow, Title with Unread Count, Mark all as read
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Semantics(
                              label: l10n.back,
                              button: true,
                              child: NearFixTapSpotlightTarget(
                                isCircle: true,
                                isNavigation: true,
                                onTap: () => Navigator.of(context).pop(),
                                child: Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: NearFixPalette.vividOrange
                                          .withValues(alpha: 0.6),
                                      width: 1.5,
                                    ),
                                  ),
                                  child: const Center(
                                    child: Icon(
                                      Icons.arrow_back_rounded,
                                      color: NearFixPalette.navy,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      l10n.notifications,
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                      style: const TextStyle(
                                        fontSize: 19,
                                        fontWeight: FontWeight.w900,
                                        color: NearFixPalette.navy,
                                        letterSpacing: -0.3,
                                      ),
                                    ),
                                  ),
                                  if (unreadCount > 0) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 1.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: NearFixPalette.vividOrange,
                                        borderRadius:
                                            BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        '$unreadCount',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            TextButton(
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 4,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                              ),
                              onPressed: unreadCount > 0
                                  ? _markAllAsRead
                                  : null,
                              child: Text(
                                l10n.markAllAsRead,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: unreadCount > 0
                                      ? NearFixPalette.vividOrange
                                      : NearFixPalette.slate,
                                ),
                              ),
                            ),
                            IconButton(
                              key: const ValueKey(
                                'provider_notifications_clear_all',
                              ),
                              tooltip: 'Clear all',
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(
                                Icons.delete_sweep_outlined,
                                size: 20,
                                color: NearFixPalette.slate,
                              ),
                              onPressed: _clearAll,
                            ),
                          ],
                        ),
                      ),

                      // Category Filter Tabs
                      _buildFilterTabs(l10n),

                      const SizedBox(height: 4),

                      // Notification List / Groups
                      Expanded(
                        child: _buildNotificationsList(context, l10n),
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

  Widget _buildFilterTabs(NearFixLocalizations l10n) {
    final tabs = [
      (ProviderNotificationFilter.all, l10n.filterAll),
      (ProviderNotificationFilter.bookings, l10n.filterBookings),
      (ProviderNotificationFilter.messages, l10n.filterMessages),
      (ProviderNotificationFilter.payments, l10n.filterPayments),
      (ProviderNotificationFilter.admin, l10n.filterAdmin),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          children: tabs.map((tab) {
            final isSelected = _selectedFilter == tab.$1;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: InkWell(
                onTap: () {
                  setState(() {
                    _selectedFilter = tab.$1;
                  });
                },
                borderRadius: BorderRadius.circular(20),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    gradient: isSelected
                        ? const LinearGradient(
                            colors: [
                              NearFixPalette.vividOrange,
                              NearFixPalette.gold,
                            ],
                          )
                        : null,
                    color: isSelected ? null : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: isSelected
                        ? null
                        : Border.all(color: const Color(0xFFE2E8F0)),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: NearFixPalette.vividOrange
                                  .withValues(alpha: 0.3),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    tab.$2,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w600,
                      color: isSelected ? Colors.white : NearFixPalette.navy,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildNotificationsList(
    BuildContext context,
    NearFixLocalizations l10n,
  ) {
    final filtered =
        ProviderNotificationStore.getFilteredNotifications(_selectedFilter);

    if (filtered.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: NearFixPalette.peachCream,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.notifications_none_rounded,
                  size: 38,
                  color: NearFixPalette.vividOrange,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.noNotificationsYet,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: NearFixPalette.navy,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.noNotificationsDescription,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: NearFixPalette.slate,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_selectedFilter == ProviderNotificationFilter.all ||
        _selectedFilter == ProviderNotificationFilter.messages) {
      final todayItems = filtered.where((n) => n.isToday).toList();
      final earlierItems = filtered.where((n) => !n.isToday).toList();

      return ListView(
        key: const PageStorageKey<String>('notifications_list_view'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
        children: [
          if (todayItems.isNotEmpty) ...[
            _buildGroupHeader(l10n.today),
            const SizedBox(height: 10),
            ...todayItems.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildNotificationCard(context, item),
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (earlierItems.isNotEmpty) ...[
            _buildGroupHeader(l10n.earlier),
            const SizedBox(height: 10),
            ...earlierItems.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildNotificationCard(context, item),
              ),
            ),
          ],
        ],
      );
    }

    return ListView.builder(
      key: PageStorageKey<String>('notifications_list_${_selectedFilter.name}'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
      itemCount: filtered.length,
      itemBuilder: (context, index) {
        final item = filtered[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _buildNotificationCard(context, item),
        );
      },
    );
  }

  Widget _buildGroupHeader(String title) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: NearFixPalette.peachCream,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w800,
          color: NearFixPalette.navy,
          letterSpacing: 0.2,
        ),
      ),
    );
  }

  Widget _buildNotificationCard(
    BuildContext context,
    ProviderNotificationItem item,
  ) {
    final bool isUnread =
        item.isUnread && !NotificationsScreen.isRead(item.id);

    return Semantics(
      label: 'Notification from ${item.sender.isNotEmpty ? item.sender : item.displayTitle}',
      button: true,
      child: NearFixTapSpotlightTarget(
        borderRadius: 16,
        isNavigation: true,
        onTap: () => _handleNotificationTap(item),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: isUnread ? const Color(0xFFFFFDF9) : NearFixPalette.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: NearFixPalette.cardShadow,
            border: isUnread
                ? Border.all(
                    color:
                        NearFixPalette.vividOrange.withValues(alpha: 0.2),
                    width: 1,
                  )
                : null,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar or Category Icon
              _buildLeadingWidget(item),

              // Thin Vertical Divider
              Container(
                width: 1,
                height: 44,
                margin: const EdgeInsets.symmetric(horizontal: 12),
                color: const Color(0xFFE2E8F0),
              ),

              // Center Column: Sender Name / Title + Message Preview
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item.category == ProviderNotificationCategory.messages
                          ? item.sender
                          : item.displayTitle,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: NearFixPalette.navy,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: NearFixPalette.slate,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              // Trailing Column: Timestamp aligned at top right, orange dot below for unread
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    item.time,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: NearFixPalette.slate,
                    ),
                  ),
                  if (isUnread) ...[
                    const SizedBox(height: 6),
                    Container(
                      width: 8,
                      height: 8,
                      constraints: const BoxConstraints(
                        maxWidth: 8,
                        maxHeight: 8,
                      ),
                      decoration: const BoxDecoration(
                        color: NearFixPalette.vividOrange,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLeadingWidget(ProviderNotificationItem item) {
    if (item.category == ProviderNotificationCategory.messages) {
      return Container(
        width: 44,
        height: 44,
        decoration: const BoxDecoration(
          color: NearFixPalette.peachCream,
          shape: BoxShape.circle,
        ),
        child: Center(
          child: Text(
            item.initial,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: NearFixPalette.navy,
            ),
          ),
        ),
      );
    }

    IconData icon;
    Color iconColor = NearFixPalette.vividOrange;

    switch (item.category) {
      case ProviderNotificationCategory.bookings:
        icon = Icons.calendar_today_rounded;
        break;
      case ProviderNotificationCategory.payments:
        icon = Icons.receipt_long_rounded;
        break;
      case ProviderNotificationCategory.admin:
        icon = Icons.campaign_rounded;
        break;
      default:
        icon = Icons.notifications_rounded;
    }

    return Container(
      width: 44,
      height: 44,
      decoration: const BoxDecoration(
        color: NearFixPalette.peachCream,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Icon(
          icon,
          size: 22,
          color: iconColor,
        ),
      ),
    );
  }
}

/// Custom painter for the layered orange-to-gold wave in the top-right corner.
class _NotificationsCornerWavePainter extends CustomPainter {
  const _NotificationsCornerWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final goldPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          Color(0x52FEBA35),
          Color(0x24FDD47E),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final goldPath = Path()
      ..moveTo(size.width, 0)
      ..lineTo(size.width * 0.22, 0)
      ..cubicTo(
        size.width * 0.45,
        size.height * 0.35,
        size.width * 0.58,
        size.height * 0.75,
        size.width,
        size.height,
      )
      ..close();

    canvas.drawPath(goldPath, goldPaint);

    final orangePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          Color(0x4AFE5800),
          Color(0x22FEBA35),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final orangePath = Path()
      ..moveTo(size.width, 0)
      ..lineTo(size.width * 0.38, 0)
      ..cubicTo(
        size.width * 0.55,
        size.height * 0.42,
        size.width * 0.68,
        size.height * 0.82,
        size.width,
        size.height * 0.88,
      )
      ..close();

    canvas.drawPath(orangePath, orangePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
