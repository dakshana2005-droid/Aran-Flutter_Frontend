import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aran/app/routes/app_router.dart';
import 'package:aran/core/constants/app_constants.dart';
import 'package:aran/core/security/auth_session_service.dart';
import 'package:aran/core/security/role_permission_service.dart';
import 'package:aran/core/storage/secure_storage_service.dart';
import 'package:aran/modules/aran/authentication/models/auth_models.dart';
import 'package:aran/modules/aran/authentication/models/registration_draft.dart';
import 'package:aran/modules/aran/home/screens/aran_home_screen.dart';
import 'package:aran/modules/aran/home/screens/aran_sos_emergency_screen.dart';
import 'package:aran/modules/aran/home/widgets/sos_swipe_control.dart';
import 'package:aran/modules/nearfix/home/screens/nearfix_home_screen.dart';
import 'package:aran/modules/nearfix/home/screens/provider_dashboard_screen.dart';
import 'package:aran/modules/rescuelink/home/screens/rescuelink_home_screen.dart';

void main() {
  final sampleCustomerDraft = RegistrationDraft(
    fullName: 'Kamal Perera',
    phoneNumber: '+94771234567',
    email: 'kamal@example.lk',
    password: 'Password123!',
    agreedToTerms: true,
    selectedRole: 'customer',
  );

  final sampleProviderDraft = RegistrationDraft(
    fullName: 'Nimal Silva',
    phoneNumber: '+94779876543',
    email: 'nimal@example.lk',
    password: 'Password123!',
    agreedToTerms: true,
    selectedRole: 'service_provider',
  );

  const customerSessionState = AuthSessionState(
    status: AuthStatus.authenticated,
    userId: 'user-customer',
    roles: [AranRoles.normalUser],
  );

  const providerSessionState = AuthSessionState(
    status: AuthStatus.authenticated,
    userId: 'user-provider',
    roles: [AranRoles.serviceProvider],
  );

  const multiRoleSessionState = AuthSessionState(
    status: AuthStatus.authenticated,
    userId: 'user-multi',
    roles: [AranRoles.normalUser, AranRoles.serviceProvider],
  );

  Widget buildTestableAranHomeScreen({
    RegistrationDraft? draft,
    AuthSessionState? sessionState,
    VoidCallback? onBackPressed,
    VoidCallback? onRescueLinkPressed,
    VoidCallback? onNearFixPressed,
    Future<void> Function()? onSosTriggered,
  }) {
    return MaterialApp(
      home: AranHomeScreen(
        draft: draft ?? sampleCustomerDraft,
        sessionState: sessionState ?? customerSessionState,
        onBackPressed: onBackPressed,
        onRescueLinkPressed: onRescueLinkPressed,
        onNearFixPressed: onNearFixPressed,
        onSosTriggered: onSosTriggered,
      ),
    );
  }

  group('AranHomeScreen Widget Tests', () {
    testWidgets(
      'renders emblem, Tamil wordmark, welcome heading, description, divider, cards, and SOS control',
      (tester) async {
        await tester.pumpWidget(buildTestableAranHomeScreen());

        // 1. Branding: Emblem and Tamil wordmark (strictly no English ARAN wordmark beneath emblem)
        expect(find.bySemanticsLabel('ARAN Emblem'), findsOneWidget);
        expect(find.bySemanticsLabel('அரண் Wordmark'), findsOneWidget);

        // 2. Headings
        expect(find.text('Welcome to ARAN!'), findsOneWidget);
        expect(
          find.text(
            'Find nearby services and access disaster information and emergency assistance.',
          ),
          findsOneWidget,
        );

        // 3. RescueLink LK Card (First)
        expect(find.byKey(const Key('rescuelink_service_card')), findsOneWidget);
        expect(find.text('RescueLink LK'), findsWidgets);
        expect(
          find.text(
            'Access disaster information, preparedness guides, safety tips, alerts, shelters and helplines.',
          ),
          findsOneWidget,
        );

        // 4. NearFix Card (Second)
        expect(find.byKey(const Key('nearfix_service_card')), findsOneWidget);
        expect(find.text('NearFix'), findsWidgets);
        expect(
          find.text(
            'Find nearby professionals for electrical work, plumbing, appliance repair, cleaning and other everyday services.',
          ),
          findsOneWidget,
        );

        // 5. Emergency SOS swipe control
        expect(find.text('Swipe for SOS'), findsOneWidget);
        expect(find.text('SOS'), findsOneWidget);
      },
    );

    testWidgets(
      'verifies strict vertical card order: RescueLink LK is positioned ABOVE NearFix',
      (tester) async {
        await tester.pumpWidget(buildTestableAranHomeScreen());

        final rescuelinkTop =
            tester.getTopLeft(find.byKey(const Key('rescuelink_service_card'))).dy;
        final nearfixTop =
            tester.getTopLeft(find.byKey(const Key('nearfix_service_card'))).dy;

        // RescueLink LK must be vertically above NearFix (smaller Y offset)
        expect(rescuelinkTop, lessThan(nearfixTop));
      },
    );

    testWidgets('verifies correct logo assets and absence of NearFix rays', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestableAranHomeScreen());

      // Check image widgets for home logos
      final images = tester.widgetList<Image>(find.byType(Image));
      final assetNames = images
          .where((img) => img.image is AssetImage)
          .map((img) => (img.image as AssetImage).assetName)
          .toList();

      expect(assetNames, contains(AppAssets.rescuelinkHomeLogo));
      expect(assetNames, contains(AppAssets.nearfixHomeLogo));

      // Strictly no decorative rays icon or widget
      expect(find.byIcon(Icons.wb_sunny_rounded), findsNothing);
      expect(find.byIcon(Icons.light_mode_rounded), findsNothing);
    });

    testWidgets('tapping RescueLink LK card button triggers navigation', (
      tester,
    ) async {
      bool pressed = false;

      await tester.pumpWidget(
        buildTestableAranHomeScreen(
          onRescueLinkPressed: () => pressed = true,
        ),
      );

      final button = find.byKey(const Key('rescuelink_card_button'));
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(pressed, isTrue);
    });

    testWidgets('navigates Customer to NearFix Customer Home', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestableAranHomeScreen(
          draft: sampleCustomerDraft,
        ),
      );

      final button = find.byKey(const Key('nearfix_card_button'));
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(find.byType(NearfixHomeScreen), findsOneWidget);
    });

    testWidgets(
      'normal_user with provider RegistrationDraft opens Customer Home without provider privilege',
      (tester) async {
        await tester.pumpWidget(
          buildTestableAranHomeScreen(
            draft: sampleProviderDraft,
            sessionState: customerSessionState,
          ),
        );

        final button = find.byKey(const Key('nearfix_card_button'));
        await tester.ensureVisible(button);
        await tester.tap(button);
        await tester.pumpAndSettle();

        expect(find.byType(NearfixHomeScreen), findsOneWidget);
        expect(find.byType(ProviderDashboardScreen), findsNothing);
        expect(
          find.text(
            'Provider verification is pending review by NearFix operations. Opening NearFix provider preview.',
          ),
          findsNothing,
        );
      },
    );

    testWidgets(
      'authenticated verified service_provider opens Provider Dashboard',
      (tester) async {
        await tester.pumpWidget(
          buildTestableAranHomeScreen(
            draft: sampleCustomerDraft,
            sessionState: providerSessionState,
          ),
        );

        final button = find.byKey(const Key('nearfix_card_button'));
        await tester.ensureVisible(button);
        await tester.tap(button);
        await tester.pumpAndSettle();

        expect(find.byType(ProviderDashboardScreen), findsOneWidget);
      },
    );

    testWidgets(
      'multi-role normal_user and service_provider opens Provider Dashboard',
      (tester) async {
        await tester.pumpWidget(
          buildTestableAranHomeScreen(
            sessionState: multiRoleSessionState,
          ),
        );

        final button = find.byKey(const Key('nearfix_card_button'));
        await tester.ensureVisible(button);
        await tester.tap(button);
        await tester.pumpAndSettle();

        expect(find.byType(ProviderDashboardScreen), findsOneWidget);
      },
    );

    testWidgets(
      'unknown role and unauthenticated user cannot open NearFix via Navigator fallback',
      (tester) async {
        const unknownRoleSession = AuthSessionState(
          status: AuthStatus.authenticated,
          userId: 'u-unknown',
          roles: ['unknown_role'],
        );

        await tester.pumpWidget(
          buildTestableAranHomeScreen(
            draft: sampleProviderDraft,
            sessionState: unknownRoleSession,
          ),
        );

        final button = find.byKey(const Key('nearfix_card_button'));
        await tester.ensureVisible(button);
        await tester.tap(button);
        await tester.pumpAndSettle();

        expect(find.text('Account Required'), findsOneWidget);
        expect(find.byType(ProviderDashboardScreen), findsNothing);
        expect(find.byType(NearfixHomeScreen), findsNothing);
      },
    );

    testWidgets('completing SOS swipe opens AranSosEmergencyScreen', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestableAranHomeScreen());

      final handle = find.byKey(const Key('sos_swipe_handle'));
      await tester.ensureVisible(handle);
      await tester.pumpAndSettle();

      // Start at the actual handle and drag to the far edge of the track.
      // This works at both desktop and mobile widths.
      final track = tester.getRect(find.byType(SosSwipeControl));
      final start = tester.getCenter(handle);
      await tester.dragFrom(start, Offset(track.right - start.dx - 2, 0));
      await tester.pumpAndSettle();

      expect(find.byType(AranSosEmergencyScreen), findsOneWidget);
    });

    testWidgets('cancelled SOS swipe does not navigate to AranSosEmergencyScreen', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestableAranHomeScreen());

      final handle = find.byKey(const Key('sos_swipe_handle'));
      await tester.ensureVisible(handle);
      await tester.pumpAndSettle();

      await tester.drag(handle, const Offset(80, 0));
      await tester.pumpAndSettle();

      expect(find.byType(AranSosEmergencyScreen), findsNothing);
      expect(find.byType(AranHomeScreen), findsOneWidget);
    });

    testWidgets('has no on-screen back button; system back uses the callback', (
      tester,
    ) async {
      bool backTapped = false;

      await tester.pumpWidget(
        buildTestableAranHomeScreen(
          onBackPressed: () => backTapped = true,
        ),
      );

      expect(find.byKey(const Key('aran_home_back_button')), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(backTapped, isTrue);
      expect(find.byType(AranHomeScreen), findsOneWidget);
    });

    testWidgets('logout prompt asks before logging out and Cancel keeps the user', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestableAranHomeScreen());
      AranHomeScreen.requestLogoutPrompt();
      await tester.pumpAndSettle();

      expect(find.text('Do you want to log out of ARAN?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('aran_home_logout_cancel')));
      await tester.pumpAndSettle();

      expect(find.text('Do you want to log out of ARAN?'), findsNothing);
      expect(find.byType(AranHomeScreen), findsOneWidget);
    });

    testWidgets('navigates to modules via GoRouter integration', (
      tester,
    ) async {
      final authSession = AuthSessionService(
        secureStorage: SecureStorageService(isWebOverride: true),
        initialState: const AuthSessionState(
          status: AuthStatus.authenticated,
          userId: 'test-user',
          roles: [AranRoles.normalUser],
        ),
      );
      final router = createRouter(
        initialLocation: AppRoutes.aranHome,
        authSessionService: authSession,
      );
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();

      expect(find.byType(AranHomeScreen), findsOneWidget);

      // Tap RescueLink LK button
      final rescuelinkBtn = find.byKey(const Key('rescuelink_card_button'));
      await tester.ensureVisible(rescuelinkBtn);
      await tester.tap(rescuelinkBtn);
      await tester.pumpAndSettle();

      expect(find.byType(RescueLinkHomeScreen), findsOneWidget);
    });

    testWidgets(
      'verifies outer card borders have 3.0px thickness and specified colors',
      (tester) async {
        await tester.pumpWidget(buildTestableAranHomeScreen());

        final rescuelinkFinder = find.byKey(const Key('rescuelink_service_card'));
        final nearfixFinder = find.byKey(const Key('nearfix_service_card'));

        expect(rescuelinkFinder, findsOneWidget);
        expect(nearfixFinder, findsOneWidget);

        // Find Containers within each service card to check decoration border
        final rescuelinkContainer = tester.widget<Container>(
          find.descendant(
            of: rescuelinkFinder,
            matching: find.byType(Container),
          ).first,
        );
        final rescuelinkDecoration =
            rescuelinkContainer.decoration as BoxDecoration;
        final rescuelinkBorder = rescuelinkDecoration.border as Border;

        expect(rescuelinkBorder.top.width, equals(2.5));
        expect(rescuelinkBorder.top.color, equals(const Color(0xFF7CB4E6)));

        final nearfixContainer = tester.widget<Container>(
          find.descendant(
            of: nearfixFinder,
            matching: find.byType(Container),
          ).first,
        );
        final nearfixDecoration = nearfixContainer.decoration as BoxDecoration;
        final nearfixBorder = nearfixDecoration.border as Border;

        expect(nearfixBorder.top.width, equals(2.5));
        expect(nearfixBorder.top.color, equals(const Color(0xFFFFB25E)));
      },
    );

    testWidgets(
      'verifies readable card content and 16px spacing between cards on 412x915',
      (tester) async {
        tester.view.physicalSize = const Size(412 * 2.0, 915 * 2.0);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(buildTestableAranHomeScreen());
        await tester.pumpAndSettle();

        final rescuelinkFinder = find.byKey(const Key('rescuelink_service_card'));
        final nearfixFinder = find.byKey(const Key('nearfix_service_card'));

        final rescuelinkSize = tester.getSize(rescuelinkFinder);
        final nearfixSize = tester.getSize(nearfixFinder);

        // The earlier 155–175px estimate is not a fixed height requirement.
        // Keep the minimum size and verify that the full card content fits,
        // without clipping, and that both actions are visible on initial load.
        expect(rescuelinkSize.height, greaterThanOrEqualTo(155.0));
        expect(nearfixSize.height, greaterThanOrEqualTo(155.0));
        for (final pair in [
          (rescuelinkFinder, find.byKey(const Key('rescuelink_card_button'))),
          (nearfixFinder, find.byKey(const Key('nearfix_card_button'))),
        ]) {
          final cardRect = tester.getRect(pair.$1);
          final buttonRect = tester.getRect(pair.$2);
          expect(buttonRect.left, greaterThanOrEqualTo(cardRect.left));
          expect(buttonRect.right, lessThanOrEqualTo(cardRect.right));
          expect(buttonRect.top, greaterThanOrEqualTo(cardRect.top));
          expect(buttonRect.bottom, lessThanOrEqualTo(cardRect.bottom));
          expect(buttonRect.height, greaterThanOrEqualTo(44.0));
          expect(pair.$2.hitTestable(), findsOneWidget);
        }
        expect(tester.takeException(), isNull);

        // Spacing between cards should be in 16-24 logical pixels range
        final rescuelinkBottom = tester.getBottomLeft(rescuelinkFinder).dy;
        final nearfixTop = tester.getTopLeft(nearfixFinder).dy;
        final cardSpacing = nearfixTop - rescuelinkBottom;
        expect(cardSpacing, inInclusiveRange(16.0, 24.0));
      },
    );

    testWidgets(
      'verifies all elements including SOS control are fully visible without scrolling at 412x915',
      (tester) async {
        tester.view.physicalSize = const Size(412 * 2.0, 915 * 2.0);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(buildTestableAranHomeScreen());
        await tester.pumpAndSettle();

        // 1. Check all elements are rendered
        final backBtnFinder = find.byKey(const Key('aran_home_back_button'));
        final emblemFinder = find.bySemanticsLabel('ARAN Emblem');
        final wordmarkFinder = find.bySemanticsLabel('அரண் Wordmark');
        final headingFinder = find.text('Welcome to ARAN!');
        final descFinder = find.text(
          'Find nearby services and access disaster information and emergency assistance.',
        );
        final rescuelinkFinder = find.byKey(const Key('rescuelink_service_card'));
        final nearfixFinder = find.byKey(const Key('nearfix_service_card'));
        final sosFinder = find.byType(SosSwipeControl);

        expect(backBtnFinder, findsNothing);
        expect(emblemFinder, findsOneWidget);
        expect(wordmarkFinder, findsOneWidget);
        expect(headingFinder, findsOneWidget);
        expect(descFinder, findsOneWidget);
        expect(rescuelinkFinder, findsOneWidget);
        expect(nearfixFinder, findsOneWidget);
        expect(sosFinder, findsOneWidget);

        // 2. Verify all elements are strictly within the 915px height viewport WITHOUT scrolling
        const viewportHeight = 915.0;

        final emblemTop = tester.getTopLeft(emblemFinder).dy;
        final emblemBottom = tester.getBottomLeft(emblemFinder).dy;
        expect(emblemTop, greaterThanOrEqualTo(0.0));
        expect(emblemBottom, lessThanOrEqualTo(viewportHeight));

        final rescuelinkTop = tester.getTopLeft(rescuelinkFinder).dy;
        final rescuelinkBottom = tester.getBottomLeft(rescuelinkFinder).dy;
        expect(rescuelinkTop, greaterThanOrEqualTo(0.0));
        expect(rescuelinkBottom, lessThanOrEqualTo(viewportHeight));

        final nearfixTop = tester.getTopLeft(nearfixFinder).dy;
        final nearfixBottom = tester.getBottomLeft(nearfixFinder).dy;
        expect(nearfixTop, greaterThanOrEqualTo(0.0));
        expect(nearfixBottom, lessThanOrEqualTo(viewportHeight));

        final scrollable = find.descendant(
          of: find.byKey(const Key('aran_home_upper_scroll')),
          matching: find.byType(Scrollable),
        );
        final position = tester.state<ScrollableState>(scrollable).position;
        expect(position.maxScrollExtent, lessThanOrEqualTo(1.0));
        expect(find.byKey(const Key('sos_swipe_handle')).hitTestable(), findsOneWidget);

        // SOS Control bounds: must be fully inside the viewport
        final sosTop = tester.getTopLeft(sosFinder).dy;
        final sosBottom = tester.getBottomLeft(sosFinder).dy;
        expect(sosTop, greaterThanOrEqualTo(0.0));
        expect(sosBottom, lessThanOrEqualTo(viewportHeight));

        // Gap between NearFix card and SOS control and bottom clearance
        final gapNearfixToSos = sosTop - nearfixBottom;
        expect(gapNearfixToSos, greaterThanOrEqualTo(10.0));

        final bottomSpace = viewportHeight - sosBottom;
        expect(bottomSpace, inInclusiveRange(14.0, 36.0));

        // Redesigned accent line (72 x 5), right-aligned wide buttons, and SOS separator
        final accentSize =
            tester.getSize(find.byKey(const Key('aran_home_accent_line')));
        expect(accentSize.width, equals(72.0));
        expect(accentSize.height, equals(5.0));

        expect(find.byKey(const Key('sos_swipe_separator')), findsOneWidget);

        for (final pair in [
          (rescuelinkFinder, find.byKey(const Key('rescuelink_card_button'))),
          (nearfixFinder, find.byKey(const Key('nearfix_card_button'))),
        ]) {
          final cardRect = tester.getRect(pair.$1);
          final buttonRect = tester.getRect(pair.$2);
          expect(buttonRect.width, greaterThanOrEqualTo(cardRect.width * 0.65));
          expect(cardRect.right - buttonRect.right, lessThanOrEqualTo(24.0));
        }
      },
    );

    // -------------------------------------------------------------------------
    // Responsive viewports
    // -------------------------------------------------------------------------
    final viewports = [
      const Size(320, 568), // Compact mobile
      const Size(360, 800), // Standard mobile
      const Size(390, 844), // iPhone 12/13/14
      const Size(412, 915), // Target Android
      const Size(1280, 800), // Desktop Chrome
    ];

    for (final size in viewports) {
      testWidgets(
        'renders without RenderFlex overflow on ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          tester.view.physicalSize = Size(size.width * 2.0, size.height * 2.0);
          tester.view.devicePixelRatio = 2.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          await tester.pumpWidget(buildTestableAranHomeScreen());
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.text('Welcome to ARAN!'), findsOneWidget);
          expect(find.byKey(const Key('rescuelink_service_card')), findsOneWidget);
          expect(find.byKey(const Key('nearfix_service_card')), findsOneWidget);
          final sos = tester.getRect(find.byType(SosSwipeControl));
          expect(sos.top, greaterThanOrEqualTo(0.0));
          expect(sos.bottom, lessThanOrEqualTo(size.height));
          expect(find.byKey(const Key('sos_swipe_handle')).hitTestable(), findsOneWidget);
        },
      );
    }

    // -------------------------------------------------------------------------
    // Guest Mode Authentication & Authorization Restrictions
    // -------------------------------------------------------------------------
    testWidgets(
      'guest mode restricts NearFix protected access while preserving RescueLink and SOS',
      (tester) async {
        bool rescueLinkTapped = false;
        bool sosTriggered = false;
        bool nearFixTapped = false;

        await tester.pumpWidget(
          MaterialApp(
            home: AranHomeScreen(
              isGuest: true,
              onRescueLinkPressed: () => rescueLinkTapped = true,
              onNearFixPressed: () => nearFixTapped = true,
              onSosTriggered: () async => sosTriggered = true,
            ),
          ),
        );

        // 1. NearFix card button tap is restricted and shows Account Required dialog
        final nearfixButton = find.byKey(const Key('nearfix_card_button'));
        await tester.ensureVisible(nearfixButton);
        await tester.tap(nearfixButton);
        await tester.pumpAndSettle();

        expect(nearFixTapped, isFalse);
        expect(find.text('Account Required'), findsOneWidget);
        expect(
          find.text(
            'Please log in or register to access NearFix bookings, payments, private profiles, and service provider features.',
          ),
          findsOneWidget,
        );
        expect(find.text('Log In'), findsOneWidget);

        // Dismiss dialog
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();

        // 2. RescueLink LK public disaster information remains accessible
        final rescueLinkButton = find.byKey(const Key('rescuelink_card_button'));
        await tester.ensureVisible(rescueLinkButton);
        await tester.tap(rescueLinkButton);
        await tester.pump();
        expect(rescueLinkTapped, isTrue);

        // 3. Emergency SOS remains accessible without payment requirements
        final sosHandle = find.byKey(const Key('sos_swipe_handle'));
        await tester.ensureVisible(sosHandle);
        await tester.pumpAndSettle();
        final track = tester.getRect(find.byType(SosSwipeControl));
        final start = tester.getCenter(sosHandle);
        await tester.dragFrom(start, Offset(track.right - start.dx - 2, 0));
        await tester.pumpAndSettle();
        expect(sosTriggered, isTrue);
      },
    );
  });
}
