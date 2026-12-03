import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aran/modules/rescuelink/donations/donor_home_screen.dart';
import 'package:aran/modules/rescuelink/donations/donor_notifications_screen.dart';

void main() {
  testWidgets(
    'Notification bell opens DonorNotificationsScreen, filters work, and mark all as read updates bell dot',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(600 * 2, 1000 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      DonorNotificationsStore.instance.resetForTest();

      await tester.pumpWidget(
        const MaterialApp(home: DonorHomeScreen(area: 'Mannar')),
      );
      await tester.pumpAndSettle();

      // 1. Tap notification bell -> opens DonorNotificationsScreen
      expect(DonorNotificationsStore.instance.unreadCountNotifier.value, 3);
      await tester.tap(find.byIcon(Icons.notifications_none_rounded));
      await tester.pumpAndSettle();

      expect(find.byType(DonorNotificationsScreen), findsOneWidget);
      expect(find.text('Notifications'), findsOneWidget);
      expect(find.text('TODAY'), findsOneWidget);
      expect(find.text('Volunteer Accepted'), findsOneWidget);
      expect(find.text('New Relief Needs'), findsOneWidget);
      expect(find.text('Pickup Verification Ready'), findsOneWidget);

      // 2. Relief Alerts tab filters to relief notifications only
      await tester.tap(find.text('Relief Alerts'));
      await tester.pumpAndSettle();
      expect(find.text('New Relief Needs'), findsOneWidget);
      expect(find.text('Volunteer Accepted'), findsNothing);
      expect(find.text('Pickup Verification Ready'), findsNothing);

      // 3. Unread tab shows unread notifications, then Mark all as read clears them
      await tester.tap(find.text('Unread'));
      await tester.pumpAndSettle();
      expect(find.text('Volunteer Accepted'), findsOneWidget);

      await tester.tap(find.text('Mark all as read'));
      await tester.pumpAndSettle();

      expect(find.text("You're all caught up!"), findsOneWidget);
      expect(DonorNotificationsStore.instance.unreadCountNotifier.value, 0);

      // 4. Back button returns to DonorHomeScreen with unread count 0
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
      expect(find.byType(DonorHomeScreen), findsOneWidget);
      expect(DonorNotificationsStore.instance.unreadCountNotifier.value, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'DonorNotificationsScreen renders at 360px mobile width without RenderFlex overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360 * 2, 852 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      DonorNotificationsStore.instance.resetForTest();

      await tester.pumpWidget(
        const MaterialApp(home: DonorNotificationsScreen(area: 'Mannar')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Notifications'), findsOneWidget);
      expect(find.text('Mark all as read'), findsOneWidget);
      expect(find.text('Volunteer Accepted'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
