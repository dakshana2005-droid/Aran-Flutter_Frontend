import 'package:flutter/foundation.dart';

/// Repository managing real dynamic unread notification state for RescueLink LK.
///
/// Provides a reactive [unreadCountNotifier] so UI widgets (such as the notification
/// bell on the Home screen and My Profile screen) update immediately when notifications
/// are received, incremented, or marked as read.
class RescueNotificationRepository {
  RescueNotificationRepository._();

  static final RescueNotificationRepository instance =
      RescueNotificationRepository._();

  /// Reactive notifier for the count of unread notifications.
  /// Defaults to 0 (no unread notifications, no dummy badges).
  final ValueNotifier<int> unreadCountNotifier = ValueNotifier<int>(0);

  /// Current unread count.
  int get unreadCount => unreadCountNotifier.value;

  /// Update the unread count reactively.
  void setUnreadCount(int count) {
    unreadCountNotifier.value = count < 0 ? 0 : count;
  }

  /// Increment unread count by 1 (or [amount]).
  void increment([int amount = 1]) {
    unreadCountNotifier.value += amount;
  }

  /// Mark all notifications as read (resets unread count to 0).
  void markAllAsRead() {
    unreadCountNotifier.value = 0;
  }

  /// Reset the notification state (for testing or logging out).
  void reset() {
    unreadCountNotifier.value = 0;
  }
}
