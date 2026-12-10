import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:aran/app/theme/app_theme.dart';
import 'package:aran/modules/nearfix/providers/screens/provider_profile_screen.dart';
import 'package:aran/modules/nearfix/providers/screens/service_details_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget buildTestServiceDetailsScreen({
    String providerId = 'ravi_ac_01',
    String? serviceName = 'AC Repair',
    List<String>? serviceNames,
    String location = 'Colombo 03, Colombo',
    bool isReadOnly = false,
  }) {
    final router = GoRouter(
      initialLocation: '/nearfix/services/details',
      routes: [
        GoRoute(
          path: '/nearfix/providers/:id',
          builder: (context, state) {
            final id = state.pathParameters['id'] ?? providerId;
            return ProviderProfileScreen(providerId: id);
          },
        ),
        GoRoute(
          path: '/nearfix/services/details',
          builder: (context, state) {
            return ServiceDetailsScreen(
              providerId: providerId,
              serviceName: serviceName,
              serviceNames: serviceNames ?? (serviceName != null ? [serviceName] : const ['AC Repair']),
              location: location,
              isReadOnly: isReadOnly,
            );
          },
        ),
        GoRoute(
          path: '/nearfix/bookings/confirmation',
          builder: (context, state) {
            return const Scaffold(body: Text('Mock Booking Confirmation Screen'));
          },
        ),
      ],
    );

    return MaterialApp.router(
      theme: AppTheme.lightTheme,
      routerConfig: router,
    );
  }

  group('NearFix Service Details (Screen 6) UI & Logic Tests', () {
    testWidgets('Renders all Image A visual elements accurately for Ravi AC Repair demo',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestServiceDetailsScreen(
        providerId: 'ravi_ac_01',
        serviceName: 'AC Repair',
      ));
      await tester.pumpAndSettle();

      // 1. Header elements
      expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
      expect(find.text('Service Details'), findsOneWidget);
      expect(find.text('Review the service and estimated cost.'), findsOneWidget);

      // 2. Service card: Large photo on left, details on right
      expect(find.text('AC Repair'), findsNWidgets(2)); // Service name + category badge
      expect(find.text('4.8'), findsOneWidget);
      expect(find.text('(124 reviews)'), findsOneWidget);
      // Cream category badge with AC icon
      expect(find.byIcon(Icons.ac_unit_rounded), findsOneWidget);

      // 3. Sample estimate card (Heading INSIDE the card)
      expect(find.text('Sample Estimate'), findsOneWidget);
      expect(find.text('Service charge (labour)'), findsOneWidget);
      expect(find.text('LKR 3,000'), findsOneWidget);

      expect(find.text('Transport fee'), findsOneWidget);
      expect(find.text('1.2 km (one way) × LKR 150/km'), findsOneWidget);
      expect(find.text('LKR 180'), findsOneWidget);

      // 4. Blue info strip INSIDE card
      expect(
        find.text('Parts, if needed, are listed separately in the final quote.'),
        findsOneWidget,
      );

      // 5. Estimated total row INSIDE card in cream strip
      expect(find.text('Estimated total'), findsOneWidget);
      expect(find.text('LKR 3,180'), findsOneWidget);

      // 6. Separate Blue Strip BELOW Estimate Card
      expect(
        find.text('Review and approve the final quote before work starts.'),
        findsOneWidget,
      );

      // 7. Booking button
      expect(find.byKey(const ValueKey('book_this_service_button')), findsOneWidget);
      expect(find.text('Book this Service'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    testWidgets('Non-AC service (Kamal Plumbing Works) displays matching plumbing artwork and estimate',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestServiceDetailsScreen(
        providerId: 'kamal_plumb_01',
        serviceName: 'Pipe Repair',
      ));
      await tester.pumpAndSettle();

      // Service name and plumbing category badge with water drop icon
      expect(find.text('Pipe Repair'), findsOneWidget);
      expect(find.text('Plumbing'), findsOneWidget);
      expect(find.text('4.9'), findsOneWidget);
      expect(find.text('(142 reviews)'), findsOneWidget);
      expect(find.byIcon(Icons.water_drop_rounded), findsWidgets);

      // Kamal's plumbing estimate
      expect(find.text('LKR 2,500'), findsOneWidget);
      expect(find.text('1.5 km (one way) × LKR 150/km'), findsOneWidget);
      expect(find.text('LKR 225'), findsOneWidget);
      expect(find.text('LKR 2,725'), findsOneWidget);

      // Ensure AC demo figures and AC icon are NOT displayed
      expect(find.text('LKR 3,000'), findsNothing);
      expect(find.text('LKR 3,180'), findsNothing);
      expect(find.byIcon(Icons.ac_unit_rounded), findsNothing);
    });

    testWidgets('Electrical service (Lanka Power) displays bolt icon and electrical estimate without AC photo',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestServiceDetailsScreen(
        providerId: 'lanka_power_01',
        serviceName: 'Wiring Repair',
      ));
      await tester.pumpAndSettle();

      // Service name and Electrical category badge with bolt icon
      expect(find.text('Wiring Repair'), findsOneWidget);
      expect(find.text('Electrical'), findsOneWidget);
      expect(find.byIcon(Icons.bolt_rounded), findsWidgets);

      // Lanka Power's estimate
      expect(find.text('LKR 2,800'), findsOneWidget);
      expect(find.text('1.8 km (one way) × LKR 150/km'), findsOneWidget);
      expect(find.text('LKR 270'), findsOneWidget);
      expect(find.text('LKR 3,070'), findsOneWidget);

      // Ensure AC photo / icon are NOT displayed
      expect(find.byIcon(Icons.ac_unit_rounded), findsNothing);
    });

    testWidgets('Provider without static estimate gets dynamically generated sample estimate (no "Estimate not available")',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestServiceDetailsScreen(
        providerId: 'new_tech_09',
        serviceName: 'Socket Repair',
      ));
      await tester.pumpAndSettle();

      expect(find.text('Sample Estimate'), findsOneWidget);
      expect(find.text('Service charge (labour)'), findsOneWidget);
      expect(find.text('Estimated total'), findsOneWidget);
      expect(find.text('Estimate not available'), findsNothing);
    });

    testWidgets('Read-only mode hides "Book this Service" button',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestServiceDetailsScreen(
        providerId: 'ravi_ac_01',
        serviceName: 'AC Repair',
        isReadOnly: true,
      ));
      await tester.pumpAndSettle();

      expect(find.text('Service Details'), findsOneWidget);
      expect(find.text('LKR 3,180'), findsOneWidget);
      expect(find.byKey(const ValueKey('book_this_service_button')), findsNothing);
      expect(find.text('Book this Service'), findsNothing);
    });

    testWidgets('Book this Service button navigates to Screen 7 (Booking Confirmation)',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestServiceDetailsScreen(
        providerId: 'ravi_ac_01',
        serviceName: 'AC Repair',
      ));
      await tester.pumpAndSettle();

      final bookButton = find.byKey(const ValueKey('book_this_service_button'));
      await tester.tap(bookButton);
      await tester.pumpAndSettle();

      expect(find.text('Mock Booking Confirmation Screen'), findsOneWidget);
    });

    testWidgets('Navigation: Service tile selection on Profile pushes Service Details, Back returns to Profile',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final router = GoRouter(
        initialLocation: '/nearfix/providers/ravi_ac_01',
        routes: [
          GoRoute(
            path: '/nearfix/providers/:id',
            builder: (context, state) {
              final id = state.pathParameters['id'] ?? 'ravi_ac_01';
              return ProviderProfileScreen(
                providerId: id,
                initialCategory: state.uri.queryParameters['category'],
              );
            },
          ),
          GoRoute(
            path: '/nearfix/services/details',
            builder: (context, state) {
              String providerId = 'ravi_ac_01';
              String serviceName = 'AC Repair';
              if (state.extra is Map<String, dynamic>) {
                final map = state.extra as Map<String, dynamic>;
                providerId = map['providerId'] as String? ?? providerId;
                serviceName = map['serviceName'] as String? ?? serviceName;
              }
              providerId = state.uri.queryParameters['providerId'] ?? providerId;
              serviceName = state.uri.queryParameters['serviceName'] ?? serviceName;
              return ServiceDetailsScreen(
                providerId: providerId,
                serviceName: serviceName,
              );
            },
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

      // On Provider Profile, select "AC Repair" service tile
      expect(find.text('Provider Profile'), findsOneWidget);
      final acTile = find.byKey(const ValueKey('service_tile_AC Repair'));
      await tester.ensureVisible(acTile);
      await tester.tap(acTile);
      await tester.pumpAndSettle();

      // Tap "Request Service"
      final requestButton = find.byKey(const ValueKey('request_service_button'));
      await tester.tap(requestButton);
      await tester.pumpAndSettle();

      // Now on Service Details screen
      expect(find.text('Service Details'), findsOneWidget);
      expect(find.text('LKR 3,180'), findsOneWidget);

      // Tap Back on Service Details screen
      final backButton = find.byIcon(Icons.arrow_back_rounded);
      await tester.tap(backButton);
      await tester.pumpAndSettle();

      // Back on Provider Profile screen
      expect(find.text('Provider Profile'), findsOneWidget);
      expect(find.text('Ravi AC Service'), findsOneWidget);
    });

    testWidgets('Navigation: Request Service without pre-selection shows validation message and does not navigate',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final router = GoRouter(
        initialLocation: '/nearfix/providers/ravi_ac_01',
        routes: [
          GoRoute(
            path: '/nearfix/providers/:id',
            builder: (context, state) {
              final id = state.pathParameters['id'] ?? 'ravi_ac_01';
              return ProviderProfileScreen(providerId: id);
            },
          ),
          GoRoute(
            path: '/nearfix/services/details',
            builder: (context, state) {
              return const Scaffold(body: Text('Service Details Target'));
            },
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

      // Tap "Request Service" without selecting any tile
      final requestButton = find.byKey(const ValueKey('request_service_button'));
      await tester.tap(requestButton);
      await tester.pump();

      // Validation message should be shown
      expect(find.text('Please select at least one service.'), findsOneWidget);

      // Did not navigate to details
      expect(find.text('Service Details Target'), findsNothing);
      expect(find.text('Provider Profile'), findsOneWidget);
    });

    testWidgets('Multi-service selection renders multiple service blocks and Booking Summary grand total card',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 1200 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestServiceDetailsScreen(
        providerId: 'lanka_power_01',
        serviceNames: ['Wiring Repair', 'Lighting Setup', 'Appliance Setup'],
      ));
      await tester.pumpAndSettle();

      // Verify all 3 service names are rendered
      expect(find.text('Wiring Repair'), findsOneWidget);
      expect(find.text('Lighting Setup'), findsOneWidget);
      expect(find.text('Appliance Setup'), findsOneWidget);

      // Verify Electrical category badges
      expect(find.text('Electrical'), findsNWidgets(3));

      // Verify Booking Summary card with itemized breakdown
      expect(find.text('Booking Summary'), findsOneWidget);
      expect(find.text('Wiring Repair labour'), findsOneWidget);
      expect(find.text('Lighting Setup labour'), findsOneWidget);
      expect(find.text('Appliance Setup labour'), findsOneWidget);
      expect(find.text('Grand Total'), findsOneWidget);

      // Verify button says "Book 3 Services"
      expect(find.text('Book 3 Services'), findsOneWidget);
      expect(find.byKey(const ValueKey('book_this_service_button')), findsOneWidget);

      // No "Estimate not available"
      expect(find.text('Estimate not available'), findsNothing);
    });

    testWidgets('Multi-service flow: Select multiple tiles on Profile, Request Service passes all services to Service Details',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 1200 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final router = GoRouter(
        initialLocation: '/nearfix/providers/lanka_power_01',
        routes: [
          GoRoute(
            path: '/nearfix/providers/:id',
            builder: (context, state) {
              final id = state.pathParameters['id'] ?? 'lanka_power_01';
              return ProviderProfileScreen(providerId: id);
            },
          ),
          GoRoute(
            path: '/nearfix/services/details',
            builder: (context, state) {
              List<String> services = [];
              if (state.extra is Map<String, dynamic>) {
                final extra = state.extra as Map<String, dynamic>;
                if (extra['services'] is List) {
                  services = (extra['services'] as List).map((e) => e.toString()).toList();
                }
              }
              final queryParam = state.uri.queryParameters['services'];
              if (services.isEmpty && queryParam != null && queryParam.isNotEmpty) {
                services = queryParam.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
              }
              return ServiceDetailsScreen(
                providerId: 'lanka_power_01',
                serviceNames: services,
              );
            },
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

      // Tap Wiring Repair
      final wiringTile = find.byKey(const ValueKey('service_tile_Wiring Repair'));
      await tester.ensureVisible(wiringTile);
      await tester.tap(wiringTile);
      await tester.pumpAndSettle();

      // Tap Lighting Setup
      final lightingTile = find.byKey(const ValueKey('service_tile_Lighting Setup'));
      await tester.ensureVisible(lightingTile);
      await tester.tap(lightingTile);
      await tester.pumpAndSettle();

      // Tap Request Service
      final requestButton = find.byKey(const ValueKey('request_service_button'));
      await tester.tap(requestButton);
      await tester.pumpAndSettle();

      // Should be on Service Details screen with both services
      expect(find.text('Service Details'), findsOneWidget);
      expect(find.text('Wiring Repair'), findsOneWidget);
      expect(find.text('Lighting Setup'), findsOneWidget);
      expect(find.text('Booking Summary'), findsOneWidget);
      expect(find.text('Grand Total'), findsOneWidget);
      expect(find.text('Book 2 Services'), findsOneWidget);
    });

    testWidgets('Action images: services render their dedicated job-related action images',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 1200 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // 1. AC Repair
      await tester.pumpWidget(buildTestServiceDetailsScreen(
        providerId: 'ravi_ac_01',
        serviceName: 'AC Repair',
      ));
      await tester.pumpAndSettle();
      final acImages = tester.widgetList<Image>(find.byType(Image));
      final acAssetNames = acImages
          .map((img) => img.image is AssetImage ? (img.image as AssetImage).assetName : '')
          .toList();
      expect(acAssetNames, contains('assets/images/nearfix/action_ac_repair.jpg'));

      // 2. Lanka Power Electricals multi-service (Wiring Repair, Lighting Setup, Appliance Setup)
      await tester.pumpWidget(buildTestServiceDetailsScreen(
        providerId: 'lanka_power_01',
        serviceNames: ['Wiring Repair', 'Lighting Setup', 'Appliance Setup'],
      ));
      await tester.pumpAndSettle();
      final lankaImages = tester.widgetList<Image>(find.byType(Image));
      final lankaAssetNames = lankaImages
          .map((img) => img.image is AssetImage ? (img.image as AssetImage).assetName : '')
          .toList();
      expect(lankaAssetNames, contains('assets/images/nearfix/action_wiring_repair.jpg'));
      expect(lankaAssetNames, contains('assets/images/nearfix/action_lighting_setup.jpg'));
      expect(lankaAssetNames, contains('assets/images/nearfix/action_appliance.jpg'));

      // 3. Kamal Plumbing (Pipe Repair)
      await tester.pumpWidget(buildTestServiceDetailsScreen(
        providerId: 'kamal_plumb_01',
        serviceName: 'Pipe Repair',
      ));
      await tester.pumpAndSettle();
      final plumbImages = tester.widgetList<Image>(find.byType(Image));
      final plumbAssetNames = plumbImages
          .map((img) => img.image is AssetImage ? (img.image as AssetImage).assetName : '')
          .toList();
      expect(plumbAssetNames, contains('assets/images/nearfix/action_plumbing.jpg'));
    });
  });
}
