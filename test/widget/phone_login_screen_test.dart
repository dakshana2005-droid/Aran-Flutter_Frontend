import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aran/app/routes/app_router.dart';
import 'package:aran/core/constants/app_constants.dart';
import 'package:aran/modules/aran/authentication/screens/login_screen.dart';
import 'package:aran/modules/aran/authentication/screens/phone_login_screen.dart';
import 'package:aran/modules/aran/authentication/widgets/aran_logo.dart';
import 'package:aran/modules/aran/home/screens/aran_home_screen.dart';

void main() {
  Widget buildTestablePhoneLoginScreen({
    VoidCallback? onBackPressed,
    VoidCallback? onEmailPhonePressed,
    VoidCallback? onGuestPressed,
    void Function(String normalizedPhoneNumber)? onSendOtp,
    void Function(String provider)? onSocialLogin,
  }) {
    return MaterialApp(
      home: PhoneLoginScreen(
        onBackPressed: onBackPressed,
        onEmailPhonePressed: onEmailPhonePressed,
        onGuestPressed: onGuestPressed,
        onSendOtp: onSendOtp,
        onSocialLogin: onSocialLogin,
      ),
    );
  }

  Widget buildRoutedApp({String initialLocation = AppRoutes.phoneLogin}) {
    final router = createRouter(initialLocation: initialLocation);
    return MaterialApp.router(routerConfig: router);
  }

  group('PhoneLoginScreen Widget Tests', () {
    testWidgets(
      'renders Phone OTP Screen layout, emblem, Tamil wordmark, and default controls',
      (tester) async {
        await tester.pumpWidget(buildTestablePhoneLoginScreen());

        // 1. Logo and Tamil wordmark rendering
        expect(find.byType(AranLogo), findsOneWidget);
        expect(find.bySemanticsLabel('அரண்'), findsOneWidget);

        // Verify no English "ARAN" text
        expect(find.text('ARAN'), findsNothing);

        // 2. Heading and Subtitle
        expect(find.text('Welcome Back!'), findsOneWidget);
        expect(find.text('Login with your phone number'), findsOneWidget);

        // 3. Segmented control with Phone OTP active
        expect(find.text('Email / Phone'), findsOneWidget);
        expect(find.text('Phone OTP'), findsOneWidget);

        final emailPhoneText = tester.widget<Text>(find.text('Email / Phone'));
        expect(emailPhoneText.style?.color, equals(AppColors.darkNavy));

        final phoneOtpText = tester.widget<Text>(find.text('Phone OTP'));
        expect(phoneOtpText.style?.color, equals(Colors.white));

        // 4. Country code & flag & phone input
        expect(find.text('+94'), findsOneWidget);
        expect(find.byType(Image), findsWidgets);
        expect(find.text('Enter Phone Number'), findsOneWidget);

        // 5. OTP SMS notice & info icon
        expect(
          find.text(
            "We'll send a One-Time Password (OTP) to your mobile number by SMS.",
          ),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.info_outline_rounded), findsOneWidget);

        // 6. Send OTP Primary Action Button
        expect(find.text('Send OTP'), findsOneWidget);
        expect(find.byIcon(Icons.arrow_forward_rounded), findsOneWidget);

        // 7. Social Providers
        expect(find.text('or continue with'), findsOneWidget);
        expect(find.text('Google'), findsOneWidget);
        expect(find.text('Apple'), findsOneWidget);

        // 8. Verify Screen 02 excluded elements are NOT present
        expect(find.text('Password'), findsNothing);
        expect(find.text('Remember me'), findsNothing);
        expect(find.text('Forgot Password?'), findsNothing);
        expect(find.text('Register'), findsNothing);
      },
    );

    test('normalizes various Sri Lankan phone number formats accurately', () {
      expect(
        PhoneLoginScreen.normalizePhoneNumber('0771234567'),
        equals('+94771234567'),
      );
      expect(
        PhoneLoginScreen.normalizePhoneNumber('771234567'),
        equals('+94771234567'),
      );
      expect(
        PhoneLoginScreen.normalizePhoneNumber('+94771234567'),
        equals('+94771234567'),
      );
      expect(
        PhoneLoginScreen.normalizePhoneNumber('94771234567'),
        equals('+94771234567'),
      );
      expect(
        PhoneLoginScreen.normalizePhoneNumber('071 234 5678'),
        equals('+94712345678'),
      );
      expect(
        PhoneLoginScreen.normalizePhoneNumber('077-123-4567'),
        equals('+94771234567'),
      );
    });

    testWidgets(
      'validates empty and invalid mobile numbers on Send OTP tap',
      (tester) async {
        await tester.pumpWidget(buildTestablePhoneLoginScreen());

        // 1. Tap with empty field
        await tester.tap(find.text('Send OTP'));
        await tester.pumpAndSettle();

        expect(find.text('Please enter your phone number'), findsOneWidget);

        // 2. Enter invalid incomplete number
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Enter Phone Number'),
          '12345',
        );
        await tester.tap(find.text('Send OTP'));
        await tester.pumpAndSettle();

        expect(
          find.text('Please enter a valid 9 or 10-digit mobile number'),
          findsOneWidget,
        );

        // 3. Enter landline number (non-mobile, e.g., 0112345678)
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Enter Phone Number'),
          '0112345678',
        );
        await tester.tap(find.text('Send OTP'));
        await tester.pumpAndSettle();

        expect(
          find.text('Please enter a valid 9 or 10-digit mobile number'),
          findsOneWidget,
        );

        // 4. Enter valid mobile number
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Enter Phone Number'),
          '0771234567',
        );
        await tester.tap(find.text('Send OTP'));
        await tester.pumpAndSettle();

        expect(find.text('Please enter your phone number'), findsNothing);
        expect(
          find.text('Please enter a valid 9 or 10-digit mobile number'),
          findsNothing,
        );
      },
    );

    testWidgets(
      'submits valid phone number and reports pending backend integration without false SMS success',
      (tester) async {
        String? submittedPhone;
        await tester.pumpWidget(
          buildTestablePhoneLoginScreen(
            onSendOtp: (phone) => submittedPhone = phone,
          ),
        );

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Enter Phone Number'),
          '0771234567',
        );
        await tester.tap(find.text('Send OTP'));
        await tester.pump();

        expect(submittedPhone, equals('+94771234567'));

        // Indicates pending backend integration clearly without false SMS success
        expect(
          find.text(
            'OTP service integration is pending. No SMS was sent.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('triggers back navigation on circular back button tap', (
      tester,
    ) async {
      bool backTapped = false;
      await tester.pumpWidget(
        buildTestablePhoneLoginScreen(onBackPressed: () => backTapped = true),
      );

      await tester.tap(find.byTooltip('Back'));
      await tester.pump();

      expect(backTapped, isTrue);
    });

    testWidgets('triggers Email / Phone navigation when tab is tapped', (
      tester,
    ) async {
      bool emailPhoneTapped = false;
      await tester.pumpWidget(
        buildTestablePhoneLoginScreen(
          onEmailPhonePressed: () => emailPhoneTapped = true,
        ),
      );

      await tester.tap(find.text('Email / Phone'));
      await tester.pump();

      expect(emailPhoneTapped, isTrue);
    });

    testWidgets('navigates through GoRouter routes cleanly', (tester) async {
      await tester.pumpWidget(buildRoutedApp());
      await tester.pumpAndSettle();

      expect(find.byType(PhoneLoginScreen), findsOneWidget);

      // Tap Email / Phone tab to return to Login Screen
      await tester.tap(find.text('Email / Phone'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);

      // Navigate back to Phone OTP from Login Screen
      await tester.tap(find.text('Phone OTP'));
      await tester.pumpAndSettle();

      expect(find.byType(PhoneLoginScreen), findsOneWidget);

      // Tap Back button to return to Login Screen
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('handles social login button taps with pending feedback', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestablePhoneLoginScreen());

      await tester.ensureVisible(find.text('Google'));
      await tester.tap(find.text('Google'));
      await tester.pump();

      expect(
        find.text('Google sign-in is pending backend integration.'),
        findsOneWidget,
      );

      await tester.ensureVisible(find.text('Apple'));
      await tester.tap(find.text('Apple'));
      await tester.pump();

      expect(
        find.text('Apple sign-in is pending backend integration.'),
        findsOneWidget,
      );
    });

    group('Responsive and Layout Tests', () {
      testWidgets(
        'renders cleanly on target 412 x 915 logical pixels without overflow',
        (tester) async {
          tester.view.physicalSize = const Size(412, 915);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(buildTestablePhoneLoginScreen());
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.text('Welcome Back!'), findsOneWidget);
          expect(find.text('Login with your phone number'), findsOneWidget);
          expect(find.text('Send OTP'), findsOneWidget);
        },
      );

      testWidgets(
        'renders cleanly on compact screen 320 x 568 without overflow',
        (tester) async {
          tester.view.physicalSize = const Size(320, 568);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(buildTestablePhoneLoginScreen());
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.text('Welcome Back!'), findsOneWidget);
          expect(find.text('Login with your phone number'), findsOneWidget);
          expect(find.text('Send OTP'), findsOneWidget);
        },
      );

      testWidgets(
        'renders cleanly on Android phone 360 x 800 without overflow',
        (tester) async {
          tester.view.physicalSize = const Size(360, 800);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(buildTestablePhoneLoginScreen());
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.text('Welcome Back!'), findsOneWidget);
          expect(find.text('Send OTP'), findsOneWidget);
        },
      );

      testWidgets(
        'renders cleanly on standard phone 390 x 844 without overflow',
        (tester) async {
          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(buildTestablePhoneLoginScreen());
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.text('Welcome Back!'), findsOneWidget);
          expect(find.text('Send OTP'), findsOneWidget);
        },
      );

      testWidgets(
        'renders centered mobile layout on desktop Chrome 1280 x 800 without overflow',
        (tester) async {
          tester.view.physicalSize = const Size(1280, 800);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(buildTestablePhoneLoginScreen());
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.byType(ConstrainedBox), findsWidgets);
          expect(find.text('Welcome Back!'), findsOneWidget);
          expect(find.text('Send OTP'), findsOneWidget);
        },
      );
    });

    group('Continue as Guest Tests', () {
      testWidgets(
        'renders Continue as Guest button below Google/Apple',
        (tester) async {
          await tester.pumpWidget(buildTestablePhoneLoginScreen());
          await tester.pumpAndSettle();

          final guestFinder =
              find.byKey(const Key('login_continue_as_guest_button'));
          expect(guestFinder, findsOneWidget);
          expect(find.text('Continue as Guest'), findsOneWidget);
          expect(find.byIcon(Icons.person_outline_rounded), findsOneWidget);

          final googleRect = tester.getRect(find.text('Google'));
          final appleRect = tester.getRect(find.text('Apple'));
          final guestRect = tester.getRect(guestFinder);

          expect(guestRect.top, greaterThan(googleRect.bottom));
          expect(guestRect.top, greaterThan(appleRect.bottom));
        },
      );

      testWidgets('triggers onGuestPressed callback when tapped', (tester) async {
        bool guestTapped = false;
        await tester.pumpWidget(
          buildTestablePhoneLoginScreen(
            onGuestPressed: () => guestTapped = true,
          ),
        );

        final guestButton =
            find.byKey(const Key('login_continue_as_guest_button'));
        await tester.ensureVisible(guestButton);
        await tester.tap(guestButton);
        await tester.pump();

        expect(guestTapped, isTrue);
      });

      testWidgets(
        'navigates to AranHomeScreen in guest mode without creating fake identity',
        (tester) async {
          await tester.pumpWidget(
            buildRoutedApp(initialLocation: AppRoutes.phoneLogin),
          );
          await tester.pumpAndSettle();

          final guestButton =
              find.byKey(const Key('login_continue_as_guest_button'));
          await tester.ensureVisible(guestButton);
          await tester.tap(guestButton);
          await tester.pumpAndSettle();

          expect(find.byType(AranHomeScreen), findsOneWidget);
          final homeWidget =
              tester.widget<AranHomeScreen>(find.byType(AranHomeScreen));
          expect(homeWidget.isGuest, isTrue);
          expect(homeWidget.draft, isNull);
        },
      );
    });
  });
}
