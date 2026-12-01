/// Categories of notifications supported in RescueLink LK.
enum RescueNotificationCategory {
  disasterWarning,
  reliefCentreUpdate,
  requestReceived,
  safetyTip,
  requestStatusUpdate,
}

/// Filter tabs displayed on the Notifications screen.
enum RescueNotificationFilter {
  all,
  alerts,
  updates,
  requests,
}

/// Data model representing a real notification item in RescueLink LK.
class RescueNotificationModel {
  final String id;
  final RescueNotificationCategory category;
  final String title;
  final String description;
  final DateTime receivedAt;
  final bool isRead;
  final String? relatedRequestId;

  const RescueNotificationModel({
    required this.id,
    required this.category,
    required this.title,
    required this.description,
    required this.receivedAt,
    this.isRead = false,
    this.relatedRequestId,
  });

  /// Maps each notification category to its filter tab.
  RescueNotificationFilter get filterGroup {
    switch (category) {
      case RescueNotificationCategory.disasterWarning:
        return RescueNotificationFilter.alerts;
      case RescueNotificationCategory.reliefCentreUpdate:
      case RescueNotificationCategory.safetyTip:
        return RescueNotificationFilter.updates;
      case RescueNotificationCategory.requestReceived:
      case RescueNotificationCategory.requestStatusUpdate:
        return RescueNotificationFilter.requests;
    }
  }

  /// Returns true if this notification matches the given [filter].
  bool matchesFilter(RescueNotificationFilter filter) {
    if (filter == RescueNotificationFilter.all) return true;
    return filterGroup == filter;
  }

  RescueNotificationModel copyWith({
    String? id,
    RescueNotificationCategory? category,
    String? title,
    String? description,
    DateTime? receivedAt,
    bool? isRead,
    String? relatedRequestId,
  }) {
    return RescueNotificationModel(
      id: id ?? this.id,
      category: category ?? this.category,
      title: title ?? this.title,
      description: description ?? this.description,
      receivedAt: receivedAt ?? this.receivedAt,
      isRead: isRead ?? this.isRead,
      relatedRequestId: relatedRequestId ?? this.relatedRequestId,
    );
  }
}
