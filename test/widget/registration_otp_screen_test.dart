import 'dart:convert';

import 'package:aran/app/config/app_config.dart';
import 'package:aran/app/routes/app_router.dart';
import 'package:aran/core/constants/app_constants.dart';
import 'package:aran/core/network/api_client.dart';
import 'package:aran/modules/aran/authentication/models/registration_draft.dart';
import 'package:aran/modules/aran/authentication/models/registration_models.dart';
import 'package:aran/modules/aran/authentication/screens/account_success_screen.dart';
import 'package:aran/modules/aran/authentication/screens/create_account_screen.dart';
import 'package:aran/modules/aran/authentication/screens/login_screen.dart';
import 'package:aran/modules/aran/authentication/screens/registration_otp_screen.dart';
import 'package:aran/modules/aran/authentication/screens/verification_pending_screen.dart';
import 'package:aran/modules/aran/authentication/widgets/aran_logo.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _MockOtpAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) handler;
  _MockOtpAdapter(this.handler);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => handler(options);
}

ResponseBody _jsonResponse(Object body, int statusCode) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  final sampleDraft = RegistrationDraft(
    fullName: 'Kamal Perera',
    phoneNumber: '+94771234567',
    email: 'kamal@example.lk',
    password: 'Password123!',
    agreedToTerms: true,
  );

  Widget buildTestableRegistrationOtpScreen({
    RegistrationDraft? draft,
    RegistrationContext? registrationContext,
    VoidCallback? onBackPressed,
    VoidCallback? onChangeNumberPressed,
    void Function(String otpCode)? onVerify,
    VoidCallback? onResend,
    int cooldownSeconds = 60,
  }) {
    return MaterialApp(
      home: RegistrationOtpScreen(
        draft: draft ?? sampleDraft,
        registrationContext: registrationContext,
        onBackPressed: onBackPressed,
        onChangeNumberPressed: onChangeNumberPressed,
        onVerify: onVerify,
        onResend: onResend,
        cooldownSeconds: cooldownSeconds,
      ),
    );
  }

  group('RegistrationOtpScreen Widget Tests', () {
    testWidgets(
      'renders Screen 06 layout, emblem, Tamil wordmark, progress indicator, and OTP elements',
      (tester) async {
        await tester.pumpWidget(buildTestableRegistrationOtpScreen());

        // 1. Branding: Emblem and Tamil wordmark, no English ARAN
        expect(find.byType(AranLogo), findsOneWidget);
        expect(find.bySemanticsLabel('அரண்'), findsOneWidget);
        expect(find.text('ARAN'), findsNothing);

        // 2. Heading: "Create Your Account" without subtitle
        expect(find.text('Create Your Account'), findsOneWidget);
        expect(
          find.text('Fill in your details to create an account.'),
          findsNothing,
        );

        // 3. 2-step progress indicator (Details -> Verify)
        // Details completed: has check icon and green text
        expect(find.byIcon(Icons.check_rounded), findsOneWidget);
        expect(find.text('Details'), findsOneWidget);
        final detailsText = tester.widget<Text>(find.text('Details'));
        expect(detailsText.style?.color, equals(AppColors.success));

        // Verify active: has '2' and active blue text
        expect(find.text('Verify'), findsOneWidget);
        expect(find.text('2'), findsOneWidget);
        final verifyText = tester.widget<Text>(find.text('Verify'));
        expect(verifyText.style?.color, equals(AppColors.actionBlue));

        // Role step is removed (was step 3, now integrated in CreateAccountScreen)
        expect(find.text('Role'), findsNothing);
        expect(find.text('3'), findsNothing);

        // 4. Verification header and email OTP wording
        expect(find.text('Enter Verification Code'), findsOneWidget);
        expect(
          find.text('Enter the 6-digit verification code sent to your email.'),
          findsOneWidget,
        );
        expect(find.byType(RichText), findsWidgets);

        // 5. Six discrete OTP cells with single rounded outer borders
        for (int i = 0; i < 6; i++) {
          final cellFinder = find.byKey(Key('registration_otp_cell_$i'));
          expect(cellFinder, findsOneWidget);
          final textField = tester.widget<TextField>(cellFinder);
          expect(textField.controller?.text, isEmpty);
          expect(textField.decoration?.border, equals(InputBorder.none));
          expect(textField.decoration?.filled, isFalse);
        }

        // 6. Action button: "Verify & Continue"
        expect(
          find.byKey(const Key('registration_otp_verify_button')),
          findsOneWidget,
        );
        expect(find.text('Verify & Continue'), findsOneWidget);
        expect(find.byIcon(Icons.arrow_forward_rounded), findsOneWidget);

        // 7. Resend OTP and Change Email row
        expect(find.text('Resend OTP'), findsOneWidget);
        expect(find.text('(60s)'), findsOneWidget);
        expect(find.text('Change Email'), findsOneWidget);
      },
    );

    testWidgets(
      'displays validation error when tapping Verify & Continue with incomplete OTP',
      (tester) async {
        await tester.pumpWidget(buildTestableRegistrationOtpScreen());

        // Tap Verify & Continue with empty cells
        final verifyButton =
            find.byKey(const Key('registration_otp_verify_button'));
        await tester.ensureVisible(verifyButton);
        await tester.tap(verifyButton);
        await tester.pump();

        expect(
          find.text('Please enter the complete 6-digit verification code.'),
          findsOneWidget,
        );

        // Enter 3 digits only
        await tester.enterText(
          find.byKey(const Key('registration_otp_cell_0')),
          '1',
        );
        await tester.pump();

        // Error message clears on user typing
        expect(
          find.text('Please enter the complete 6-digit verification code.'),
          findsNothing,
        );

        // Tap again while incomplete
        await tester.tap(verifyButton);
        await tester.pump();

        expect(
          find.text('Please enter the complete 6-digit verification code.'),
          findsOneWidget,
        );
      },
    );

    testWidgets('advances focus across OTP cells and handles backspace regression', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestableRegistrationOtpScreen());

      // Focus first cell
      await tester.tap(find.byKey(const Key('registration_otp_cell_0')));
      await tester.pump();

      // Enter digits into cells
      await tester.enterText(
        find.byKey(const Key('registration_otp_cell_0')),
        '4',
      );
      await tester.pump();

      await tester.enterText(
        find.byKey(const Key('registration_otp_cell_1')),
        '8',
      );
      await tester.pump();

      final cell0 = tester.widget<TextField>(
        find.byKey(const Key('registration_otp_cell_0')),
      );
      final cell1 = tester.widget<TextField>(
        find.byKey(const Key('registration_otp_cell_1')),
      );
      expect(cell0.controller?.text, equals('4'));
      expect(cell1.controller?.text, equals('8'));

      // Test backspace on empty cell 2
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();

      // Previous cell should be cleared
      expect(cell1.controller?.text, equals(''));
    });

    testWidgets('supports pasting a 6-digit code across all cells', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestableRegistrationOtpScreen());

      // Enter 6 digits directly into cell 0 to simulate paste
      await tester.enterText(
        find.byKey(const Key('registration_otp_cell_0')),
        '951357',
      );
      await tester.pump();

      final expected = ['9', '5', '1', '3', '5', '7'];
      for (int i = 0; i < 6; i++) {
        final cell = tester.widget<TextField>(
          find.byKey(Key('registration_otp_cell_$i')),
        );
        expect(cell.controller?.text, equals(expected[i]));
      }
    });

    testWidgets(
      'triggers onVerify callback with complete OTP code when Verify & Continue is tapped',
      (tester) async {
        String? verifiedOtp;

        await tester.pumpWidget(
          buildTestableRegistrationOtpScreen(
            onVerify: (code) => verifiedOtp = code,
          ),
        );

        // Enter 6 digits
        await tester.enterText(
          find.byKey(const Key('registration_otp_cell_0')),
          '123456',
        );
        await tester.pump();

        final verifyButton =
            find.byKey(const Key('registration_otp_verify_button'));
        await tester.ensureVisible(verifyButton);
        await tester.tap(verifyButton);
        await tester.pump();

        expect(verifiedOtp, equals('123456'));
      },
    );

    testWidgets(
      'shows unavailable error without navigating when controller and onVerify are omitted',
      (tester) async {
        await tester.pumpWidget(buildTestableRegistrationOtpScreen());

        await tester.enterText(
          find.byKey(const Key('registration_otp_cell_0')),
          '654321',
        );
        await tester.pump();

        final verifyButton =
            find.byKey(const Key('registration_otp_verify_button'));
        await tester.ensureVisible(verifyButton);
        await tester.tap(verifyButton);
        await tester.pump();

        expect(
          find.text('Verification service is currently unavailable.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'manages resend countdown timer and disables resend until cooldown expires',
      (tester) async {
        bool resendTapped = false;

        await tester.pumpWidget(
          buildTestableRegistrationOtpScreen(
            cooldownSeconds: 2,
            onResend: () => resendTapped = true,
          ),
        );

        expect(find.text('(2s)'), findsOneWidget);

        // Tapping while active cooldown does not trigger resend
        await tester.ensureVisible(find.text('Resend OTP'));
        await tester.tap(find.text('Resend OTP'));
        await tester.pump();
        expect(resendTapped, isFalse);

        // Advance 1 second
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('(1s)'), findsOneWidget);

        // Advance 1 second to expire cooldown
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('(0s)'), findsNothing);
        expect(find.text('(1s)'), findsNothing);

        // Tap Resend now that cooldown expired
        await tester.ensureVisible(find.text('Resend OTP'));
        await tester.tap(find.text('Resend OTP'));
        await tester.pump();
        expect(resendTapped, isTrue);

        // Cooldown restarts
        expect(find.text('(2s)'), findsOneWidget);

        // Settle timer
        await tester.pump(const Duration(seconds: 3));
      },
    );

    testWidgets('triggers Back button and Change Email callbacks', (
      tester,
    ) async {
      bool backTapped = false;
      bool changeNumberTapped = false;

      await tester.pumpWidget(
        buildTestableRegistrationOtpScreen(
          onBackPressed: () => backTapped = true,
          onChangeNumberPressed: () => changeNumberTapped = true,
        ),
      );

      // Tap Back button
      await tester.tap(find.byTooltip('Back'));
      await tester.pump();
      expect(backTapped, isTrue);

      // Tap Change Email
      await tester.ensureVisible(find.text('Change Email'));
      await tester.tap(find.text('Change Email'));
      await tester.pump();
      expect(changeNumberTapped, isTrue);
    });

    testWidgets(
      'full customer registration -> email OTP -> account success -> login flow via GoRouter',
      (tester) async {
        final config = AppConfig.resolve(
          environment: AppEnvironment.development,
          apiBaseUrlOverride: 'https://localhost:7193',
        );
        final mockClient = ApiClient(config: config);
        mockClient.setHttpClientAdapter(
          _MockOtpAdapter((options) async {
            if (options.path == '/auth/register') {
              return _jsonResponse({
                'userId': 'u-reg-flow',
                'role': 'normal_user',
                'accountStatus': 'pending',
                'verificationRequired': true,
              }, 201);
            }
            if (options.path == '/auth/register/verify-otp') {
              final body = options.data as Map<String, dynamic>;
              if (body['otp'] == '123456') {
                return _jsonResponse({
                  'message': 'Email verified. You can now log in if your account is approved.',
                }, 200);
              }
              return _jsonResponse({
                'message': 'The registration code is invalid or expired.',
              }, 400);
            }
            return _jsonResponse({}, 404);
          }),
        );

        final router = createRouter(initialLocation: AppRoutes.register);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [apiClientProvider.overrideWithValue(mockClient)],
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(CreateAccountScreen), findsOneWidget);

        // Fill valid details
        await tester.enterText(
          find.byKey(const Key('create_account_name_field')),
          'Saman Kumara',
        );
        await tester.enterText(
          find.byKey(const Key('create_account_phone_field')),
          '771234567',
        );
        await tester.enterText(
          find.byKey(const Key('create_account_email_field')),
          'saman@example.com',
        );
        await tester.enterText(
          find.byKey(const Key('create_account_password_field')),
          'Password123!',
        );
        await tester.enterText(
          find.byKey(const Key('create_account_confirm_password_field')),
          'Password123!',
        );

        // Check terms
        await tester.ensureVisible(
          find.byKey(const Key('create_account_terms_checkbox')),
        );
        await tester.tap(
          find.byKey(const Key('create_account_terms_checkbox')),
        );
        await tester.pump();

        // Tap Next -> calls POST /api/auth/register -> opens RegistrationOtpScreen
        await tester.ensureVisible(
          find.byKey(const Key('create_account_next_button')),
        );
        await tester.tap(
          find.byKey(const Key('create_account_next_button')),
        );
        await tester.pumpAndSettle();

        expect(find.byType(RegistrationOtpScreen), findsOneWidget);
        expect(find.text('(60s)'), findsOneWidget);

        // Invalid OTP stays on RegistrationOtpScreen
        for (var i = 0; i < 6; i++) {
          await tester.enterText(
            find.byKey(Key('registration_otp_cell_$i')),
            '0',
          );
        }
        await tester.ensureVisible(
          find.byKey(const Key('registration_otp_verify_button')),
        );
        await tester.tap(
          find.byKey(const Key('registration_otp_verify_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(RegistrationOtpScreen), findsOneWidget);
        expect(
          find.text('The registration code is invalid or expired.'),
          findsOneWidget,
        );

        // Valid OTP opens AccountSuccessScreen -> Return to Login -> LoginScreen
        const validOtp = '123456';
        for (var i = 0; i < 6; i++) {
          await tester.enterText(
            find.byKey(Key('registration_otp_cell_$i')),
            validOtp[i],
          );
        }
        await tester.tap(
          find.byKey(const Key('registration_otp_verify_button')),
        );
        await tester.pumpAndSettle();

        expect(find.byType(AccountSuccessScreen), findsOneWidget);
        expect(find.text('Return to Login'), findsOneWidget);

        await tester.ensureVisible(
          find.byKey(const Key('account_success_home_button')),
        );
        await tester.tap(
          find.byKey(const Key('account_success_home_button')),
        );
        await tester.pumpAndSettle();

        expect(find.byType(LoginScreen), findsOneWidget);
      },
    );

    testWidgets(
      'navigates Customer to AccountSuccessScreen after confirmed backend OTP verification',
      (tester) async {
        final config = AppConfig.resolve(
          environment: AppEnvironment.development,
          apiBaseUrlOverride: 'https://localhost:7193',
        );
        final mockClient = ApiClient(config: config);
        mockClient.setHttpClientAdapter(
          _MockOtpAdapter((options) async {
            return _jsonResponse({
              'message': 'Email verified. You can now log in if your account is approved.',
            }, 200);
          }),
        );

        const customerContext = RegistrationContext(
          userId: 'u-1',
          email: 'kamal@example.com',
          displayName: 'Customer Kamal',
          mobileNumber: '+94771234567',
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [apiClientProvider.overrideWithValue(mockClient)],
            child: MaterialApp.router(
              routerConfig: GoRouter(
                initialLocation: AppRoutes.registrationOtp,
                routes: [
                  GoRoute(
                    path: AppRoutes.registrationOtp,
                    builder: (context, state) => const RegistrationOtpScreen(
                      registrationContext: customerContext,
                    ),
                  ),
                  GoRoute(
                    path: AppRoutes.accountSuccess,
                    builder: (context, state) => const AccountSuccessScreen(
                      isGenuineCreation: true,
                    ),
                  ),
                  GoRoute(
                    path: AppRoutes.verificationPending,
                    builder: (context, state) =>
                        const VerificationPendingScreen(),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Enter complete OTP
        await tester.enterText(
          find.byKey(const Key('registration_otp_cell_0')),
          '123456',
        );
        await tester.pump();

        final verifyButton =
            find.byKey(const Key('registration_otp_verify_button'));
        await tester.ensureVisible(verifyButton);
        await tester.tap(verifyButton);
        await tester.pumpAndSettle();

        // Customer navigates to AccountSuccessScreen
        expect(find.byType(AccountSuccessScreen), findsOneWidget);
        expect(find.byType(VerificationPendingScreen), findsNothing);
      },
    );

    testWidgets(
      'rejected backend OTP stays on RegistrationOtpScreen without opening AccountSuccessScreen',
      (tester) async {
        final config = AppConfig.resolve(
          environment: AppEnvironment.development,
          apiBaseUrlOverride: 'https://localhost:7193',
        );
        final mockClient = ApiClient(config: config);
        mockClient.setHttpClientAdapter(
          _MockOtpAdapter((options) async {
            return _jsonResponse({
              'message': 'The registration code is invalid or expired.',
            }, 400);
          }),
        );

        const customerContext = RegistrationContext(
          userId: 'u-1',
          email: 'kamal@example.com',
          displayName: 'Customer Kamal',
          mobileNumber: '+94771234567',
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [apiClientProvider.overrideWithValue(mockClient)],
            child: MaterialApp.router(
              routerConfig: GoRouter(
                initialLocation: AppRoutes.registrationOtp,
                routes: [
                  GoRoute(
                    path: AppRoutes.registrationOtp,
                    builder: (context, state) => const RegistrationOtpScreen(
                      registrationContext: customerContext,
                    ),
                  ),
                  GoRoute(
                    path: AppRoutes.accountSuccess,
                    builder: (context, state) => const AccountSuccessScreen(
                      isGenuineCreation: true,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('registration_otp_cell_0')),
          '999999',
        );
        await tester.pump();

        final verifyButton =
            find.byKey(const Key('registration_otp_verify_button'));
        await tester.ensureVisible(verifyButton);
        await tester.tap(verifyButton);
        await tester.pumpAndSettle();

        expect(find.byType(RegistrationOtpScreen), findsOneWidget);
        expect(find.byType(AccountSuccessScreen), findsNothing);
      },
    );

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

            await tester.pumpWidget(buildTestableRegistrationOtpScreen());
            await tester.pumpAndSettle();

            expect(find.byType(RegistrationOtpScreen), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );
      }
    });
  });
}
