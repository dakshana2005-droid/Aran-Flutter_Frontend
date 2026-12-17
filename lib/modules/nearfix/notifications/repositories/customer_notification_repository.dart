import '../../provider_application/provider_application_repository.dart';
import '../../provider_application/provider_application_screen.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../bookings/models/booking_model.dart';
import '../../bookings/models/customer_booking_lifecycle.dart';
import '../../bookings/screens/customer_booking_workflow_screen.dart';
import '../../quotations/models/demo_quote.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../../bookings/models/customer_chat.dart';
import '../../bookings/repositories/booking_repository.dart';
import '../models/customer_notification.dart';
import 'notification_api_repository.dart';

/// Repository managing NearFix customer demo notifications and read states.
class CustomerNotificationRepository {
  static const String _apiNotificationPrefix = 'api:';
  NotificationApiRepository? _apiRepository;
  int _syncGeneration = 0;

  void attachApiRepository(NotificationApiRepository repository) {
    _apiRepository = repository;
    clearBackendSession();
  }

  void clearBackendSession() {
    _syncGeneration++;
    _notifications.clear();
    _notify();
  }

  /// Syncs notifications from `GET /api/notifications` when an API repository
  /// is attached and an authenticated session exists.
  ///
  /// [keepVisible] refreshes the same signed-in inbox in the background:
  /// the current list stays until the new one arrives (logout already
  /// clears it through [clearBackendSession]).
  Future<void> syncFromBackend({bool keepVisible = false}) async {
    final repo = _apiRepository;
    if (repo == null) return;
    final generation = ++_syncGeneration;
    if (!keepVisible) {
      // Clear the previous account's data before requesting the current inbox.
      _notifications.clear();
      _notify();
    }
    final mapped = <CustomerNotification>[];
    var pageNumber = 1;
    while (true) {
      final page = await repo.getNotifications(page: pageNumber, pageSize: 100);
      if (generation != _syncGeneration) return;
      mapped.addAll(page.items.where((item) => item.module == 'NearFix')
          .map(_mapBackendNotification));
      if (page.items.isEmpty || pageNumber * page.pageSize >= page.totalCount) break;
      pageNumber++;
    }
    _notifications
      ..clear()
      ..addAll(mapped);
    _notify();
  }

  CustomerNotification _mapBackendNotification(BackendNotificationDto dto) {
    final now = DateTime.now();
    final createdLocal = dto.createdAt.toLocal();
    final today = DateTime(now.year, now.month, now.day);
    final date = DateTime(createdLocal.year, createdLocal.month, createdLocal.day);
    final lowerType = dto.notificationType.toLowerCase();
    final category = lowerType.contains('message') || lowerType.contains('chat')
        ? NotificationFilter.messages
        : lowerType.contains('reminder')
            ? NotificationFilter.reminders
            : lowerType.contains('booking')
                ? NotificationFilter.bookings
                : NotificationFilter.updates;
    // Booking notifications reference the booking itself; job notifications
    // (arrival/start, completion, payment, rating) reference the job, so they
    // open the customer's active bookings where the next action is shown.
    final type = dto.notificationType;
    final isBookingRef = type.startsWith('NearFixBooking') &&
        (dto.referenceId?.isNotEmpty ?? false);
    final tab = switch (type) {
      'NearFixBookingRequested' ||
      'NearFixBookingResponseReminder' ||
      'NearFixBookingNoResponse' => 'pending',
      'NearFixBookingRejected' ||
      'NearFixBookingExpired' ||
      'NearFixBookingCancelled' ||
      'NearFixCancellationApproved' => 'cancelled',
      'NearFixCompletionConfirmed' ||
      'NearFixPaymentRecorded' ||
      'NearFixRatingAvailable' ||
      'NearFixRatingPublished' => 'completed',
      _ => 'active',
    };
    final route = '/nearfix/bookings?tab=$tab'
        '${isBookingRef ? '&highlight=${dto.referenceId}' : ''}';
    return CustomerNotification(
      targetRoute: route,
      id: '$_apiNotificationPrefix${dto.notificationId}',
      title: dto.title,
      description: dto.message,
      time: DateFormat('h:mm a').format(createdLocal),
      dateGroup: date == today ? NotificationDateGroup.today
          : date == today.subtract(const Duration(days: 1))
              ? NotificationDateGroup.yesterday : NotificationDateGroup.earlier,
      primaryCategory: category,
      applicableCategories: {category},
      isRead: dto.isRead,
      icon: Icons.notifications_active_outlined,
      iconColor: const Color(0xFF0284C7),
      iconBackgroundColor: const Color(0xFFE0F2FE),
      messageTimestamp: createdLocal,
    );
  }
  CustomerNotificationRepository._() {
    _initDefaultNotifications();
    BookingRepository.repositoryRevision.addListener(_syncLifecycle);
    _loadLifecycleReads();
    ProviderApplicationRepository.instance.addListener(_syncProviderApplications);
    if (ProviderApplicationRepository.instance.history.isNotEmpty) {
      _syncProviderApplications();
    }
  }

