import 'package:flutter/material.dart';

/// Categories for filtering customer notifications.
enum NotificationFilter {
  all,
  bookings,
  updates,
  reminders,
  messages,
}

/// Date grouping for notifications list.
enum NotificationDateGroup {
  today,
  yesterday,
  earlier,
}

/// Model representing a notification in the NearFix Customer module.
class CustomerNotification {
  final String id;
  final String title;
  final String description;
  final String time;
  final NotificationDateGroup dateGroup;
  final NotificationFilter primaryCategory;
  final Set<NotificationFilter> applicableCategories;
  final bool isRead;
  final bool isDemoMessage;
  final IconData icon;
  final Color iconColor;
  final Color iconBackgroundColor;
  final String? bookingId;
  final String? conversationId;
  final String? messageId;
  final String? providerName;
  final String? serviceCategory;
  final String? targetRoute;

  const CustomerNotification({
    required this.id,
    required this.title,
    required this.description,
    required this.time,
    required this.dateGroup,
    required this.primaryCategory,
    required this.applicableCategories,
    this.isRead = false,
    this.isDemoMessage = false,
    required this.icon,
    required this.iconColor,
    required this.iconBackgroundColor,
    this.bookingId,
    this.conversationId,
    this.messageId,
    this.providerName,
    this.serviceCategory,
    this.targetRoute,
  });

  CustomerNotification copyWith({
    String? id,
    String? title,
    String? description,
    String? time,
    NotificationDateGroup? dateGroup,
    NotificationFilter? primaryCategory,
    Set<NotificationFilter>? applicableCategories,
    bool? isRead,
    IconData? icon,
    Color? iconColor,
    Color? iconBackgroundColor,
    String? bookingId,
    String? conversationId,
    String? messageId,
    String? providerName,
    String? serviceCategory,
    String? targetRoute,
  }) {
    return CustomerNotification(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      time: time ?? this.time,
      dateGroup: dateGroup ?? this.dateGroup,
      primaryCategory: primaryCategory ?? this.primaryCategory,
      applicableCategories:
          applicableCategories ?? this.applicableCategories,
      isRead: isRead ?? this.isRead,
      isDemoMessage: isDemoMessage,
      icon: icon ?? this.icon,
      iconColor: iconColor ?? this.iconColor,
      iconBackgroundColor: iconBackgroundColor ?? this.iconBackgroundColor,
      bookingId: bookingId ?? this.bookingId,
      conversationId: conversationId ?? this.conversationId,
      messageId: messageId ?? this.messageId,
      providerName: providerName ?? this.providerName,
      serviceCategory: serviceCategory ?? this.serviceCategory,
      targetRoute: targetRoute ?? this.targetRoute,
    );
  }

  bool matchesFilter(NotificationFilter filter) {
    if (filter == NotificationFilter.all) return true;
    return primaryCategory == filter ||
        applicableCategories.contains(filter);
  }
}
