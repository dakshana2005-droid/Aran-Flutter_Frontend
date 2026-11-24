import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:aran/app/theme/app_theme.dart';
import 'package:aran/modules/nearfix/bookings/screens/booking_confirmation_screen.dart';
import 'package:aran/modules/nearfix/providers/screens/provider_profile_screen.dart';
import 'package:aran/modules/nearfix/providers/screens/service_details_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget buildTestApp({String initialLocation = '/nearfix/providers/lanka_power_01'}) {
    final router = GoRouter(
      initialLocation: initialLocation,
      routes: [
        GoRoute(
          path: '/nearfix/providers/:id',
          builder: (context, state) {
            final id = state.pathParameters['id'] ?? 'lanka_power_01';
            String? location = state.uri.queryParameters['location'];
            String? category = state.uri.queryParameters['category'];
            List<String>? initialServices;
            String? otherDescription;

            if (state.extra is Map<String, dynamic>) {
              final map = state.extra as Map<String, dynamic>;
              location = map['location'] as String? ?? location;
              category = map['category'] as String? ?? category;
              if (map['services'] is List) {
                initialServices =
                    (map['services'] as List).map((e) => e.toString()).toList();
              } else if (map['selectedServices'] is List) {
                initialServices = (map['selectedServices'] as List)
                    .map((e) => e.toString())
                    .toList();
              }
              otherDescription = map['otherServiceDescription'] as String? ??
                  map['other'] as String?;
            }

            final queryOther = state.uri.queryParameters['other'] ??
                state.uri.queryParameters['otherServiceDescription'];
            if (queryOther != null && queryOther.isNotEmpty) {
              otherDescription = queryOther;
            }

            return ProviderProfileScreen(
              providerId: id,
              initialLocation: location,
              initialCategory: category,
              initialServices: initialServices,
              initialOtherServiceDescription: otherDescription,
            );
          },
        ),
        GoRoute(
          path: '/nearfix/services/details',
          builder: (context, state) {
            String providerId = 'lanka_power_01';
            List<String> serviceNames = [];
            String location = 'Colombo 03, Colombo';
            String? otherServiceDescription;

            if (state.extra is Map<String, dynamic>) {
              final map = state.extra as Map<String, dynamic>;
              providerId = map['providerId'] as String? ?? providerId;
              if (map['services'] is List) {
                serviceNames = (map['services'] as List)
                    .map((e) => e.toString())
                    .where((e) => e.isNotEmpty)
                    .toList();
              } else if (map['serviceNames'] is List) {
                serviceNames = (map['serviceNames'] as List)
                    .map((e) => e.toString())
                    .where((e) => e.isNotEmpty)
                    .toList();
              }
              location = map['location'] as String? ?? location;
              otherServiceDescription =
                  map['otherServiceDescription'] as String? ??
                      map['other'] as String?;
            }

            providerId = state.uri.queryParameters['providerId'] ?? providerId;
            final queryServices = state.uri.queryParameters['services'];
            if (queryServices != null && queryServices.trim().isNotEmpty) {
              serviceNames = queryServices
                  .split(',')
                  .map((s) => s.trim())
                  .where((s) => s.isNotEmpty)
                  .toList();
            }

            otherServiceDescription = state.uri.queryParameters['other'] ??
                state.uri.queryParameters['otherServiceDescription'] ??
                otherServiceDescription;

            if (serviceNames.isEmpty &&
                (otherServiceDescription == null ||
                    otherServiceDescription.trim().isEmpty)) {
              serviceNames = ['Wiring Repair'];
            }

            return ServiceDetailsScreen(
              providerId: providerId,
              serviceNames: serviceNames,
              serviceName: serviceNames.isNotEmpty
                  ? serviceNames.first
                  : 'Other service request',
              location: location,
              otherServiceDescription: otherServiceDescription,
            );
          },
        ),
        GoRoute(
          path: '/nearfix/bookings/confirmation',
          builder: (context, state) {
            String providerId = 'lanka_power_01';
            List<String> serviceNames = [];
            String location = 'Colombo 03, Colombo';
            String? otherServiceDescription;

            if (state.extra is Map<String, dynamic>) {
              final map = state.extra as Map<String, dynamic>;
              providerId = map['providerId'] as String? ?? providerId;
              if (map['services'] is List) {
                serviceNames = (map['services'] as List)
                    .map((e) => e.toString())
                    .where((e) => e.isNotEmpty)
                    .toList();
              }
              location = map['location'] as String? ?? location;
              otherServiceDescription =
                  map['otherServiceDescription'] as String? ??
                      map['other'] as String?;
            }

            providerId = state.uri.queryParameters['providerId'] ?? providerId;
            final queryServices = state.uri.queryParameters['services'];
            if (queryServices != null && queryServices.trim().isNotEmpty) {
              serviceNames = queryServices
                  .split(',')
                  .map((s) => s.trim())
                  .where((s) => s.isNotEmpty)
                  .toList();
            }

            location = state.uri.queryParameters['location'] ?? location;
            otherServiceDescription = state.uri.queryParameters['other'] ??
                state.uri.queryParameters['otherServiceDescription'] ??
                otherServiceDescription;

            return BookingConfirmationScreen(
              initialProviderId: providerId,
              initialServices: serviceNames,
              initialLocation: location,
              initialOtherServiceDescription: otherServiceDescription,
            );
          },
        ),
        GoRoute(
          path: '/nearfix/bookings/summary',
          builder: (context, state) =>
              const Scaffold(body: Text('Mock Booking Summary Screen')),
        ),
      ],
    );

    return MaterialApp.router(
      theme: AppTheme.lightTheme,
      routerConfig: router,
    );
  }

  group('NearFix Screen 5 — Provider Profile "Others" Service Selection Tests', () {
    testWidgets('Renames Services heading to Select Services and renders Others tile',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      // Heading is renamed
      expect(find.text('Select Services'), findsOneWidget);

      // Provider's listed services are present
      expect(find.text('Wiring Repair'), findsOneWidget);
      expect(find.text('Lighting Setup'), findsOneWidget);
      expect(find.text('Circuit Breaker'), findsOneWidget);
      expect(find.text('Appliance Setup'), findsOneWidget);

      // Others tile is rendered
      expect(find.text('Others'), findsOneWidget);
      expect(find.byKey(const ValueKey('service_tile_others')), findsOneWidget);

      // Custom description field is initially hidden
      expect(find.byKey(const ValueKey('other_service_description_field')),
          findsNothing);
    });

    testWidgets('Toggling Others shows and hides the description text field',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      // Tap Others to select
      await tester.tap(find.byKey(const ValueKey('service_tile_others')));
      await tester.pumpAndSettle();

      // Full-width text field is displayed with label and hint
      expect(find.text('Describe the service you need'), findsOneWidget);
      expect(find.text('Tell us what work you need.'), findsOneWidget);
      expect(find.byKey(const ValueKey('other_service_description_field')),
          findsOneWidget);

      // Tap Others again to deselect
      await tester.tap(find.byKey(const ValueKey('service_tile_others')));
      await tester.pumpAndSettle();

      // Field is hidden
      expect(find.text('Describe the service you need'), findsNothing);
      expect(find.byKey(const ValueKey('other_service_description_field')),
          findsNothing);
    });

    testWidgets('Others with an empty description shows error and stays on Screen 5',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      // Select Others alone
      await tester.tap(find.byKey(const ValueKey('service_tile_others')));
      await tester.pumpAndSettle();

      // Tap Request Service without entering description
      await tester.tap(find.byKey(const ValueKey('request_service_button')));
      await tester.pumpAndSettle();

      // Error message is displayed below the field
      expect(find.text('Please describe the service you need'), findsOneWidget);
      expect(find.byKey(const ValueKey('other_service_error_text')), findsOneWidget);

      // Stays on Screen 5 (Provider Profile)
      expect(find.text('Select Services'), findsOneWidget);
      expect(find.text('Service Details'), findsNothing);
    });

    testWidgets('Others alone with description opens Screen 6, shows Other service request without inventing price, Back preserves draft',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      // Select Others alone
      await tester.tap(find.byKey(const ValueKey('service_tile_others')));
      await tester.pumpAndSettle();

      // Enter custom description
      await tester.enterText(
        find.byKey(const ValueKey('other_service_description_field')),
        'Fix main breaker fuse and rewire distribution box',
      );
      await tester.pumpAndSettle();

      // Tap Request Service
      await tester.tap(find.byKey(const ValueKey('request_service_button')));
      await tester.pumpAndSettle();

      // Opens Screen 6 — Service Details
      expect(find.text('Service Details'), findsOneWidget);
      expect(find.text('Custom service request • Review request'), findsOneWidget);

      // Shows separate "Other service request" card
      expect(find.byKey(const ValueKey('other_service_request_card')),
          findsOneWidget);
      expect(find.text('Other service request'), findsOneWidget);
      expect(find.text('Subject to provider review and quote.'), findsOneWidget);
      expect(
        find.text('Fix main breaker fuse and rewire distribution box'),
        findsOneWidget,
      );
      expect(find.textContaining('No price invented'), findsOneWidget);

      // Does not treat it as listed service with price
      expect(find.text('Fix main breaker fuse and rewire distribution box labour'),
          findsNothing);

      // Tap Back button on Screen 6
      await tester.tap(find.byKey(const ValueKey('service_details_back_button')));
      await tester.pumpAndSettle();

      // Returns to Screen 5 preserving Others selection and description
      expect(find.text('Select Services'), findsOneWidget);
      expect(find.byKey(const ValueKey('other_service_description_field')),
          findsOneWidget);
      expect(
        find.text('Fix main breaker fuse and rewire distribution box'),
        findsOneWidget,
      );
    });

    testWidgets('Others + Lighting Setup opens Screen 6 with listed service + custom request, and carries forward to Screen 7',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 950 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      // Select Lighting Setup
      await tester.tap(find.byKey(const ValueKey('service_tile_Lighting Setup')));
      await tester.pumpAndSettle();

      // Select Others
      await tester.tap(find.byKey(const ValueKey('service_tile_others')));
      await tester.pumpAndSettle();

      // Enter description
      await tester.enterText(
        find.byKey(const ValueKey('other_service_description_field')),
        'Install 3 exterior solar motion floodlights',
      );
      await tester.pumpAndSettle();

      // Tap Request Service
      await tester.tap(find.byKey(const ValueKey('request_service_button')));
      await tester.pumpAndSettle();

      // Opens Screen 6 — Service Details
      expect(find.text('Service Details'), findsOneWidget);
      expect(find.text('1 services + 1 custom request • Review estimates'),
          findsOneWidget);

      // Lighting Setup listed service block is displayed
      expect(find.text('Lighting Setup'), findsWidgets);
      expect(find.text('Lighting Setup labour'), findsOneWidget);

      // Other service request card is displayed separately
      expect(find.byKey(const ValueKey('other_service_request_card')),
          findsOneWidget);
      expect(find.text('Other service request'), findsWidgets);
      expect(find.text('Subject to provider review and quote.'), findsOneWidget);
      expect(
        find.text('Install 3 exterior solar motion floodlights'),
        findsOneWidget,
      );

      // Booking Summary grand total card includes Lighting Setup and quote pending notice
      expect(find.text('Booking Summary'), findsOneWidget);
      expect(find.text('Quote pending'), findsOneWidget);

      // Tap Book this Service to proceed to Screen 7
      await tester.tap(find.byKey(const ValueKey('book_this_service_button')));
      await tester.pumpAndSettle();

      // Opens Screen 7 — Booking Confirmation
      expect(find.text('Booking Confirmation'), findsOneWidget);
      expect(find.byKey(const ValueKey('service_card_title')), findsOneWidget);

      // Description is carried forward in draft
      expect(
        find.textContaining('Lighting Setup • Other: Install 3 exterior solar motion floodlights'),
        findsOneWidget,
      );
    });
  });
}
