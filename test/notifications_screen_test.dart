import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aran/l10n/rescuelink_localizations.dart';
import 'package:aran/modules/rescuelink/home/models/rescue_notification_model.dart';
import 'package:aran/modules/rescuelink/home/repositories/rescue_notification_repository.dart';
import 'package:aran/modules/rescuelink/home/repositories/rescue_profile_repository.dart';
import 'package:aran/modules/rescuelink/home/screens/my_profile_screen.dart';
import 'package:aran/modules/rescuelink/home/screens/my_requests_screen.dart';
import 'package:aran/modules/rescuelink/home/screens/notifications_screen.dart';
import 'package:aran/modules/rescuelink/home/screens/rescuelink_home_screen.dart';
import 'package:aran/modules/rescuelink/sos/models/rescue_request_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    RescueProfileRepository.instance.reset();
    RescueNotificationRepository.instance.reset();
  });

  List<RescueNotificationModel> buildTestNotifications() {
    final now = DateTime.now();
    return [
      RescueNotificationModel(
        id: 'n_tip',
        category: RescueNotificationCategory.safetyTip,
        title: 'Emergency Kit Reminder',
        description: 'Keep drinking water and emergency contacts accessible.',
        receivedAt: now.subtract(const Duration(hours: 3)),
        isRead: true,
      ),
      RescueNotificationModel(
        id: 'n_alert',
        category: RescueNotificationCategory.disasterWarning,
        title: 'River Water Level Alert',
        description: 'Official meteorological advisory issued for low-lying areas.',
        receivedAt: now.subtract(const Duration(minutes: 5)),
        isRead: false,
      ),
      RescueNotificationModel(
        id: 'n_relief',
        category: RescueNotificationCategory.reliefCentreUpdate,
        title: 'Relief Centre Details Updated',
        description: 'Updated location details for nearby public shelter.',
        receivedAt: now.subtract(const Duration(minutes: 30)),
        isRead: false,
      ),
      RescueNotificationModel(
        id: 'n_req_received',
        category: RescueNotificationCategory.requestReceived,
        title: 'Your Request Received',
        description: 'Request RL-20261201-0001 was received by the server.',
        receivedAt: now.subtract(const Duration(minutes: 15)),
        isRead: false,
        relatedRequestId: 'RL-20261201-0001',
      ),
      RescueNotificationModel(
        id: 'n_req_status',
        category: RescueNotificationCategory.requestStatusUpdate,
        title: 'Request Status Changed',
        description: 'Server acknowledged your request submission status.',
        receivedAt: now.subtract(const Duration(days: 2)),
        isRead: true,
        relatedRequestId: 'RL-20261201-0001',
      ),
    ];
  }

  group('Notifications Navigation & Empty State Tests', () {
    testWidgets(
      'Default state has empty notifications, 0 unread badge hidden on Home, and tapping bell opens Notifications empty state',
      (tester) async {
        tester.view.physicalSize = const Size(393 * 2, 852 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          const MaterialApp(home: RescueLinkHomeScreen()),
        );
        await tester.pumpAndSettle();

        // Unread count defaults to 0 with no red badge
        expect(RescueNotificationRepository.instance.unreadCount, 0);
        expect(find.byIcon(Icons.notifications_outlined), findsOneWidget);
        expect(find.text('1'), findsNothing);

        // Tap notification bell on Home -> opens NotificationsScreen without placeholder SnackBar
        await tester.tap(find.byIcon(Icons.notifications_outlined));
        await tester.pumpAndSettle();

        expect(find.text('Notifications screen is not connected yet.'), findsNothing);
        expect(find.byType(SnackBar), findsNothing);
        expect(find.byType(NotificationsScreen), findsOneWidget);
        expect(find.text('Notifications'), findsOneWidget);
        expect(find.text('All'), findsOneWidget);
        expect(find.text('Alerts'), findsOneWidget);
        expect(find.text('Updates'), findsOneWidget);
        expect(find.text('Requests'), findsOneWidget);

        // Empty state card shown
        expect(find.text('No Notifications Yet'), findsOneWidget);
        expect(
          find.text('New alerts and request updates will appear here.'),
          findsOneWidget,
        );

        // Top-aligned header (branding near top, not vertically centered)
        final brandingTop =
            tester.getTopLeft(find.textContaining('RescueLink').first).dy;
        expect(brandingTop, lessThan(40.0));

        // Bottom nav stays visible with Home highlighted
        expect(find.text('Home'), findsOneWidget);
        expect(find.text('My Requests'), findsOneWidget);
        expect(find.text('Profile'), findsOneWidget);

        // Back arrow returns directly to Home
        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await tester.pumpAndSettle();
        expect(find.byType(NotificationsScreen), findsNothing);
        expect(find.byType(RescueLinkHomeScreen), findsOneWidget);
      },
    );

    testWidgets(
      'Bottom navigation from Notifications switches cleanly to My Requests and Profile without duplicating routes',
      (tester) async {
        tester.view.physicalSize = const Size(393 * 2, 852 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          const MaterialApp(home: RescueLinkHomeScreen()),
        );
        await tester.pumpAndSettle();

        // Open Notifications
        await tester.tap(find.byIcon(Icons.notifications_outlined));
        await tester.pumpAndSettle();
        expect(find.byType(NotificationsScreen), findsOneWidget);

        // Tap My Requests in bottom nav -> returns to Home host displaying MyRequestsScreen
        await tester.tap(find.text('My Requests'));
        await tester.pumpAndSettle();
        expect(find.byType(NotificationsScreen), findsNothing);
        expect(find.byType(MyRequestsScreen), findsOneWidget);

        // Switch back to Home, re-open Notifications, and tap Profile
        await tester.tap(find.text('Home'));
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.notifications_outlined));
        await tester.pumpAndSettle();
        expect(find.byType(NotificationsScreen), findsOneWidget);

        await tester.tap(find.text('Profile'));
        await tester.pumpAndSettle();
        expect(find.byType(NotificationsScreen), findsNothing);
        expect(find.byType(MyProfileScreen), findsOneWidget);
      },
    );
  });

  group('Notifications Sorting, Filtering, Read Status & Badge Sync Tests', () {
    testWidgets(
      'Sorts notifications newest-to-oldest, renders category icons, filters accurately, and updates Home unread badge on read',
      (tester) async {
        tester.view.physicalSize = const Size(393 * 2, 852 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        RescueNotificationRepository.instance.setNotifications(
          buildTestNotifications(),
        );

        await tester.pumpWidget(
          const MaterialApp(home: RescueLinkHomeScreen()),
        );
        await tester.pumpAndSettle();

        // Home badge reflects 3 unread items
        expect(find.text('3'), findsOneWidget);

        // Open NotificationsScreen
        await tester.tap(find.byIcon(Icons.notifications_outlined));
        await tester.pumpAndSettle();

        // Verify newest-to-oldest vertical ordering:
        // n_alert (5m ago) < n_req_received (15m ago) < n_relief (30m ago) < n_tip (3h ago) < n_req_status (2d ago)
        final alertY =
            tester.getTopLeft(find.text('River Water Level Alert')).dy;
        final reqReceivedY =
            tester.getTopLeft(find.text('Your Request Received')).dy;
        final reliefY =
            tester.getTopLeft(find.text('Relief Centre Details Updated')).dy;
        final tipY =
            tester.getTopLeft(find.text('Emergency Kit Reminder')).dy;

        expect(alertY, lessThan(reqReceivedY));
        expect(reqReceivedY, lessThan(reliefY));
        expect(reliefY, lessThan(tipY));

        // Verify category icons present
        expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
        expect(find.byIcon(Icons.campaign_rounded), findsOneWidget);
        expect(find.byIcon(Icons.assignment_turned_in_rounded), findsOneWidget);
        expect(find.byIcon(Icons.info_rounded), findsOneWidget);

        // Verify unread red dots exist only on unread items (3 unread)
        expect(find.byKey(const ValueKey('unread_dot_n_alert')), findsOneWidget);
        expect(find.byKey(const ValueKey('unread_dot_n_req_received')), findsOneWidget);
        expect(find.byKey(const ValueKey('unread_dot_n_relief')), findsOneWidget);
        expect(find.byKey(const ValueKey('unread_dot_n_tip')), findsNothing);
        expect(find.byKey(const ValueKey('unread_dot_n_req_status')), findsNothing);

        // Filter: Alerts -> shows only disasterWarning
        await tester.tap(find.text('Alerts'));
        await tester.pumpAndSettle();
        expect(find.text('River Water Level Alert'), findsOneWidget);
        expect(find.text('Relief Centre Details Updated'), findsNothing);
        expect(find.text('Your Request Received'), findsNothing);

        // Filter: Updates -> shows reliefCentreUpdate & safetyTip
        await tester.tap(find.text('Updates'));
        await tester.pumpAndSettle();
        expect(find.text('Relief Centre Details Updated'), findsOneWidget);
        expect(find.text('Emergency Kit Reminder'), findsOneWidget);
        expect(find.text('River Water Level Alert'), findsNothing);

        // Filter: Requests -> shows requestReceived & requestStatusUpdate
        await tester.ensureVisible(find.text('Requests'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Requests'));
        await tester.pumpAndSettle();
        expect(find.text('Your Request Received'), findsOneWidget);
        expect(find.text('Request Status Changed'), findsOneWidget);
        expect(find.text('River Water Level Alert'), findsNothing);

        // Filter back to All
        await tester.ensureVisible(find.text('All'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('All'));
        await tester.pumpAndSettle();

        // Tap unread notification n_alert -> removes its red dot & updates unread count 3 -> 2
        await tester.tap(find.text('River Water Level Alert'));
        await tester.pumpAndSettle();
        expect(RescueNotificationRepository.instance.unreadCount, 2);

        // Close detail bottom sheet
        await tester.tap(find.text('Close'));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('unread_dot_n_alert')), findsNothing);

        // Tap "Mark all read" -> clears remaining red dots and drops unread count to 0
        await tester.tap(find.text('Mark all read'));
        await tester.pumpAndSettle();
        expect(RescueNotificationRepository.instance.unreadCount, 0);
        expect(find.byKey(const ValueKey('unread_dot_n_req_received')), findsNothing);
        expect(find.byKey(const ValueKey('unread_dot_n_relief')), findsNothing);

        // Return to Home and verify red badge is completely hidden
        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await tester.pumpAndSettle();
        expect(find.text('3'), findsNothing);
        expect(find.text('2'), findsNothing);
        expect(find.text('0'), findsNothing);
      },
    );

    test('recordServerAcknowledgedRequest adds notification ONLY for server-acknowledged requests', () {
      final unsentReq = RescueRequestModel(
        localReferenceId: 'RL-20261201-0010',
        emergencyCategory: 'Flood',
        location: 'Jaffna',
        description: 'Need help',
        contactNumber: '771234567',
        createdAt: DateTime.now(),
        transmissionStatus: 'Not sent',
      );
      RescueNotificationRepository.instance.recordServerAcknowledgedRequest(unsentReq);
      expect(RescueNotificationRepository.instance.notifications, isEmpty);
      expect(RescueNotificationRepository.instance.unreadCount, 0);

      final ackReq = unsentReq.copyWith(
        serverRequestId: 'SRV-101',
        transmissionStatus: 'Received',
        acknowledgedAt: DateTime.now(),
      );
      RescueNotificationRepository.instance.recordServerAcknowledgedRequest(ackReq);
      expect(RescueNotificationRepository.instance.notifications.length, 1);
      expect(
        RescueNotificationRepository.instance.notifications.first.title,
        'Your Request Received',
      );
      expect(RescueNotificationRepository.instance.unreadCount, 1);
    });
  });

  group('Notifications Multilingual & Responsive Tests (320px-480px)', () {
    const widths = [320.0, 360.0, 393.0, 412.0, 414.0, 480.0];
    const languages = ['English', 'Tamil', 'Sinhala'];

    for (final lang in languages) {
      for (final width in widths) {
        testWidgets(
          'NotificationsScreen renders cleanly with zero overflow at ${width}px in $lang',
          (tester) async {
            RescueProfileRepository.instance.setLanguage(lang);
            RescueNotificationRepository.instance.setNotifications(
              buildTestNotifications(),
            );

            tester.view.physicalSize = Size(width * 2, 852 * 2);
            tester.view.devicePixelRatio = 2.0;
            addTearDown(() {
              tester.view.resetPhysicalSize();
              tester.view.resetDevicePixelRatio();
            });

            await tester.pumpWidget(
              const MaterialApp(home: NotificationsScreen()),
            );
            await tester.pumpAndSettle();

            final l10n = RescueLinkLocalizations.fromLanguage(lang);
            expect(find.text(l10n.notificationsTitle), findsOneWidget);
            expect(find.text(l10n.notificationFilterAll), findsOneWidget);
            expect(find.text(l10n.notificationFilterAlerts), findsOneWidget);
            expect(find.text(l10n.notificationFilterUpdates), findsOneWidget);
            expect(find.text(l10n.notificationFilterRequests), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }

    testWidgets('Empty state localizes cleanly in English, Tamil, and Sinhala', (
      tester,
    ) async {
      for (final lang in languages) {
        RescueProfileRepository.instance.setLanguage(lang);
        RescueNotificationRepository.instance.reset();

        await tester.pumpWidget(
          const MaterialApp(home: NotificationsScreen()),
        );
        await tester.pumpAndSettle();

        final l10n = RescueLinkLocalizations.fromLanguage(lang);
        expect(find.text(l10n.notificationsTitle), findsOneWidget);
        expect(find.text(l10n.noNotificationsYet), findsOneWidget);
        expect(find.text(l10n.noNotificationsSubtitle), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets(
      'Bell navigation works cleanly on desktop viewport (1280x800) and back returns to Home',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        RescueNotificationRepository.instance.setNotifications(
          buildTestNotifications(),
        );

        await tester.pumpWidget(
          const MaterialApp(home: RescueLinkHomeScreen()),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.notifications_outlined));
        await tester.pumpAndSettle();

        expect(find.byType(SnackBar), findsNothing);
        expect(find.byType(NotificationsScreen), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await tester.pumpAndSettle();

        expect(find.byType(NotificationsScreen), findsNothing);
        expect(find.byType(RescueLinkHomeScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
