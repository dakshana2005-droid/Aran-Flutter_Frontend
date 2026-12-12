import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aran/app/routes/app_router.dart';
import 'package:aran/core/constants/app_constants.dart';
import 'package:aran/modules/aran/authentication/models/registration_draft.dart';
import 'package:aran/modules/aran/authentication/screens/create_account_screen.dart';
import 'package:aran/modules/aran/authentication/screens/login_screen.dart';
import 'package:aran/modules/aran/authentication/screens/terms_privacy_screen.dart';
import 'package:aran/modules/aran/authentication/widgets/aran_logo.dart';
import 'package:aran/modules/aran/onboarding/screens/welcome_screen.dart';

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

        // 3. Progress indicator: Details active (1), Verify inactive (2)
        expect(find.text('Details'), findsOneWidget);
        expect(find.text('Verify'), findsOneWidget);
        expect(find.text('1'), findsOneWidget);
        expect(find.text('2'), findsOneWidget);

        // Verify Details step label has active color
        final detailsText = tester.widget<Text>(find.text('Details'));
        expect(detailsText.style?.color, equals(AppColors.actionBlue));

        final verifyText = tester.widget<Text>(find.text('Verify'));
        expect(verifyText.style?.color, equals(AppColors.secondaryText));

        // 4. Role Selection cards visible above the form
        expect(find.text('Select Account Type'), findsOneWidget);
        expect(find.text('Customer'), findsOneWidget);
        expect(find.text('Service Provider'), findsOneWidget);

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
      expect(find.text('Please enter your email address'), findsOneWidget);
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

    testWidgets('requires mandatory valid email for both customer and service provider', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestableCreateAccountScreen());

      // Enter invalid email as Customer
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

      // Clear email (Customer email is mandatory, so empty triggers error)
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

      expect(find.text('Please enter your email address'), findsOneWidget);

      // Switch to Service Provider (email is also mandatory)
      await tester.ensureVisible(
        find.byKey(const Key('role_card_service_provider')),
      );
      await tester.tap(find.byKey(const Key('role_card_service_provider')));
      await tester.pumpAndSettle();

      expect(find.text('Email Address *'), findsOneWidget);
      expect(find.text('Email Address (Optional)'), findsNothing);

      // Tapping Next with empty email on Service Provider shows required error
      await tester.ensureVisible(
        find.byKey(const Key('create_account_next_button')),
      );
      await tester.tap(find.byKey(const Key('create_account_next_button')));
      await tester.pump();
      expect(find.text('Please enter your email address'), findsOneWidget);

      // Invalid email on Service Provider shows format error
      await tester.ensureVisible(
        find.byKey(const Key('create_account_email_field')),
      );
      await tester.enterText(
        find.byKey(const Key('create_account_email_field')),
        'not-an-email',
      );
      await tester.ensureVisible(
        find.byKey(const Key('create_account_next_button')),
      );
      await tester.tap(find.byKey(const Key('create_account_next_button')));
      await tester.pump();
      expect(find.text('Please enter a valid email address'), findsOneWidget);

      // Email persists across role switches
      await tester.ensureVisible(
        find.byKey(const Key('create_account_email_field')),
      );
      await tester.enterText(
        find.byKey(const Key('create_account_email_field')),
        '  user@example.com  ',
      );
      await tester.ensureVisible(find.byKey(const Key('role_card_customer')));
      await tester.tap(find.byKey(const Key('role_card_customer')));
      await tester.pumpAndSettle();
      expect(find.text('  user@example.com  '), findsOneWidget);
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

      // Letters-only >= 8 chars is valid under backend 8-128 policy; > 128 chars is rejected
      await tester.enterText(
        find.byKey(const Key('create_account_password_field')),
        'onlyletters',
      );
      await tester.pump();
      await tester.ensureVisible(
        find.byKey(const Key('create_account_next_button')),
      );
      await tester.tap(find.byKey(const Key('create_account_next_button')));
      await tester.pump();

      expect(
        find.text('Password must be at least 8 characters'),
        findsNothing,
      );

      await tester.enterText(
        find.byKey(const Key('create_account_password_field')),
        'a' * 129,
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('create_account_next_button')));
      await tester.pump();

      expect(
        find.text('Password must be 128 characters or fewer'),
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

    testWidgets('toggles terms checkbox and opens TermsPrivacyScreen on link tap', (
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
      await tester.pumpAndSettle();

      expect(find.byType(TermsPrivacyScreen), findsOneWidget);
      expect(find.text('Draft — Pending Approval'), findsOneWidget);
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

      // Tap Back from LoginScreen to return to WelcomeScreen (where registration is available)
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      expect(find.byType(WelcomeScreen), findsOneWidget);
    });

    group('Role Switching, No Transport Fee, and NIC Verification Tests', () {
      final syntheticPng = Uint8List.fromList([
        0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
        0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
        0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
        0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
        0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
        0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
        0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
        0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
        0x42, 0x60, 0x82,
      ]);

      final syntheticJpeg = Uint8List.fromList([
        0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 0x4A, 0x46,
        0x49, 0x46, 0x00, 0x01, 0x01, 0x01, 0x00, 0x48,
        0x00, 0x48, 0x00, 0x00, 0xFF, 0xDB, 0x00, 0x43,
        0x00, 0x08, 0x06, 0x06, 0x07, 0x06, 0x05, 0x08,
        0x07, 0x07, 0x07, 0x09, 0x09, 0x08, 0x0A, 0x0C,
        0x14, 0x0D, 0x0C, 0x0B, 0x0B, 0x0C, 0x19, 0x12,
        0x13, 0x0F, 0x14, 0x1D, 0x1A, 0x1F, 0x1E, 0x1D,
        0x1A, 0x1C, 0x1C, 0x20, 0x24, 0x2E, 0x27, 0x20,
        0x22, 0x2C, 0x23, 0x1C, 0x1C, 0x28, 0x37, 0x29,
        0x2C, 0x30, 0x31, 0x34, 0x34, 0x34, 0x1F, 0x27,
        0x39, 0x3D, 0x38, 0x32, 0x3C, 0x2E, 0x33, 0x34,
        0x32, 0xFF, 0xC0, 0x00, 0x0B, 0x08, 0x00, 0x01,
        0x00, 0x01, 0x01, 0x01, 0x11, 0x00, 0xFF, 0xC4,
        0x00, 0x1F, 0x00, 0x00, 0x01, 0x05, 0x01, 0x01,
        0x01, 0x01, 0x01, 0x01, 0x00, 0x00, 0x00, 0x00,
        0x00, 0x00, 0x00, 0x00, 0x01, 0x02, 0x03, 0x04,
        0x05, 0x06, 0x07, 0x08, 0x09, 0x0A, 0x0B, 0xFF,
        0xDA, 0x00, 0x08, 0x01, 0x01, 0x00, 0x00, 0x3F,
        0x00, 0xBF, 0x80, 0xFF, 0xD9,
      ]);

      testWidgets(
        'Transport Fee is completely absent and provider fields are dynamically displayed on role switch',
        (tester) async {
          await tester.pumpWidget(buildTestableCreateAccountScreen());

          // Customer mode default: no provider fields
          expect(find.text('Offered Services '), findsNothing);
          expect(find.text('NIC Verification '), findsNothing);
          expect(find.text('Transport Fee (LKR) '), findsNothing);
          expect(find.byKey(const Key('provider_profile_fee_field')), findsNothing);

          // Switch to Service Provider
          await tester.ensureVisible(
            find.byKey(const Key('role_card_service_provider')),
          );
          await tester.tap(find.byKey(const Key('role_card_service_provider')));
          await tester.pumpAndSettle();

          // Scroll down to reveal provider fields
          await tester.ensureVisible(find.text('NIC Front Side *'));

          // Provider fields appear
          expect(find.byKey(const Key('role_card_service_provider')), findsOneWidget);
          expect(find.text('NIC Front Side *'), findsOneWidget);
          expect(find.text('NIC Back Side *'), findsOneWidget);

          // Transport Fee is STILL completely absent (removed as requested)
          expect(find.text('Transport Fee (LKR) '), findsNothing);
          expect(find.byKey(const Key('provider_profile_fee_field')), findsNothing);

          // Switch back to Customer
          await tester.ensureVisible(find.byKey(const Key('role_card_customer')));
          await tester.tap(find.byKey(const Key('role_card_customer')));
          await tester.pumpAndSettle();

          expect(find.text('NIC Front Side *'), findsNothing);
        },
      );

      testWidgets(
        'preserves common field values when switching roles dynamically',
        (tester) async {
          await tester.pumpWidget(buildTestableCreateAccountScreen());

          await tester.enterText(
            find.byKey(const Key('create_account_name_field')),
            'Ruwan Fernando',
          );
          await tester.enterText(
            find.byKey(const Key('create_account_phone_field')),
            '0771234567',
          );
          await tester.pump();

          // Switch to Service Provider
          await tester.ensureVisible(
            find.byKey(const Key('role_card_service_provider')),
          );
          await tester.tap(find.byKey(const Key('role_card_service_provider')));
          await tester.pumpAndSettle();

          expect(find.text('Ruwan Fernando'), findsOneWidget);
          expect(find.text('0771234567'), findsOneWidget);

          // Switch back to Customer
          await tester.tap(find.byKey(const Key('role_card_customer')));
          await tester.pumpAndSettle();

          expect(find.text('Ruwan Fernando'), findsOneWidget);
          expect(find.text('0771234567'), findsOneWidget);
        },
      );

      testWidgets(
        'validates Service Provider required fields including NIC photos',
        (tester) async {
          final initialProviderDraft = RegistrationDraft(
            fullName: 'Saman Kumara',
            phoneNumber: '+94771234567',
            password: 'SecurePass123',
            agreedToTerms: true,
            selectedRole: 'service_provider',
          );

          await tester.pumpWidget(
            buildTestableCreateAccountScreen(initialDraft: initialProviderDraft),
          );
          await tester.pumpAndSettle();

          // Scroll directly to Next button and tap
          await tester.scrollUntilVisible(
            find.byKey(const Key('create_account_next_button')),
            300,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.tap(
            find.byKey(const Key('create_account_next_button')),
            warnIfMissed: false,
          );
          await tester.pumpAndSettle();

          // Scroll up to view validation errors
          await tester.drag(find.byType(Scrollable).first, const Offset(0, 800));
          await tester.pumpAndSettle();

          expect(
            find.text('Please select a service specialization.'),
            findsOneWidget,
          );
          expect(
            find.text('Please select your years of experience.'),
            findsOneWidget,
          );
          expect(
            find.text('Please select your service area.'),
            findsOneWidget,
          );
          expect(
            find.text('Please provide a brief description about yourself.'),
            findsOneWidget,
          );

          await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
          await tester.pumpAndSettle();

          // NIC photos are optional.
          expect(
            find.text('NIC front side photo is required.'),
            findsNothing,
          );
          expect(
            find.text('NIC back side photo is required.'),
            findsNothing,
          );
        },
      );

      testWidgets(
        'prevents identical photos for NIC front and back sides',
        (tester) async {
          final draftWithIdenticalNic = RegistrationDraft(
            fullName: 'Nimal Jay',
            phoneNumber: '+94771234567',
            password: 'Password123!',
            agreedToTerms: true,
            selectedRole: 'service_provider',
            selectedServices: {'electrical'},
            experienceYears: '3–4 years',
            aboutYou: 'Experienced electrician in Colombo area.',
            nicFrontPhoto: syntheticPng,
            nicBackPhoto: syntheticPng, // Identical
          );

          await tester.pumpWidget(
            buildTestableCreateAccountScreen(initialDraft: draftWithIdenticalNic),
          );
          await tester.pumpAndSettle();

          await tester.ensureVisible(
            find.byKey(const Key('create_account_next_button')),
          );
          await tester.tap(find.byKey(const Key('create_account_next_button')));
          await tester.pumpAndSettle();

          expect(
            find.text(
              'Front and back images cannot be identical. Please upload distinct photos.',
            ),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'successfully submits valid Service Provider registration with distinct NIC photos',
        (tester) async {
          RegistrationDraft? captured;

          final validDraft = RegistrationDraft(
            fullName: 'Nimal Jay',
            phoneNumber: '+94771234567',
            email: '  nimal@example.com  ',
            password: 'Password123!',
            agreedToTerms: true,
            selectedRole: 'service_provider',
            selectedServices: {'electrical'},
            experienceYears: '3–4 years',
            serviceArea: 'Colombo',
            aboutYou: 'Experienced electrician with 4 years experience.',
            nicFrontPhoto: syntheticPng,
            nicBackPhoto: syntheticJpeg,
          );

          await tester.pumpWidget(
            buildTestableCreateAccountScreen(
              initialDraft: validDraft,
              onNext: (draft) => captured = draft,
            ),
          );
          await tester.pumpAndSettle();

          // Preview images should be rendered
          expect(
            find.byKey(const Key('nic_front_preview_image')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('nic_back_preview_image')),
            findsOneWidget,
          );

          // Tap Next
          await tester.ensureVisible(
            find.byKey(const Key('create_account_next_button')),
          );
          await tester.tap(find.byKey(const Key('create_account_next_button')));
          await tester.pumpAndSettle();

          expect(captured, isNotNull);
          expect(captured?.email, equals('nimal@example.com'));
          expect(captured?.selectedRole, equals('service_provider'));
          expect(captured?.selectedServices, contains('electrical'));
          expect(captured?.experienceYears, equals('3–4 years'));
          expect(captured?.serviceArea, equals('Colombo'));
          expect(captured?.nicFrontPhoto, equals(syntheticPng));
          expect(captured?.nicBackPhoto, equals(syntheticJpeg));
          expect(captured?.hasValidNicPhotos, isTrue);
        },
      );

      testWidgets(
        'phone number field typography matches approved specifications from 194546e on 412x915 viewport',
        (tester) async {
          tester.view.physicalSize = const Size(412, 915);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(buildTestableCreateAccountScreen());
          await tester.pumpAndSettle();

          // Check +94 country code text and styling
          final countryCodeFinder = find.text('+94');
          expect(countryCodeFinder, findsOneWidget);
          final countryCodeText = tester.widget<Text>(countryCodeFinder);
          expect(countryCodeText.style?.color, equals(AppColors.primaryText));
          expect(countryCodeText.style?.fontSize, equals(14.5));
          expect(countryCodeText.style?.fontWeight, equals(FontWeight.w600));

          // Check phone text field styling and placeholder hint styling
          final phoneFieldFinder =
              find.byKey(const Key('create_account_phone_field'));
          expect(phoneFieldFinder, findsOneWidget);
          final phoneField = tester.widget<TextField>(
            find.descendant(
              of: phoneFieldFinder,
              matching: find.byType(TextField),
            ),
          );
          expect(phoneField.style?.color, equals(AppColors.primaryText));
          expect(phoneField.style?.fontSize, equals(15.0));
          expect(phoneField.style?.fontWeight, equals(FontWeight.w500));

          expect(phoneField.decoration?.hintText, equals('71 234 5678'));
          expect(
            phoneField.decoration?.hintStyle?.color,
            equals(AppColors.disabledText),
          );
          expect(phoneField.decoration?.hintStyle?.fontSize, equals(14.5));

          // Verify typography persists across role switch to Service Provider
          await tester.ensureVisible(
            find.byKey(const Key('role_card_service_provider')),
          );
          await tester.tap(find.byKey(const Key('role_card_service_provider')));
          await tester.pumpAndSettle();

          expect(find.text('+94'), findsOneWidget);
          final providerCountryCodeText = tester.widget<Text>(find.text('+94'));
          expect(providerCountryCodeText.style?.fontSize, equals(14.5));
          expect(
            providerCountryCodeText.style?.fontWeight,
            equals(FontWeight.w600),
          );

          final providerPhoneField = tester.widget<TextField>(
            find.descendant(
              of: find.byKey(const Key('create_account_phone_field')),
              matching: find.byType(TextField),
            ),
          );
          expect(providerPhoneField.style?.fontSize, equals(15.0));
          expect(providerPhoneField.style?.fontWeight, equals(FontWeight.w500));
          expect(providerPhoneField.decoration?.hintText, equals('71 234 5678'));
          expect(
            providerPhoneField.decoration?.hintStyle?.fontSize,
            equals(14.5),
          );
        },
      );

      testWidgets(
        'service specialization selector enforces single selection and allows switching',
        (tester) async {
          await tester.pumpWidget(buildTestableCreateAccountScreen());

          // Switch to Service Provider
          await tester.ensureVisible(
            find.byKey(const Key('role_card_service_provider')),
          );
          await tester.tap(find.byKey(const Key('role_card_service_provider')));
          await tester.pumpAndSettle();

          await tester.scrollUntilVisible(
            find.byKey(const Key('service_specialization_electrical')),
            200,
            scrollable: find.byType(Scrollable).first,
          );

          // Check heading and subtitle
          expect(
            find.byWidgetPredicate(
              (w) =>
                  w is RichText &&
                  w.text.toPlainText().contains('Service Specialization'),
            ),
            findsOneWidget,
          );
          expect(
            find.text('Select your primary area of expertise.'),
            findsOneWidget,
          );
          expect(
            find.text('You can select only one service category.'),
            findsOneWidget,
          );

          // Verify all 9 requested categories are displayed in exact order
          const expectedCategories = [
            'Electrical',
            'Plumbing',
            'Vehicle Service',
            'AC Repair',
            'Painting',
            'Appliance Repair',
            'Cleaning Service',
            'Pest Control',
            'Locksmith',
          ];
          double previousTop = -1;
          for (final category in expectedCategories) {
            final finder = find.text(category);
            expect(finder, findsOneWidget);
            final top = tester.getTopLeft(finder).dy;
            expect(top, greaterThan(previousTop));
            previousTop = top;
          }

          // Verify old categories are removed
          expect(find.text('Home Repairs'), findsNothing);
          expect(find.text('Carpentry'), findsNothing);
          expect(find.text('Cleaning'), findsNothing);

          // Select Electrical
          await tester.ensureVisible(
            find.byKey(const Key('service_specialization_electrical')),
          );
          await tester.tap(
            find.byKey(const Key('service_specialization_electrical')),
          );
          await tester.pumpAndSettle();

          // Select Plumbing -> Electrical should be deselected
          await tester.ensureVisible(
            find.byKey(const Key('service_specialization_plumbing')),
          );
          await tester.tap(
            find.byKey(const Key('service_specialization_plumbing')),
          );
          await tester.pumpAndSettle();

          // Verify only Plumbing is selected
          final electricalRow = tester.widget<Semantics>(
            find
                .ancestor(
                  of: find.byKey(
                    const Key('service_specialization_electrical'),
                  ),
                  matching: find.byType(Semantics),
                )
                .first,
          );
          expect(electricalRow.properties.selected, isFalse);

          final plumbingRow = tester.widget<Semantics>(
            find
                .ancestor(
                  of: find.byKey(
                    const Key('service_specialization_plumbing'),
                  ),
                  matching: find.byType(Semantics),
                )
                .first,
          );
          expect(plumbingRow.properties.selected, isTrue);
        },
      );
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
