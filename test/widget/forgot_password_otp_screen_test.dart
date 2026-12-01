import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aran/app/routes/app_router.dart';
import 'package:aran/modules/aran/authentication/screens/forgot_password_otp_screen.dart';
import 'package:aran/modules/aran/authentication/screens/forgot_password_screen.dart';
import 'package:aran/modules/aran/authentication/services/password_recovery_service.dart';

class _ConfigurableOtpService extends PendingPasswordRecoveryService {
  PasswordRecoveryVerifyResult verifyResult;
  PasswordRecoveryResendResult resendResult = const PasswordRecoveryResendResult(
    status: PasswordRecoveryResendStatus.sent,
    cooldownSeconds: 60,
    message: 'A new verification code has been requested.',
  );
  int verifyCalls = 0;
  int resendCalls = 0;
  String? lastOtp;
  Completer<PasswordRecoveryVerifyResult>? pendingVerify;

  _ConfigurableOtpService({
    this.verifyResult = const PasswordRecoveryVerifyResult(
      status: PasswordRecoveryVerifyStatus.verified,
      recoveryToken: 'srv-token-123',
      message: 'Verified',
    ),
  });

  @override
  bool get isBackendIntegrated => true;

  @override
  Future<PasswordRecoveryVerifyResult> verifyOtp({
    required String email,
    required String otp,
  }) {
    verifyCalls++;
    lastOtp = otp;
    if (pendingVerify != null) return pendingVerify!.future;
    return Future.value(verifyResult);
  }

  @override
  Future<PasswordRecoveryResendResult> resendOtp(String email) async {
    resendCalls++;
    return resendResult;
  }
}

