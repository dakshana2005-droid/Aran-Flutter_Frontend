import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aran/app/routes/app_router.dart';
import 'package:aran/core/constants/app_constants.dart';
import 'package:aran/modules/aran/authentication/screens/create_account_screen.dart';
import 'package:aran/modules/aran/authentication/screens/login_screen.dart';
import 'package:aran/modules/aran/authentication/screens/phone_login_screen.dart';
import 'package:aran/modules/aran/authentication/widgets/aran_logo.dart';
import 'package:aran/modules/aran/home/screens/aran_home_screen.dart';
import 'package:aran/modules/aran/onboarding/screens/welcome_screen.dart';

void main() {
  Widget buildTestableLoginScreen({
    VoidCallback? onBackPressed,
    VoidCallback? onPhoneOtpPressed,
    VoidCallback? onForgotPasswordPressed,
    VoidCallback? onRegisterPressed,
    VoidCallback? onGuestPressed,
    void Function(String identifier, String password, bool rememberMe)?
        onLoginSubmit,
  }) {
    return MaterialApp(
      home: LoginScreen(
        onBackPressed: onBackPressed,
        onPhoneOtpPressed: onPhoneOtpPressed,
        onForgotPasswordPressed: onForgotPasswordPressed,
        onRegisterPressed: onRegisterPressed,
        onGuestPressed: onGuestPressed,
        onLoginSubmit: onLoginSubmit,
      ),
    );
  }

  Widget buildRoutedApp({String initialLocation = AppRoutes.login}) {
    final router = createRouter(initialLocation: initialLocation);
    return MaterialApp.router(routerConfig: router);
  }

  group('LoginScreen Widget Tests', () {
    testWidgets('renders Login Screen layout, logo, wordmark, and controls', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestableLoginScreen());

      // 1. Logo and Tamil wordmark rendering
      expect(find.byType(AranLogo), findsOneWidget);
      expect(find.bySemanticsLabel('அரண்'), findsOneWidget);

      // Verify no English "ARAN" text
      expect(find.text('ARAN'), findsNothing);

      // 2. Heading and Subtitle
      expect(find.text('Welcome Back!'), findsOneWidget);
      expect(find.text('Log in to continue'), findsOneWidget);

      // 3. Segmented control
      expect(find.text('Email / Phone'), findsOneWidget);
      expect(find.text('Phone OTP'), findsOneWidget);

      // 4. Input fields
      expect(find.text('Email Address / Phone Number'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);

      // 5. Remember me and Forgot Password
      expect(find.text('Remember me'), findsOneWidget);
      expect(find.text('Forgot Password?'), findsOneWidget);

      // 6. Primary Action Button
      expect(find.text('Log In'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_forward_rounded), findsOneWidget);

      // 7. Social Providers
      expect(find.text('or continue with'), findsOneWidget);
      expect(find.text('Google'), findsOneWidget);
      expect(find.text('Apple'), findsOneWidget);

      // 8. Registration Footer
      expect(find.text("Don't have an account? "), findsOneWidget);
      expect(find.text('Register'), findsOneWidget);
    });

    testWidgets('Email / Phone tab is selected by default', (tester) async {
      await tester.pumpWidget(buildTestableLoginScreen());

      final emailPhoneText = tester.widget<Text>(find.text('Email / Phone'));
      expect(emailPhoneText.style?.color, equals(Colors.white));

      final phoneOtpText = tester.widget<Text>(find.text('Phone OTP'));
      expect(phoneOtpText.style?.color, equals(AppColors.darkNavy));
    });

    testWidgets('validates required and format-checked inputs on Log In', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestableLoginScreen());

      // Tap Log In with empty fields
      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();

      expect(
        find.text('Please enter your email or phone number'),
        findsOneWidget,
      );
      expect(find.text('Please enter your password'), findsOneWidget);

      // Enter invalid email / phone
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email Address / Phone Number'),
        'invalid-input',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        '123',
      );
      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();

      expect(
        find.text('Please enter a valid email address or phone number'),
        findsOneWidget,
      );
      expect(
        find.text('Password must be at least 6 characters'),
        findsOneWidget,
      );

      // Enter valid email and password
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email Address / Phone Number'),
        'test@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'password123',
      );
      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();

      // No validation errors
      expect(
        find.text('Please enter your email or phone number'),
        findsNothing,
      );
      expect(
        find.text('Please enter a valid email address or phone number'),
        findsNothing,
      );
      expect(find.text('Please enter your password'), findsNothing);
      expect(
        find.text('Password must be at least 6 characters'),
        findsNothing,
      );

      // Clearly indicates backend authentication service is pending
      expect(
        find.text(
          'Authentication service is not connected yet. Backend integration is pending.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('toggles password visibility with eye icon', (tester) async {
      await tester.pumpWidget(buildTestableLoginScreen());

      final passwordFieldFinder = find.widgetWithText(
        TextFormField,
        'Password',
      );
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

    testWidgets('toggles Remember Me checkbox', (tester) async {
      await tester.pumpWidget(buildTestableLoginScreen());

      final checkboxFinder = find.byType(Checkbox);
      expect(checkboxFinder, findsOneWidget);

      var checkbox = tester.widget<Checkbox>(checkboxFinder);
      expect(checkbox.value, isFalse);

      await tester.tap(find.text('Remember me'));
      await tester.pump();

      checkbox = tester.widget<Checkbox>(checkboxFinder);
      expect(checkbox.value, isTrue);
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

    testWidgets('triggers Phone OTP navigation when tab is tapped', (
      tester,
    ) async {
      bool phoneOtpTapped = false;
      await tester.pumpWidget(
        buildTestableLoginScreen(onPhoneOtpPressed: () => phoneOtpTapped = true),
      );

      await tester.tap(find.text('Phone OTP'));
      await tester.pump();

      expect(phoneOtpTapped, isTrue);
    });

    testWidgets('triggers Register navigation when Register link is tapped', (
      tester,
    ) async {
      bool registerTapped = false;
      await tester.pumpWidget(
        buildTestableLoginScreen(onRegisterPressed: () => registerTapped = true),
      );

      await tester.ensureVisible(find.text('Register'));
      await tester.tap(find.text('Register'));
      await tester.pump();

      expect(registerTapped, isTrue);
    });

    testWidgets('navigates through GoRouter routes cleanly', (tester) async {
      await tester.pumpWidget(buildRoutedApp());
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);

      // Test Phone OTP navigation
      await tester.tap(find.text('Phone OTP'));
      await tester.pumpAndSettle();

      expect(find.byType(PhoneLoginScreen), findsOneWidget);
      expect(find.text('Login with your phone number'), findsOneWidget);

      // Go back to login
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);

      // Test Register navigation
      await tester.ensureVisible(find.text('Register'));
      await tester.tap(find.text('Register'));
      await tester.pumpAndSettle();

      expect(find.byType(CreateAccountScreen), findsOneWidget);

      // Go back to login
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);

      // Test Back navigation to Welcome
      await tester.ensureVisible(find.byTooltip('Back'));
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      expect(find.byType(WelcomeScreen), findsOneWidget);
    });

    group('Responsive and Layout Tests', () {
      testWidgets('renders cleanly on target 412 x 915 logical pixels without overflow', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(buildTestableLoginScreen());
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Welcome Back!'), findsOneWidget);
        expect(find.text('Log In'), findsOneWidget);
      });

      testWidgets('renders cleanly on compact screen 320 x 568 without overflow', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(buildTestableLoginScreen());
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Welcome Back!'), findsOneWidget);
        expect(find.text('Log In'), findsOneWidget);
      });

      testWidgets('renders centered mobile layout on desktop Chrome 1280 x 800', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(buildTestableLoginScreen());
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(ConstrainedBox), findsWidgets);
        expect(find.text('Welcome Back!'), findsOneWidget);
        expect(find.text('Log In'), findsOneWidget);
      });
    });

    group('Continue as Guest Tests', () {
      testWidgets(
        'renders Continue as Guest button below Google/Apple and above Register',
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
          final registerRect = tester.getRect(find.text('Register'));

          expect(guestRect.top, greaterThan(googleRect.bottom));
          expect(guestRect.top, greaterThan(appleRect.bottom));
          expect(registerRect.top, greaterThan(guestRect.bottom));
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
