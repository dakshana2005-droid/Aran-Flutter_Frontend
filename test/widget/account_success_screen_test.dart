import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aran/app/routes/app_router.dart';
import 'package:aran/modules/aran/authentication/models/registration_draft.dart';
import 'package:aran/modules/aran/authentication/screens/account_success_screen.dart';
import 'package:aran/modules/aran/authentication/screens/role_selection_screen.dart';
import 'package:aran/modules/aran/authentication/widgets/aran_logo.dart';
import 'package:aran/modules/aran/home/screens/aran_home_screen.dart';
import 'package:aran/modules/nearfix/home/screens/nearfix_home_screen.dart';
import 'package:aran/modules/nearfix/home/screens/provider_dashboard_screen.dart';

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

  Widget buildTestableAccountSuccessScreen({
    RegistrationDraft? draft,
    VoidCallback? onBackPressed,
    VoidCallback? onGoHome,
    bool isGenuineCreation = false,
  }) {
    return MaterialApp(
      home: AccountSuccessScreen(
        draft: draft ?? sampleCustomerDraft,
        onBackPressed: onBackPressed,
        onGoHome: onGoHome,
        isGenuineCreation: isGenuineCreation,
      ),
    );
  }

  group('AccountSuccessScreen Widget Tests', () {
    testWidgets(
      'renders Screen 08 layout, emblem, Tamil wordmark, headings, progress indicator, illustration, and button',
      (tester) async {
        await tester.pumpWidget(buildTestableAccountSuccessScreen());

        // 1. Branding: Emblem and Tamil wordmark, strictly no English ARAN wordmark beneath
        expect(find.byType(AranLogo), findsOneWidget);
        expect(find.bySemanticsLabel('அரண்'), findsOneWidget);

        // 2. Welcome Heading
        expect(find.text('Welcome to ARAN!'), findsOneWidget);

        // 3. 3-step completed progress indicator (Details -> Verify -> Role)
        expect(find.text('Details'), findsOneWidget);
        expect(find.text('Verify'), findsOneWidget);
        expect(find.text('Role'), findsOneWidget);

        // All 3 steps have check marks
        expect(find.byIcon(Icons.check_rounded), findsWidgets);

        // 4. Debug preview banner when not genuine server creation
        expect(find.text('UI Preview — Account not created'), findsOneWidget);

        // 5. Success Heading
        expect(find.text('Registration Preview\nCompleted'), findsOneWidget);
        expect(
          find.text(
            'No ARAN account was created or signed in.\nThis is a frontend preview only.',
          ),
          findsOneWidget,
        );

        // 6. Supporting Description
        // 7. Primary Action Button
        expect(
          find.byKey(const Key('account_success_home_button')),
          findsOneWidget,
        );
        expect(find.text('Go to ARAN Home'), findsOneWidget);
      },
    );

    testWidgets('confirms absence of removed profile details card', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestableAccountSuccessScreen());

      // No profile avatars
      expect(find.byType(CircleAvatar), findsNothing);

      // No hardcoded sample personal info or profile cards displayed
      expect(find.text('Kamal Perera'), findsNothing);
      expect(find.text('+94771234567'), findsNothing);
      expect(find.text('kamal@example.lk'), findsNothing);
      expect(find.text('Customer Role Badge'), findsNothing);
      expect(find.text('Profile Information'), findsNothing);
    });

    testWidgets('handles genuine creation state without preview banner', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestableAccountSuccessScreen(isGenuineCreation: true),
      );

      // Preview banner is NOT displayed on genuine creation
      expect(find.text('UI Preview — Account not created'), findsNothing);
      expect(find.text('Account Created\nSuccessfully!'), findsOneWidget);
      expect(
        find.text(
          'Your ARAN account has been created.\nYou can now explore the app.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('triggers onGoHome callback when button is tapped', (
      tester,
    ) async {
      bool homeTapped = false;

      await tester.pumpWidget(
        buildTestableAccountSuccessScreen(onGoHome: () => homeTapped = true),
      );

      final button = find.byKey(const Key('account_success_home_button'));
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pump();

      expect(homeTapped, isTrue);
    });

    testWidgets(
      'customer preview without a preview destination stays on confirmation',
      (tester) async {
        await tester.pumpWidget(
          buildTestableAccountSuccessScreen(draft: sampleCustomerDraft),
        );

        final button = find.byKey(const Key('account_success_home_button'));
        await tester.ensureVisible(button);
        await tester.tap(button);
        await tester.pumpAndSettle();

        expect(
          find.text('ARAN Home is unavailable from registration preview.'),
          findsOneWidget,
        );
        expect(find.byType(AranHomeScreen), findsNothing);
      },
    );

    testWidgets(
      'customer success route navigates to ARAN Home in unauthenticated preview mode and preserves guest restrictions',
      (tester) async {
        final router = createRouter(initialLocation: AppRoutes.roleSelection);
        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();

        router.push(AppRoutes.accountSuccess, extra: sampleCustomerDraft);
        await tester.pumpAndSettle();
        expect(find.text('UI Preview — Account not created'), findsOneWidget);

        final button = find.byKey(const Key('account_success_home_button'));
        await tester.ensureVisible(button);
        await tester.tap(button);
        await tester.pumpAndSettle();

        // Must land on AranHomeScreen, NOT automatically on NearfixHomeScreen
        expect(find.byType(AranHomeScreen), findsOneWidget);
        expect(find.byType(NearfixHomeScreen), findsNothing);
        expect(find.text('RescueLink LK'), findsWidgets);
        expect(find.text('NearFix'), findsWidgets);

        final home = tester.widget<AranHomeScreen>(find.byType(AranHomeScreen));
        expect(home.isGuest, isTrue);
        expect(home.draft, isNull);

        // Selecting NearFix in preview mode preserves guest restrictions
        final nearfixBtn = find.byKey(const Key('nearfix_card_button'));
        await tester.ensureVisible(nearfixBtn);
        await tester.tap(nearfixBtn);
        await tester.pumpAndSettle();
        expect(find.text('Account Required'), findsOneWidget);
        expect(find.byType(NearfixHomeScreen), findsNothing);
      },
    );

    testWidgets(
      'genuine customer opens ARAN Home and enters NearFix only after explicit selection',
      (tester) async {
        await tester.pumpWidget(
          buildTestableAccountSuccessScreen(
            draft: sampleCustomerDraft,
            isGenuineCreation: true,
          ),
        );

        final button = find.byKey(const Key('account_success_home_button'));
        await tester.ensureVisible(button);
        await tester.tap(button);
        await tester.pumpAndSettle();

        expect(find.byType(AranHomeScreen), findsOneWidget);
        expect(find.byType(NearfixHomeScreen), findsNothing);
        expect(find.text('RescueLink LK'), findsWidgets);
        expect(find.text('NearFix'), findsWidgets);

        final nearfixBtn = find.byKey(const Key('nearfix_card_button'));
        await tester.ensureVisible(nearfixBtn);
        await tester.tap(nearfixBtn);
        await tester.pumpAndSettle();

        expect(find.byType(NearfixHomeScreen), findsOneWidget);
      },
    );

    testWidgets('provider preview cannot open either NearFix destination', (
      tester,
    ) async {
      final router = createRouter(initialLocation: AppRoutes.roleSelection);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();

      router.push(AppRoutes.accountSuccess, extra: sampleProviderDraft);
      await tester.pumpAndSettle();
      expect(find.text('Go to Provider Dashboard'), findsOneWidget);
      final button = find.byKey(const Key('account_success_home_button'));
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pump();

      expect(find.byType(NearfixHomeScreen), findsNothing);
      expect(find.byType(ProviderDashboardScreen), findsNothing);
      expect(find.byType(AranHomeScreen), findsNothing);
      expect(
        find.text(
          'Provider Dashboard is unavailable from registration preview.',
        ),
        findsOneWidget,
      );
    });

    testWidgets(
      'genuine query parameter cannot report account creation in the frontend flow',
      (tester) async {
        final router = createRouter();
        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();

        router.go(
          '${AppRoutes.accountSuccess}?genuine=true',
          extra: sampleCustomerDraft,
        );
        await tester.pumpAndSettle();

        expect(find.text('UI Preview — Account not created'), findsOneWidget);
        expect(find.text('Registration Preview\nCompleted'), findsOneWidget);
        expect(find.text('Account Created\nSuccessfully!'), findsNothing);
      },
    );

    testWidgets(
      'provider preview without a preview destination stays on confirmation',
      (tester) async {
        await tester.pumpWidget(
          buildTestableAccountSuccessScreen(draft: sampleProviderDraft),
        );

        final button = find.byKey(const Key('account_success_home_button'));
        await tester.ensureVisible(button);
        await tester.tap(button);
        await tester.pumpAndSettle();

        expect(find.byType(AranHomeScreen), findsNothing);
        expect(
          find.text('Provider Dashboard is unavailable from registration preview.'),
          findsOneWidget,
        );
      },
    );

    for (final draft in [sampleCustomerDraft, sampleProviderDraft]) {
      testWidgets(
        'genuine ${draft.selectedRole} confirmation opens ARAN Home',
        (tester) async {
          await tester.pumpWidget(
            buildTestableAccountSuccessScreen(
              draft: draft,
              isGenuineCreation: true,
            ),
          );

          final button = find.byKey(const Key('account_success_home_button'));
          expect(find.text('Go to ARAN Home'), findsOneWidget);
          await tester.ensureVisible(button);
          await tester.tap(button);
          await tester.pumpAndSettle();

          expect(find.byType(AccountSuccessScreen), findsNothing);
          final home = tester.widget<AranHomeScreen>(find.byType(AranHomeScreen));
          expect(home.draft?.role, draft.role);
          expect(home.draft?.password, isEmpty);
        },
      );
    }

    testWidgets('back navigation behaves safely in preview mode', (
      tester,
    ) async {
      bool backTapped = false;

      await tester.pumpWidget(
        buildTestableAccountSuccessScreen(
          isGenuineCreation: false,
          onBackPressed: () => backTapped = true,
        ),
      );

      await tester.tap(find.byTooltip('Back'));
      await tester.pump();

      expect(backTapped, isTrue);
    });

    testWidgets(
      'back navigation prevents returning to registration after genuine creation',
      (tester) async {
        await tester.pumpWidget(
          buildTestableAccountSuccessScreen(isGenuineCreation: true),
        );

        await tester.tap(find.byTooltip('Back'));
        await tester.pump();

        expect(
          find.text('Registration completed. Please proceed to ARAN Home.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'navigates cleanly between RoleSelectionScreen and AccountSuccessScreen via GoRouter',
      (tester) async {
        final router = createRouter(initialLocation: AppRoutes.roleSelection);
        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();

        expect(find.byType(RoleSelectionScreen), findsOneWidget);

        // Push AccountSuccessScreen via GoRouter
        router.push(AppRoutes.accountSuccess, extra: sampleCustomerDraft);
        await tester.pumpAndSettle();

        expect(find.byType(AccountSuccessScreen), findsOneWidget);

        // Tap Back in AccountSuccessScreen to return to RoleSelectionScreen
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();

        expect(find.byType(RoleSelectionScreen), findsOneWidget);
      },
    );

    testWidgets('clears sensitive password in sanitized draft', (tester) async {
      final sanitized = sampleCustomerDraft.sanitized();
      expect(sanitized.password, isEmpty);
      expect(sanitized.fullName, equals('Kamal Perera'));
      expect(sanitized.selectedRole, equals('customer'));
    });

    group('Responsive Viewport Tests', () {
      final viewports = [
        const Size(320, 568), // Compact phone (iPhone SE 1st gen)
        const Size(360, 800), // Standard Android
        const Size(390, 844), // iPhone 12/13/14
        const Size(412, 915), // Pixel 7 target
        const Size(1280, 800), // Desktop Chrome
      ];

      for (final size in viewports) {
        testWidgets(
          'renders without overflow on viewport ${size.width}x${size.height}',
          (tester) async {
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1.0;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);

            await tester.pumpWidget(buildTestableAccountSuccessScreen());
            await tester.pumpAndSettle();

            expect(find.byType(AccountSuccessScreen), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );
      }
    });
  });
}
