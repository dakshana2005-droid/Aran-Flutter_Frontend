import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aran/app/routes/app_router.dart';
import 'package:aran/modules/aran/authentication/screens/forgot_password_screen.dart';
import 'package:aran/modules/aran/authentication/screens/login_screen.dart';
import 'package:aran/modules/aran/authentication/services/password_recovery_service.dart';
import 'package:aran/modules/aran/authentication/widgets/aran_logo.dart';

class _FakeAcceptedRecoveryService extends PendingPasswordRecoveryService {
  String? lastRequestedEmail;
  int requestCount = 0;

  @override
  bool get isBackendIntegrated => true;

  @override
  Future<PasswordRecoveryRequestResult> requestOtp(String email) async {
    requestCount++;
    lastRequestedEmail = email;
    return const PasswordRecoveryRequestResult(
      status: PasswordRecoveryRequestStatus.accepted,
      message:
          'If an account is associated with this email, a verification code has been sent.',
    );
  }
}

class _SlowRecoveryService extends PendingPasswordRecoveryService {
  final Completer<PasswordRecoveryRequestResult> completer =
      Completer<PasswordRecoveryRequestResult>();
  int requestCount = 0;

  @override
  bool get isBackendIntegrated => true;

  @override
  Future<PasswordRecoveryRequestResult> requestOtp(String email) {
    requestCount++;
    return completer.future;
  }
}

void main() {
  group('ForgotPasswordScreen Widget Tests', () {
    testWidgets('renders all required elements in vertical order', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(home: ForgotPasswordScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.byTooltip('Back'), findsOneWidget);
      expect(find.byType(AranLogo), findsOneWidget);
      expect(find.text('Forgot Password?'), findsOneWidget);
      expect(
        find.text(
          'Enter your registered email address to reset your password.',
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('forgot_password_email_field')),
        findsOneWidget,
      );
      expect(find.text('Send OTP'), findsOneWidget);
      expect(find.text('Back to Login'), findsOneWidget);

      final backTop = tester.getTopLeft(find.byTooltip('Back')).dy;
      final logoTop = tester.getTopLeft(find.byType(AranLogo)).dy;
      final headingTop = tester.getTopLeft(find.text('Forgot Password?')).dy;
      final emailTop = tester
          .getTopLeft(find.byKey(const Key('forgot_password_email_field')))
          .dy;
      final sendTop = tester
          .getTopLeft(find.byKey(const Key('forgot_password_send_otp_button')))
          .dy;
      final backToLoginTop = tester.getTopLeft(find.text('Back to Login')).dy;

      expect(logoTop, greaterThan(backTop));
      expect(headingTop, greaterThan(logoTop));
      expect(emailTop, greaterThan(headingTop));
      expect(sendTop, greaterThan(emailTop));
      expect(backToLoginTop, greaterThan(sendTop));
    });

    testWidgets(
      'validates empty email, rejects phone numbers and invalid emails, and trims whitespace',
      (tester) async {
        final service = _FakeAcceptedRecoveryService();
        PasswordRecoverySession? createdSession;

        await tester.pumpWidget(
          MaterialApp(
            home: ForgotPasswordScreen(
              service: service,
              onOtpRequested: (s) => createdSession = s,
            ),
          ),
        );

        final sendBtn =
            find.byKey(const Key('forgot_password_send_otp_button'));
        final emailField =
            find.byKey(const Key('forgot_password_email_field'));

        // Empty email
        await tester.ensureVisible(sendBtn);
        await tester.tap(sendBtn);
        await tester.pumpAndSettle();
        expect(find.text('Please enter your email address'), findsOneWidget);
        expect(service.requestCount, 0);

        // Phone number rejected
        await tester.enterText(emailField, '+94771234567');
        await tester.tap(sendBtn);
        await tester.pumpAndSettle();
        expect(find.text('Please enter a valid email address'), findsOneWidget);
        expect(service.requestCount, 0);

        // Invalid email rejected
        await tester.enterText(emailField, 'not-an-email');
        await tester.tap(sendBtn);
        await tester.pumpAndSettle();
        expect(find.text('Please enter a valid email address'), findsOneWidget);
        expect(service.requestCount, 0);

        // Valid email with whitespace trimmed
        await tester.enterText(emailField, '  user@example.com  ');
        await tester.tap(sendBtn);
        await tester.pumpAndSettle();
        expect(service.requestCount, 1);
        expect(service.lastRequestedEmail, 'user@example.com');
        expect(createdSession?.email, 'user@example.com');
      },
    );

    testWidgets('prevents repeated submission while request is processing', (
      tester,
    ) async {
      final service = _SlowRecoveryService();
      await tester.pumpWidget(
        MaterialApp(home: ForgotPasswordScreen(service: service)),
      );

      await tester.enterText(
        find.byKey(const Key('forgot_password_email_field')),
        'user@example.com',
      );

      final sendBtn = find.byKey(const Key('forgot_password_send_otp_button'));
      await tester.ensureVisible(sendBtn);
      await tester.tap(sendBtn);
      await tester.pump();
      await tester.tap(sendBtn);
      await tester.pump();

      expect(service.requestCount, 1);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      service.completer.complete(
        const PasswordRecoveryRequestResult(
          status: PasswordRecoveryRequestStatus.unavailable,
          message: 'Pending backend.',
        ),
      );
      await tester.pumpAndSettle();
    });

    testWidgets(
      'blocks genuine progression when backend is unavailable and shows debug preview option',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(home: ForgotPasswordScreen()),
        );

        await tester.enterText(
          find.byKey(const Key('forgot_password_email_field')),
          'user@example.com',
        );
        await tester.ensureVisible(
          find.byKey(const Key('forgot_password_send_otp_button')),
        );
        await tester.tap(
          find.byKey(const Key('forgot_password_send_otp_button')),
        );
        await tester.pumpAndSettle();

        expect(
          find.textContaining('pending backend integration'),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('forgot_password_debug_preview_button')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Back to Login returns from ForgotPasswordScreen to LoginScreen via GoRouter',
      (tester) async {
        final router = createRouter(initialLocation: AppRoutes.login);
        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const Key('login_forgot_password_link')),
        );
        await tester.tap(find.byKey(const Key('login_forgot_password_link')));
        await tester.pumpAndSettle();
        expect(find.byType(ForgotPasswordScreen), findsOneWidget);

        await tester.ensureVisible(
          find.byKey(const Key('forgot_password_back_to_login_link')),
        );
        await tester.tap(
          find.byKey(const Key('forgot_password_back_to_login_link')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(LoginScreen), findsOneWidget);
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

            await tester.pumpWidget(
              const MaterialApp(home: ForgotPasswordScreen()),
            );
            await tester.pumpAndSettle();

            expect(tester.takeException(), isNull);
          },
        );
      }
    });
  });
}
