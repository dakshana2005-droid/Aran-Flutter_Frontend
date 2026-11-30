import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aran/app/routes/app_router.dart';
import 'package:aran/modules/aran/authentication/models/registration_draft.dart';
import 'package:aran/modules/aran/authentication/screens/account_success_screen.dart';
import 'package:aran/modules/aran/authentication/screens/role_selection_screen.dart';
import 'package:aran/modules/aran/onboarding/models/provider_profile_draft.dart';
import 'package:aran/modules/aran/onboarding/screens/service_provider_profile_screen.dart';

void main() {
  final sampleProviderDraft = RegistrationDraft(
    fullName: 'Nimal Silva',
    phoneNumber: '+94779876543',
    email: 'nimal@example.lk',
    password: 'Password123!',
    agreedToTerms: true,
    selectedRole: 'service_provider',
  );

  final sampleCustomerDraft = RegistrationDraft(
    fullName: 'Kamal Perera',
    phoneNumber: '+94771234567',
    email: 'kamal@example.lk',
    password: 'Password123!',
    agreedToTerms: true,
    selectedRole: 'customer',
  );

  Widget buildTestableScreen({
    RegistrationDraft? registrationDraft,
    ProviderProfileDraft? initialDraft,
    VoidCallback? onBackPressed,
    ValueChanged<ProviderProfileDraft>? onContinue,
    bool isDebugPreview = false,
    Size? surfaceSize,
  }) {
    return MaterialApp(
      home: ServiceProviderProfileScreen(
        registrationDraft: registrationDraft ?? sampleProviderDraft,
        initialDraft: initialDraft,
        onBackPressed: onBackPressed,
        onContinue: onContinue,
        isDebugPreview: isDebugPreview,
      ),
    );
  }

  group('ServiceProviderProfileScreen Widget Tests', () {
    testWidgets(
      'renders emblem, Tamil wordmark, headings, description, and sections',
      (tester) async {
        await tester.pumpWidget(buildTestableScreen());

        // 1. Branding: ARAN Emblem and custom Tamil wordmark (strictly no English ARAN)
        expect(find.bySemanticsLabel('ARAN Emblem'), findsOneWidget);
        expect(find.bySemanticsLabel('அரண் Wordmark'), findsOneWidget);
        expect(find.text('ARAN'), findsNothing);

        // 2. Headings
        expect(
          find.text('Complete Your\nService Provider Profile'),
          findsOneWidget,
        );
        expect(
          find.text(
            'Add your service details so customers can find and book you easily.',
          ),
          findsOneWidget,
        );

        // 3. Sections
        expect(
          find.text('Select all the services you provide.'),
          findsOneWidget,
        );
        expect(find.text('Select experience'), findsOneWidget);
        expect(find.text('Enter amount'), findsOneWidget);
        expect(find.text('LKR'), findsOneWidget);
        expect(find.text('Select service area'), findsOneWidget);
        expect(
          find.text('Describe your skills and experience.'),
          findsOneWidget,
        );
        expect(find.text('0 / 300'), findsOneWidget);

        // 4. Buttons
        expect(find.text('Back'), findsOneWidget);
        expect(find.text('Continue'), findsOneWidget);
      },
    );

    testWidgets(
      'confirms complete absence of the removed registration progress indicator',
      (tester) async {
        await tester.pumpWidget(buildTestableScreen());

        // Progress indicator text must not exist
        expect(find.text('Details'), findsNothing);
        expect(find.text('Service Details'), findsNothing);
        expect(find.text('Verify'), findsNothing);
        expect(find.text('Complete'), findsNothing);
        expect(find.text('Step 1'), findsNothing);
        expect(find.text('Step 2'), findsNothing);
        expect(find.text('Step 3'), findsNothing);
      },
    );

    testWidgets('renders all seven offered service options', (tester) async {
      await tester.pumpWidget(buildTestableScreen());

      expect(find.text('Electrical'), findsOneWidget);
      expect(find.text('Plumbing'), findsOneWidget);
      expect(find.text('Appliance Repair'), findsOneWidget);
      expect(find.text('Home Repairs'), findsOneWidget);
      expect(find.text('Cleaning'), findsOneWidget);
      expect(find.text('Carpentry'), findsOneWidget);
      expect(find.text('Painting'), findsOneWidget);
    });

    testWidgets('toggles multiple service selections independently', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestableScreen());

      // Initially no checkmarks
      expect(find.byIcon(Icons.check), findsNothing);

      // Tap Electrical
      final electrical = find.text('Electrical');
      await tester.ensureVisible(electrical);
      await tester.tap(electrical);
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.check), findsNWidgets(1));

      // Tap Plumbing
      final plumbing = find.text('Plumbing');
      await tester.ensureVisible(plumbing);
      await tester.tap(plumbing);
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.check), findsNWidgets(2));

      // Tap Painting
      final painting = find.text('Painting');
      await tester.ensureVisible(painting);
      await tester.tap(painting);
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.check), findsNWidgets(3));

      // Deselect Plumbing
      await tester.ensureVisible(plumbing);
      await tester.tap(plumbing);
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.check), findsNWidgets(2));
    });

    testWidgets('validates required offered services on submit', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestableScreen());

      // Attempt submit without selecting any service
      final continueBtn = find.text('Continue');
      await tester.ensureVisible(continueBtn);
      await tester.tap(continueBtn);
      await tester.pumpAndSettle();

      expect(
        find.text('Please select at least one offered service.'),
        findsOneWidget,
      );
    });

    testWidgets('validates years of experience selection', (tester) async {
      await tester.pumpWidget(buildTestableScreen());

      // Select Electrical service
      await tester.tap(find.text('Electrical'));
      await tester.pumpAndSettle();

      // Submit without experience
      final continueBtn = find.text('Continue');
      await tester.ensureVisible(continueBtn);
      await tester.tap(continueBtn);
      await tester.pumpAndSettle();

      expect(
        find.text('Please select your years of experience.'),
        findsOneWidget,
      );

      // Now open experience dropdown and select '3–4 years'
      final dropdown =
          find.byKey(const Key('provider_profile_experience_dropdown'));
      await tester.ensureVisible(dropdown);
      await tester.tap(dropdown);
      await tester.pumpAndSettle();

      await tester.tap(find.text('3–4 years').last);
      await tester.pumpAndSettle();

      expect(find.text('3–4 years'), findsOneWidget);
    });

    testWidgets(
      'validates transport fee: required, rejects negative & invalid',
      (tester) async {
        await tester.pumpWidget(buildTestableScreen());

        // 1. Select service and experience to isolate transport fee
        await tester.tap(find.text('Electrical'));
        await tester.pumpAndSettle();

        final expDropdown =
            find.byKey(const Key('provider_profile_experience_dropdown'));
        await tester.ensureVisible(expDropdown);
        await tester.tap(expDropdown);
        await tester.pumpAndSettle();
        await tester.tap(find.text('1–2 years').last);
        await tester.pumpAndSettle();

        // Submit with empty fee
        final continueBtn = find.text('Continue');
        await tester.ensureVisible(continueBtn);
        await tester.tap(continueBtn);
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Please enter a transport fee (enter 0 for free transport).',
          ),
          findsOneWidget,
        );

        // Enter invalid text 'abc'
        final feeField =
            find.byKey(const Key('provider_profile_fee_field'));
        await tester.ensureVisible(feeField);
        await tester.enterText(feeField, 'abc');
        await tester.tap(continueBtn);
        await tester.pumpAndSettle();

        expect(
          find.text('Please enter a valid non-negative transport amount.'),
          findsOneWidget,
        );

        // Enter negative fee '-50'
        await tester.enterText(feeField, '-50');
        await tester.tap(continueBtn);
        await tester.pumpAndSettle();

        expect(
          find.text('Please enter a valid non-negative transport amount.'),
          findsOneWidget,
        );

        // Enter valid zero fee (0 for free transport)
        await tester.enterText(feeField, '0');
        await tester.tap(continueBtn);
        await tester.pumpAndSettle();

        // Fee error should be cleared
        expect(
          find.text('Please enter a valid non-negative transport amount.'),
          findsNothing,
        );
      },
    );

    testWidgets(
      'service area dropdown allows district selection and clearing',
      (tester) async {
        await tester.pumpWidget(buildTestableScreen());

        final areaDropdown =
            find.byKey(const Key('provider_profile_area_dropdown'));
        await tester.ensureVisible(areaDropdown);
        await tester.tap(areaDropdown);
        await tester.pumpAndSettle();

        // Select 'Colombo'
        await tester.tap(find.text('Colombo').last);
        await tester.pumpAndSettle();

        expect(find.text('Colombo'), findsOneWidget);

        // Re-open and clear
        await tester.ensureVisible(areaDropdown);
        await tester.tap(areaDropdown);
        await tester.pumpAndSettle();
        await tester.tap(find.text('None (Clear selection)').last);
        await tester.pumpAndSettle();

        expect(find.text('Select service area'), findsOneWidget);
      },
    );

    testWidgets(
      'validates About You: required, live counter, unicode support, 300 limit',
      (tester) async {
        await tester.pumpWidget(buildTestableScreen());

        final aboutField = find.widgetWithText(
          TextFormField,
          'Describe your skills and experience.',
        );
        await tester.ensureVisible(aboutField);

        // Counter initially 0 / 300
        expect(find.text('0 / 300'), findsOneWidget);

        // Enter Unicode Tamil / Sinhala text
        const testInput = 'அரண் கைவினைஞர்';
        await tester.enterText(aboutField, testInput);
        await tester.pumpAndSettle();

        final expectedCount = testInput.characters.length;
        expect(find.text('$expectedCount / 300'), findsOneWidget);

        // Enter whitespace-only and attempt submit
        await tester.enterText(aboutField, '   ');
        await tester.pumpAndSettle();

        final continueBtn = find.text('Continue');
        await tester.ensureVisible(continueBtn);
        await tester.tap(continueBtn);
        await tester.pumpAndSettle();

        expect(
          find.text('Please describe your skills and experience.'),
          findsOneWidget,
        );
      },
    );

    testWidgets('successful submission triggers callback with complete draft', (
      tester,
    ) async {
      ProviderProfileDraft? submittedDraft;

      await tester.pumpWidget(
        buildTestableScreen(onContinue: (draft) => submittedDraft = draft),
      );

      // 1. Select services
      await tester.tap(find.text('Electrical'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Plumbing'));
      await tester.pumpAndSettle();

      // 2. Select experience
      final expDropdown =
          find.byKey(const Key('provider_profile_experience_dropdown'));
      await tester.ensureVisible(expDropdown);
      await tester.tap(expDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('5–10 years').last);
      await tester.pumpAndSettle();

      // 3. Enter transport fee
      final feeField =
          find.byKey(const Key('provider_profile_fee_field'));
      await tester.ensureVisible(feeField);
      await tester.enterText(feeField, '450');
      await tester.pumpAndSettle();

      // 4. Select service area
      final areaDropdown =
          find.byKey(const Key('provider_profile_area_dropdown'));
      await tester.ensureVisible(areaDropdown);
      await tester.tap(areaDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Colombo').last);
      await tester.pumpAndSettle();

      // 5. Enter About You
      final aboutField =
          find.byKey(const Key('provider_profile_about_field'));
      await tester.ensureVisible(aboutField);
      await tester.enterText(
        aboutField,
        'Certified electrician and plumber with over 8 years of residential experience.',
      );
      await tester.pumpAndSettle();

      // 6. Submit
      final continueBtn =
          find.byKey(const Key('provider_profile_continue_button'));
      await tester.ensureVisible(continueBtn);
      await tester.tap(continueBtn);
      await tester.pumpAndSettle();

      expect(submittedDraft, isNotNull);
      expect(
        submittedDraft!.selectedServices,
        containsAll(['electrical', 'plumbing']),
      );
      expect(submittedDraft!.experienceYears, '5–10 years');
      expect(submittedDraft!.transportFee, 450.0);
      expect(submittedDraft!.serviceArea, 'Colombo');
      expect(
        submittedDraft!.aboutYou,
        'Certified electrician and plumber with over 8 years of residential experience.',
      );
    });

    testWidgets('enforces Customer access restriction view', (tester) async {
      await tester.pumpWidget(
        buildTestableScreen(
          registrationDraft: sampleCustomerDraft,
          isDebugPreview: false,
        ),
      );

      expect(find.text('Service Provider Access Only'), findsOneWidget);
      expect(
        find.text(
          'This profile completion screen is specifically for service provider accounts. Your registered profile role is Customer.',
        ),
        findsOneWidget,
      );
      expect(find.text('Return to Home'), findsOneWidget);
      expect(find.text('Offered Services *'), findsNothing);
    });

    testWidgets('displays debug preview banner when in debug preview mode', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestableScreen(isDebugPreview: true));

      expect(find.text('UI Preview — Provider Onboarding'), findsOneWidget);
    });

    testWidgets('back buttons invoke back handler safely', (tester) async {
      int backCount = 0;

      await tester.pumpWidget(
        buildTestableScreen(onBackPressed: () => backCount++),
      );

      // Top-left circular back button
      final circularBack =
          find.byKey(const Key('provider_profile_top_back_button'));
      await tester.tap(circularBack);
      await tester.pumpAndSettle();
      expect(backCount, 1);

      // Bottom Back button
      final bottomBack =
          find.byKey(const Key('provider_profile_bottom_back_button'));
      await tester.ensureVisible(bottomBack);
      await tester.tap(bottomBack);
      await tester.pumpAndSettle();
      expect(backCount, 2);
    });

    testWidgets(
      'navigates to Screen 08 (AccountSuccessScreen) when valid provider form continues via GoRouter',
      (tester) async {
        final router = createRouter(
          initialLocation: AppRoutes.providerProfileOnboarding,
        );
        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();

        // Fill form
        await tester.tap(find.text('Electrical'));
        await tester.pumpAndSettle();

        final expDropdown =
            find.byKey(const Key('provider_profile_experience_dropdown'));
        await tester.ensureVisible(expDropdown);
        await tester.tap(expDropdown);
        await tester.pumpAndSettle();
        await tester.tap(find.text('3–4 years').last);
        await tester.pumpAndSettle();

        final feeField =
            find.byKey(const Key('provider_profile_fee_field'));
        await tester.ensureVisible(feeField);
        await tester.enterText(feeField, '500');
        await tester.pumpAndSettle();

        final aboutField =
            find.byKey(const Key('provider_profile_about_field'));
        await tester.ensureVisible(aboutField);
        await tester.enterText(aboutField, 'Professional electrician');
        await tester.pumpAndSettle();

        // Tap Continue
        final continueBtn =
            find.byKey(const Key('provider_profile_continue_button'));
        await tester.ensureVisible(continueBtn);
        await tester.tap(continueBtn);
        await tester.pumpAndSettle();

        // Reaches Screen 08 (AccountSuccessScreen)
        expect(find.byType(AccountSuccessScreen), findsOneWidget);
      },
    );

    testWidgets(
      'returns to Screen 07 (RoleSelectionScreen) when Back is pressed via GoRouter',
      (tester) async {
        final router = createRouter(initialLocation: AppRoutes.roleSelection);
        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();

        // Navigate to Screen 09
        await tester.tap(find.byKey(const Key('role_card_service_provider')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const Key('role_selection_continue_button')),
        );
        await tester.tap(
          find.byKey(const Key('role_selection_continue_button')),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ServiceProviderProfileScreen), findsOneWidget);

        // Tap Back button on Screen 09
        final backBtn =
            find.byKey(const Key('provider_profile_bottom_back_button'));
        await tester.ensureVisible(backBtn);
        await tester.tap(backBtn);
        await tester.pumpAndSettle();

        // Returns to Screen 07 (RoleSelectionScreen)
        expect(find.byType(RoleSelectionScreen), findsOneWidget);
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

          await tester.pumpWidget(buildTestableScreen());
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(
            find.text('Complete Your\nService Provider Profile'),
            findsOneWidget,
          );
        },
      );
    }
  });
}
