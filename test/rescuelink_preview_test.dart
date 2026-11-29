import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aran/modules/rescuelink/disaster_info/screens/disaster_updates_screen.dart';
import 'package:aran/modules/rescuelink/donations/donor_home_screen.dart';
import 'package:aran/modules/rescuelink/home/screens/rescuelink_home_screen.dart';
import 'package:aran/modules/rescuelink/shelters/screens/find_shelters_screen.dart';
import 'package:aran/modules/rescuelink/sos/screens/request_help_screen.dart';
import 'package:aran/rescuelink_preview.dart';

void main() {
  testWidgets(
    'RescueLinkPreviewApp desktop browser mode (1280x900) constrains DonorHomeScreen to 393x852 centered frame',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280 * 2, 900 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const RescueLinkPreviewApp());
      await tester.pumpAndSettle();

      // 1. Verify DonorHomeScreen is displayed as the default screen
      expect(find.byType(DonorHomeScreen), findsOneWidget);

      // 2. Verify DonorHomeScreen is constrained to 393px width and 852px height
      final donorRect = tester.getRect(find.byType(DonorHomeScreen));
      expect(donorRect.width, 393.0);
      expect(donorRect.height, 852.0);

      // 3. Verify horizontal centering: left and right margins are equal
      // In a 1280px wide window, a 393px frame leaves (1280 - 393) / 2 = 443.5px on left and right
      expect(donorRect.left, closeTo(443.5, 0.5));
      expect(donorRect.right, closeTo(1280 - 443.5, 0.5));

      // Verify a real, visible tap changes the selected state, rather than
      // tapping a card hidden behind the floating bottom navigation.
      final food = find.text('Food packs');
      expect(food, findsOneWidget);
      expect(find.text('Drinking water'), findsOneWidget);
      final foodSelection = find.byWidgetPredicate(
        (widget) => widget is Semantics &&
            widget.properties.label == 'Food packs' &&
            widget.properties.checked != null,
      );
      expect(tester.widget<Semantics>(foodSelection).properties.checked, isTrue);
      await Scrollable.ensureVisible(tester.element(food), alignment: 0.5);
      await tester.pumpAndSettle();
      expect(food.hitTestable(), findsOneWidget);
      await tester.tap(food);
      await tester.pumpAndSettle();
      expect(tester.widget<Semantics>(foodSelection).properties.checked, isFalse);

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'RescueLinkPreviewApp short desktop browser mode (1200x650) adapts height to 650 without overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1200 * 2, 650 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const RescueLinkPreviewApp());
      await tester.pumpAndSettle();

      // 1. Verify DonorHomeScreen is displayed as default
      expect(find.byType(DonorHomeScreen), findsOneWidget);

      // 2. Verify adaptive height matching short desktop viewport
      final donorRect = tester.getRect(find.byType(DonorHomeScreen));
      expect(donorRect.width, 393.0);
      expect(donorRect.height, 650.0);

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'RescueLinkPreviewApp mobile device mode (360x800) renders naturally at native screen size',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360 * 2, 800 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const RescueLinkPreviewApp());
      await tester.pumpAndSettle();

      // 1. Verify DonorHomeScreen is displayed at native mobile resolution
      expect(find.byType(DonorHomeScreen), findsOneWidget);

      final donorRect = tester.getRect(find.byType(DonorHomeScreen));
      expect(donorRect.width, 360.0);
      expect(donorRect.height, 800.0);

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'RescueLinkPreviewApp route /rescuelink-home navigates to RescueLinkHomeScreen with 393px constrained layout and working sub-screen navigation',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280 * 2, 900 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const RescueLinkPreviewApp());
      await tester.pumpAndSettle();

      expect(find.byType(DonorHomeScreen), findsOneWidget);

      // Navigate to /rescuelink-home via named route
      final BuildContext donorContext = tester.element(
        find.byType(DonorHomeScreen),
      );
      Navigator.of(donorContext).pushNamed('/rescuelink-home');
      await tester.pumpAndSettle();

      // 1. Verify RescueLinkHomeScreen is now displayed
      expect(find.byType(RescueLinkHomeScreen), findsOneWidget);

      // 2. Verify RescueLinkHomeScreen is constrained to 393px width and 852px height
      final homeRect = tester.getRect(find.byType(RescueLinkHomeScreen));
      expect(homeRect.width, 393.0);
      expect(homeRect.height, 852.0);
      expect(homeRect.left, closeTo(443.5, 0.5));

      // 3. Verify bottom navigation width is constrained to 393px (not desktop width)
      final bottomNavFinder = find.byType(SafeArea).last;
      final bottomNavRect = tester.getRect(bottomNavFinder);
      expect(bottomNavRect.width, lessThanOrEqualTo(393.0));

      // 4. Test navigation to Find Shelters: stays within 393px frame
      await tester.tap(find.text('Find\nShelters'));
      await tester.pumpAndSettle();

      expect(find.byType(FindSheltersScreen), findsOneWidget);
      final sheltersRect = tester.getRect(find.byType(FindSheltersScreen));
      expect(sheltersRect.width, 393.0);
      expect(sheltersRect.left, closeTo(443.5, 0.5));

      // Pop back to Home
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
      expect(find.byType(RescueLinkHomeScreen), findsOneWidget);

      // 5. Test navigation to Request Help: stays within 393px frame
      await tester.tap(find.text('Request\nHelp'));
      await tester.pumpAndSettle();

      expect(find.byType(RequestHelpScreen), findsOneWidget);
      final requestHelpRect = tester.getRect(find.byType(RequestHelpScreen));
      expect(requestHelpRect.width, 393.0);
      expect(requestHelpRect.left, closeTo(443.5, 0.5));

      // Pop back
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
      expect(find.byType(RescueLinkHomeScreen), findsOneWidget);

      // 6. Test navigation to Disaster Updates: stays within 393px frame
      await tester.tap(find.text('Disaster\nUpdates'));
      await tester.pumpAndSettle();

      expect(find.byType(DisasterUpdatesScreen), findsOneWidget);
      final updatesRect = tester.getRect(find.byType(DisasterUpdatesScreen));
      expect(updatesRect.width, 393.0);
      expect(updatesRect.left, closeTo(443.5, 0.5));

      // Pop back
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
      expect(find.byType(RescueLinkHomeScreen), findsOneWidget);

      expect(tester.takeException(), isNull);
    },
  );
}
