import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aran/app/routes/app_router.dart';
import 'package:aran/modules/aran/authentication/screens/create_account_screen.dart';
import 'package:aran/modules/aran/authentication/screens/forgot_password_screen.dart';
import 'package:aran/modules/aran/authentication/screens/login_screen.dart';
import 'package:aran/modules/aran/authentication/screens/otp_verification_screen.dart';
import 'package:aran/modules/aran/authentication/screens/phone_login_screen.dart';
import 'package:aran/modules/aran/authentication/widgets/aran_logo.dart';
import 'package:aran/modules/aran/home/screens/aran_home_screen.dart';
import 'package:aran/modules/aran/onboarding/screens/welcome_screen.dart';

void main() {
  Widget buildTestableLoginScreen({
    VoidCallback? onBackPressed,
    VoidCallback? onGuestPressed,
    VoidCallback? onRegisterPressed,
    VoidCallback? onForgotPasswordPressed,
    void Function(String identifier, String password, bool rememberMe)?
        onLoginSubmit,
  }) {
    return MaterialApp(
      home: LoginScreen(
        onBackPressed: onBackPressed,
        onGuestPressed: onGuestPressed,
        onRegisterPressed: onRegisterPressed,
        onForgotPasswordPressed: onForgotPasswordPressed,
        onLoginSubmit: onLoginSubmit,
      ),
    );
  }

  Widget buildRoutedApp({String initialLocation = AppRoutes.login}) {
    final router = createRouter(initialLocation: initialLocation);
    return MaterialApp.router(routerConfig: router);
  }

  group('LoginScreen Widget Tests', () {
    testWidgets(
      'renders email-only Login Screen layout in exact vertical order without phone/OTP or removed links',
      (tester) async {
        await tester.pumpWidget(buildTestableLoginScreen());
        await tester.pumpAndSettle();

        // 1. Logo and Tamil wordmark rendering
        expect(find.byTooltip('Back'), findsOneWidget);
        expect(find.byType(AranLogo), findsOneWidget);
        expect(find.bySemanticsLabel('அரண்'), findsOneWidget);
        expect(find.text('ARAN'), findsNothing);

        // 2. Heading and Subtitle
        expect(find.text('Welcome Back!'), findsOneWidget);
        expect(find.text('Login with your email address'), findsOneWidget);

        // 3. Removed Phone / Tab / Link elements must NOT be displayed
        expect(find.text('Email / Phone'), findsNothing);
        expect(find.text('Phone OTP'), findsNothing);
        expect(find.text('Email'), findsNothing);
        expect(find.text('Email Address / Phone Number'), findsNothing);
        expect(find.text('Send OTP'), findsNothing);
        expect(find.text('+94'), findsNothing);
        expect(find.text('Remember me'), findsNothing);

        // 4. Email & Password inputs & Forgot Password link
        expect(find.text('Enter Email Address'), findsOneWidget);
        expect(find.text('Enter Password'), findsOneWidget);
        expect(find.text('Forgot Password?'), findsOneWidget);

        // 5. Primary Action Button
        expect(find.text('Log In'), findsOneWidget);
        expect(find.byIcon(Icons.arrow_forward_rounded), findsOneWidget);

        // 6. Social Providers & Continue as Guest
        expect(find.text('or continue with'), findsOneWidget);
        expect(find.text('Google'), findsOneWidget);
        expect(find.text('Apple'), findsOneWidget);
        expect(find.text('Continue as Guest'), findsOneWidget);
        expect(find.text("Don't have an account? "), findsOneWidget);
        expect(find.text('Register'), findsOneWidget);

        // 7. Verify strict vertical order
        final backTop = tester.getTopLeft(find.byTooltip('Back')).dy;
        final logoTop = tester.getTopLeft(find.byType(AranLogo)).dy;
        final headingTop = tester.getTopLeft(find.text('Welcome Back!')).dy;
        final subtitleTop =
            tester.getTopLeft(find.text('Login with your email address')).dy;
        final emailTop =
            tester.getTopLeft(find.byKey(const Key('login_email_field'))).dy;
        final passwordTop = tester
            .getTopLeft(find.byKey(const Key('login_password_field')))
            .dy;
        final forgotTop = tester
            .getTopLeft(find.byKey(const Key('login_forgot_password_link')))
            .dy;
        final passwordRight = tester
            .getTopRight(find.byKey(const Key('login_password_field')))
            .dx;
        final forgotRight = tester
            .getTopRight(find.byKey(const Key('login_forgot_password_link')))
            .dx;
        final loginBtnTop = tester.getTopLeft(find.text('Log In')).dy;
        final dividerTop =
            tester.getTopLeft(find.text('or continue with')).dy;
        final googleTop = tester.getTopLeft(find.text('Google')).dy;
        final guestTop = tester
            .getTopLeft(find.byKey(const Key('login_continue_as_guest_button')))
            .dy;
        final registerTop = tester
            .getTopLeft(find.byKey(const Key('login_register_link')))
            .dy;

        expect(logoTop, greaterThan(backTop));
        expect(headingTop, greaterThan(logoTop));
        expect(subtitleTop, greaterThan(headingTop));
        expect(emailTop, greaterThan(subtitleTop));
        expect(passwordTop, greaterThan(emailTop));
        expect(forgotTop, greaterThan(passwordTop));
        expect(loginBtnTop, greaterThan(forgotTop));
        expect(forgotRight, closeTo(passwordRight, 4.0));
        expect(dividerTop, greaterThan(loginBtnTop));
        expect(googleTop, greaterThan(dividerTop));
        expect(guestTop, greaterThan(googleTop));
        expect(registerTop, greaterThan(guestTop));
      },
    );

    testWidgets(
      'validates mandatory email (rejecting phone numbers & invalid emails) and trims whitespace',
      (tester) async {
        String? submittedEmail;
        await tester.pumpWidget(
          buildTestableLoginScreen(
            onLoginSubmit: (email, _, _) => submittedEmail = email,
          ),
        );

        // 1. Tap Log In with empty fields
        await tester.tap(find.text('Log In'));
        await tester.pumpAndSettle();

        expect(find.text('Please enter your email address'), findsOneWidget);
        expect(find.text('Please enter your password'), findsOneWidget);
        expect(submittedEmail, isNull);

        // 2. Reject phone number as login identifier
        await tester.enterText(
          find.byKey(const Key('login_email_field')),
          '0771234567',
        );
        await tester.enterText(
          find.byKey(const Key('login_password_field')),
          '123',
        );
        await tester.tap(find.text('Log In'));
        await tester.pumpAndSettle();

        expect(find.text('Please enter a valid email address'), findsOneWidget);
        expect(
          find.text('Password must be at least 6 characters'),
          findsOneWidget,
        );
        expect(submittedEmail, isNull);

        // 3. Reject invalid email format
        await tester.enterText(
          find.byKey(const Key('login_email_field')),
          'invalid-input',
        );
        await tester.tap(find.text('Log In'));
        await tester.pumpAndSettle();
        expect(find.text('Please enter a valid email address'), findsOneWidget);
        expect(submittedEmail, isNull);

        // 4. Valid email with whitespace and valid password
        await tester.enterText(
          find.byKey(const Key('login_email_field')),
          '  test@example.com  ',
        );
        await tester.enterText(
          find.byKey(const Key('login_password_field')),
          'password123',
        );
        await tester.tap(find.text('Log In'));
        await tester.pumpAndSettle();

        expect(find.text('Please enter your email address'), findsNothing);
        expect(find.text('Please enter a valid email address'), findsNothing);
        expect(find.text('Please enter your password'), findsNothing);
        expect(
          find.text('Password must be at least 6 characters'),
          findsNothing,
        );
        expect(submittedEmail, equals('test@example.com'));

        // Clearly indicates backend authentication service is pending
        expect(
          find.text(
            'Authentication service is not connected yet. Backend integration is pending.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('toggles password visibility with eye icon', (tester) async {
      await tester.pumpWidget(buildTestableLoginScreen());

      final passwordFieldFinder = find.byKey(const Key('login_password_field'));
      final editableFinder = find.descendant(
        of: passwordFieldFinder,
        matching: find.byType(TextField),
      );
      var textField = tester.widget<TextField>(editableFinder);
      expect(textField.obscureText, isTrue);

      // Tap show password icon
      await tester.tap(find.byTooltip('Show password'));
      await tester.pump();

      textField = tester.widget<TextField>(editableFinder);
      expect(textField.obscureText, isFalse);

      // Tap hide password icon
      await tester.tap(find.byTooltip('Hide password'));
      await tester.pump();

      textField = tester.widget<TextField>(editableFinder);
      expect(textField.obscureText, isTrue);
    });

    testWidgets('triggers back navigation on circular back button tap', (
      tester,
    ) async {
      bool backTapped = false;
      await tester.pumpWidget(
        buildTestableLoginScreen(onBackPressed: () => backTapped = true),
      );

      await tester.tap(find.byTooltip('Back'));
      await tester.pump();

      expect(backTapped, isTrue);
    });

    testWidgets(
      'obsolete phone login routes redirect to email-only LoginScreen and back returns to WelcomeScreen',
      (tester) async {
        // Direct navigation to /phone-login redirects to LoginScreen
        await tester.pumpWidget(
          buildRoutedApp(initialLocation: AppRoutes.phoneLogin),
        );
        await tester.pumpAndSettle();
        expect(find.byType(LoginScreen), findsOneWidget);
        expect(find.byType(PhoneLoginScreen), findsNothing);

        // Direct navigation to /otp-verification redirects to LoginScreen
        await tester.pumpWidget(
          buildRoutedApp(initialLocation: AppRoutes.otpVerification),
        );
        await tester.pumpAndSettle();
        expect(find.byType(LoginScreen), findsOneWidget);
        expect(find.byType(OtpVerificationScreen), findsNothing);

        // Back navigation from LoginScreen goes to WelcomeScreen
        await tester.ensureVisible(find.byTooltip('Back'));
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
        expect(find.byType(WelcomeScreen), findsOneWidget);
      },
    );

    testWidgets(
      'tapping Register invokes onRegisterPressed callback when provided',
      (tester) async {
        var registerTapped = false;
        await tester.pumpWidget(
          buildTestableLoginScreen(
            onRegisterPressed: () => registerTapped = true,
          ),
        );
        await tester.pumpAndSettle();

        final registerFinder = find.byKey(const Key('login_register_link'));
        await tester.ensureVisible(registerFinder);
        await tester.tap(registerFinder);
        await tester.pumpAndSettle();

        expect(registerTapped, isTrue);
      },
    );

    testWidgets(
      'tapping Register navigates to CreateAccountScreen via GoRouter',
      (tester) async {
        await tester.pumpWidget(
          buildRoutedApp(initialLocation: AppRoutes.login),
        );
        await tester.pumpAndSettle();

        expect(find.byType(LoginScreen), findsOneWidget);

        final registerFinder = find.byKey(const Key('login_register_link'));
        await tester.ensureVisible(registerFinder);
        await tester.tap(registerFinder);
        await tester.pumpAndSettle();

        expect(find.byType(CreateAccountScreen), findsOneWidget);
      },
    );

    testWidgets(
      'tapping Forgot Password? invokes onForgotPasswordPressed callback when provided',
      (tester) async {
        var forgotTapped = false;
        await tester.pumpWidget(
          buildTestableLoginScreen(
            onForgotPasswordPressed: () => forgotTapped = true,
          ),
        );
        await tester.pumpAndSettle();

        final forgotFinder =
            find.byKey(const Key('login_forgot_password_link'));
        await tester.ensureVisible(forgotFinder);
        await tester.tap(forgotFinder);
        await tester.pumpAndSettle();

        expect(forgotTapped, isTrue);
      },
    );

    testWidgets(
      'tapping Forgot Password? navigates to ForgotPasswordScreen via GoRouter',
      (tester) async {
        await tester.pumpWidget(
          buildRoutedApp(initialLocation: AppRoutes.login),
        );
        await tester.pumpAndSettle();

        expect(find.byType(LoginScreen), findsOneWidget);

        final forgotFinder =
            find.byKey(const Key('login_forgot_password_link'));
        await tester.ensureVisible(forgotFinder);
        await tester.tap(forgotFinder);
        await tester.pumpAndSettle();

        expect(find.byType(ForgotPasswordScreen), findsOneWidget);
      },
    );

    group('Responsive and Layout Tests', () {
      final viewports = [
        const Size(320, 568),
        const Size(360, 800),
        const Size(390, 844),
        const Size(412, 915),
        const Size(430, 932),
        const Size(1280, 800),
      ];

      for (final size in viewports) {
        testWidgets(
          'renders cleanly on ${size.width.toInt()} x ${size.height.toInt()} without overflow',
          (tester) async {
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1.0;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);

            await tester.pumpWidget(buildTestableLoginScreen());
            await tester.pumpAndSettle();

            expect(tester.takeException(), isNull);
            expect(find.text('Welcome Back!'), findsOneWidget);
            expect(find.text('Log In'), findsOneWidget);
            expect(find.text('Continue as Guest'), findsOneWidget);
          },
        );
      }
    });

    group('Continue as Guest Tests', () {
      testWidgets(
        'renders Continue as Guest button below Google/Apple',
        (tester) async {
          await tester.pumpWidget(buildTestableLoginScreen());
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
          buildTestableLoginScreen(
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
          await tester.pumpWidget(buildRoutedApp(initialLocation: AppRoutes.login));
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
