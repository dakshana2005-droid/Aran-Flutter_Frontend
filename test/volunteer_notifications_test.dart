import 'package:aran/modules/rescuelink/volunteers/l10n/volunteer_registration_l10n.dart';
import 'package:aran/modules/rescuelink/volunteers/models/volunteer_registration_models.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_notifications_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  VolunteerApplicationRecord buildApprovedVolunteer() {
    return VolunteerApplicationRecord(
      applicationId: 'APP-NOTIF-1',
      applicantName: 'Suresh Kumar',
      maskedPhoneNumber: '+94 77 ••• 4521',
      district: 'Jaffna',
      dsDivision: 'Nallur',
      selectedSkills: const ['First aid / Medical'],
      availability: 'Anytime',
      travelDistance: 'Up to 25 km',
      idType: VolunteerIdType.nic,
      maskedDocumentNumber: '••••••••1234',
      submittedAt: DateTime(2026, 11, 1, 9, 0),
      status: VolunteerApplicationStatus.approved,
      volunteerId: 'VOL-1024',
      approvedAt: DateTime(2026, 11, 10, 10, 0),
      hasApprovedVolunteerRole: true,
    );
  }

  VolunteerNotificationFeedState buildFeed() {
    final now = DateTime(2026, 12, 5, 9, 41);
    return VolunteerNotificationFeedState(
      lastUpdated: now,
      isSavedOnPhone: true,
      items: [
        VolunteerNotificationItem(
          id: 'n1',
          kind: VolunteerNotificationKind.disasterAlert,
          category: VolunteerNotificationCategory.alerts,
          title: 'Heavy rainfall warning',
          body: 'Jaffna district · Valid until 6:00 PM today',
          officialSource: 'Source: Department of Meteorology',
          timestamp: now.subtract(const Duration(minutes: 30)),
          timeLabel: '30 min',
          isUnread: true,
        ),
        VolunteerNotificationItem(
          id: 'n2',
          kind: VolunteerNotificationKind.accountSecurity,
          category: VolunteerNotificationCategory.system,
          title: 'New sign-in on your account',
          body: 'Signed in from a new device in Colombo.',
          timestamp: now.subtract(const Duration(minutes: 12)),
          timeLabel: '12 min',
          isUnread: true,
          supportsNotMeAction: true,
        ),
        VolunteerNotificationItem(
          id: 'n3',
          kind: VolunteerNotificationKind.deliveryCompleted,
          category: VolunteerNotificationCategory.tasks,
          title: 'Delivery completed',
          body: 'Task DN-4082 was verified by the server.',
          timestamp: now.subtract(const Duration(hours: 1)),
          timeLabel: '1 h',
          isUnread: false,
        ),
      ],
    );
  }

  group('Screens 46–49 Volunteer Notifications', () {
    testWidgets(
      'Filters All/Unread and categories, marks all as read updating badge to 0 and showing Screen 49 You are all caught up',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        var latestUnread = -1;
        var viewedArea = false;

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerNotificationsScreen(
              applicationRecord: buildApprovedVolunteer(),
              initialFeedState: buildFeed(),
              onUnreadCountChanged: (c) => latestUnread = c,
              onViewAffectedArea: (_) => viewedArea = true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Unread (2)'), findsOneWidget);
        expect(find.text('2 unread'), findsOneWidget);

        // View affected area callback
        await tester.tap(
          find.byKey(const Key('volunteer_notification_view_area_n1')),
        );
        await tester.pumpAndSettle();
        expect(viewedArea, isTrue);

        // Filter to Alerts
        await tester.tap(
          find.byKey(const Key('volunteer_notifications_cat_alerts')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_notification_card_n1')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('volunteer_notification_card_n2')),
          findsNothing,
        );

        // Reset category to All, switch to Unread tab
        await tester.tap(
          find.byKey(const Key('volunteer_notifications_cat_all')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('volunteer_notifications_tab_unread')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_notification_card_n3')),
          findsNothing,
        );

        // Mark all as read -> Screen 49 empty unread state with 0 unread
        await tester.tap(
          find.byKey(const Key('volunteer_notifications_mark_all_read')),
        );
        await tester.pumpAndSettle();
        expect(latestUnread, 0);
        expect(find.text('Unread (0)'), findsOneWidget);
        expect(find.text('0 unread'), findsOneWidget);
        expect(find.text("You're all caught up"), findsOneWidget);
      },
    );

    testWidgets(
      'Screen 48 Offline Notifications shows Saved on this phone and offline banner, and renders EN/TA/SI across 320px–430px',
      (WidgetTester tester) async {
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerNotificationsScreen(
              applicationRecord: buildApprovedVolunteer(),
              initialFeedState: buildFeed(),
              hasInternetConnection: false,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Saved on this phone'), findsOneWidget);
        expect(
          find.byKey(const Key('volunteer_notifications_offline_banner')),
          findsOneWidget,
        );

        for (final width in [320.0, 360.0, 390.0, 430.0]) {
          tester.view.physicalSize = Size(width, 852);
          tester.view.devicePixelRatio = 1.0;

          for (final lang in VolunteerLanguage.values) {
            await tester.pumpWidget(
              MaterialApp(
                key: ValueKey('notif_${width}_${lang.name}'),
                home: VolunteerNotificationsScreen(
                  applicationRecord: buildApprovedVolunteer(),
                  initialFeedState: buildFeed(),
                  initialLanguage: lang,
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          }
        }
      },
    );
  });
}
