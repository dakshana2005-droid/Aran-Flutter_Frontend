import 'package:flutter/foundation.dart';

import '../../sos/models/rescue_request_model.dart';
import '../models/rescue_notification_model.dart';

/// Repository managing real dynamic notifications and unread badge state for RescueLink LK.
///
/// Defaults to an empty notification list (and 0 unread count) when no backend
/// notification delivery is connected. All updates reactively notify [notificationsNotifier]
/// and [unreadCountNotifier] so both the Home bell badge and Notifications screen stay in sync.
class RescueNotificationRepository {
  RescueNotificationRepository._();

  static final RescueNotificationRepository instance =
      RescueNotificationRepository._();

  final List<RescueNotificationModel> _notifications = [];

  /// Reactive notifier for sorted notifications (newest to oldest).
  final ValueNotifier<List<RescueNotificationModel>> notificationsNotifier =
      ValueNotifier<List<RescueNotificationModel>>([]);

  /// Reactive notifier for the count of unread notifications.
  /// Defaults to 0 (no unread notifications, no dummy badges).
  final ValueNotifier<int> unreadCountNotifier = ValueNotifier<int>(0);

  /// Read-only list of notifications sorted newest to oldest.
  List<RescueNotificationModel> get notifications =>
      List.unmodifiable(_notifications);

  /// Current unread count.
  int get unreadCount => unreadCountNotifier.value;

  void _sortAndEmit() {
    _notifications.sort((a, b) => b.receivedAt.compareTo(a.receivedAt));
    notificationsNotifier.value = List.unmodifiable(_notifications);
    unreadCountNotifier.value = _notifications.where((n) => !n.isRead).length;
  }

  /// Replaces all available notifications (sorted newest to oldest).
  void setNotifications(List<RescueNotificationModel> items) {
    _notifications
      ..clear()
      ..addAll(items);
    _sortAndEmit();
  }

  /// Adds or updates a single notification record and recomputes unread count.
  void addNotification(RescueNotificationModel notification) {
    _notifications.removeWhere((n) => n.id == notification.id);
    _notifications.add(notification);
    _sortAndEmit();
  }

  /// Records a "Your Request Received" notification ONLY when genuine server
  /// acknowledgment ([RescueRequestModel.isReceived]) is confirmed.
  void recordServerAcknowledgedRequest(RescueRequestModel request) {
    if (!request.isReceived) return;
    final acknowledgedTime = request.acknowledgedAt ?? DateTime.now();
    addNotification(
      RescueNotificationModel(
        id: 'req-received-${request.displayRequestId}',
        category: RescueNotificationCategory.requestReceived,
        title: 'Your Request Received',
        description:
            'Request ${request.displayRequestId} (${request.emergencyCategory}) was received by the server.',
        receivedAt: acknowledgedTime,
        isRead: false,
        relatedRequestId: request.displayRequestId,
      ),
    );
  }

  /// Marks a single notification as read by [id], removing its unread dot
  /// and decrementing the reactive Home badge count.
  void markAsRead(String id) {
    final idx = _notifications.indexWhere((n) => n.id == id);
    if (idx == -1) return;
    if (_notifications[idx].isRead) return;
    _notifications[idx] = _notifications[idx].copyWith(isRead: true);
    _sortAndEmit();
  }

  /// Filters stored notifications (newest to oldest) by [filter].
  List<RescueNotificationModel> filteredNotifications(
    RescueNotificationFilter filter,
  ) {
    if (filter == RescueNotificationFilter.all) {
      return List.unmodifiable(_notifications);
    }
    return List.unmodifiable(
      _notifications.where((n) => n.matchesFilter(filter)).toList(),
    );
  }

  /// Directly sets the unread badge count (used by unit tests or external counters).
  void setUnreadCount(int count) {
    unreadCountNotifier.value = count < 0 ? 0 : count;
  }

  /// Increment unread count by 1 (or [amount]).
  void increment([int amount = 1]) {
    unreadCountNotifier.value += amount;
  }

  /// Marks all notifications as read and resets unread count to 0.
  void markAllAsRead() {
    for (int i = 0; i < _notifications.length; i++) {
      if (!_notifications[i].isRead) {
        _notifications[i] = _notifications[i].copyWith(isRead: true);
      }
    }
    notificationsNotifier.value = List.unmodifiable(_notifications);
    unreadCountNotifier.value = 0;
  }

  /// Clears all notifications and resets unread count to 0.
  void reset() {
    _notifications.clear();
    notificationsNotifier.value = const [];
    unreadCountNotifier.value = 0;
  }
}
