import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aran/app/routes/app_router.dart';
import 'package:aran/core/constants/app_constants.dart';
import 'package:aran/modules/aran/authentication/models/registration_draft.dart';
import 'package:aran/modules/aran/authentication/screens/account_success_screen.dart';
import 'package:aran/modules/aran/authentication/screens/registration_otp_screen.dart';
import 'package:aran/modules/aran/authentication/screens/role_selection_screen.dart';
import 'package:aran/modules/aran/authentication/widgets/aran_logo.dart';
import 'package:aran/modules/aran/onboarding/screens/service_provider_profile_screen.dart';

void main() {
  final sampleDraft = RegistrationDraft(
    fullName: 'Kamal Perera',
    phoneNumber: '+94771234567',
    email: 'kamal@example.lk',
    password: 'Password123!',
    agreedToTerms: true,
  );

  Widget buildTestableRoleSelectionScreen({
    RegistrationDraft? draft,
    VoidCallback? onBackPressed,
    void Function(RegistrationRole role)? onRoleSelected,
    void Function(RegistrationDraft draft)? onContinue,
    bool isVerified = false,
  }) {
    return MaterialApp(
      home: RoleSelectionScreen(
        draft: draft ?? sampleDraft,
        onBackPressed: onBackPressed,
        onRoleSelected: onRoleSelected,
        onContinue: onContinue,
        isVerified: isVerified,
      ),
    );
  }

  group('RoleSelectionScreen Widget Tests', () {
    testWidgets(
      'renders Screen 07 layout, emblem, Tamil wordmark, headings, cards, info, and buttons',
      (tester) async {
        await tester.pumpWidget(buildTestableRoleSelectionScreen());

        // 1. Branding: Emblem and Tamil wordmark, no English ARAN
        expect(find.byType(AranLogo), findsOneWidget);
        expect(find.bySemanticsLabel('அரண்'), findsOneWidget);
        expect(find.text('ARAN'), findsNothing);

        // 2. Main Heading: "Select Profile Role"
        expect(find.text('Select Profile Role'), findsOneWidget);

        // 3. 3-step progress indicator: Details -> Verify -> Role
        expect(find.text('Details'), findsOneWidget);
        expect(find.text('Verify'), findsOneWidget);
        expect(find.text('Role'), findsOneWidget);

        // Details is completed with check icon
        expect(find.byIcon(Icons.check_rounded), findsWidgets);

        // Role is the active current step (orange text)
        final roleLabel = tester.widget<Text>(find.text('Role'));
        expect(roleLabel.style?.color, equals(AppColors.orange));

        // 4. Secondary Heading: "How will you use ARAN?"
        expect(find.text('How will you use ARAN?'), findsOneWidget);

        // 5. Customer and Service Provider role cards
        expect(find.text('Customer'), findsOneWidget);
        expect(
          find.text('Seek help or raise a support request when needed.'),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.groups_rounded), findsOneWidget);

        expect(find.text('Service Provider'), findsOneWidget);
        expect(
          find.text('Offer support and services through the ARAN platform.'),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.handyman_rounded), findsOneWidget);

        // 6. Information Panel
        expect(find.byIcon(Icons.info_outline_rounded), findsOneWidget);
        expect(
          find.text(
            'Service providers may complete additional details during onboarding.',
          ),
          findsOneWidget,
        );

        // 7. Action buttons: Back and Continue
        expect(
          find.byKey(const Key('role_selection_back_button')),
          findsOneWidget,
        );
        expect(find.text('Back'), findsOneWidget);
        expect(
          find.byKey(const Key('role_selection_continue_button')),
          findsOneWidget,
        );
        expect(find.text('Continue'), findsOneWidget);
      },
    );

    testWidgets('defaults to Customer role selected for new draft', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestableRoleSelectionScreen());

      // Customer card is selected
      final customerCard = tester.widget<Container>(
        find.byKey(const Key('role_card_container_customer')),
      );
      final customerDecoration = customerCard.decoration as BoxDecoration;
      expect(
        (customerDecoration.border as Border).top.color,
        equals(AppColors.orange),
      );

      // Service Provider card is unselected
      final providerCard = tester.widget<Container>(
        find.byKey(const Key('role_card_container_service_provider')),
      );
      final providerDecoration = providerCard.decoration as BoxDecoration;
      expect(
        (providerDecoration.border as Border).top.color,
        equals(const Color(0xFFD4DFEB)),
      );
    });

    testWidgets('restores existing Service Provider role from draft', (
      tester,
    ) async {
      final draftWithProvider = sampleDraft.copyWith(
        selectedRole: 'service_provider',
      );

      await tester.pumpWidget(
        buildTestableRoleSelectionScreen(draft: draftWithProvider),
      );

      // Service Provider card is selected
      final providerCard = tester.widget<Container>(
        find.byKey(const Key('role_card_container_service_provider')),
      );
      final providerDecoration = providerCard.decoration as BoxDecoration;
      expect(
        (providerDecoration.border as Border).top.color,
        equals(AppColors.orange),
      );

      // Customer card is unselected
      final customerCard = tester.widget<Container>(
        find.byKey(const Key('role_card_container_customer')),
      );
      final customerDecoration = customerCard.decoration as BoxDecoration;
      expect(
        (customerDecoration.border as Border).top.color,
        equals(const Color(0xFFD4DFEB)),
      );
    });

    testWidgets(
      'toggles single selection between Customer and Service Provider on card tap',
      (tester) async {
        RegistrationRole? selectedRole;

        await tester.pumpWidget(
          buildTestableRoleSelectionScreen(
            onRoleSelected: (role) => selectedRole = role,
          ),
        );

        // Tap Service Provider card
        await tester.tap(find.byKey(const Key('role_card_service_provider')));
        await tester.pump();

        expect(selectedRole, equals(RegistrationRole.serviceProvider));

        // Now Service Provider is selected
        final providerCard = tester.widget<Container>(
          find.byKey(const Key('role_card_container_service_provider')),
        );
        expect(
          ((providerCard.decoration as BoxDecoration).border as Border)
              .top
              .color,
          equals(AppColors.orange),
        );

        // Tap Customer card
        await tester.tap(find.byKey(const Key('role_card_customer')));
        await tester.pump();

        expect(selectedRole, equals(RegistrationRole.customer));

        // Customer is selected again
        final customerCard = tester.widget<Container>(
          find.byKey(const Key('role_card_container_customer')),
        );
        expect(
          ((customerCard.decoration as BoxDecoration).border as Border)
              .top
              .color,
          equals(AppColors.orange),
        );
      },
    );

    testWidgets('triggers onContinue callback with updated draft', (
      tester,
    ) async {
      RegistrationDraft? resultDraft;

      await tester.pumpWidget(
        buildTestableRoleSelectionScreen(
          onContinue: (draft) => resultDraft = draft,
        ),
      );

      // Switch to Service Provider
      await tester.tap(find.byKey(const Key('role_card_service_provider')));
      await tester.pump();

      // Tap Continue
      await tester.ensureVisible(
        find.byKey(const Key('role_selection_continue_button')),
      );
      await tester.tap(
        find.byKey(const Key('role_selection_continue_button')),
      );
      await tester.pump();

      expect(resultDraft, isNotNull);
      expect(resultDraft!.selectedRole, equals('service_provider'));
      expect(resultDraft!.role, equals(RegistrationRole.serviceProvider));
      expect(resultDraft!.fullName, equals(sampleDraft.fullName));
    });

    testWidgets(
      'displays truthful pending integration SnackBar when onContinue is omitted',
      (tester) async {
        await tester.pumpWidget(buildTestableRoleSelectionScreen());

        await tester.ensureVisible(
          find.byKey(const Key('role_selection_continue_button')),
        );
        await tester.tap(
          find.byKey(const Key('role_selection_continue_button')),
        );
        await tester.pump();

        expect(
          find.text(
            'Role selected: Customer. Account creation is pending backend integration.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('triggers Back button navigation callbacks', (tester) async {
      int backCount = 0;

      await tester.pumpWidget(
        buildTestableRoleSelectionScreen(
          onBackPressed: () => backCount++,
        ),
      );

      // Top back button
      await tester.tap(find.byTooltip('Back'));
      await tester.pump();
      expect(backCount, equals(1));

      // Bottom back button
      await tester.ensureVisible(
        find.byKey(const Key('role_selection_back_button')),
      );
      await tester.tap(
        find.byKey(const Key('role_selection_back_button')),
      );
      await tester.pump();
      expect(backCount, equals(2));
    });

    testWidgets(
      'navigates between RegistrationOtpScreen and RoleSelectionScreen via GoRouter',
      (tester) async {
        final router = createRouter(initialLocation: AppRoutes.roleSelection);
        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();

        expect(find.byType(RoleSelectionScreen), findsOneWidget);

        // Tap bottom Back button to return to Screen 06
        await tester.ensureVisible(
          find.byKey(const Key('role_selection_back_button')),
        );
        await tester.tap(
          find.byKey(const Key('role_selection_back_button')),
        );
        await tester.pumpAndSettle();

        expect(find.byType(RegistrationOtpScreen), findsOneWidget);
      },
    );

    testWidgets(
      'navigates Customer directly to Screen 08 (AccountSuccessScreen) skipping Screen 09',
      (tester) async {
        final router = createRouter(initialLocation: AppRoutes.roleSelection);
        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();

        // Ensure Customer is selected (default)
        // Tap Continue
        await tester.ensureVisible(
          find.byKey(const Key('role_selection_continue_button')),
        );
        await tester.tap(
          find.byKey(const Key('role_selection_continue_button')),
        );
        await tester.pumpAndSettle();

        // Must be on Screen 08 (AccountSuccessScreen), NOT Screen 09
        expect(find.byType(AccountSuccessScreen), findsOneWidget);
        expect(find.byType(ServiceProviderProfileScreen), findsNothing);
      },
    );

    testWidgets(
      'navigates Service Provider to Screen 09 (ServiceProviderProfileScreen)',
      (tester) async {
        final router = createRouter(initialLocation: AppRoutes.roleSelection);
        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();

        // Select Service Provider
        await tester.tap(find.byKey(const Key('role_card_service_provider')));
        await tester.pumpAndSettle();

        // Tap Continue
        await tester.ensureVisible(
          find.byKey(const Key('role_selection_continue_button')),
        );
        await tester.tap(
          find.byKey(const Key('role_selection_continue_button')),
        );
        await tester.pumpAndSettle();

        // Must be on Screen 09 (ServiceProviderProfileScreen), NOT Screen 08
        expect(find.byType(ServiceProviderProfileScreen), findsOneWidget);
        expect(find.byType(AccountSuccessScreen), findsNothing);
      },
    );

    testWidgets('reflects genuine verification state in progress indicator', (
      tester,
    ) async {
      // Unverified / debug preview
      await tester.pumpWidget(
        buildTestableRoleSelectionScreen(isVerified: false),
      );
      expect(find.text('2'), findsOneWidget);

      // Genuinely verified
      await tester.pumpWidget(
        buildTestableRoleSelectionScreen(isVerified: true),
      );
      expect(find.text('2'), findsNothing);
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

            await tester.pumpWidget(buildTestableRoleSelectionScreen());
            await tester.pumpAndSettle();

            expect(find.byType(RoleSelectionScreen), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );
      }
    });
  });
}
