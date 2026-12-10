import 'package:aran/modules/nearfix/notifications/repositories/customer_notification_repository.dart';
import 'package:aran/modules/nearfix/notifications/repositories/notification_api_repository.dart';
import 'package:flutter_test/flutter_test.dart';

class _Inbox implements NotificationApiRepository {
  final readIds = <String>[];
  bool failRead = false;

  BackendNotificationDto item(String id, String module) => BackendNotificationDto(
        notificationId: id,
        module: module,
        title: id,
        message: 'Message',
        notificationType: 'NearFixBookingAccepted',
        isRead: false,
        createdAt: DateTime.utc(2026, 1, 1),
      );

  @override
  Future<NotificationPageDto> getNotifications({int page = 1, int pageSize = 50, cancelToken}) async =>
      NotificationPageDto(items: [item('nearfix', 'NearFix'), item('rescue', 'RescueLink')],
          page: 1, pageSize: pageSize, totalCount: 2);

  @override
  Future<void> markAsRead(String notificationId, {cancelToken}) async {
    if (failRead) throw StateError('unavailable');
    readIds.add(notificationId);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('loads only NearFix and marks reads only after backend confirmation', () async {
    final repository = CustomerNotificationRepository.instance;
    final inbox = _Inbox();
    repository.attachApiRepository(inbox);
    await repository.syncFromBackend();
    expect(repository.notifications.map((item) => item.id), ['api:nearfix']);
    inbox.failRead = true;
    await expectLater(repository.markVisibleAsRead(), throwsStateError);
    expect(repository.notifications.single.isRead, isFalse);
    inbox.failRead = false;
    await repository.markVisibleAsRead();
    expect(inbox.readIds, ['nearfix']);
    expect(repository.notifications.single.isRead, isTrue);
  });
}
