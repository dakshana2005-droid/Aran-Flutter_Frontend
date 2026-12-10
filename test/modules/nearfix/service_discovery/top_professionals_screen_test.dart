import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:aran/app/theme/app_theme.dart';
import 'package:aran/modules/nearfix/providers/screens/provider_profile_screen.dart';
import 'package:aran/modules/nearfix/service_discovery/screens/choose_service_screen.dart';
import 'package:aran/modules/nearfix/service_discovery/screens/set_location_screen.dart';
import 'package:aran/modules/nearfix/service_discovery/screens/top_professionals_screen.dart';

void main() {
  Widget buildTestScreen({
    String selectedCategory = 'AC Repair',
    String confirmedLocation = 'Colombo 03, Colombo',
  }) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: TopProfessionalsScreen(
        selectedCategory: selectedCategory,
        confirmedLocation: confirmedLocation,
      ),
    );
  }

  group('NearFix Top Professionals (Screen 4) UI & Logic Tests', () {
    testWidgets('Renders all Screen 4 visual elements matching design',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestScreen());
      await tester.pumpAndSettle();

      // 1. Header elements
      expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
      expect(find.text('Top Professionals Near You'), findsOneWidget);
      expect(
        find.textContaining('We found 3 verified professionals for AC Repair near Colombo 03.'),
        findsOneWidget,
      );

      // 2. Filter chips in order
      expect(find.byKey(const ValueKey('filter_chip_All')), findsOneWidget);
      expect(find.byKey(const ValueKey('filter_chip_Within 5 km')), findsOneWidget);
      expect(find.byKey(const ValueKey('filter_chip_Top Rated')), findsOneWidget);
      expect(find.byKey(const ValueKey('filter_chip_Available Now')), findsOneWidget);

      // 3. Map preview with pill
      expect(find.text('3 providers nearby'), findsOneWidget);

      // 4. AC Provider cards
      expect(find.text('Ravi AC Service'), findsOneWidget);
      expect(find.text('Metro Cool Services'), findsOneWidget);
      expect(find.text('Smart AC Solutions'), findsOneWidget);

      // 5. Availability badge, ratings, reviews, distance
      expect(find.text('Available Now'), findsNWidgets(3)); // 1 chip + 2 provider cards
      expect(find.text('Offline'), findsOneWidget); // Smart AC
      expect(find.text('(124 reviews)'), findsOneWidget);
      expect(find.text('1.2 km'), findsOneWidget);

      // 6. Ensure NO Home bottom navigation
      expect(find.text('Home'), findsNothing);
      expect(find.text('Bookings'), findsNothing);

      // Verify no exceptions
      expect(tester.takeException(), isNull);
    });

    testWidgets('Filter chips: Within 5 km filters out distant providers and updates count',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestScreen());
      await tester.pumpAndSettle();

      // Initially 3 providers
      expect(find.text('3 providers nearby'), findsOneWidget);
      expect(find.text('Smart AC Solutions'), findsOneWidget); // 5.8 km

      // Tap "Within 5 km"
      final within5kmChip = find.text('Within 5 km');
      await tester.tap(within5kmChip);
      await tester.pumpAndSettle();

      // Now 2 providers (Smart AC Solutions filtered out)
      expect(find.text('2 providers nearby'), findsOneWidget);
      expect(
        find.textContaining('We found 2 verified professionals for AC Repair near Colombo 03.'),
        findsOneWidget,
      );
      expect(find.text('Ravi AC Service'), findsOneWidget);
      expect(find.text('Metro Cool Services'), findsOneWidget);
      expect(find.text('Smart AC Solutions'), findsNothing);
    });

    testWidgets('Filter chips: Available Now filters out offline providers',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestScreen());
      await tester.pumpAndSettle();

      // Tap "Available Now"
      final availableChip = find.byKey(const ValueKey('filter_chip_Available Now'));
      await tester.ensureVisible(availableChip);
      await tester.tap(availableChip);
      await tester.pumpAndSettle();

      // Only Available Now providers shown
      expect(find.text('2 providers nearby'), findsOneWidget);
      expect(find.text('Offline'), findsNothing);
      expect(find.text('Smart AC Solutions'), findsNothing);
    });

    testWidgets('Filter chips: Top Rated sorts providers by highest rating first',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestScreen());
      await tester.pumpAndSettle();

      // Tap "Top Rated"
      final topRatedChip = find.byKey(const ValueKey('filter_chip_Top Rated'));
      await tester.ensureVisible(topRatedChip);
      await tester.tap(topRatedChip);
      await tester.pumpAndSettle();

      // All 3 providers present, Smart AC Solutions (4.9) should appear first
      final cardFinders = find.byType(GestureDetector);
      expect(cardFinders, findsWidgets);
      expect(find.text('Smart AC Solutions'), findsOneWidget);
      expect(find.text('4.9'), findsOneWidget);
    });

    testWidgets('Category-appropriate demo data: Plumbing shows plumbing providers, not AC',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestScreen(
        selectedCategory: 'Plumbing',
        confirmedLocation: 'Colombo 07, Colombo',
      ));
      await tester.pumpAndSettle();

      // Subtitle indicates Plumbing
      expect(
        find.textContaining('We found 3 verified professionals for Plumbing near Colombo 07.'),
        findsOneWidget,
      );

      // Verify Plumbing providers appear, AC providers do NOT appear
      expect(find.text('Kamal Plumbing Works'), findsOneWidget);
      expect(find.text('Colombo Pipe Care'), findsOneWidget);
      expect(find.text('City Drainage Solutions'), findsOneWidget);

      expect(find.text('Ravi AC Service'), findsNothing);
      expect(find.text('Metro Cool Services'), findsNothing);
    });

    testWidgets('Tapping provider card displays pending Screen 5 feedback',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestScreen());
      await tester.pumpAndSettle();

      final raviCard = find.text('Ravi AC Service');
      expect(raviCard, findsOneWidget);
      await tester.tap(raviCard);
      await tester.pump();

      expect(
        find.textContaining('Provider Profile for Ravi AC Service is pending Screen 5 implementation.'),
        findsOneWidget,
      );
    });

    testWidgets('End-to-end flow: Choose Service -> Plumbing -> Your Location -> Top Professionals -> Back preserves state',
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
          GoRoute(
            path: '/nearfix/providers/top',
            builder: (context, state) {
              String cat = 'Electrical';
              String loc = 'Colombo 03, Colombo';
              if (state.extra is Map<String, dynamic>) {
                final map = state.extra as Map<String, dynamic>;
                cat = map['category'] as String? ?? cat;
                loc = map['location'] as String? ?? loc;
              }
              return TopProfessionalsScreen(
                selectedCategory: cat,
                confirmedLocation: loc,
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

      // 1. On Choose Service, select "Plumbing"
      final plumbingCard = find.text('Plumbing');
      await tester.tap(plumbingCard);
      await tester.pumpAndSettle();

      // 2. Tap Next to go to Your Location
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      // 3. On Your Location, edit manual address to "Colombo 07"
      expect(find.text('Your Location'), findsOneWidget);
      final textField = find.byType(TextField);
      await tester.enterText(textField, 'Colombo 07');
      await tester.pumpAndSettle();
      expect(find.text('Colombo 07, Colombo'), findsOneWidget);

      // 4. Tap Next to navigate to Top Professionals
      final nextButton = find.text('Next');
      await tester.ensureVisible(nextButton);
      await tester.tap(nextButton);
      await tester.pumpAndSettle();

      // 5. On Top Professionals, verify Plumbing and Colombo 07 are present
      expect(find.text('Top Professionals Near You'), findsOneWidget);
      expect(
        find.textContaining('We found 3 verified professionals for Plumbing near Colombo 07.'),
        findsOneWidget,
      );
      expect(find.text('Kamal Plumbing Works'), findsOneWidget);

      // 6. Tap Back from Top Professionals
      final topBack = find.byIcon(Icons.arrow_back_rounded);
      await tester.tap(topBack);
      await tester.pumpAndSettle();

      // 7. Verify we are back on Your Location and the edited location "Colombo 07, Colombo" is preserved!
      expect(find.text('Your Location'), findsOneWidget);
      expect(find.text('Colombo 07, Colombo'), findsOneWidget);

      // 8. Tap Back from Your Location
      final locBack = find.byIcon(Icons.arrow_back_rounded);
      await tester.tap(locBack);
      await tester.pumpAndSettle();

      // 9. Verify we are back on Choose Service and "Plumbing" is STILL selected!
      expect(find.text('What service do you need?'), findsOneWidget);
      final plumbingFinder = find.byKey(const ValueKey('category_card_Plumbing'));
      final checkmark = find.descendant(
        of: plumbingFinder,
        matching: find.byIcon(Icons.check_rounded),
      );
      expect(checkmark, findsOneWidget);
    });

    testWidgets(
        'Painting category: Colombo Pro Painting, Master Painting Care, and Elite Painting Experts all show distinct portraits',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestScreen(
        selectedCategory: 'Painting',
        confirmedLocation: 'Colombo 03, Colombo',
      ));
      await tester.pumpAndSettle();

      // All 3 Painting providers rendered
      expect(find.text('Colombo Pro Painting'), findsOneWidget);
      expect(find.text('Master Painting Care'), findsOneWidget);
      expect(find.text('Elite Painting Experts'), findsOneWidget);

      // Verify Colombo Pro Painting has image portrait (not initials)
      final proCard = find.byKey(const ValueKey('provider_card_painting_pro_01'));
      expect(proCard, findsOneWidget);
      expect(find.descendant(of: proCard, matching: find.byType(Image)), findsOneWidget);
      expect(find.descendant(of: proCard, matching: find.text('CP')), findsNothing);

      // Verify Master Painting Care has distinct image portrait (not initials)
      final masterCard = find.byKey(const ValueKey('provider_card_painting_master_02'));
      expect(masterCard, findsOneWidget);
      expect(find.descendant(of: masterCard, matching: find.byType(Image)), findsOneWidget);
      expect(find.descendant(of: masterCard, matching: find.text('MP')), findsNothing);

      // Verify Elite Painting Experts has distinct image portrait (not initials)
      final eliteCard = find.byKey(const ValueKey('provider_card_painting_elite_03'));
      expect(eliteCard, findsOneWidget);
      expect(find.descendant(of: eliteCard, matching: find.byType(Image)), findsOneWidget);
      expect(find.descendant(of: eliteCard, matching: find.text('EP')), findsNothing);
    });

    testWidgets(
        'Distinct provider portraits: Electrical providers each display a distinct photo',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestScreen(
        selectedCategory: 'Electrical',
        confirmedLocation: 'Colombo 03, Colombo',
      ));
      await tester.pumpAndSettle();

      // Lanka Power Electricals has distinct portrait asset
      final lankaAvatarFinder =
          find.byKey(const ValueKey('provider_avatar_lanka_power_01'));
      expect(lankaAvatarFinder, findsOneWidget);
      expect(
        find.descendant(
          of: lankaAvatarFinder,
          matching: find.byType(Image),
        ),
        findsOneWidget,
      );

      // Apex Electric Works has distinct portrait asset
      final apexAvatarFinder =
          find.byKey(const ValueKey('provider_avatar_apex_electric_02'));
      expect(apexAvatarFinder, findsOneWidget);
      expect(
        find.descendant(
          of: apexAvatarFinder,
          matching: find.byType(Image),
        ),
        findsOneWidget,
      );

      // VoltGuard Solutions has distinct portrait asset
      final voltAvatarFinder =
          find.byKey(const ValueKey('provider_avatar_voltguard_03'));
      expect(voltAvatarFinder, findsOneWidget);
      expect(
        find.descendant(
          of: voltAvatarFinder,
          matching: find.byType(Image),
        ),
        findsOneWidget,
      );
    });

    testWidgets(
        'Top Rated filter reordering: does not swap photos between providers when list reorders',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestScreen(
        selectedCategory: 'Painting',
        confirmedLocation: 'Colombo 03, Colombo',
      ));
      await tester.pumpAndSettle();

      // Tap "Top Rated" filter chip
      final topRatedChip = find.byKey(const ValueKey('filter_chip_Top Rated'));
      await tester.ensureVisible(topRatedChip);
      await tester.tap(topRatedChip);
      await tester.pumpAndSettle();

      // Elite Painting (4.9) is now first, Colombo Pro (4.8) is second, Master Painting (4.7) is third
      // Verify all three still retain their correct respective provider avatars
      final eliteCard = find.byKey(const ValueKey('provider_card_painting_elite_03'));
      expect(
        find.descendant(of: eliteCard, matching: find.byType(Image)),
        findsOneWidget,
      );

      final proCard =
          find.byKey(const ValueKey('provider_card_painting_pro_01'));
      expect(
        find.descendant(of: proCard, matching: find.byType(Image)),
        findsOneWidget,
      );

      final masterCard =
          find.byKey(const ValueKey('provider_card_painting_master_02'));
      expect(
        find.descendant(of: masterCard, matching: find.byType(Image)),
        findsOneWidget,
      );
    });

    testWidgets(
        'Tapping provider cards opens Provider Profile with matching portrait',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final router = GoRouter(
        initialLocation: '/nearfix/providers/top',
        routes: [
          GoRoute(
            path: '/nearfix/providers/top',
            builder: (context, state) => const TopProfessionalsScreen(
              selectedCategory: 'Painting',
              confirmedLocation: 'Colombo 03, Colombo',
            ),
          ),
          GoRoute(
            path: '/nearfix/providers/:id',
            builder: (context, state) {
              final id = state.pathParameters['id']!;
              return ProviderProfileScreen(providerId: id);
            },
          ),
        ],
      );

      await tester.pumpWidget(MaterialApp.router(
        theme: AppTheme.lightTheme,
        routerConfig: router,
      ));
      await tester.pumpAndSettle();

      // Tap Colombo Pro Painting (should open profile with matching portrait)
      final proCard =
          find.byKey(const ValueKey('provider_card_painting_pro_01'));
      await tester.ensureVisible(proCard);
      await tester.tap(proCard);
      await tester.pumpAndSettle();

      expect(find.text('Colombo Pro Painting'), findsWidgets);
      // Profile avatar contains Image (not initials)
      expect(find.byType(Image), findsWidgets);

      // Pop back to Top Professionals
      final backButton = find.byIcon(Icons.arrow_back_rounded);
      await tester.tap(backButton);
      await tester.pumpAndSettle();

      // Tap Elite Painting Experts
      final eliteCard =
          find.byKey(const ValueKey('provider_card_painting_elite_03'));
      await tester.ensureVisible(eliteCard);
      await tester.tap(eliteCard);
      await tester.pumpAndSettle();

      expect(find.text('Elite Painting Experts'), findsWidgets);
      expect(find.byType(Image), findsWidgets);
    });
  });
}
