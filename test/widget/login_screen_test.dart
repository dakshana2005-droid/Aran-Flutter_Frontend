import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:aran/app/app.dart';
import 'package:aran/app/config/app_config.dart';
import 'package:aran/app/routes/app_router.dart';
import 'package:aran/core/network/api_client.dart';
import 'package:aran/core/security/auth_session_service.dart';
import 'package:aran/core/security/role_permission_service.dart';
import 'package:aran/core/storage/secure_storage_service.dart';
import 'package:aran/modules/aran/authentication/repositories/auth_repository.dart';
import 'package:aran/modules/aran/authentication/screens/create_account_screen.dart';
import 'package:aran/modules/aran/authentication/screens/forgot_password_screen.dart';
import 'package:aran/modules/aran/authentication/screens/login_screen.dart';
import 'package:aran/modules/aran/authentication/screens/otp_verification_screen.dart';
import 'package:aran/modules/aran/authentication/screens/phone_login_screen.dart';
import 'package:aran/modules/aran/authentication/widgets/aran_logo.dart';
import 'package:aran/modules/aran/home/screens/aran_home_screen.dart';
import 'package:aran/modules/aran/onboarding/screens/welcome_screen.dart';
import 'package:aran/modules/nearfix/home/screens/nearfix_home_screen.dart';
import 'package:aran/modules/nearfix/home/screens/provider_dashboard_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockLoginAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) handler;
  _MockLoginAdapter(this.handler);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => handler(options);
}

