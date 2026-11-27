import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aran/app/app.dart';
import 'package:aran/app/routes/app_router.dart';
import 'package:aran/modules/nearfix/home/screens/nearfix_home_screen.dart';
import 'package:aran/modules/nearfix/home/widgets/hero_service_banner.dart';
import 'package:aran/modules/nearfix/home/widgets/home_header.dart';
import 'package:aran/modules/nearfix/home/widgets/location_and_search_bar.dart';
import 'package:aran/modules/nearfix/home/widgets/nearfix_bottom_nav_bar.dart';
import 'package:aran/modules/nearfix/home/widgets/service_grid_card.dart';

void main() {
  Widget buildTestApp() {
    return ProviderScope(
      child: AranApp(
        routerConfig: createRouter(initialLocation: '/nearfix/home'),
      ),
    );
  }

  group('NearFix Home (Screen 1) UI & Layout Tests', () {
    testWidgets('Renders all Screen 1 elements in standard Android viewport',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      // 1. Header elements: Menu, "Near" (navy), "Fix" (orange), Notifications bell
      expect(find.byType(HomeHeader), findsOneWidget);
      expect(find.byTooltip('Menu'), findsOneWidget);
      expect(find.text('Near'), findsOneWidget);
      expect(find.text('Fix'), findsOneWidget);
      expect(find.byTooltip('Notifications'), findsOneWidget);

      // 2. Location and search bar
      expect(find.byType(LocationAndSearchBar), findsOneWidget);
      expect(find.text('Colombo 07, Sri Lanka'), findsOneWidget);
      expect(find.byIcon(Icons.location_on_rounded), findsOneWidget);
      expect(find.text('Search for a service...'), findsOneWidget);
      expect(find.byIcon(Icons.tune_rounded), findsOneWidget);

      // 3. Hero banner & Technician image
      expect(find.byType(HeroServiceBanner), findsOneWidget);
      expect(
        find.text('Find Trusted Service\nProviders Near You'),
        findsOneWidget,
      );
      expect(find.text('Book a Service'), findsOneWidget);
      expect(
        find.byWidgetPredicate((widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'assets/images/nearfix/technician_cutout.png'),
        findsOneWidget,
      );

      // 4. Browse Services Section & Card Order
      expect(find.text('Browse Services'), findsOneWidget);
      expect(find.text('See All'), findsOneWidget);

      // Verify all 6 cards exist in Browse Services
      expect(find.text('Electrical'), findsNWidgets(2)); // Browse + Popular
      expect(find.text('Plumbing'), findsNWidgets(2)); // Browse + Popular
      expect(
        find.text('Vehicle\nService'),
        findsNWidgets(2),
      ); // Browse + Popular
      expect(find.text('AC Repair'), findsOneWidget);
      expect(find.text('Painting'), findsOneWidget);
      expect(find.text('Appliance\nRepair'), findsOneWidget);

      // 5. Popular Services Section
      expect(find.text('Popular Services'), findsOneWidget);

      // Total service cards = 6 in Browse + 3 in Popular = 9 cards
      expect(find.byType(ServiceGridCard), findsNWidgets(9));

      // 6. Bottom Navigation Bar
      expect(find.byType(NearFixBottomNavBar), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Services'), findsOneWidget);
      expect(find.text('Bookings'), findsOneWidget);
      expect(find.text('Chat'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);

      // Ensure no layout overflow exceptions occurred
      expect(tester.takeException(), isNull);
    });

    testWidgets('Renders properly on a narrow phone viewport without clipping',
        (WidgetTester tester) async {
      // Narrow device: 320 x 640 logical px
      tester.view.physicalSize = const Size(320 * 2.0, 640 * 2.0);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      // Verify headline and CTA exist
      expect(
        find.text('Find Trusted Service\nProviders Near You'),
        findsOneWidget,
      );
      expect(find.text('Book a Service'), findsOneWidget);

      // Verify bottom bar is still visible
      expect(find.byType(NearFixBottomNavBar), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);

      // Ensure no RenderFlex overflow error was triggered during render
      expect(tester.takeException(), isNull);
    });

    testWidgets('Web viewport: Content constrained to centered mobile frame',
        (WidgetTester tester) async {
      // Desktop / Web screen: 1280 x 800 logical px
      tester.view.physicalSize = const Size(1280 * 1.0, 800 * 1.0);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      // Verify mobile constraint (maxWidth: 430) exists and centers content
      final constrainedBoxes = tester.widgetList<ConstrainedBox>(
        find.byWidgetPredicate(
          (widget) =>
              widget is ConstrainedBox &&
              widget.constraints.maxWidth == 430,
        ),
      );
      expect(constrainedBoxes.isNotEmpty, isTrue);

      // Ensure no layout exceptions on wide viewport
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'Navigation: Booking CTA opens Choose Service and can return Home',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      // Tap "Book a Service" pill CTA in Hero banner
      final bookPill = find.text('Book a Service');
      expect(bookPill, findsOneWidget);
      await tester.tap(bookPill);
      await tester.pumpAndSettle();

      // Verify we arrived on the Choose Service screen
      expect(find.text('What service do you need?'), findsOneWidget);

      // Tap back button
      final backButton = find.byTooltip('Back to Home');
      expect(backButton, findsOneWidget);
      await tester.tap(backButton);
      await tester.pumpAndSettle();

      // Verify we are back on NearFix Home
      expect(find.byType(NearfixHomeScreen), findsOneWidget);
      expect(find.text('Colombo 07, Sri Lanka'), findsOneWidget);
    });

    testWidgets(
        'Navigation: AC Repair card opens Your Location directly with category',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      // Scroll into view and tap AC Repair card
      final acRepairCard = find.byKey(const ValueKey('browse_service_ac_repair'));
      expect(acRepairCard, findsOneWidget);
      await tester.ensureVisible(acRepairCard);
      await tester.pumpAndSettle();

      await tester.tap(acRepairCard);
      await tester.pumpAndSettle();

      // Verify Your Location screen opened directly
      expect(find.text('Your Location'), findsOneWidget);
      expect(find.text('What service do you need?'), findsNothing);

      // Return back to Home via back button
      final locationBack = find.byKey(const ValueKey('location_back_button'));
      expect(locationBack, findsOneWidget);
      await tester.tap(locationBack);
      await tester.pumpAndSettle();

      expect(find.byType(NearfixHomeScreen), findsOneWidget);
    });
  });
}
