import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aran/app/app.dart';
import 'package:aran/app/routes/app_router.dart';
import 'package:aran/core/security/auth_session_service.dart';
import 'package:aran/core/security/role_permission_service.dart';
import 'package:aran/core/storage/secure_storage_service.dart';
import 'package:aran/modules/aran/authentication/models/auth_models.dart';
import 'package:aran/modules/aran/onboarding/screens/welcome_screen.dart';
import 'package:aran/modules/aran/home/screens/aran_home_screen.dart';
import 'package:aran/modules/nearfix/bookings/screens/my_bookings_screen.dart';
import 'package:aran/modules/nearfix/bookings/screens/customer_booking_chat_screen.dart';
import 'package:aran/modules/nearfix/bookings/screens/customer_chats_screen.dart';
import 'package:aran/modules/nearfix/home/screens/nearfix_home_screen.dart';
import 'package:aran/modules/nearfix/home/screens/customer_language_settings_screen.dart';
import 'package:aran/modules/nearfix/home/screens/customer_account_screen.dart';
import 'package:aran/modules/nearfix/home/screens/customer_saved_addresses_screen.dart';
import 'package:aran/modules/nearfix/home/widgets/hero_service_banner.dart';
import 'package:aran/modules/nearfix/home/widgets/home_header.dart';
import 'package:aran/modules/nearfix/home/widgets/choose_location_sheet.dart';
import 'package:aran/modules/nearfix/home/widgets/location_and_search_bar.dart';
import 'package:aran/modules/nearfix/home/widgets/nearfix_bottom_nav_bar.dart';
import 'package:aran/modules/nearfix/home/widgets/service_grid_card.dart';
import 'package:aran/modules/nearfix/notifications/screens/customer_notifications_screen.dart';
import 'package:aran/modules/nearfix/notifications/models/customer_notification.dart';
import 'package:aran/modules/nearfix/notifications/repositories/customer_notification_repository.dart';
import 'package:aran/modules/nearfix/providers/screens/provider_profile_screen.dart';
import 'package:aran/modules/nearfix/service_discovery/screens/choose_service_screen.dart';
import 'package:aran/modules/nearfix/service_discovery/screens/set_location_screen.dart';
import 'package:aran/modules/nearfix/service_discovery/screens/top_professionals_screen.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  AuthSessionService authenticatedCustomerSession() => AuthSessionService(
    secureStorage: SecureStorageService(isWebOverride: true),
    initialState: const AuthSessionState(
      status: AuthStatus.authenticated,
      userId: 'test-user',
      roles: [AranRoles.normalUser],
    ),
  );

  Widget buildTestApp() {
    return ProviderScope(
      child: AranApp(
        routerConfig: createRouter(
          initialLocation: '/nearfix/home',
          authSessionService: authenticatedCustomerSession(),
        ),
      ),
    );
  }

  Widget buildDebugPreviewTestApp() {
    return ProviderScope(
      child: AranApp(
        routerConfig: createRouter(
          initialLocation: AppRoutes.nearfixHomePreview,
          authSessionService: authenticatedCustomerSession(),
        ),
      ),
    );
  }

  Future<void> revealInList(
    WidgetTester tester,
    Finder item,
    Finder panel,
  ) async {
    final scrollable = find.descendant(
      of: panel,
      matching: find.byWidgetPredicate(
        (widget) => widget is Scrollable && widget.axisDirection == AxisDirection.down,
      ),
    );
    await tester.scrollUntilVisible(item, 100, scrollable: scrollable);
    await tester.pumpAndSettle();
  }

  final locationSheet = find.byType(ChooseLocationSheet);
  final drawer = find.byKey(const ValueKey('customer_navigation_drawer'));

  group('NearFix Home (Screen 1) UI & Layout Tests', () {
    testWidgets('Renders all Screen 1 elements in standard Android viewport', (
      WidgetTester tester,
    ) async {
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
        find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image is AssetImage &&
              (widget.image as AssetImage).assetName ==
                  'assets/images/nearfix/technician_cutout.png',
        ),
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

    testWidgets(
      'Renders properly on a narrow phone viewport without clipping',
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
      },
    );

    testWidgets('Web viewport: Content constrained to centered mobile frame', (
      WidgetTester tester,
    ) async {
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
              widget is ConstrainedBox && widget.constraints.maxWidth == 430,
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
      },
    );

    testWidgets(
      'Navigation: AC Repair card opens Your Location directly with category',
      (WidgetTester tester) async {
        await tester.pumpWidget(buildTestApp());
        await tester.pumpAndSettle();

        // Scroll into view and tap AC Repair card
        final acRepairCard = find.byKey(
          const ValueKey('browse_service_ac_repair'),
        );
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
      },
    );

    testWidgets(
      'debug preview opens existing customer screens from Home and bottom navigation',
      (WidgetTester tester) async {
        final router = createRouter(
          initialLocation: AppRoutes.nearfixHomePreview,
          authSessionService: authenticatedCustomerSession(),
        );
        await tester.pumpWidget(
          ProviderScope(child: AranApp(routerConfig: router)),
        );
        await tester.pumpAndSettle();

        expect(find.byType(NearfixHomeScreen), findsOneWidget);
        expect(
          find.byKey(const Key('nearfix_debug_preview_banner')),
          findsOneWidget,
        );

        await tester.tap(find.text('Book a Service'));
        await tester.pumpAndSettle();
        expect(find.byType(ChooseServiceScreen), findsOneWidget);
        router.pop();
        await tester.pumpAndSettle();

        final acRepairCard = find.byKey(
          const ValueKey('browse_service_ac_repair'),
        );
        await tester.ensureVisible(acRepairCard);
        await tester.tap(acRepairCard);
        await tester.pumpAndSettle();
        expect(find.byType(SetLocationScreen), findsOneWidget);
        await tester.tap(
          find.byKey(const ValueKey('set_location_next_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(TopProfessionalsScreen), findsOneWidget);
        router.pop();
        await tester.pumpAndSettle();
        router.pop();
        await tester.pumpAndSettle();

        final homeLocation = find.byKey(const ValueKey('home_location_text'));
        await tester.ensureVisible(homeLocation);
        await tester.tap(homeLocation);
        await tester.pumpAndSettle();
        expect(locationSheet, findsOneWidget);

        final mapAction = find.byKey(const ValueKey('select_location_on_map'));
        await revealInList(tester, mapAction, locationSheet);
        await tester.tap(mapAction);
        await tester.pumpAndSettle();
        expect(find.byType(SetLocationScreen), findsOneWidget);
        await tester.enterText(
          find.byKey(const ValueKey('set_location_search_field')),
          'Jaffna',
        );
        await tester.tap(
          find.byKey(const ValueKey('set_location_next_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('confirm_location_button')));
        await tester.pumpAndSettle();
        expect(find.text('Jaffna, Colombo'), findsOneWidget);

        final search = find.byKey(const ValueKey('home_service_search_field'));
        await tester.enterText(search, 'Electrical');
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('home_search_service_electrical')));
        await tester.pumpAndSettle();
        expect(find.byType(ChooseServiceScreen), findsOneWidget);
        router.pop();
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Notifications'));
        await tester.pumpAndSettle();
        expect(find.byType(CustomerNotificationsScreen), findsOneWidget);
        expect(find.byKey(const Key('filter_messages')), findsOneWidget);
        router.pop();
        await tester.pumpAndSettle();

        await tester.tap(find.text('Services'));
        await tester.pumpAndSettle();
        expect(find.byType(ChooseServiceScreen), findsOneWidget);
        router.pop();
        await tester.pumpAndSettle();

        await tester.tap(find.text('Bookings'));
        await tester.pumpAndSettle();
        expect(find.byType(MyBookingsScreen), findsOneWidget);
        router.pop();
        await tester.pumpAndSettle();

        await tester.tap(find.text('Chat'));
        await tester.pumpAndSettle();
        expect(find.byType(CustomerChatsScreen), findsOneWidget);
      },
    );

    testWidgets('location text and arrow both open the location sheet', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(buildDebugPreviewTestApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('home_location_text')));
      await tester.pumpAndSettle();
      expect(find.text('Choose Location'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('close_location_sheet')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('home_location_arrow')));
      await tester.pumpAndSettle();
      expect(find.text('Choose Location'), findsOneWidget);
    });

    testWidgets('search filters local demo locations', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(buildDebugPreviewTestApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home_location_text')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('location_search_field')),
        'Kandy',
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('location_option_kandy')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('location_option_home')), findsNothing);
      expect(find.byKey(const ValueKey('location_option_work')), findsNothing);
    });

    testWidgets(
      'confirm updates Home and selected address persists on reopen',
      (WidgetTester tester) async {
        await tester.pumpWidget(buildDebugPreviewTestApp());
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('home_location_text')));
        await tester.pumpAndSettle();

        final work = find.byKey(const ValueKey('location_option_work'));
        await revealInList(tester, work, locationSheet);
        await tester.tap(work);
        await tester.pumpAndSettle();
        await revealInList(
          tester,
          find.byKey(const ValueKey('location_option_work')),
          locationSheet,
        );
        expect(
          find.byKey(const ValueKey('location_selected_work')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const ValueKey('confirm_location_button')));
        await tester.pumpAndSettle();

        expect(find.text('Colombo 03, Sri Lanka'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('home_location_arrow')));
        await tester.pumpAndSettle();
        await revealInList(
          tester,
          find.byKey(const ValueKey('location_option_work')),
          locationSheet,
        );
        expect(
          find.byKey(const ValueKey('location_selected_work')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const ValueKey('close_location_sheet')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Book a Service'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        expect(find.byType(SetLocationScreen), findsOneWidget);
        final locationField = tester.widget<TextField>(
          find.byKey(const ValueKey('set_location_search_field')),
        );
        expect(locationField.controller?.text, 'Colombo 03');
      },
    );

    testWidgets(
      'cancelling a staged address keeps the confirmed Home address',
      (WidgetTester tester) async {
        await tester.pumpWidget(buildDebugPreviewTestApp());
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('home_location_text')));
        await tester.pumpAndSettle();

        final work = find.byKey(const ValueKey('location_option_work'));
        await revealInList(tester, work, locationSheet);
        await tester.tap(work);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('close_location_sheet')));
        await tester.pumpAndSettle();

        expect(find.text('Colombo 07, Sri Lanka'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('home_location_text')));
        await tester.pumpAndSettle();
        await revealInList(
          tester,
          find.byKey(const ValueKey('location_option_home')),
          locationSheet,
        );
        expect(
          find.byKey(const ValueKey('location_selected_home')),
          findsOneWidget,
        );
      },
    );

    testWidgets('map selection returns to the sheet and confirms on Home', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(buildDebugPreviewTestApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home_location_text')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('select_location_on_map')));
      await tester.pumpAndSettle();
      expect(find.text('Your Location'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('set_location_search_field')),
        'Jaffna',
      );
      await tester.tap(find.byKey(const ValueKey('set_location_next_button')));
      await tester.pumpAndSettle();
      expect(find.text('Choose Location'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('confirm_location_button')));
      await tester.pumpAndSettle();
      expect(find.text('Jaffna, Colombo'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('home_location_arrow')));
      await tester.pumpAndSettle();
      await revealInList(
        tester,
        find.byKey(const ValueKey('location_option_confirmed-location')),
        locationSheet,
      );
      expect(
        find.byKey(const ValueKey('location_selected_confirmed-location')),
        findsOneWidget,
      );
    });

    testWidgets('denied GPS permission leaves saved selection available', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () {
                  showModalBottomSheet<String>(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => ChooseLocationSheet(
                      initialLocation: 'Colombo 07, Sri Lanka',
                      onOpenLocationPicker: (_) async => null,
                      currentLocationResolver: () async {
                        throw StateError('location permission denied');
                      },
                    ),
                  );
                },
                child: const Text('Open location selector'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open location selector'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('use_current_location')));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Location permission was denied'),
        findsOneWidget,
      );
      await revealInList(
        tester,
        find.byKey(const ValueKey('location_option_home')),
        locationSheet,
      );
      expect(
        find.byKey(const ValueKey('location_selected_home')),
        findsOneWidget,
      );
    });

    testWidgets('location sheet has no overflow on a compact phone', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildDebugPreviewTestApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home_location_text')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('confirm_location_button')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'search field dynamically matches partial and mixed-case terms',
      (WidgetTester tester) async {
        await tester.pumpWidget(buildDebugPreviewTestApp());
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('home_service_search_field')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Popular Services'), findsOneWidget);
        await tester.enterText(
          find.byKey(const ValueKey('home_service_search_field')),
          'eLeC',
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('home_search_service_electrical')),
          findsOneWidget,
        );

        await tester.enterText(
          find.byKey(const ValueKey('home_service_search_field')),
          'aC',
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('home_search_service_ac_repair')),
          findsOneWidget,
        );

        await tester.enterText(
          find.byKey(const ValueKey('home_service_search_field')),
          'Ravi',
        );
        await tester.pumpAndSettle();
        expect(find.text('Ravi AC Service'), findsOneWidget);
      },
    );

    testWidgets('search shows no-match state and clear restores suggestions', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(buildDebugPreviewTestApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home_service_search_field')));
      await tester.enterText(
        find.byKey(const ValueKey('home_service_search_field')),
        'zzqv-not-a-service',
      );
      await tester.pumpAndSettle();

      expect(find.text('No matching services found'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('home_search_clear_button')));
      await tester.pumpAndSettle();
      expect(find.text('No matching services found'), findsNothing);
      expect(find.text('Popular Services'), findsOneWidget);
    });

    testWidgets('search results open existing service and provider screens', (
      WidgetTester tester,
    ) async {
      final router = createRouter(
        initialLocation: AppRoutes.nearfixHomePreview,
        authSessionService: authenticatedCustomerSession(),
      );
      await tester.pumpWidget(
        ProviderScope(child: AranApp(routerConfig: router)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('home_service_search_field')));
      await tester.enterText(
        find.byKey(const ValueKey('home_service_search_field')),
        'elect',
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('home_search_service_electrical')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ChooseServiceScreen), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('home_service_search_field')));
      await tester.enterText(
        find.byKey(const ValueKey('home_service_search_field')),
        'Ravi',
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('home_search_provider_ravi_ac_01')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ProviderProfileScreen), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('home_service_search_field')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('recent_search_ravi')), findsOneWidget);
    });

    testWidgets('provider results respect declared service areas', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(buildDebugPreviewTestApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home_service_search_field')));
      await tester.enterText(
        find.byKey(const ValueKey('home_service_search_field')),
        'Kamal',
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('home_search_provider_kamal_plumb_01')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('home_location_text')));
      await tester.pumpAndSettle();
      final work = find.byKey(const ValueKey('location_option_work'));
      await revealInList(tester, work, locationSheet);
      await tester.tap(work);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('confirm_location_button')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('home_search_provider_kamal_plumb_01')),
        findsNothing,
      );
      expect(find.text('No matching services found'), findsOneWidget);
    });

    testWidgets('search results fit a compact phone viewport', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildDebugPreviewTestApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home_service_search_field')));
      await tester.enterText(
        find.byKey(const ValueKey('home_service_search_field')),
        'Electrical',
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('home_search_service_electrical')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('hamburger opens drawer and close button dismisses it', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(buildDebugPreviewTestApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('home_menu_button')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('customer_navigation_drawer')),
        findsOneWidget,
      );
      expect(find.text('Stefani'), findsOneWidget);
      expect(find.text('NearFix Customer Account'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('customer_drawer_item_home')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('customer_drawer_view_profile')),
        findsOneWidget,
      );

      final selectedMaterial = tester.widget<Material>(
        find
            .ancestor(
              of: find.byKey(const ValueKey('customer_drawer_item_home')),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(selectedMaterial.color, const Color(0xFFFFF1E7));

      await tester.tap(find.byKey(const ValueKey('customer_drawer_close')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('customer_navigation_drawer')),
        findsNothing,
      );
    });

    testWidgets('drawer closes on outside tap and system back', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(buildDebugPreviewTestApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home_menu_button')));
      await tester.pumpAndSettle();

      final scaffoldSize = tester.getSize(find.byType(Scaffold).first);
      await tester.tapAt(
        Offset(scaffoldSize.width - 4, scaffoldSize.height / 2),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('customer_navigation_drawer')),
        findsNothing,
      );

      await tester.tap(find.byKey(const ValueKey('home_menu_button')));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('customer_navigation_drawer')),
        findsNothing,
      );
    });

    testWidgets('drawer navigates to existing customer screens', (
      WidgetTester tester,
    ) async {
      final notifications = CustomerNotificationRepository.instance;
      notifications.resetDemoState();
      addTearDown(notifications.resetDemoState);
      final router = createRouter(
        initialLocation: AppRoutes.nearfixHomePreview,
        authSessionService: authenticatedCustomerSession(),
      );
      await tester.pumpWidget(
        ProviderScope(child: AranApp(routerConfig: router)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('home_menu_button')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('customer_drawer_item_browseServices')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ChooseServiceScreen), findsOneWidget);
      expect(
        find.byKey(const ValueKey('customer_navigation_drawer')),
        findsNothing,
      );
      router.pop();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('home_menu_button')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('customer_drawer_item_myBookings')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(MyBookingsScreen), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('home_menu_button')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('customer_drawer_item_messages')),
      );
      await tester.pumpAndSettle();
      final screen = find.byType(CustomerNotificationsScreen);
      expect(screen, findsOneWidget);
      expect(
        tester.widget<CustomerNotificationsScreen>(screen).initialFilter,
        NotificationFilter.messages,
      );
      expect(find.text('Booking Confirmed'), findsNothing);
      expect(find.byType(CustomerBookingChatScreen), findsNothing);
      expect(drawer, findsNothing);
      expect(find.byKey(const ValueKey('filter_messages')).hitTestable(), findsOneWidget);
      await tester.tap(find.text('Mark All Read'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(NearfixHomeScreen), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('home_menu_button')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('customer_drawer_item_notifications')),
      );
      await tester.pumpAndSettle();
      expect(screen, findsOneWidget);
      expect(
        tester.widget<CustomerNotificationsScreen>(screen).initialFilter,
        NotificationFilter.all,
      );
      expect(find.text('Booking Confirmed'), findsOneWidget);
      expect(find.text('All caught up!'), findsOneWidget);
      expect(notifications.unreadCount, 0);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(NearfixHomeScreen), findsOneWidget);
    });

    testWidgets(
      'drawer and My Account share saved addresses and return to their caller',
      (WidgetTester tester) async {
        await tester.pumpWidget(buildDebugPreviewTestApp());
        await tester.pumpAndSettle();

        final addresses = find.byType(CustomerSavedAddressesScreen);
        final back = find.byTooltip('Back');
        Future<void> openDrawerAddresses() async {
          await tester.tap(find.byKey(const ValueKey('home_menu_button')));
          await tester.pumpAndSettle();
          final saved = find.byKey(
            const ValueKey('customer_drawer_item_savedAddresses'),
          );
          await revealInList(tester, saved, drawer);
          await tester.tap(saved);
          await tester.pumpAndSettle();
          expect(addresses, findsOneWidget);
          expect(drawer, findsNothing);
          expect(find.byType(ChooseLocationSheet), findsNothing);
        }

        Future<void> renameWork(String label) async {
          final edit = find.byKey(const ValueKey('edit_address_sample-work'));
          await tester.ensureVisible(edit);
          await tester.pumpAndSettle();
          await tester.tap(edit);
          await tester.pumpAndSettle();
          await tester.enterText(find.byKey(const ValueKey('address_label')), label);
          final save = find.byKey(const ValueKey('save_address'));
          await tester.ensureVisible(save);
          await tester.pumpAndSettle();
          await tester.tap(save);
          await tester.pumpAndSettle();
          expect(find.text(label), findsOneWidget);
        }

        await openDrawerAddresses();
        await renameWork('Office');
        await tester.tap(back);
        await tester.pumpAndSettle();
        expect(find.byType(NearfixHomeScreen), findsOneWidget);

        // Let the shared save confirmation clear the bottom navigation.
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Profile'));
        await tester.pumpAndSettle();
        final accountAddresses = find.byKey(
          const ValueKey('customer_account_saved_addresses'),
        );
        await tester.ensureVisible(accountAddresses);
        await tester.pumpAndSettle();
        await tester.tap(accountAddresses);
        await tester.pumpAndSettle();
        expect(addresses, findsOneWidget);
        expect(find.text('Office'), findsOneWidget);
        await renameWork('New Office');
        await tester.tap(back);
        await tester.pumpAndSettle();
        expect(find.byType(CustomerAccountScreen), findsOneWidget);
        await tester.tap(back);
        await tester.pumpAndSettle();

        await openDrawerAddresses();
        expect(find.text('New Office'), findsOneWidget);
        expect(find.text('Office'), findsNothing);
        await tester.tap(back);
        await tester.pumpAndSettle();
        expect(find.byType(NearfixHomeScreen), findsOneWidget);
      },
    );

    testWidgets(
      'drawer Language opens its existing settings screen',
      (WidgetTester tester) async {
        await tester.pumpWidget(buildDebugPreviewTestApp());
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('home_menu_button')));
        await tester.pumpAndSettle();
        await revealInList(
          tester,
          find.byKey(const ValueKey('customer_drawer_item_language')),
          drawer,
        );
        await tester.tap(
          find.byKey(const ValueKey('customer_drawer_item_language')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(CustomerLanguageSettingsScreen), findsOneWidget);
      },
    );

    testWidgets('drawer notification count tracks unread notification state', (
      WidgetTester tester,
    ) async {
      final notifications = CustomerNotificationRepository.instance;
      notifications.resetDemoState();
      addTearDown(notifications.resetDemoState);

      await tester.pumpWidget(buildDebugPreviewTestApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home_menu_button')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('customer_drawer_notification_badge')),
        findsOneWidget,
      );

      notifications.markAllAsRead();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('customer_drawer_notification_badge')),
        findsNothing,
      );

      notifications.resetDemoState();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('customer_drawer_notification_badge')),
        findsOneWidget,
      );
    });

    testWidgets('preview logout confirms and exits without an auth session', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(buildDebugPreviewTestApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home_menu_button')));
      await tester.pumpAndSettle();
      await revealInList(
        tester,
        find.byKey(const ValueKey('customer_drawer_item_logout')),
        drawer,
      );
      await tester.tap(
        find.byKey(const ValueKey('customer_drawer_item_logout')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Exit Customer Preview?'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('customer_drawer_logout_cancel')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(NearfixHomeScreen), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('home_menu_button')));
      await tester.pumpAndSettle();
      await revealInList(
        tester,
        find.byKey(const ValueKey('customer_drawer_item_logout')),
        drawer,
      );
      await tester.tap(
        find.byKey(const ValueKey('customer_drawer_item_logout')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('customer_drawer_logout_confirm')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(WelcomeScreen), findsOneWidget);
      expect(find.byType(NearfixHomeScreen), findsNothing);
    });

    testWidgets('Back to ARAN Home and unavailable items act safely', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(buildDebugPreviewTestApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home_menu_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('customer_drawer_item_paymentHistory')), findsNothing);
      expect(find.text('Payment History'), findsNothing);
      await revealInList(
        tester,
        find.byKey(const ValueKey('customer_drawer_item_backToAranHome')),
        drawer,
      );
      await tester.tap(
        find.byKey(const ValueKey('customer_drawer_item_backToAranHome')),
      );
      await tester.pumpAndSettle();
      // ARAN Home holds the SOS control; it must not fall back to Welcome/login.
      expect(find.byType(AranHomeScreen), findsOneWidget);
      expect(find.byType(WelcomeScreen), findsNothing);
    });

    testWidgets('customer drawer fits a compact phone viewport', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildDebugPreviewTestApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home_menu_button')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('customer_navigation_drawer')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
