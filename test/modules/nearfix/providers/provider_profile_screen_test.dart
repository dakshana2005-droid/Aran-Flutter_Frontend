import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:aran/app/theme/app_theme.dart';
import 'package:aran/modules/nearfix/feedback/screens/customer_reviews_screen.dart';
import 'package:aran/modules/nearfix/providers/screens/provider_profile_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  String? mockClipboardText;

  setUp(() {
    mockClipboardText = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (MethodCall methodCall) async {
      if (methodCall.method == 'Clipboard.setData') {
        mockClipboardText =
            (methodCall.arguments as Map<dynamic, dynamic>)['text'] as String?;
        return null;
      }
      if (methodCall.method == 'Clipboard.getData') {
        return <String, dynamic>{'text': mockClipboardText};
      }
      return null;
    });
  });

  Widget buildTestProfileScreen({String providerId = 'ravi_ac_01'}) {
    final router = GoRouter(
      initialLocation: '/nearfix/providers/$providerId',
      routes: [
        GoRoute(
          path: '/nearfix/providers/:id',
          builder: (context, state) {
            final id = state.pathParameters['id'] ?? providerId;
            return ProviderProfileScreen(providerId: id);
          },
        ),
        GoRoute(
          path: '/nearfix/providers/:id/reviews',
          builder: (context, state) {
            final id = state.pathParameters['id'] ?? providerId;
            return CustomerReviewsScreen(providerId: id);
          },
        ),
        GoRoute(
          path: '/nearfix/services/details',
          builder: (context, state) {
            return const Scaffold(body: Text('Mock Service Details Screen'));
          },
        ),
      ],
    );

    return MaterialApp.router(
      theme: AppTheme.lightTheme,
      routerConfig: router,
    );
  }

  group('NearFix Provider Profile (Screen 5) UI & Interaction Tests', () {
    testWidgets('Renders all Image 1 visual elements accurately for Ravi AC Service',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestProfileScreen(providerId: 'ravi_ac_01'));
      await tester.pumpAndSettle();

      // 1. Top Bar: Back button, Centred Title, Share button
      expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
      expect(find.text('Provider Profile'), findsOneWidget);
      expect(find.byKey(const ValueKey('share_profile_button')), findsOneWidget);

      // 2. Profile Card: Name, Rating, Reviews, Badges
      expect(find.text('Ravi AC Service'), findsOneWidget);
      expect(find.text('4.8'), findsOneWidget);
      expect(find.text('(124 reviews)'), findsOneWidget);
      expect(find.text('Verified Pro'), findsOneWidget);
      expect(find.text('1.2 km away'), findsOneWidget);

      // 3. Stats Row
      expect(find.text('500+'), findsOneWidget);
      expect(find.text('Completed Jobs'), findsOneWidget);
      expect(find.text('4+ Yrs'), findsOneWidget);
      expect(find.text('Experience'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);
      expect(find.text('Positive Reviews'), findsOneWidget);

      // 4. About Card
      expect(find.text('About'), findsOneWidget);
      expect(
        find.textContaining('Professional AC servicing and repairs with over four years of experience.'),
        findsOneWidget,
      );

      // 5. Services Tiles
      expect(find.text('Select Services'), findsOneWidget);
      expect(find.text('AC Repair'), findsOneWidget);
      expect(find.text('Dust Cleaning'), findsOneWidget);
      expect(find.text('AC Installation'), findsOneWidget);
      expect(find.text('AMC Service'), findsOneWidget);
      expect(find.text('AC Uninstallation'), findsOneWidget);
      expect(find.text('Others'), findsOneWidget);

      // 6. Service Area Row
      expect(find.text('Service Area'), findsOneWidget);
      expect(
        find.textContaining('Kollupitiya, Bambalapitiya, Cinnamon Gardens and n...'),
        findsOneWidget,
      );

      // 7. Customer Reviews Section with Preview Card
      expect(find.text('Customer Reviews'), findsOneWidget);
      expect(find.byKey(const ValueKey('see_all_reviews_button')), findsOneWidget);
      expect(find.text('Suresh K.'), findsOneWidget);
      expect(find.text('Verified Customer • 2 days ago'), findsOneWidget);
      expect(
        find.textContaining('Very professional and fixed my AC quickly.'),
        findsOneWidget,
      );

      // 8. Bottom Action Bar: Call and Request Service
      expect(find.byKey(const ValueKey('call_provider_button')), findsOneWidget);
      expect(find.byKey(const ValueKey('request_service_button')), findsOneWidget);
      expect(find.text('Call'), findsOneWidget);
      expect(find.text('Request Service'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    testWidgets('Share button opens modal sheet, and Cancel closes sheet without copying',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // Clear clipboard before test
      await Clipboard.setData(const ClipboardData(text: 'initial_clipboard'));

      await tester.pumpWidget(buildTestProfileScreen(providerId: 'ravi_ac_01'));
      await tester.pumpAndSettle();

      // Tap Share button
      final shareButton = find.byKey(const ValueKey('share_profile_button'));
      await tester.tap(shareButton);
      await tester.pumpAndSettle();

      // Verify bottom sheet is displayed
      expect(find.byKey(const ValueKey('share_provider_sheet')), findsOneWidget);
      expect(find.text('Share provider'), findsOneWidget);
      expect(find.byKey(const ValueKey('share_provider_name')), findsOneWidget);
      expect(find.byKey(const ValueKey('share_provider_services')), findsOneWidget);

      // Provider details in the sheet
      expect(find.descendant(
        of: find.byKey(const ValueKey('share_provider_sheet')),
        matching: find.text('Ravi AC Service'),
      ), findsOneWidget);
      expect(find.descendant(
        of: find.byKey(const ValueKey('share_provider_sheet')),
        matching: find.textContaining('AC Repair • Dust Cleaning • AC Installation'),
      ), findsOneWidget);

      // Tap Cancel button
      final cancelButton = find.byKey(const ValueKey('cancel_share_button'));
      await tester.tap(cancelButton);
      await tester.pumpAndSettle();

      // Sheet should be dismissed
      expect(find.byKey(const ValueKey('share_provider_sheet')), findsNothing);

      // Clipboard should NOT have changed
      final clipboardData = await Clipboard.getData(Clipboard.kTextPlain);
      expect(clipboardData?.text, equals('initial_clipboard'));

      // SnackBar should not be present
      expect(find.text('Provider details copied'), findsNothing);
    });

    testWidgets('Share button -> Copy provider details copies name and services, closes sheet and shows snackbar',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestProfileScreen(providerId: 'ravi_ac_01'));
      await tester.pumpAndSettle();

      // Tap Share button
      final shareButton = find.byKey(const ValueKey('share_profile_button'));
      await tester.tap(shareButton);
      await tester.pumpAndSettle();

      // Tap Copy provider details button
      final copyButton = find.byKey(const ValueKey('copy_provider_details_button'));
      await tester.tap(copyButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      // Sheet is dismissed
      expect(find.byKey(const ValueKey('share_provider_sheet')), findsNothing);

      // SnackBar is shown on profile
      expect(find.text('Provider details copied'), findsOneWidget);

      // Verify copied clipboard content
      final clipboardData = await Clipboard.getData(Clipboard.kTextPlain);
      expect(clipboardData?.text, contains('Ravi AC Service'));
      expect(clipboardData?.text, contains('AC Repair • Dust Cleaning • AC Installation'));
      // Ensure no localhost link or private data
      expect(clipboardData?.text, isNot(contains('localhost')));
      expect(clipboardData?.text, isNot(contains('+94')));

      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('Share modal uses dynamic provider details for Lanka Power Electricals, not hardcoded Ravi',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestProfileScreen(providerId: 'lanka_power_01'));
      await tester.pumpAndSettle();

      expect(find.text('Lanka Power Electricals'), findsOneWidget);

      // Tap Share button
      final shareButton = find.byKey(const ValueKey('share_profile_button'));
      await tester.tap(shareButton);
      await tester.pumpAndSettle();

      // Verify Lanka Power details in sheet, NOT Ravi
      expect(find.descendant(
        of: find.byKey(const ValueKey('share_provider_sheet')),
        matching: find.text('Lanka Power Electricals'),
      ), findsOneWidget);
      expect(find.descendant(
        of: find.byKey(const ValueKey('share_provider_sheet')),
        matching: find.textContaining('Wiring Repair • Lighting Setup • Circuit Breaker'),
      ), findsOneWidget);
      expect(find.text('Ravi AC Service'), findsNothing);

      // Tap Copy
      final copyButton = find.byKey(const ValueKey('copy_provider_details_button'));
      await tester.tap(copyButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      // Verify clipboard has Lanka Power details
      final clipboardData = await Clipboard.getData(Clipboard.kTextPlain);
      expect(clipboardData?.text, contains('Lanka Power Electricals'));
      expect(clipboardData?.text, contains('Wiring Repair • Lighting Setup'));
      expect(clipboardData?.text, isNot(contains('Ravi AC Service')));

      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('Navigation: See All pushes CustomerReviewsScreen, Back pops back to Profile',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestProfileScreen(providerId: 'ravi_ac_01'));
      await tester.pumpAndSettle();

      // Tap "See All" in Customer Reviews section
      final seeAllButton = find.byKey(const ValueKey('see_all_reviews_button'));
      await tester.ensureVisible(seeAllButton);
      await tester.tap(seeAllButton);
      await tester.pumpAndSettle();

      // Now on Customer Reviews screen
      expect(find.text('Customer Reviews'), findsWidgets);
      expect(find.text('Sample reviews (3)'), findsOneWidget);
      expect(find.text('Suresh K.'), findsOneWidget);
      expect(find.text('Nuwan P.'), findsOneWidget);
      expect(find.text('Dilshan M.'), findsOneWidget);

      // Tap Back button on Customer Reviews
      final backButton = find.byIcon(Icons.arrow_back_rounded);
      await tester.tap(backButton);
      await tester.pumpAndSettle();

      // Back on Provider Profile screen
      expect(find.text('Provider Profile'), findsOneWidget);
      expect(find.text('Ravi AC Service'), findsOneWidget);
      expect(find.text('Completed Jobs'), findsOneWidget);
    });

    testWidgets('Tapping Service Area row opens Service Areas modal sheet, Done closes it',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestProfileScreen(providerId: 'ravi_ac_01'));
      await tester.pumpAndSettle();

      // Tap Service Area row
      final serviceAreaRow = find.byKey(const ValueKey('service_area_row_button'));
      await tester.ensureVisible(serviceAreaRow);
      await tester.tap(serviceAreaRow);
      await tester.pumpAndSettle();

      // Verify bottom sheet is displayed
      expect(find.byKey(const ValueKey('service_areas_sheet')), findsOneWidget);
      expect(find.text('Service Areas'), findsOneWidget);
      expect(find.text('Ravi AC Service'), findsWidgets);

      // Verify each declared area is shown on its own line
      expect(find.text('Kollupitiya'), findsOneWidget);
      expect(find.text('Bambalapitiya'), findsOneWidget);
      expect(find.text('Cinnamon Gardens'), findsOneWidget);
      expect(find.text('Havelock Town'), findsOneWidget);
      expect(find.text('Wellawatte'), findsOneWidget);
      expect(find.text('Colombo 03'), findsOneWidget);
      expect(find.text('Colombo 07'), findsOneWidget);

      // Tap Done button
      final doneButton = find.byKey(const ValueKey('service_areas_done_button'));
      await tester.tap(doneButton);
      await tester.pumpAndSettle();

      // Sheet is closed
      expect(find.byKey(const ValueKey('service_areas_sheet')), findsNothing);
      expect(find.text('Provider Profile'), findsOneWidget);
    });

    testWidgets('Second provider (Lanka Power Electricals) shows their own service areas in modal sheet',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestProfileScreen(providerId: 'lanka_power_01'));
      await tester.pumpAndSettle();

      // Tap Service Area row
      final serviceAreaRow = find.byKey(const ValueKey('service_area_row_button'));
      await tester.ensureVisible(serviceAreaRow);
      await tester.tap(serviceAreaRow);
      await tester.pumpAndSettle();

      // Verify Lanka Power's areas in sheet
      expect(find.byKey(const ValueKey('service_areas_sheet')), findsOneWidget);
      expect(find.text('Lanka Power Electricals'), findsWidgets);
      expect(find.text('Fort'), findsOneWidget);
      expect(find.text('Pettah'), findsOneWidget);
      expect(find.text('Slave Island'), findsOneWidget);

      // Ravi's exclusive areas must NOT be shown
      expect(find.text('Bambalapitiya'), findsNothing);
      expect(find.text('Cinnamon Gardens'), findsNothing);
    });

    testWidgets('Provider with no declared service areas shows "Service areas not available."',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestProfileScreen(providerId: 'new_tech_09'));
      await tester.pumpAndSettle();

      // Tap Service Area row
      final serviceAreaRow = find.byKey(const ValueKey('service_area_row_button'));
      await tester.ensureVisible(serviceAreaRow);
      await tester.tap(serviceAreaRow);
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('service_areas_sheet')), findsOneWidget);
      expect(find.text('Service areas not available.'), findsOneWidget);
    });

    testWidgets('Service chips toggle multi-selection and highlight with amber background',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestProfileScreen(providerId: 'lanka_power_01'));
      await tester.pumpAndSettle();

      final wiringTile = find.byKey(const ValueKey('service_tile_Wiring Repair'));
      final lightingTile = find.byKey(const ValueKey('service_tile_Lighting Setup'));

      await tester.ensureVisible(wiringTile);

      // Initially no checkmarks on service tiles
      // (1 checkmark exists for Verified Pro badge in header)
      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);

      // Select Wiring Repair
      await tester.tap(wiringTile);
      await tester.pumpAndSettle();

      // Now 2 checkmarks (Verified Pro + Wiring Repair)
      expect(find.byIcon(Icons.check_circle_rounded), findsNWidgets(2));

      // Select Lighting Setup
      await tester.tap(lightingTile);
      await tester.pumpAndSettle();

      // Now 3 checkmarks (Verified Pro + Wiring Repair + Lighting Setup)
      expect(find.byIcon(Icons.check_circle_rounded), findsNWidgets(3));

      // Tap Wiring Repair again to deselect
      await tester.tap(wiringTile);
      await tester.pumpAndSettle();

      // Now back to 2 checkmarks (Verified Pro + Lighting Setup)
      expect(find.byIcon(Icons.check_circle_rounded), findsNWidgets(2));
    });

    testWidgets('Request Service without any service selected shows validation message',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412 * 2.5, 892 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestProfileScreen(providerId: 'lanka_power_01'));
      await tester.pumpAndSettle();

      // Tap Request Service without selecting any service
      final requestButton = find.byKey(const ValueKey('request_service_button'));
      await tester.tap(requestButton);
      await tester.pump();

      // Validation snackbar should appear
      expect(find.text('Please select at least one service.'), findsOneWidget);
    });
  });
}
