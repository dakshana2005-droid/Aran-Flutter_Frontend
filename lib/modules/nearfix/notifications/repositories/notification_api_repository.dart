import 'package:dio/dio.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/api_client.dart';

/// Backend notification DTO returned by `/api/notifications`.
class BackendNotificationDto {
  final String notificationId;
  final String module;
  final String title;
  final String message;
  final String notificationType;
  final String? referenceId;
  final bool isRead;
  final DateTime? readAt;
  final DateTime createdAt;

  const BackendNotificationDto({
    required this.notificationId,
    required this.module,
    required this.title,
    required this.message,
    required this.notificationType,
    this.referenceId,
    required this.isRead,
    this.readAt,
    required this.createdAt,
  });

  factory BackendNotificationDto.fromJson(dynamic json) {
    final map = json is Map<String, dynamic>
        ? json
        : Map<String, dynamic>.from(json as Map);
    final rawReadAt = map['readAt'] as String?;
    final rawCreatedAt = map['createdAt'] as String?;
    return BackendNotificationDto(
      notificationId: map['notificationId']?.toString() ?? '',
      module: map['module']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      message: map['message']?.toString() ?? '',
      notificationType: map['notificationType']?.toString() ?? '',
      referenceId: map['referenceId']?.toString(),
      isRead: map['isRead'] == true,
      readAt: rawReadAt != null ? DateTime.tryParse(rawReadAt) : null,
      createdAt: rawCreatedAt != null
          ? (DateTime.tryParse(rawCreatedAt) ?? DateTime.now())
          : DateTime.now(),
    );
  }
}

/// Paginated notifications response from `GET /api/notifications`.
class NotificationPageDto {
  final List<BackendNotificationDto> items;
  final int page;
  final int pageSize;
  final int totalCount;

  const NotificationPageDto({
    required this.items,
    required this.page,
    required this.pageSize,
    required this.totalCount,
  });

  factory NotificationPageDto.fromJson(dynamic json) {
    final map = json is Map<String, dynamic>
        ? json
        : Map<String, dynamic>.from(json as Map);
    final rawItems = map['items'] as List? ?? const [];
    return NotificationPageDto(
      items: rawItems.map(BackendNotificationDto.fromJson).toList(),
      page: (map['page'] as num?)?.toInt() ?? 1,
      pageSize: (map['pageSize'] as num?)?.toInt() ?? 20,
      totalCount: (map['totalCount'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Repository connecting ARAN / NearFix notifications to `/api/notifications`.
class NotificationApiRepository {
  static const String notificationsPath = '/notifications';
  static const String unreadCountPath = '/notifications/unread-count';
  static const String readAllPath = '/notifications/read-all';

  final ApiClient _apiClient;

  const NotificationApiRepository({required this._apiClient});

  Future<NotificationPageDto> getNotifications({
    int page = 1,
    int pageSize = 50,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get<NotificationPageDto>(
      notificationsPath,
      queryParameters: {'Page': page, 'PageSize': pageSize},
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: NotificationPageDto.fromJson,
    );
    final data = response.data;
    if (data == null) throw const MalformedResponseException();
    return data;
  }

  Future<int> getUnreadCount({CancelToken? cancelToken}) async {
    final response = await _apiClient.get<int>(
      unreadCountPath,
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: (json) {
        final map = json is Map<String, dynamic>
            ? json
            : Map<String, dynamic>.from(json as Map);
        return (map['count'] as num?)?.toInt() ?? 0;
      },
    );
    return response.data ?? 0;
  }

  Future<void> markAsRead(
    String notificationId, {
    CancelToken? cancelToken,
  }) async {
    await _apiClient.patch<void>(
      '$notificationsPath/$notificationId/read',
      requiresAuth: true,
      cancelToken: cancelToken,
    );
  }

  Future<void> markAllAsRead({CancelToken? cancelToken}) async {
    await _apiClient.patch<void>(
      readAllPath,
      requiresAuth: true,
      cancelToken: cancelToken,
    );
  }

  /// Deletes every notification of the signed-in user (DELETE /api/notifications).
  Future<void> clearAll({CancelToken? cancelToken}) async {
    await _apiClient.delete<void>(
      notificationsPath,
      requiresAuth: true,
      cancelToken: cancelToken,
    );
  }
}
