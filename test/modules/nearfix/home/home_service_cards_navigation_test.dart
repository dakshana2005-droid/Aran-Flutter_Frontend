import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:aran/app/theme/app_theme.dart';
import 'package:aran/modules/nearfix/bookings/repositories/booking_repository.dart';
import 'package:aran/modules/nearfix/home/screens/nearfix_home_screen.dart';
import 'package:aran/modules/nearfix/service_discovery/screens/choose_service_screen.dart';
import 'package:aran/modules/nearfix/service_discovery/screens/set_location_screen.dart';
import 'package:aran/modules/nearfix/service_discovery/screens/top_professionals_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget buildTestApp() {
    final router = GoRouter(
      initialLocation: '/nearfix/home',
      routes: [
        GoRoute(
          path: '/nearfix/home',
          builder: (context, state) => const NearfixHomeScreen(),
        ),
        GoRoute(
          path: '/nearfix/services/choose',
          builder: (context, state) {
            final category =
                state.extra as String? ?? state.uri.queryParameters['category'];
            return ChooseServiceScreen(initialCategory: category);
          },
        ),
        GoRoute(
          path: '/nearfix/location/set',
          builder: (context, state) {
            String category = 'Electrical';
            String? initialLocation;
            bool isPicker = false;

            if (state.extra is Map<String, dynamic>) {
              final map = state.extra as Map<String, dynamic>;
              category = map['category'] as String? ?? category;
              initialLocation = map['location'] as String? ??
                  map['initialLocation'] as String?;
              isPicker = map['isPicker'] as bool? ?? isPicker;
            } else if (state.extra is String) {
              category = state.extra as String;
            } else if (state.uri.queryParameters.containsKey('category')) {
              category = state.uri.queryParameters['category']!;
            }
            return SetLocationScreen(
              selectedCategory: category,
              initialLocation: initialLocation,
              isPicker: isPicker,
            );
          },
        ),
        GoRoute(
          path: '/nearfix/providers/top',
          builder: (context, state) {
            String category = 'Electrical';
            String location = 'Colombo 03, Colombo';
            if (state.extra is Map<String, dynamic>) {
              final map = state.extra as Map<String, dynamic>;
              category = map['category'] as String? ?? category;
              location = map['location'] as String? ?? location;
            } else if (state.extra is String) {
              category = state.extra as String;
            }
            category = state.uri.queryParameters['category'] ?? category;
            location = state.uri.queryParameters['location'] ?? location;

            return TopProfessionalsScreen(
              selectedCategory: category,
              confirmedLocation: location,
            );
          },
        ),
      ],
    );

    return ProviderScope(
      child: MaterialApp.router(
        theme: AppTheme.lightTheme,
        routerConfig: router,
      ),
    );
  }

  setUp(() {
    BookingRepository.clear();
  });

  group('NearFix Home — Service Cards Direct Navigation to Your Location', () {
    testWidgets('1. Electrical in Browse Services opens Your Location and continues to Electrical professionals',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      final cardFinder = find.byKey(const ValueKey('browse_service_electrical'));
      expect(cardFinder, findsOneWidget);
      await tester.ensureVisible(cardFinder);
      await tester.pumpAndSettle();

      await tester.tap(cardFinder);
      await tester.pumpAndSettle();

      // Screen 3: Your Location is open directly (Choose Service is NOT open)
      expect(find.text('Your Location'), findsOneWidget);
      expect(find.text('What service do you need?'), findsNothing);

      // Confirm location via Next button
      final nextBtn = find.byKey(const ValueKey('set_location_next_button'));
      expect(nextBtn, findsOneWidget);
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      // Screen 4: Top Professionals displays Electrical professionals
      expect(find.text('Top Professionals Near You'), findsOneWidget);
      expect(find.textContaining('for Electrical near'), findsOneWidget);
      expect(find.text('Lanka Power Electricals'), findsOneWidget);

      // Back navigation
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Your Location'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('location_back_button')));
      await tester.pumpAndSettle();
      expect(find.byType(NearfixHomeScreen), findsOneWidget);
    });

    testWidgets('2. Plumbing in Browse Services opens Your Location and continues to Plumbing professionals',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      final cardFinder = find.byKey(const ValueKey('browse_service_plumbing'));
      await tester.ensureVisible(cardFinder);
      await tester.pumpAndSettle();

      await tester.tap(cardFinder);
      await tester.pumpAndSettle();

      expect(find.text('Your Location'), findsOneWidget);
      expect(find.text('What service do you need?'), findsNothing);

      final nextBtn = find.byKey(const ValueKey('set_location_next_button'));
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      expect(find.text('Top Professionals Near You'), findsOneWidget);
      expect(find.textContaining('for Plumbing near'), findsOneWidget);
      expect(find.text('Kamal Plumbing Works'), findsOneWidget);
    });

    testWidgets('3. Vehicle Service in Browse Services opens Your Location and continues to Vehicle Service professionals',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      final cardFinder = find.byKey(const ValueKey('browse_service_vehicle_service'));
      await tester.ensureVisible(cardFinder);
      await tester.pumpAndSettle();

      await tester.tap(cardFinder);
      await tester.pumpAndSettle();

      expect(find.text('Your Location'), findsOneWidget);
      expect(find.text('What service do you need?'), findsNothing);

      final nextBtn = find.byKey(const ValueKey('set_location_next_button'));
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      expect(find.text('Top Professionals Near You'), findsOneWidget);
      expect(find.textContaining('for Vehicle Service near'), findsOneWidget);
      expect(find.text('Colombo Pro Vehicle Service'), findsOneWidget);
    });

    testWidgets('4. AC Repair in Browse Services opens Your Location and continues to AC Repair professionals',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      final cardFinder = find.byKey(const ValueKey('browse_service_ac_repair'));
      await tester.ensureVisible(cardFinder);
      await tester.pumpAndSettle();

      await tester.tap(cardFinder);
      await tester.pumpAndSettle();

      expect(find.text('Your Location'), findsOneWidget);
      expect(find.text('What service do you need?'), findsNothing);

      final nextBtn = find.byKey(const ValueKey('set_location_next_button'));
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      expect(find.text('Top Professionals Near You'), findsOneWidget);
      expect(find.textContaining('for AC Repair near'), findsOneWidget);
      expect(find.text('Ravi AC Service'), findsOneWidget);
    });

    testWidgets('5. Painting in Browse Services opens Your Location and continues to Painting professionals',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      final cardFinder = find.byKey(const ValueKey('browse_service_painting'));
      await tester.ensureVisible(cardFinder);
      await tester.pumpAndSettle();

      await tester.tap(cardFinder);
      await tester.pumpAndSettle();

      expect(find.text('Your Location'), findsOneWidget);
      expect(find.text('What service do you need?'), findsNothing);

      final nextBtn = find.byKey(const ValueKey('set_location_next_button'));
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      expect(find.text('Top Professionals Near You'), findsOneWidget);
      expect(find.textContaining('for Painting near'), findsOneWidget);
      expect(find.text('Colombo Pro Painting'), findsOneWidget);
    });

    testWidgets('6. Appliance Repair in Browse Services opens Your Location and continues to Appliance Repair professionals',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      final cardFinder = find.byKey(const ValueKey('browse_service_appliance_repair'));
      await tester.ensureVisible(cardFinder);
      await tester.pumpAndSettle();

      await tester.tap(cardFinder);
      await tester.pumpAndSettle();

      expect(find.text('Your Location'), findsOneWidget);
      expect(find.text('What service do you need?'), findsNothing);

      final nextBtn = find.byKey(const ValueKey('set_location_next_button'));
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      expect(find.text('Top Professionals Near You'), findsOneWidget);
      expect(find.textContaining('for Appliance Repair near'), findsOneWidget);
      expect(find.text('Colombo Pro Appliance Repair'), findsOneWidget);
    });

    testWidgets('7. Vehicle Service in Popular Services opens Your Location and continues to Vehicle Service professionals',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      final cardFinder = find.byKey(const ValueKey('popular_service_vehicle_service'));
      await tester.ensureVisible(cardFinder);
      await tester.pumpAndSettle();

      await tester.tap(cardFinder);
      await tester.pumpAndSettle();

      expect(find.text('Your Location'), findsOneWidget);
      expect(find.text('What service do you need?'), findsNothing);

      final nextBtn = find.byKey(const ValueKey('set_location_next_button'));
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      expect(find.text('Top Professionals Near You'), findsOneWidget);
      expect(find.textContaining('for Vehicle Service near'), findsOneWidget);
      expect(find.text('Colombo Pro Vehicle Service'), findsOneWidget);
    });

    testWidgets('8. Plumbing in Popular Services opens Your Location and continues to Plumbing professionals',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      final cardFinder = find.byKey(const ValueKey('popular_service_plumbing'));
      await tester.ensureVisible(cardFinder);
      await tester.pumpAndSettle();

      await tester.tap(cardFinder);
      await tester.pumpAndSettle();

      expect(find.text('Your Location'), findsOneWidget);
      expect(find.text('What service do you need?'), findsNothing);

      final nextBtn = find.byKey(const ValueKey('set_location_next_button'));
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      expect(find.text('Top Professionals Near You'), findsOneWidget);
      expect(find.textContaining('for Plumbing near'), findsOneWidget);
      expect(find.text('Kamal Plumbing Works'), findsOneWidget);
    });

    testWidgets('9. Electrical in Popular Services opens Your Location and continues to Electrical professionals',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      final cardFinder = find.byKey(const ValueKey('popular_service_electrical'));
      await tester.ensureVisible(cardFinder);
      await tester.pumpAndSettle();

      await tester.tap(cardFinder);
      await tester.pumpAndSettle();

      expect(find.text('Your Location'), findsOneWidget);
      expect(find.text('What service do you need?'), findsNothing);

      final nextBtn = find.byKey(const ValueKey('set_location_next_button'));
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      expect(find.text('Top Professionals Near You'), findsOneWidget);
      expect(find.textContaining('for Electrical near'), findsOneWidget);
      expect(find.text('Lanka Power Electricals'), findsOneWidget);
    });

    testWidgets('Repeated taps on service cards do not create duplicate navigation or bookings',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      final cardFinder = find.byKey(const ValueKey('browse_service_electrical'));
      await tester.ensureVisible(cardFinder);
      await tester.pumpAndSettle();

      // Rapid repeated taps
      await tester.tap(cardFinder);
      await tester.tap(cardFinder);
      await tester.tap(cardFinder);
      await tester.pumpAndSettle();

      // Only one Your Location screen is open
      expect(find.text('Your Location'), findsOneWidget);

      // Verify no booking was created
      expect(BookingRepository.getAllBookings(), isEmpty);

      // Tapping back returns to Home in one step
      await tester.tap(find.byKey(const ValueKey('location_back_button')));
      await tester.pumpAndSettle();

      expect(find.byType(NearfixHomeScreen), findsOneWidget);
    });

    testWidgets('Preserves Choose Service entry flow via Book a Service hero CTA',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 900 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      // Hero banner CTA
      final bookPill = find.text('Book a Service');
      expect(bookPill, findsOneWidget);
      await tester.tap(bookPill);
      await tester.pumpAndSettle();

      // Screen 2: Choose Service opens
      expect(find.text('What service do you need?'), findsOneWidget);

      // Back returns to Home
      final backButton = find.byTooltip('Back to Home');
      await tester.tap(backButton);
      await tester.pumpAndSettle();

      expect(find.byType(NearfixHomeScreen), findsOneWidget);
    });
  });
}
