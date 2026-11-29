import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aran/app/routes/app_router.dart';
import 'package:aran/core/constants/app_constants.dart';
import 'package:aran/modules/aran/authentication/models/registration_draft.dart';
import 'package:aran/modules/aran/authentication/screens/create_account_screen.dart';
import 'package:aran/modules/aran/authentication/screens/login_screen.dart';
import 'package:aran/modules/aran/authentication/widgets/aran_logo.dart';

void main() {
  Widget buildTestableCreateAccountScreen({
    VoidCallback? onBackPressed,
    VoidCallback? onLoginPressed,
    void Function(RegistrationDraft draft)? onNext,
    RegistrationDraft? initialDraft,
  }) {
    return MaterialApp(
      home: CreateAccountScreen(
        onBackPressed: onBackPressed,
        onLoginPressed: onLoginPressed,
        onNext: onNext,
        initialDraft: initialDraft,
      ),
    );
  }

  Widget buildRoutedApp({
    String initialLocation = AppRoutes.register,
  }) {
    final router = createRouter(initialLocation: initialLocation);
    return MaterialApp.router(routerConfig: router);
  }

  group('CreateAccountScreen Widget Tests', () {
    testWidgets(
      'renders Screen 05 layout, emblem, Tamil wordmark, step indicator, and form controls',
      (tester) async {
        await tester.pumpWidget(buildTestableCreateAccountScreen());

        // 1. Branding: Emblem and Tamil wordmark, no English ARAN
        expect(find.byType(AranLogo), findsOneWidget);
        expect(find.bySemanticsLabel('அரண்'), findsOneWidget);
        expect(find.text('ARAN'), findsNothing);

        // 2. Heading and Subtitle
        expect(find.text('Create Your Account'), findsOneWidget);
        expect(
          find.text('Fill in your details to create an account.'),
          findsOneWidget,
        );

        // 3. 3-step progress indicator: Details active (1), Role (2) and Verify (3) inactive
        expect(find.text('Details'), findsOneWidget);
        expect(find.text('Role'), findsOneWidget);
        expect(find.text('Verify'), findsOneWidget);
        expect(find.text('1'), findsOneWidget);
        expect(find.text('2'), findsOneWidget);
        expect(find.text('3'), findsOneWidget);

        // Verify Details step label has active color
        final detailsText = tester.widget<Text>(find.text('Details'));
        expect(detailsText.style?.color, equals(AppColors.actionBlue));

        final roleText = tester.widget<Text>(find.text('Role'));
        expect(roleText.style?.color, equals(AppColors.secondaryText));

        // 4. Five input fields
        expect(find.byKey(const Key('create_account_name_field')), findsOneWidget);
        expect(find.byKey(const Key('create_account_phone_field')), findsOneWidget);
        expect(find.byKey(const Key('create_account_email_field')), findsOneWidget);
        expect(find.byKey(const Key('create_account_password_field')), findsOneWidget);
        expect(
          find.byKey(const Key('create_account_confirm_password_field')),
          findsOneWidget,
        );

        // 5. Country selector +94 and flag
        expect(find.text('+94'), findsOneWidget);

        // 6. Terms checkbox
        expect(
          find.byKey(const Key('create_account_terms_checkbox')),
          findsOneWidget,
        );
        expect(find.text('I agree to the '), findsOneWidget);
        expect(find.text('Terms & Privacy Policy.'), findsOneWidget);

        // 7. Next button
        expect(find.byKey(const Key('create_account_next_button')), findsOneWidget);
        expect(find.text('Next'), findsOneWidget);

        // 8. Login footer
        expect(find.text('Already have an account? '), findsOneWidget);
        expect(find.text('Log In'), findsOneWidget);
      },
    );

    testWidgets('validates required full name and empty input', (tester) async {
      await tester.pumpWidget(buildTestableCreateAccountScreen());

      // Attempt to tap Next without entering any details
      await tester.ensureVisible(
        find.byKey(const Key('create_account_next_button')),
      );
      await tester.tap(find.byKey(const Key('create_account_next_button')));
      await tester.pump();

      expect(find.text('Please enter your full name'), findsOneWidget);
      expect(find.text('Please enter your phone number'), findsOneWidget);
      expect(find.text('Please enter a password'), findsOneWidget);
      expect(
        find.text('Please agree to the Terms & Privacy Policy to continue.'),
        findsOneWidget,
      );
    });

    testWidgets('accepts legitimate Unicode names in Sinhala and Tamil', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestableCreateAccountScreen());

      // Enter Sinhala name
      await tester.enterText(
        find.byKey(const Key('create_account_name_field')),
        'කසුන් පෙරේරා',
      );
      await tester.pump();
      expect(find.text('කසුන් පෙරේරා'), findsOneWidget);

      // Enter Tamil name
      await tester.enterText(
        find.byKey(const Key('create_account_name_field')),
        'கார்த்திக் செல்லத்துரை',
      );
      await tester.pump();
      expect(find.text('கார்த்திக் செல்லத்துரை'), findsOneWidget);
    });

    testWidgets('validates phone number formats and normalizes accurately', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestableCreateAccountScreen());

      // Test normalization helper
      expect(
        CreateAccountScreen.normalizePhoneNumber('0771234567'),
        equals('+94771234567'),
      );
      expect(
        CreateAccountScreen.normalizePhoneNumber('771234567'),
        equals('+94771234567'),
      );
      expect(
        CreateAccountScreen.normalizePhoneNumber('+94771234567'),
        equals('+94771234567'),
      );

      // Enter invalid phone
      await tester.enterText(
        find.byKey(const Key('create_account_phone_field')),
        '12345',
      );
      await tester.pump();

      await tester.ensureVisible(
        find.byKey(const Key('create_account_next_button')),
      );
      await tester.tap(find.byKey(const Key('create_account_next_button')));
      await tester.pump();

      expect(
        find.text('Please enter a valid 9 or 10-digit mobile number'),
        findsOneWidget,
      );
    });

    testWidgets('accepts empty optional email and rejects invalid email format', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestableCreateAccountScreen());

      // Enter invalid email
      await tester.enterText(
        find.byKey(const Key('create_account_email_field')),
        'not-an-email',
      );
      await tester.pump();

      await tester.ensureVisible(
        find.byKey(const Key('create_account_next_button')),
      );
      await tester.tap(find.byKey(const Key('create_account_next_button')));
      await tester.pump();

      expect(find.text('Please enter a valid email address'), findsOneWidget);

      // Clear email (optional)
      await tester.enterText(
        find.byKey(const Key('create_account_email_field')),
        '',
      );
      await tester.pump();

      await tester.ensureVisible(
        find.byKey(const Key('create_account_next_button')),
      );
      await tester.tap(find.byKey(const Key('create_account_next_button')));
      await tester.pump();

      expect(find.text('Please enter a valid email address'), findsNothing);
    });

    testWidgets('enforces password policy (min 8 chars, letter and number)', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestableCreateAccountScreen());

      // Short password
      await tester.enterText(
        find.byKey(const Key('create_account_password_field')),
        'short',
      );
      await tester.pump();

      await tester.ensureVisible(
        find.byKey(const Key('create_account_next_button')),
      );
      await tester.tap(find.byKey(const Key('create_account_next_button')));
      await tester.pump();

      expect(
        find.text('Password must be at least 8 characters'),
        findsOneWidget,
      );

      // Only letters
      await tester.enterText(
        find.byKey(const Key('create_account_password_field')),
        'onlyletters',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('create_account_next_button')));
      await tester.pump();

      expect(
        find.text('Password must contain both letters and numbers'),
        findsOneWidget,
      );
    });

    testWidgets('validates password and confirm password match', (tester) async {
      await tester.pumpWidget(buildTestableCreateAccountScreen());

      await tester.enterText(
        find.byKey(const Key('create_account_password_field')),
        'ValidPass123',
      );
      await tester.enterText(
        find.byKey(const Key('create_account_confirm_password_field')),
        'DifferentPass123',
      );
      await tester.pump();

      await tester.ensureVisible(
        find.byKey(const Key('create_account_next_button')),
      );
      await tester.tap(find.byKey(const Key('create_account_next_button')));
      await tester.pump();

      expect(find.text('Passwords do not match'), findsOneWidget);
    });

    testWidgets('independent visibility toggles for password and confirm password', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestableCreateAccountScreen());

      // Both obscured initially
      expect(find.byTooltip('Show Password'), findsOneWidget);
      expect(find.byTooltip('Show Confirm Password'), findsOneWidget);

      // Toggle password
      await tester.ensureVisible(find.byTooltip('Show Password'));
      await tester.tap(find.byTooltip('Show Password'));
      await tester.pump();

      expect(find.byTooltip('Hide Password'), findsOneWidget);
      expect(find.byTooltip('Show Confirm Password'), findsOneWidget);

      // Toggle confirm password
      await tester.ensureVisible(find.byTooltip('Show Confirm Password'));
      await tester.tap(find.byTooltip('Show Confirm Password'));
      await tester.pump();

      expect(find.byTooltip('Hide Password'), findsOneWidget);
      expect(find.byTooltip('Hide Confirm Password'), findsOneWidget);
    });

    testWidgets('toggles terms checkbox and displays pending legal notice on link tap', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestableCreateAccountScreen());

      // Tap checkbox to toggle
      await tester.ensureVisible(
        find.byKey(const Key('create_account_terms_checkbox')),
      );
      await tester.tap(find.byKey(const Key('create_account_terms_checkbox')));
      await tester.pump();

      final checkbox = tester.widget<Checkbox>(
        find.byKey(const Key('create_account_terms_checkbox')),
      );
      expect(checkbox.value, isTrue);

      // Tap Terms & Privacy Policy link
      await tester.tap(find.text('Terms & Privacy Policy.'));
      await tester.pump();

      expect(
        find.text('Terms & Privacy Policy content is pending official approval.'),
        findsOneWidget,
      );
    });

    testWidgets(
      'builds in-memory RegistrationDraft on valid submission without fake account creation',
      (tester) async {
        RegistrationDraft? capturedDraft;
        await tester.pumpWidget(
          buildTestableCreateAccountScreen(
            onNext: (draft) => capturedDraft = draft,
          ),
        );

        // Fill in valid details
        await tester.enterText(
          find.byKey(const Key('create_account_name_field')),
          'Kavindu Silva',
        );
        await tester.enterText(
          find.byKey(const Key('create_account_phone_field')),
          '0712345678',
        );
        await tester.enterText(
          find.byKey(const Key('create_account_email_field')),
          'kavindu@example.com',
        );
        await tester.enterText(
          find.byKey(const Key('create_account_password_field')),
          'SecurePass123',
        );
        await tester.enterText(
          find.byKey(const Key('create_account_confirm_password_field')),
          'SecurePass123',
        );

        // Agree to terms
        await tester.ensureVisible(
          find.byKey(const Key('create_account_terms_checkbox')),
        );
        await tester.tap(find.byKey(const Key('create_account_terms_checkbox')));
        await tester.pump();

        // Tap Next
        await tester.ensureVisible(
          find.byKey(const Key('create_account_next_button')),
        );
        await tester.tap(find.byKey(const Key('create_account_next_button')));
        await tester.pump();

        expect(capturedDraft, isNotNull);
        expect(capturedDraft?.fullName, equals('Kavindu Silva'));
        expect(capturedDraft?.phoneNumber, equals('+94712345678'));
        expect(capturedDraft?.email, equals('kavindu@example.com'));
        expect(capturedDraft?.password, equals('SecurePass123'));
        expect(capturedDraft?.agreedToTerms, isTrue);
        expect(
          capturedDraft.toString(),
          contains('password: [PROTECTED]'),
        );
      },
    );

    testWidgets('triggers Back button and Log In navigation callbacks', (
      tester,
    ) async {
      bool backTapped = false;
      bool loginTapped = false;

      await tester.pumpWidget(
        buildTestableCreateAccountScreen(
          onBackPressed: () => backTapped = true,
          onLoginPressed: () => loginTapped = true,
        ),
      );

      // Tap Back button
      await tester.tap(find.byTooltip('Back'));
      await tester.pump();
      expect(backTapped, isTrue);

      // Tap Log In
      await tester.ensureVisible(find.text('Log In'));
      await tester.tap(find.text('Log In'));
      await tester.pump();
      expect(loginTapped, isTrue);
    });

    testWidgets('navigates via GoRouter cleanly between Register and Login', (
      tester,
    ) async {
      await tester.pumpWidget(buildRoutedApp());
      await tester.pumpAndSettle();

      expect(find.byType(CreateAccountScreen), findsOneWidget);

      // Tap Log In to return to LoginScreen
      await tester.ensureVisible(find.text('Log In'));
      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);

      // Tap Register to return to CreateAccountScreen
      await tester.ensureVisible(find.text('Register'));
      await tester.tap(find.text('Register'));
      await tester.pumpAndSettle();

      expect(find.byType(CreateAccountScreen), findsOneWidget);

      // Tap Back to return to LoginScreen
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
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

            await tester.pumpWidget(buildTestableCreateAccountScreen());
            await tester.pumpAndSettle();

            expect(find.byType(CreateAccountScreen), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );
      }
    });
  });
}
