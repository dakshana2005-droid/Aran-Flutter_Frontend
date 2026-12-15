import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:aran/app/theme/app_theme.dart';
import 'package:aran/core/location/device_location_service.dart';
import 'package:aran/modules/nearfix/service_discovery/screens/choose_service_screen.dart';
import 'package:aran/modules/nearfix/service_discovery/screens/set_location_screen.dart';

void main() {
  Widget buildTestScreen({String selectedCategory = 'Electrical'}) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: SetLocationScreen(
        selectedCategory: selectedCategory,
        locationService: DeviceLocationService(
          isLocationServiceEnabled: () async => false,
        ),
      ),
    );
  }

  group('NearFix Your Location (Screen 3) UI & Logic Tests', () {
    testWidgets('Renders all Screen 3 visual components matching design', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestScreen(selectedCategory: 'Plumbing'));
      await tester.pumpAndSettle();

      // 1. Header components
      expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
      expect(find.text('Your Location'), findsOneWidget);
      expect(
        find.text(
          'Find nearby professionals in your area. Use your current location or set a different one.',
        ),
        findsOneWidget,
      );

      // 2. Map card & floating controls
      expect(find.text('Use Current Location'), findsOneWidget);
      expect(find.byIcon(Icons.my_location_rounded), findsOneWidget);
      expect(find.byIcon(Icons.navigation_rounded), findsOneWidget);
      expect(
        find.byIcon(Icons.handyman_rounded),
        findsOneWidget,
      ); // Red tools pin

      // 3. OR Divider
      expect(find.text('OR'), findsOneWidget);

      // 4. Enter Location Manually heading & input field
      expect(find.text('Enter Location Manually'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('Colombo 03'), findsOneWidget);
      expect(find.byIcon(Icons.search_rounded), findsOneWidget);
      expect(find.byIcon(Icons.tune_rounded), findsOneWidget);

      // 5. CURRENT LOCATION card
      expect(find.text('CURRENT LOCATION'), findsOneWidget);
      expect(find.text('Colombo 03, Colombo'), findsOneWidget);
      expect(find.text('Edit'), findsOneWidget);
      expect(find.byIcon(Icons.location_on_rounded), findsOneWidget);

      // 6. Bottom Next button
      expect(find.text('Next'), findsOneWidget);

      // Verify no exceptions
      expect(tester.takeException(), isNull);
    });

    testWidgets('Tapping Edit focuses manual entry field', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestScreen());
      await tester.pumpAndSettle();

      final editButton = find.text('Edit');
      expect(editButton, findsOneWidget);
      await tester.ensureVisible(editButton);
      await tester.tap(editButton);
      await tester.pumpAndSettle();

      // TextField should now have focus
      final textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.focusNode?.hasFocus, isTrue);
    });

    testWidgets('Editing manual location updates CURRENT LOCATION address', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestScreen());
      await tester.pumpAndSettle();

      expect(find.text('Colombo 03, Colombo'), findsOneWidget);

      // Enter a new location manually
      final textFieldFinder = find.byType(TextField);
      await tester.enterText(textFieldFinder, 'Kandy');
      await tester.pumpAndSettle();

      // A typed district is that district, never re-labelled as Colombo.
      expect(find.text('Kandy'), findsNWidgets(2));
      expect(find.text('Kandy, Colombo'), findsNothing);

      // A town is shown with the district it belongs to.
      await tester.enterText(textFieldFinder, 'Bandarawela');
      await tester.pumpAndSettle();
      expect(find.text('Bandarawela, Badulla'), findsOneWidget);
    });

    Future<Map<String, dynamic>?> typeAndTapNext(
      WidgetTester tester, {
      String? typed,
      String? initialLocation,
    }) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      Map<String, dynamic>? sent;
      final router = GoRouter(
        initialLocation: '/set',
        routes: [
          GoRoute(
            path: '/set',
            builder: (context, state) => SetLocationScreen(
              selectedCategory: 'Vehicle Service',
              initialLocation: initialLocation,
            ),
          ),
          GoRoute(
            path: '/nearfix/providers/top',
            builder: (context, state) {
              sent = state.extra as Map<String, dynamic>;
              return const Scaffold(body: Text('Top Pros'));
            },
          ),
        ],
      );
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
      );
      await tester.pumpAndSettle();
      if (typed != null) {
        await tester.enterText(find.byType(TextField), typed);
        await tester.pumpAndSettle();
      }
      final nextButton = find.text('Next');
      await tester.ensureVisible(nextButton);
      await tester.tap(nextButton);
      await tester.pumpAndSettle();
      return sent;
    }

    testWidgets(
      'A typed Badulla searches from Badulla, not from Colombo',
      (WidgetTester tester) async {
        final sent = await typeAndTapNext(tester, typed: 'Badulla');
        expect(sent, isNotNull);
        expect(sent!['location'], 'Badulla');
        expect(sent['latitude'], 6.9934);
        expect(sent['longitude'], 81.0550);
      },
    );

    testWidgets(
      'A typed town searches from its own district centre',
      (WidgetTester tester) async {
        final sent = await typeAndTapNext(tester, typed: 'Bandarawela');
        expect(sent!['location'], 'Bandarawela, Badulla');
        expect(sent['latitude'], 6.9934);
        expect(sent['longitude'], 81.0550);
      },
    );

    testWidgets(
      'An unknown place is not searched from an invented location',
      (WidgetTester tester) async {
        final sent = await typeAndTapNext(tester, typed: 'Atlantis');
        expect(sent, isNull);
        expect(find.text('Top Pros'), findsNothing);
        expect(
          find.text(
            'Enter your town or district, for example Badulla or Kandy, or use your current location.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'The shown default and a passed-in location carry their own coordinates',
      (WidgetTester tester) async {
        final colombo = await typeAndTapNext(tester);
        expect(colombo!['location'], 'Colombo 03, Colombo');
        expect(colombo['latitude'], 6.9271);
        expect(colombo['longitude'], 79.8612);
      },
    );

    testWidgets(
      'A location chosen earlier on the home screen keeps its district',
      (WidgetTester tester) async {
        final sent = await typeAndTapNext(
          tester,
          initialLocation: 'Passara, Badulla',
        );
        expect(sent!['location'], 'Passara, Badulla');
        expect(sent['latitude'], 6.9934);
        expect(sent['longitude'], 81.0550);
      },
    );

    testWidgets(
      'Tapping Use Current Location does not fabricate a demo coordinate',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
        tester.view.devicePixelRatio = 2.5;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(buildTestScreen());
        await tester.pumpAndSettle();

        // Tap the "Use Current Location" pill
        final pill = find.text('Use Current Location');
        await tester.ensureVisible(pill);
        await tester.tap(pill);
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();

        // Verify location failure is reported without demo/GPS success claims
        expect(find.byType(SnackBar), findsOneWidget);
        expect(
          find.textContaining(RegExp('demo', caseSensitive: false)),
          findsNothing,
        );
        expect(find.text('Current GPS location'), findsNothing);
      },
    );

    testWidgets(
      'Tapping round location arrow does not fabricate a demo coordinate',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
        tester.view.devicePixelRatio = 2.5;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(buildTestScreen());
        await tester.pumpAndSettle();

        final arrowButton = find.byIcon(Icons.navigation_rounded);
        await tester.ensureVisible(arrowButton);
        await tester.tap(arrowButton);
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();

        expect(find.byType(SnackBar), findsOneWidget);
        expect(
          find.textContaining(RegExp('demo', caseSensitive: false)),
          findsNothing,
        );
        expect(find.text('Current GPS location'), findsNothing);
      },
    );

    testWidgets(
      'Tapping Next navigates to Top Professionals with category and confirmed location',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
        tester.view.devicePixelRatio = 2.5;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final router = GoRouter(
          initialLocation: '/set',
          routes: [
            GoRoute(
              path: '/set',
              builder: (context, state) =>
                  const SetLocationScreen(selectedCategory: 'Plumbing'),
            ),
            GoRoute(
              path: '/nearfix/providers/top',
              builder: (context, state) {
                final map = state.extra as Map<String, dynamic>;
                return Scaffold(
                  body: Text(
                    'Top Pros: ${map['category']} at ${map['location']}',
                  ),
                );
              },
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
        );
        await tester.pumpAndSettle();

        final nextButton = find.text('Next');
        await tester.ensureVisible(nextButton);
        await tester.tap(nextButton);
        await tester.pumpAndSettle();

        expect(
          find.text('Top Pros: Plumbing at Colombo 03, Colombo'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Full flow: Choose Service -> select Plumbing -> Next -> Your Location -> Back preserves Plumbing selection',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
        tester.view.devicePixelRatio = 2.5;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final router = GoRouter(
          initialLocation: '/nearfix/services/choose',
          routes: [
            GoRoute(
              path: '/nearfix/services/choose',
              builder: (context, state) {
                final cat = state.extra as String?;
                return ChooseServiceScreen(initialCategory: cat);
              },
            ),
            GoRoute(
              path: '/nearfix/location/set',
              builder: (context, state) {
                final cat = state.extra as String? ?? 'Electrical';
                return SetLocationScreen(selectedCategory: cat);
              },
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
        );
        await tester.pumpAndSettle();

        // 1. Initially on Choose Service, select "Plumbing"
        final plumbingCard = find.text('Plumbing');
        expect(plumbingCard, findsOneWidget);
        await tester.tap(plumbingCard);
        await tester.pumpAndSettle();

        // 2. Tap Next to navigate to Your Location
        final nextButton = find.text('Next');
        await tester.tap(nextButton);
        await tester.pumpAndSettle();

        // 3. Verify we arrived on Your Location screen
        expect(find.text('Your Location'), findsOneWidget);
        expect(find.text('CURRENT LOCATION'), findsOneWidget);
        expect(find.text('Colombo 03, Colombo'), findsOneWidget);

        // 4. Tap Back arrow to return to Choose Service
        final backButton = find.byIcon(Icons.arrow_back_rounded);
        await tester.tap(backButton);
        await tester.pumpAndSettle();

        // 5. Verify we are back on Choose Service and Plumbing is STILL selected
        expect(find.text('What service do you need?'), findsOneWidget);
        // Verify Plumbing has the checkmark badge
        final plumbingFinder = find.byKey(
          const ValueKey('category_card_Plumbing'),
        );
        final checkmarkOnPlumbing = find.descendant(
          of: plumbingFinder,
          matching: find.byIcon(Icons.check_rounded),
        );
        expect(checkmarkOnPlumbing, findsOneWidget);
      },
    );
  });
}