  static final CustomerNotificationRepository instance =
      CustomerNotificationRepository._();

  static List<CustomerNotification> _initialSeed() {
    return [
      const CustomerNotification(
        id: 'notif_booking_confirmed',
        title: 'Booking Confirmed',
        description:
            'Plumbing service booking #NF-8821 confirmed with Jagath Perera.',
        time: '10:20 AM',
        dateGroup: NotificationDateGroup.today,
        primaryCategory: NotificationFilter.bookings,
        applicableCategories: {
          NotificationFilter.bookings,
        },
        isRead: false,
        icon: Icons.calendar_today_rounded,
        iconColor: Color(0xFF0284C7), // sky-blue
        iconBackgroundColor: Color(0xFFE0F2FE),
        bookingId: 'NF-88242',
      ),
      const CustomerNotification(
        id: 'notif_provider_en_route',
        title: 'Provider En Route',
        description:
            'Rajesh (AC Specialist) is on the way to your location. 15 min ETA.',
        time: '09:45 AM',
        dateGroup: NotificationDateGroup.today,
        primaryCategory: NotificationFilter.updates,
        applicableCategories: {
          NotificationFilter.updates,
          NotificationFilter.bookings,
        },
        isRead: false,
        icon: Icons.directions_car_rounded,
        iconColor: Color(0xFFD97706), // amber
        iconBackgroundColor: Color(0xFFFEF3C7),
        bookingId: 'NF-88242',
      ),
      const CustomerNotification(
        id: 'notif_service_reminder',
        title: 'Service Reminder',
        description:
            'Electrical maintenance inspection tomorrow at 10:00 AM.',
        time: '08:30 AM',
        dateGroup: NotificationDateGroup.today,
        primaryCategory: NotificationFilter.reminders,
        applicableCategories: {
          NotificationFilter.reminders,
        },
        isRead: false,
        icon: Icons.alarm_rounded,
        iconColor: Color(0xFF7C3AED), // purple
        iconBackgroundColor: Color(0xFFEDE9FE),
        bookingId: 'NF-88241',
      ),
      const CustomerNotification(
        id: 'notif_provider_update',
        title: 'Provider Update',
        description:
            'Plumbing inspection report uploaded. Tap to view summary.',
        time: '6:15 PM',
        dateGroup: NotificationDateGroup.yesterday,
        primaryCategory: NotificationFilter.updates,
        applicableCategories: {
          NotificationFilter.updates,
        },
        isRead: false,
        icon: Icons.assignment_outlined,
        iconColor: Color(0xFF0D9488), // teal
        iconBackgroundColor: Color(0xFFCCFBF1),
        bookingId: 'NF-88242',
      ),
      const CustomerNotification(
        id: 'notif_special_offer',
        title: 'Special Offer',
        description:
            'Get 20% off on home appliance repair services this weekend!',
        time: '2:40 PM',
        dateGroup: NotificationDateGroup.yesterday,
        primaryCategory: NotificationFilter.updates,
        applicableCategories: {
          NotificationFilter.updates,
        },
        isRead: false,
        icon: Icons.local_offer_rounded,
        iconColor: Color(0xFFEA580C), // orange
        iconBackgroundColor: Color(0xFFFFEDD5),
        serviceCategory: 'Appliance Repair',
        targetRoute: '/nearfix/services/choose',
      ),
    ];
  }