ResponseBody _loginJson(Object body, int statusCode) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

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
        expect(find.text('Facebook'), findsOneWidget);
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

        // 2. Reject phone number as login identifier (non-empty short password allowed on login)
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
        expect(find.text('Please enter your password'), findsNothing);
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

        // 4. Valid email with whitespace and valid password invokes callback without fake SnackBar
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
        expect(submittedEmail, equals('test@example.com'));
        expect(
          find.text(
            'Authentication service is not connected yet. Backend integration is pending.',
          ),
          findsNothing,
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
        'renders Continue as Guest button below Google/Facebook',
        (tester) async {
          await tester.pumpWidget(buildTestableLoginScreen());
          await tester.pumpAndSettle();

          final guestFinder =
              find.byKey(const Key('login_continue_as_guest_button'));
          expect(guestFinder, findsOneWidget);
          expect(find.text('Continue as Guest'), findsOneWidget);
          expect(find.byIcon(Icons.person_outline_rounded), findsOneWidget);

          final googleRect = tester.getRect(find.text('Google'));
          final facebookRect = tester.getRect(find.text('Facebook'));
          final guestRect = tester.getRect(guestFinder);

          expect(guestRect.top, greaterThan(googleRect.bottom));
          expect(guestRect.top, greaterThan(facebookRect.bottom));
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
        'requires guest agreement before activating guest mode',
        (tester) async {
          await tester.pumpWidget(buildRoutedApp(initialLocation: AppRoutes.login));
          await tester.pumpAndSettle();

          final guestButton =
              find.byKey(const Key('login_continue_as_guest_button'));
          await tester.ensureVisible(guestButton);
          await tester.tap(guestButton);
          await tester.pumpAndSettle();
          final agreementCheckbox =
              find.byType(CheckboxListTile);
          expect(agreementCheckbox, findsOneWidget);
          await tester.tap(find.text('Cancel'));
          await tester.pumpAndSettle();
          expect(find.byType(AranHomeScreen), findsNothing);
          expect(find.text('Guest Access Agreement'), findsNothing);
        },
      );
    });

    group('Backend Session Login & Navigation Tests', () {
      setUp(() {
        SharedPreferences.setMockInitialValues({});
      });

      testWidgets(
        'shows loading, prevents duplicate submission, authenticates normal_user -> ARAN Home -> NearFix Customer, and redirects on logout',
        (tester) async {
          var loginCalls = 0;
          final loginCompleter = Completer<ResponseBody>();
          final config = AppConfig.resolve(
            environment: AppEnvironment.development,
            apiBaseUrlOverride: 'https://localhost:7193',
          );
          final sessionService = AuthSessionService(
            secureStorage: SecureStorageService(isWebOverride: true),
          );
          final apiClient = ApiClient(
            config: config,
            accessTokenProvider: sessionService.getValidAccessToken,
            onRefreshToken: sessionService.refreshSession,
            onSessionInvalidated: sessionService.handleSessionInvalidated,
          );
          apiClient.setHttpClientAdapter(
            _MockLoginAdapter((options) async {
              if (options.path == '/auth/login') {
                loginCalls++;
                return loginCompleter.future;
              }
              if (options.path == '/profiles/me') {
                return _loginJson({
                  'displayName': 'Kamal',
                  'profileImageUrl': null,
                  'createdAt': '2026-12-01T00:00:00Z',
                  'updatedAt': '2026-12-02T00:00:00Z',
                }, 200);
              }
              if (options.path == '/auth/logout') {
                return ResponseBody.fromString('', 204);
              }
              return _loginJson({}, 404);
            }),
          );
          final authRepo = AuthRepository(apiClient: apiClient);
          sessionService.attachRepository(authRepo);

          final router = createRouter(
            initialLocation: AppRoutes.login,
            authSessionService: sessionService,
          );

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                authSessionServiceProvider.overrideWithValue(sessionService),
                authRepositoryProvider.overrideWithValue(authRepo),
              ],
              child: AranApp(routerConfig: router),
            ),
          );
          await tester.pumpAndSettle();

          await tester.enterText(
            find.byKey(const Key('login_email_field')),
            'kamal@example.com',
          );
          await tester.enterText(
            find.byKey(const Key('login_password_field')),
            'Password123',
          );

          final submitBtn = find.byKey(const Key('login_submit_button'));
          await tester.ensureVisible(submitBtn);
          await tester.tap(submitBtn);
          await tester.pump();

          expect(find.byType(CircularProgressIndicator), findsOneWidget);
          // Duplicate tap while loading is ignored.
          await tester.tap(submitBtn);
          await tester.pump(const Duration(milliseconds: 10));
          expect(loginCalls, 1);

          loginCompleter.complete(
            _loginJson({
              'userId': 'u-cust-1',
              'accessToken': 'jwt-cust-1',
              'tokenType': 'Bearer',
              'expiresAtUtc': '2026-12-03T10:15:00Z',
              'roles': [AranRoles.normalUser],
              'refreshToken': 'mobile.r1',
              'absoluteExpiresAtUtc': '2027-01-02T10:00:00Z',
            }, 200),
          );
          await tester.pumpAndSettle();

          expect(find.byType(AranHomeScreen), findsOneWidget);
          expect(sessionService.state.isAuthenticated, isTrue);

          // Customer opens NearFix Customer Home
          final nearfixBtn = find.byKey(const Key('nearfix_card_button'));
          await tester.ensureVisible(nearfixBtn);
          await tester.tap(nearfixBtn);
          await tester.pumpAndSettle();
          expect(find.byType(NearfixHomeScreen), findsOneWidget);
          expect(find.byType(ProviderDashboardScreen), findsNothing);

          // Logout redirects back to LoginScreen and clears session
          await tester.runAsync(() => sessionService.logout());
          await tester.pumpAndSettle();
          expect(find.byType(LoginScreen), findsOneWidget);
          expect(find.byType(NearfixHomeScreen), findsNothing);
        },
      );

      testWidgets(
        'failed login (401) stays on LoginScreen, displays error, and preserves email',
        (tester) async {
          final config = AppConfig.resolve(
            environment: AppEnvironment.development,
            apiBaseUrlOverride: 'https://localhost:7193',
          );
          final sessionService = AuthSessionService(
            secureStorage: SecureStorageService(isWebOverride: true),
          );
          final apiClient = ApiClient(config: config);
          apiClient.setHttpClientAdapter(
            _MockLoginAdapter((_) async {
              return _loginJson({'message': 'Invalid email or password.'}, 401);
            }),
          );
          final authRepo = AuthRepository(apiClient: apiClient);
          sessionService.attachRepository(authRepo);

          final router = createRouter(
            initialLocation: AppRoutes.login,
            authSessionService: sessionService,
          );

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                authSessionServiceProvider.overrideWithValue(sessionService),
                authRepositoryProvider.overrideWithValue(authRepo),
              ],
              child: AranApp(routerConfig: router),
            ),
          );
          await tester.pumpAndSettle();

          await tester.enterText(
            find.byKey(const Key('login_email_field')),
            'kamal@example.com',
          );
          await tester.enterText(
            find.byKey(const Key('login_password_field')),
            'WrongPassword',
          );

          final submitBtn = find.byKey(const Key('login_submit_button'));
          await tester.ensureVisible(submitBtn);
          await tester.tap(submitBtn);
          await tester.pumpAndSettle();

          expect(find.byType(LoginScreen), findsOneWidget);
          expect(find.byType(AranHomeScreen), findsNothing);
          expect(find.text('Invalid email or password.'), findsOneWidget);
          // Shown inline under the password box, not as a snackbar.
          expect(
            find.byKey(const Key('login_password_error')),
            findsOneWidget,
          );
          expect(find.byType(SnackBar), findsNothing);
          expect(sessionService.state.isAuthenticated, isFalse);

          // Typing again clears the inline error.
          await tester.enterText(
            find.byKey(const Key('login_password_field')),
            'AnotherTry1',
          );
          await tester.pump();
          expect(find.text('Invalid email or password.'), findsNothing);
        },
      );
    });
  });

  group('LoginScreen inline field errors', () {
    testWidgets('empty submit shows named errors below each box', (
      tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
      await tester.pumpAndSettle();

      final submitBtn = find.byKey(const Key('login_submit_button'));
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(
        tester.widget<Text>(find.byKey(const Key('login_email_error'))).data,
        'Please enter your email address',
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('login_password_error'))).data,
        'Please enter your password',
      );
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('invalid email format shows error under the email box', (
      tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('login_email_field')),
        'not-an-email',
      );
      await tester.enterText(
        find.byKey(const Key('login_password_field')),
        'secret123',
      );
      final submitBtn = find.byKey(const Key('login_submit_button'));
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(
        tester.widget<Text>(find.byKey(const Key('login_email_error'))).data,
        'Please enter a valid email address',
      );
      expect(find.byKey(const Key('login_password_error')), findsNothing);
    });
  });
}
