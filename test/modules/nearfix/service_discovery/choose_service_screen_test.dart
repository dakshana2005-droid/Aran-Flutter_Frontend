import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:aran/app/theme/app_theme.dart';
import 'package:aran/modules/nearfix/service_discovery/screens/choose_service_screen.dart';

void main() {
  Widget buildTestScreen({String? initialCategory}) {
    final router = GoRouter(
      initialLocation: '/choose',
      routes: [
        GoRoute(
          path: '/choose',
          builder: (context, state) =>
              ChooseServiceScreen(initialCategory: initialCategory),
        ),
        GoRoute(
          path: '/nearfix/location/set',
          builder: (context, state) {
            final category = state.extra as String? ?? 'Electrical';
            return Scaffold(
              body: Center(
                child: Text('Set Location for: $category'),
              ),
            );
          },
        ),
      ],
    );

    return MaterialApp.router(
      theme: AppTheme.lightTheme,
      routerConfig: router,
    );
  }

  group('NearFix Choose Service (Screen 2) UI & Layout Tests', () {
    testWidgets('Renders all Screen 2 visual elements and 9 service cards',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestScreen());
      await tester.pumpAndSettle();

      // 1. Top navigation back button
      expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
      expect(find.byTooltip('Back to Home'), findsOneWidget);

      // 2. Centred Header Title & Subtitle
      expect(find.text('What service do you need?'), findsOneWidget);
      expect(
        find.text(
          'Select a category and tell us the exact problem so we can find the right professionals.',
        ),
        findsOneWidget,
      );

      // 3. Verify all 9 service categories are present
      // Row 1
      expect(find.text('Electrical'), findsOneWidget);
      expect(find.text('Plumbing'), findsOneWidget);
      expect(find.text('Vehicle\nService'), findsOneWidget);

      // Row 2
      expect(find.text('AC Repair'), findsOneWidget);
      expect(find.text('Painting'), findsOneWidget);
      expect(find.text('Appliance\nRepair'), findsOneWidget);

      // Row 3
      expect(find.text('Cleaning\nService'), findsOneWidget);
      expect(find.text('Pest\nControl'), findsOneWidget);
      expect(find.text('Locksmith'), findsOneWidget);

      // 4. Pinned full-width "Next" button
      expect(find.text('Next'), findsOneWidget);

      // 5. Ensure NO search field or Home bottom navigation bar is present
      expect(find.byType(TextField), findsNothing);
      expect(find.byType(TextFormField), findsNothing);
      expect(find.text('Home'), findsNothing);
      expect(find.text('Bookings'), findsNothing);

      // Ensure no layout exceptions occurred
      expect(tester.takeException(), isNull);
    });

    testWidgets('Defaults to Electrical when initialCategory is null and navigates to Set Location',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildTestScreen());
      await tester.pumpAndSettle();

      // Only 1 checkmark badge should exist on the screen (on Electrical)
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);

      // Tap Next button and verify navigation to Set Location with Electrical
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      expect(
        find.text('Set Location for: Electrical'),
        findsOneWidget,
      );
    });

    testWidgets('Preselects category when initialCategory is provided (e.g. AC Repair)',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildTestScreen(initialCategory: 'AC Repair'));
      await tester.pumpAndSettle();

      // Exactly 1 checkmark badge should exist on screen
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);

      // Tap Next button and verify navigation to Set Location with AC Repair
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      expect(
        find.text('Set Location for: AC Repair'),
        findsOneWidget,
      );
    });

    testWidgets('Single selection: tapping another category switches selection and passes to Set Location',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildTestScreen());
      await tester.pumpAndSettle();

      // Default is Electrical (1 checkmark)
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);

      // Tap "Plumbing"
      final plumbingCard = find.text('Plumbing');
      expect(plumbingCard, findsOneWidget);
      await tester.tap(plumbingCard);
      await tester.pumpAndSettle();

      // Still only 1 checkmark badge, now on Plumbing
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);

      // Tap Next button and verify navigation with Plumbing
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      expect(
        find.text('Set Location for: Plumbing'),
        findsOneWidget,
      );
    });

    testWidgets('Scrollable grid: can scroll to and select Row 3 items (Locksmith)',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildTestScreen());
      await tester.pumpAndSettle();

      final locksmithCard = find.text('Locksmith');
      await tester.ensureVisible(locksmithCard);
      await tester.pumpAndSettle();

      await tester.tap(locksmithCard);
      await tester.pumpAndSettle();

      // Verify selected Locksmith passes to Set Location
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      expect(
        find.text('Set Location for: Locksmith'),
        findsOneWidget,
      );
    });

    testWidgets('Back arrow can be tapped to pop the route',
        (WidgetTester tester) async {
      final router = GoRouter(
        initialLocation: '/choose',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const Scaffold(body: Text('Home')),
          ),
          GoRoute(
            path: '/choose',
            builder: (context, state) => const ChooseServiceScreen(),
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp.router(
          theme: AppTheme.lightTheme,
          routerConfig: router,
        ),
      );
      await tester.pumpAndSettle();

      // Tap back button
      final backButton = find.byTooltip('Back to Home');
      expect(backButton, findsOneWidget);
      await tester.tap(backButton);
      await tester.pumpAndSettle();

      // Since pop or back navigation was invoked
      expect(tester.takeException(), isNull);
    });

    testWidgets('Responsive web viewport: constrained to centered mobile frame (maxWidth: 430)',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280 * 1.0, 800 * 1.0);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestScreen());
      await tester.pumpAndSettle();

      // Verify mobile constraint (maxWidth: 430) exists
      final constrainedBoxes = tester.widgetList<ConstrainedBox>(
        find.byWidgetPredicate(
          (widget) =>
              widget is ConstrainedBox &&
              widget.constraints.maxWidth == 430,
        ),
      );
      expect(constrainedBoxes.isNotEmpty, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'All 9 category cards have icon circles and labels horizontally centered within the card',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestScreen());
      await tester.pumpAndSettle();

      final categoryNames = [
        'Electrical',
        'Plumbing',
        'Vehicle Service',
        'AC Repair',
        'Painting',
        'Appliance Repair',
        'Cleaning Service',
        'Pest Control',
        'Locksmith',
      ];

      for (final id in categoryNames) {
        final cardFinder = find.byKey(ValueKey('category_card_$id'));
        await tester.ensureVisible(cardFinder);
        await tester.pumpAndSettle();

        final cardRect = tester.getRect(cardFinder);

        // Find descendants within this card
        final textFinder =
            find.descendant(of: cardFinder, matching: find.byType(Text));
        expect(textFinder, findsOneWidget);
        final textRect = tester.getRect(textFinder);

        // Find the 48x48 icon circle container
        final circleFinder = find.descendant(
          of: cardFinder,
          matching: find.byWidgetPredicate((w) =>
              w is Container &&
              w.constraints?.maxWidth == 48 &&
              w.constraints?.maxHeight == 48),
        );
        expect(circleFinder, findsOneWidget);
        final circleRect = tester.getRect(circleFinder);

        // Verify that the icon circle and text are centered horizontally within the card
        expect(circleRect.center.dx, closeTo(cardRect.center.dx, 0.5));
        expect(textRect.center.dx, closeTo(cardRect.center.dx, 0.5));
      }
    });

    testWidgets(
        'Content remains in the exact same position when card is selected or deselected',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestScreen());
      await tester.pumpAndSettle();

      // Plumbing is initially unselected
      final plumbingCard =
          find.byKey(const ValueKey('category_card_Plumbing'));
      final textFinder =
          find.descendant(of: plumbingCard, matching: find.byType(Text));
      final circleFinder = find.descendant(
        of: plumbingCard,
        matching: find.byWidgetPredicate((w) =>
            w is Container &&
            w.constraints?.maxWidth == 48 &&
            w.constraints?.maxHeight == 48),
      );

      final unselectedCircleRect = tester.getRect(circleFinder);
      final unselectedTextRect = tester.getRect(textFinder);

      // Tap Plumbing to select it
      await tester.tap(plumbingCard);
      await tester.pumpAndSettle();

      final selectedCircleRect = tester.getRect(circleFinder);
      final selectedTextRect = tester.getRect(textFinder);

      // Verify positions did not shift at all
      expect(
          selectedCircleRect.center.dx, equals(unselectedCircleRect.center.dx));
      expect(
          selectedCircleRect.center.dy, equals(unselectedCircleRect.center.dy));
      expect(selectedTextRect.center.dx, equals(unselectedTextRect.center.dx));
      expect(selectedTextRect.center.dy, equals(unselectedTextRect.center.dy));

      // Top-right checkmark is present on Plumbing
      final checkmarkFinder = find.descendant(
        of: plumbingCard,
        matching: find.byIcon(Icons.check_rounded),
      );
      expect(checkmarkFinder, findsOneWidget);
      final checkmarkRect = tester.getRect(checkmarkFinder);
      final cardRect = tester.getRect(plumbingCard);
      // Checkmark is pinned near top-right
      expect(checkmarkRect.right, lessThanOrEqualTo(cardRect.right));
      expect(checkmarkRect.top, greaterThanOrEqualTo(cardRect.top));
    });
  });
}