  final List<CustomerNotification> _notifications = [];

  final ValueNotifier<int> unreadCountNotifier = ValueNotifier<int>(0);
  final ValueNotifier<List<CustomerNotification>> notificationsNotifier =
      ValueNotifier<List<CustomerNotification>>([]);

  void _initDefaultNotifications() {
    _notifications.clear();
    if (BookingRepository.isDemoMode) {
      _notifications
        ..addAll(_initialSeed())
        ..insertAll(1, _demoMessageNotifications());
    }
    _notify();
  }

  Iterable<CustomerNotification> _demoMessageNotifications() sync* {
    const samples = [
      (
        bookingId: 'NF-88242',
        providerId: 'ravi_ac_01',
        text: 'Hi! I will arrive at your location by 10:30 AM.',
        time: '9:45 AM',
      ),
      (
        bookingId: 'NF-88243',
        providerId: 'priyantha_paint_01',
        text: 'I have sent the updated quotation. Please check it.',
        time: '9:20 AM',
      ),
      (
        bookingId: 'NF-88241',
        providerId: 'kandy_cool_01',
        text: 'Can you confirm your service address?',
        time: '8:30 AM',
      ),
    ];
    for (final sample in samples) {
      final booking = BookingRepository.getBookingById(sample.bookingId);
      if (booking == null ||
          !mayOpenCustomerChat(booking) ||
          booking.providerId != sample.providerId) {
        continue;
      }
      yield _buildProviderMessage(
        bookingId: booking.id,
        messageId: 'demo_${booking.id}',
        messageText: sample.text,
        time: sample.time,
        providerName: booking.providerName,
        isDemoMessage: true,
      );
    }
  }

  void clearCustomerMessageSession() {
    if (_apiRepository != null) return;
    _notifications.removeWhere(
      (notification) => notification.primaryCategory == NotificationFilter.messages,
    );
    _notifications.insertAll(0, _demoMessageNotifications());
    if (_notifications.any((n) => n.id.startsWith(_providerApplicationPrefix))) {
      _syncProviderApplications();
      return;
    }
    _notify();
  }

  static const _lifecycleReadKey = 'nearfix_customer_lifecycle_notification_reads';
  final _lifecycleReads = <String>{};