void main() {
  group('ForgotPasswordOtpScreen Widget Tests', () {
    testWidgets('renders masked email, 6 OTP boxes, countdown, and links', (
      tester,
    ) async {
      final session = PasswordRecoverySession(email: 'john.doe@example.com');
      await tester.pumpWidget(
        MaterialApp(home: ForgotPasswordOtpScreen(session: session)),
      );

      expect(find.text('Verify Your Email'), findsOneWidget);
      expect(
        find.text('Enter the 6-digit verification code sent to your email.'),
        findsOneWidget,
      );
      expect(find.text('jo***@example.com'), findsOneWidget);
      for (int i = 0; i < 6; i++) {
        expect(find.byKey(Key('forgot_password_otp_box_$i')), findsOneWidget);
      }
      expect(find.text('Resend code in 60s'), findsOneWidget);
      expect(find.text('Verify OTP'), findsOneWidget);
      expect(find.text('Resend OTP'), findsOneWidget);
      expect(find.text('Change Email Address'), findsOneWidget);
    });

    testWidgets(
      'rejects incomplete OTP and accepts 6-digit paste & server-verified OTP',
      (tester) async {
        final service = _ConfigurableOtpService();
        final session = PasswordRecoverySession(email: 'user@example.com');
        PasswordRecoverySession? verifiedSession;

        await tester.pumpWidget(
          MaterialApp(
            home: ForgotPasswordOtpScreen(
              session: session,
              service: service,
              onVerified: (s) => verifiedSession = s,
            ),
          ),
        );

        // Incomplete OTP rejected
        await tester.enterText(
          find.byKey(const Key('forgot_password_otp_box_0')),
          '1',
        );
        await tester.ensureVisible(
          find.byKey(const Key('forgot_password_verify_otp_button')),
        );
        await tester.tap(
          find.byKey(const Key('forgot_password_verify_otp_button')),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Please enter the complete 6-digit verification code.'),
          findsOneWidget,
        );
        expect(service.verifyCalls, 0);

        // Paste full 6-digit code
        await tester.enterText(
          find.byKey(const Key('forgot_password_otp_box_0')),
          '482910',
        );
        await tester.pump();
        await tester.tap(
          find.byKey(const Key('forgot_password_verify_otp_button')),
        );
        await tester.pumpAndSettle();

        expect(service.verifyCalls, 1);
        expect(service.lastOtp, '482910');
        expect(verifiedSession?.recoveryToken, 'srv-token-123');
      },
    );

    testWidgets('supports backspace navigation across OTP cells', (
      tester,
    ) async {
      final session = PasswordRecoverySession(email: 'user@example.com');
      await tester.pumpWidget(
        MaterialApp(home: ForgotPasswordOtpScreen(session: session)),
      );

      await tester.enterText(
        find.byKey(const Key('forgot_password_otp_box_0')),
        '7',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('forgot_password_otp_box_1')));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();

      final firstField = tester.widget<TextField>(
        find.byKey(const Key('forgot_password_otp_box_0')),
      );
      expect(firstField.controller?.text, isEmpty);
    });

    testWidgets('displays invalid and expired OTP errors from server', (
      tester,
    ) async {
      final service = _ConfigurableOtpService(
        verifyResult: const PasswordRecoveryVerifyResult(
          status: PasswordRecoveryVerifyStatus.invalidCode,
          message: 'The verification code is incorrect.',
        ),
      );
      final session = PasswordRecoverySession(email: 'user@example.com');

      await tester.pumpWidget(
        MaterialApp(
          home: ForgotPasswordOtpScreen(session: session, service: service),
        ),
      );

      await tester.enterText(
        find.byKey(const Key('forgot_password_otp_box_0')),
        '123456',
      );
      await tester.ensureVisible(
        find.byKey(const Key('forgot_password_verify_otp_button')),
      );
      await tester.tap(
        find.byKey(const Key('forgot_password_verify_otp_button')),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('The verification code is incorrect.'),
        findsOneWidget,
      );

      service.verifyResult = const PasswordRecoveryVerifyResult(
        status: PasswordRecoveryVerifyStatus.expiredCode,
        message: 'This verification code has expired.',
      );
      await tester.tap(
        find.byKey(const Key('forgot_password_verify_otp_button')),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('This verification code has expired.'),
        findsOneWidget,
      );
    });

    testWidgets('enforces resend cooldown and resets timer after resend', (
      tester,
    ) async {
      final service = _ConfigurableOtpService();
      final session = PasswordRecoverySession(email: 'user@example.com');

      await tester.pumpWidget(
        MaterialApp(
          home: ForgotPasswordOtpScreen(
            session: session,
            service: service,
            cooldownSeconds: 2,
          ),
        ),
      );

      // Tap while cooldown active -> ignored
      await tester.ensureVisible(
        find.byKey(const Key('forgot_password_resend_otp_link')),
      );
      await tester.tap(
        find.byKey(const Key('forgot_password_resend_otp_link')),
      );
      await tester.pump();
      expect(service.resendCalls, 0);

      // Wait for cooldown to expire
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('You can request a new code now.'), findsOneWidget);

      await tester.tap(
        find.byKey(const Key('forgot_password_resend_otp_link')),
      );
      await tester.pumpAndSettle();

      expect(service.resendCalls, 1);
      expect(find.text('Resend code in 60s'), findsOneWidget);
    });

    testWidgets('shows loading state and blocks duplicate verify requests', (
      tester,
    ) async {
      final service = _ConfigurableOtpService()
        ..pendingVerify = Completer<PasswordRecoveryVerifyResult>();
      final session = PasswordRecoverySession(email: 'user@example.com');

      await tester.pumpWidget(
        MaterialApp(
          home: ForgotPasswordOtpScreen(session: session, service: service),
        ),
      );

      await tester.enterText(
        find.byKey(const Key('forgot_password_otp_box_0')),
        '654321',
      );
      final verifyBtn =
          find.byKey(const Key('forgot_password_verify_otp_button'));
      await tester.ensureVisible(verifyBtn);
      await tester.tap(verifyBtn);
      await tester.pump();
      await tester.tap(verifyBtn);
      await tester.pump();

      expect(service.verifyCalls, 1);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      service.pendingVerify!.complete(
        const PasswordRecoveryVerifyResult(
          status: PasswordRecoveryVerifyStatus.invalidCode,
          message: 'Invalid',
        ),
      );
      await tester.pumpAndSettle();
    });

    testWidgets(
      'direct navigation to /forgot-password/verify without session redirects to ForgotPasswordScreen',
      (tester) async {
        final router = createRouter(
          initialLocation: AppRoutes.forgotPasswordVerify,
        );
        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();

        expect(find.byType(ForgotPasswordScreen), findsOneWidget);
        expect(find.byType(ForgotPasswordOtpScreen), findsNothing);
      },
    );

    group('Responsive Layouts', () {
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
          'renders cleanly on ${size.width.toInt()} x ${size.height.toInt()}',
          (tester) async {
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1.0;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);

            final session = PasswordRecoverySession(email: 'user@example.com');
            await tester.pumpWidget(
              MaterialApp(home: ForgotPasswordOtpScreen(session: session)),
            );
            await tester.pumpAndSettle();

            expect(tester.takeException(), isNull);
          },
        );
      }
    });
  });
}