  Future<void> _loadLifecycleReads() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      _lifecycleReads.addAll(preferences.getStringList(_lifecycleReadKey) ?? []);
    } catch (_) {
      // Lifecycle notifications can still be displayed for this session.
    }
    _syncLifecycle();
  }

  Future<void> _saveLifecycleReads() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setStringList(_lifecycleReadKey, _lifecycleReads.toList());
    } catch (_) {
      // Keep in-memory read state if preference storage is unavailable.
    }
  }

  void _syncLifecycle() {
    if (_apiRepository != null) return;
    final previous = _notifications.where((notification) =>
        notification.id.startsWith('customer-lifecycle:')).toList();
    final next = BookingRepository.getAllBookings()
        .where((booking) => booking.customerLifecycle != null &&
            (booking.customerId == null || booking.customerId == CustomerChatSession.id))
        .expand(_lifecycleNotifications)
        .toList()
      ..sort((a, b) => b.messageTimestamp!.compareTo(a.messageTimestamp!));
    if (previous.length == next.length &&
        previous.asMap().entries.every((entry) =>
            entry.value.id == next[entry.key].id &&
            entry.value.isRead == next[entry.key].isRead)) {
      return;
    }
    _notifications.removeWhere((item) => item.id.startsWith('customer-lifecycle:'));
    _notifications.insertAll(0, next);
    _notify();
  }

  Iterable<CustomerNotification> _lifecycleNotifications(BookingModel booking) sync* {
    final state = booking.customerLifecycle!;
    final id = Uri.encodeComponent(booking.id);
    final summary = '/nearfix/bookings/summary?id=$id';
    final isActive = booking.isActive && !booking.isCancellationPending;
    final quote = DemoQuoteStore.getDraft(booking.id);
    final events = <(String, DateTime?, String, String, String)>[
      if (booking.isRequestAccepted)
        ('accepted', booking.providerResponseTimestamp, 'Booking Accepted',
          'Your provider has accepted your booking request.',
          booking.isActive ? '/nearfix/bookings?tab=active&highlight=$id' : summary),
      if (isActive && state.awaitingStart)
        ('start', state.startRequestedAt, 'Job Start Confirmation Required',
          'Your provider has requested to start your service. Please confirm that your provider has arrived.',
          bookingWorkflowRoute(booking.id, 'arrival')),
      if (isActive && quote?.quoteStatus == DemoQuoteStatus.awaitingApproval)
        ('quote', quote?.savedAt, 'Quotation Received',
          'Review the latest quotation for your booking.',
          bookingWorkflowRoute(booking.id, 'quote')),
      if (isActive && booking.canConfirmCustomerCompletion)
        ('completion', state.completionRequestedAt, 'Job Completion Confirmation',
          'Your provider has marked your service as finished. Please verify and confirm the completed work.',
          '/nearfix/bookings/completion?id=$id'),
      if (state.cancellationState == CustomerCancellationState.approved)
        ('cancellation', state.cancellationDecidedAt,
          state.cancellationTotal > 0 ? 'Cancellation Charges Assigned' : 'Cancellation Approved',
          'Your cancellation request has been approved.',
          bookingWorkflowRoute(booking.id, 'cancel')),
      if (state.cancellationState == CustomerCancellationState.rejected)
        ('cancellation', state.cancellationDecidedAt, 'Cancellation Rejected',
          state.cancellationDecisionReason ?? '', summary),
      if (isActive && state.issueReviewAt != null)
        ('issue', state.issueReviewAt, 'Service Issue Under Review',
          'Your unresolved service issue is under review.',
          bookingWorkflowRoute(booking.id, 'track')),
      if (booking.hasActualPayment && !booking.usesOnlinePayment)
        ('cash', booking.demoPaymentConfirmedAt, 'Cash Receipt Confirmed',
          'Cash receipt has been confirmed for your booking.',
          '/nearfix/bookings/bill?id=$id'),
    ];
    for (final (type, timestamp, title, description, route) in events) {
      if (timestamp == null) continue;
      final eventId = 'customer-lifecycle:${booking.id}:$type:${timestamp.toIso8601String()}';
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final localTime = timestamp.toLocal();
      yield CustomerNotification(
        id: eventId,
        title: title,
        description: description,
        time: DateFormat.jm().format(localTime),
        dateGroup: !localTime.isBefore(today) ? NotificationDateGroup.today
            : !localTime.isBefore(today.subtract(const Duration(days: 1)))
                ? NotificationDateGroup.yesterday : NotificationDateGroup.earlier,
        primaryCategory: NotificationFilter.bookings,
        applicableCategories: const {NotificationFilter.bookings},
        isRead: _lifecycleReads.contains(eventId),
        icon: Icons.event_available_outlined,
        iconColor: const Color(0xFF15803D),
        iconBackgroundColor: const Color(0xFFDCFCE7),
        bookingId: booking.id,
        providerName: booking.providerName,
        messageTimestamp: timestamp,
        targetRoute: route,
      );
    }
  }

  String? currentLifecycleRoute(CustomerNotification notification) {
    final booking = BookingRepository.getBookingById(notification.bookingId ?? '');
    if (booking == null || booking.customerLifecycle == null ||
        (booking.customerId != null && booking.customerId != CustomerChatSession.id)) {
      return null;
    }
    for (final current in _lifecycleNotifications(booking)) {
      if (current.id == notification.id) return current.targetRoute;
    }
    return '/nearfix/bookings/summary?id=${Uri.encodeComponent(booking.id)}';
  }

  static const _providerApplicationPrefix = 'provider-application:';

  void _syncProviderApplications() {
    if (_apiRepository != null) return;
    _notifications.removeWhere((item) => item.id.startsWith(_providerApplicationPrefix));
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    for (final application in ProviderApplicationRepository.instance.history) {
      final decision = application.decidedAt?.toLocal();
      if (decision == null) continue;
      final approved = application.status == ProviderApplicationStatus.approved;
      _notifications.insert(0, CustomerNotification(
        id: '$_providerApplicationPrefix${application.id}',
        title: approved ? 'Provider Application Approved' : 'Provider Application Not Approved',
        description: approved
            ? 'Congratulations! Your provider application has been approved.'
            : 'Please review the feedback and update your application.',
        time: DateFormat.jm().format(decision),
        dateGroup: !decision.isBefore(today) ? NotificationDateGroup.today
            : !decision.isBefore(today.subtract(const Duration(days: 1)))
                ? NotificationDateGroup.yesterday : NotificationDateGroup.earlier,
        primaryCategory: NotificationFilter.updates,
        applicableCategories: const {NotificationFilter.updates},
        isRead: application.decisionRead,
        isDemoMessage: true,
        icon: approved ? Icons.verified_outlined : Icons.warning_amber,
        iconColor: approved ? const Color(0xFF15803D) : const Color(0xFFB91C1C),
        iconBackgroundColor: approved ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
        messageTimestamp: decision,
        targetRoute: Uri(path: providerApplicationPath, queryParameters: {'id': application.id}).toString(),
      ));
    }
    _notify();
  }

  void _notify() {
    void update() {
      unreadCountNotifier.value = unreadCount;
      notificationsNotifier.value = List.unmodifiable(_notifications);
    }

    try {
      final binding = WidgetsBinding.instance;
      if (binding.schedulerPhase == SchedulerPhase.persistentCallbacks ||
          binding.schedulerPhase == SchedulerPhase.midFrameMicrotasks) {
        binding.addPostFrameCallback((_) => update());
      } else {
        update();
      }
    } catch (_) {
      update();
    }
  }

  List<CustomerNotification> get notifications =>
      List.unmodifiable(_notifications);

  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  List<CustomerNotification> getNotificationsForFilter(
      NotificationFilter filter) {
    if (filter == NotificationFilter.all) {
      return List.unmodifiable(_notifications);
    }
    return _notifications.where((n) => n.matchesFilter(filter)).toList();
  }

  int getUnreadCountForGroup(
      NotificationDateGroup group, NotificationFilter filter) {
    return _notifications
        .where((n) =>
            n.dateGroup == group && n.matchesFilter(filter) && !n.isRead)
        .length;
  }

  void markAsRead(String id) {
    if (id.startsWith(_providerApplicationPrefix)) {
      ProviderApplicationRepository.instance
          .markDecisionRead(id.substring(_providerApplicationPrefix.length)).ignore();
      return;
    }
    final index = _notifications.indexWhere((n) => n.id == id);
    if (index != -1 && !_notifications[index].isRead) {
      _notifications[index] = _notifications[index].copyWith(isRead: true);
      if (id.startsWith('customer-lifecycle:')) {
        _lifecycleReads.add(id);
        _saveLifecycleReads();
      } else if (id.startsWith(_apiNotificationPrefix)) {
        final rawId = id.substring(_apiNotificationPrefix.length);
        _apiRepository?.markAsRead(rawId).then((_) {}, onError: (_) {});
      }
      _notify();
    }
  }

  /// Synchronize read status: Marks only message notifications for a given
  /// conversation or booking ID as read. Non-message notifications remain unchanged.
  void markConversationAsRead(String conversationId) {
    bool changed = false;
    for (int i = 0; i < _notifications.length; i++) {
      final n = _notifications[i];
      if (n.primaryCategory == NotificationFilter.messages &&
          (n.conversationId == conversationId || n.bookingId == conversationId) &&
          !n.isRead) {
        _notifications[i] = n.copyWith(isRead: true);
        changed = true;
      }
    }
    if (changed) {
      _notify();
    }
  }

  /// Checks whether a notification has already been created for a specific message ID.
  bool hasNotificationForMessage(String messageId) {
    return _notifications.any(
      (n) => n.messageId == messageId || n.id == 'notif_msg_$messageId',
    );
  }

  /// Generates a customer notification when an authorized provider sends a chat message.
  ///
  /// - Enforces authorization: Customers can only access messages from authorized providers.
  /// - Prevents duplicate notifications for the same messageId.
  /// - Reactively updates the Home Screen notification bell unread count.
  CustomerNotification? notifyProviderMessage({
    required String bookingId,
    required String messageId,
    required String messageText,
    required String time,
    String? providerName,
    NotificationDateGroup dateGroup = NotificationDateGroup.today,
  }) {
    if (_apiRepository != null) return null;
    // 1. Prevent duplicate notifications
    if (hasNotificationForMessage(messageId)) {
      return null;
    }

    // 2. Authorization check: customer can only access authorized conversations
    final booking = BookingRepository.getBookingById(bookingId);
    if (booking == null || !mayOpenCustomerChat(booking)) {
      return null;
    }

    final notification = _buildProviderMessage(
      bookingId: bookingId,
      messageId: messageId,
      messageText: messageText,
      time: time,
      providerName: providerName ?? booking.providerName,
      dateGroup: dateGroup,
    );
    // Insert at beginning so the latest message notification is shown first.
    _notifications.insert(0, notification);
    _notify();
    return notification;
  }

  CustomerNotification _buildProviderMessage({
    required String bookingId,
    required String messageId,
    required String messageText,
    required String time,
    required String providerName,
    NotificationDateGroup dateGroup = NotificationDateGroup.today,
    bool isDemoMessage = false,
  }) {
    return CustomerNotification(
      id: 'notif_msg_$messageId',
      title: providerName,
      description: messageText,
      time: time,
      dateGroup: dateGroup,
      primaryCategory: NotificationFilter.messages,
      applicableCategories: const {
        NotificationFilter.messages,
        NotificationFilter.bookings,
      },
      isRead: false,
      isDemoMessage: isDemoMessage,
      icon: Icons.chat_bubble_outline_rounded,
      iconColor: const Color(0xFFFE5800),
      iconBackgroundColor: const Color(0xFFFFEDD5),
      bookingId: bookingId,
      conversationId: bookingId,
      messageId: messageId,
      messageTimestamp: CustomerNotification.parseMessageTime(time, dateGroup),
      providerName: providerName,
      targetRoute: '/nearfix/bookings/chat',
    );

  }

  void markAllAsRead() {
    if (_apiRepository != null) return;
    if (_notifications.any((n) => !n.isRead && n.id.startsWith(_providerApplicationPrefix))) {
      ProviderApplicationRepository.instance.markDecisionRead(null).ignore();
    }
    bool changed = false;
    for (int i = 0; i < _notifications.length; i++) {
      if (!_notifications[i].isRead) {
        final id = _notifications[i].id;
        if (id.startsWith('customer-lifecycle:')) _lifecycleReads.add(id);
        _notifications[i] = _notifications[i].copyWith(isRead: true);
        changed = true;
      }
    }
    if (changed) {
      _saveLifecycleReads();
      _notify();
    }
  }

  Future<void> markBackendRead(String id) async {
    final repository = _apiRepository;
    if (repository == null || !id.startsWith(_apiNotificationPrefix)) {
      markAsRead(id);
      return;
    }
    final generation = _syncGeneration;
    await repository.markAsRead(id.substring(_apiNotificationPrefix.length));
    if (generation != _syncGeneration) return;
    final index = _notifications.indexWhere((item) => item.id == id);
    if (index >= 0) {
      _notifications[index] = _notifications[index].copyWith(isRead: true);
      _notify();
    }
  }

  Future<void> markVisibleAsRead() async {
    if (_apiRepository == null) {
      markAllAsRead();
      return;
    }
    final ids = _notifications.where((item) => !item.isRead)
        .map((item) => item.id).toList();
    final generation = _syncGeneration;
    for (final id in ids) {
      if (generation != _syncGeneration) return;
      await markBackendRead(id);
    }
  }

  /// Removes all notifications (on the backend too when signed in).
  Future<void> clearAll() async {
    final repository = _apiRepository;
    if (repository != null) await repository.clearAll();
    _syncGeneration++;
    _notifications.clear();
    _notify();
  }

  /// Resets state back to demo seed data. Useful for test isolation.
  void resetDemoState() {
    _initDefaultNotifications();
  }

  /// Replaces notifications with custom set (useful for tests e.g. empty state).
  void setNotifications(List<CustomerNotification> items) {
    _notifications.clear();
    _notifications.addAll(items);
    _notify();
  }
}
