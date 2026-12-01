import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aran/app/routes/app_router.dart';
import 'package:aran/modules/aran/authentication/screens/forgot_password_screen.dart';
import 'package:aran/modules/aran/authentication/screens/reset_password_screen.dart';
import 'package:aran/modules/aran/authentication/services/password_recovery_service.dart';

class _FakeResetService extends PendingPasswordRecoveryService {
  int resetCalls = 0;
  String? submittedPassword;
  String? submittedToken;
  PasswordRecoveryResetResult result = const PasswordRecoveryResetResult(
    status: PasswordRecoveryResetStatus.success,
    message: 'Password updated.',
  );

  @override
  bool get isBackendIntegrated => true;

  @override
  Future<PasswordRecoveryResetResult> resetPassword({
    required String email,
    required String recoveryToken,
    required String newPassword,
  }) async {
    resetCalls++;
    submittedPassword = newPassword;
    submittedToken = recoveryToken;
    return result;
  }
}

void main() {
  group('ResetPasswordScreen Widget Tests', () {
    testWidgets('renders all required fields, helper text, and button', (
      tester,
    ) async {
      final session = PasswordRecoverySession(
        email: 'user@example.com',
        recoveryToken: 'token-abc',
      );
      await tester.pumpWidget(
        MaterialApp(home: ResetPasswordScreen(session: session)),
      );

      expect(find.byTooltip('Back'), findsOneWidget);
      expect(find.text('Reset Password'), findsNWidgets(2));
      expect(
        find.text('Create a new password for your account.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('reset_password_new_field')), findsOneWidget);
      expect(
        find.byKey(const Key('reset_password_confirm_field')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('reset_password_helper_text')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('reset_password_submit_button')),
        findsOneWidget,
      );
    });

    testWidgets(
      'validates mandatory fields, password policy, and password mismatch',
      (tester) async {
        final service = _FakeResetService();
        final session = PasswordRecoverySession(
          email: 'user@example.com',
          recoveryToken: 'token-abc',
        );

        await tester.pumpWidget(
          MaterialApp(
            home: ResetPasswordScreen(session: session, service: service),
          ),
        );

        final submitBtn =
            find.byKey(const Key('reset_password_submit_button'));
        final newField = find.byKey(const Key('reset_password_new_field'));
        final confirmField =
            find.byKey(const Key('reset_password_confirm_field'));

        // Empty fields
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();
        expect(find.text('Please enter a password'), findsOneWidget);
        expect(find.text('Please confirm your password'), findsOneWidget);
        expect(service.resetCalls, 0);

        // Weak password (missing number)
        await tester.enterText(newField, 'weakpass');
        await tester.enterText(confirmField, 'weakpass');
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();
        expect(
          find.text('Password must contain both letters and numbers'),
          findsOneWidget,
        );
        expect(service.resetCalls, 0);

        // Mismatch
        await tester.enterText(newField, 'StrongPass1');
        await tester.enterText(confirmField, 'Different1');
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();
        expect(find.text('Passwords do not match'), findsOneWidget);
        expect(service.resetCalls, 0);
      },
    );

    testWidgets('toggles visibility independently for both password fields', (
      tester,
    ) async {
      final session = PasswordRecoverySession(
        email: 'user@example.com',
        recoveryToken: 'token-abc',
      );
      await tester.pumpWidget(
        MaterialApp(home: ResetPasswordScreen(session: session)),
      );

      final newEditable = find.descendant(
        of: find.byKey(const Key('reset_password_new_field')),
        matching: find.byType(TextField),
      );
      final confirmEditable = find.descendant(
        of: find.byKey(const Key('reset_password_confirm_field')),
        matching: find.byType(TextField),
      );

      expect(tester.widget<TextField>(newEditable).obscureText, isTrue);
      expect(tester.widget<TextField>(confirmEditable).obscureText, isTrue);

      await tester.tap(
        find.byKey(const Key('reset_password_new_visibility_toggle')),
      );
      await tester.pump();
      expect(tester.widget<TextField>(newEditable).obscureText, isFalse);
      expect(tester.widget<TextField>(confirmEditable).obscureText, isTrue);

      await tester.tap(
        find.byKey(const Key('reset_password_confirm_visibility_toggle')),
      );
      await tester.pump();
      expect(tester.widget<TextField>(newEditable).obscureText, isFalse);
      expect(tester.widget<TextField>(confirmEditable).obscureText, isFalse);
    });

    testWidgets(
      'submits valid matching password with server token and clears session on success',
      (tester) async {
        final service = _FakeResetService();
        final session = PasswordRecoverySession(
          email: 'user@example.com',
          recoveryToken: 'srv-token-999',
        );
        PasswordRecoverySession? completedSession;

        await tester.pumpWidget(
          MaterialApp(
            home: ResetPasswordScreen(
              session: session,
              service: service,
              onResetSuccess: (s) => completedSession = s,
            ),
          ),
        );

        await tester.enterText(
          find.byKey(const Key('reset_password_new_field')),
          'SecurePass123',
        );
        await tester.enterText(
          find.byKey(const Key('reset_password_confirm_field')),
          'SecurePass123',
        );

        await tester.ensureVisible(
          find.byKey(const Key('reset_password_submit_button')),
        );
        await tester.tap(find.byKey(const Key('reset_password_submit_button')));
        await tester.pumpAndSettle();

        expect(service.resetCalls, 1);
        expect(service.submittedToken, 'srv-token-999');
        expect(service.submittedPassword, 'SecurePass123');
        expect(completedSession?.isCompleted, isTrue);
        expect(completedSession?.recoveryToken, isNull);
      },
    );

    testWidgets(
      'debug preview session blocks real reset and exposes debug preview button only',
      (tester) async {
        final service = _FakeResetService();
        final debugSession =
            PasswordRecoverySession.debugPreview(email: 'user@example.com');

        await tester.pumpWidget(
          MaterialApp(
            home: ResetPasswordScreen(session: debugSession, service: service),
          ),
        );

        await tester.enterText(
          find.byKey(const Key('reset_password_new_field')),
          'SecurePass123',
        );
        await tester.enterText(
          find.byKey(const Key('reset_password_confirm_field')),
          'SecurePass123',
        );

        await tester.ensureVisible(
          find.byKey(const Key('reset_password_submit_button')),
        );
        await tester.tap(find.byKey(const Key('reset_password_submit_button')));
        await tester.pumpAndSettle();

        expect(service.resetCalls, 0);
        expect(
          find.byKey(const Key('reset_password_status_message')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('reset_password_debug_preview_button')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'unauthorized direct navigation to /forgot-password/reset redirects to ForgotPasswordScreen',
      (tester) async {
        final router = createRouter(
          initialLocation: AppRoutes.forgotPasswordReset,
        );
        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();

        expect(find.byType(ForgotPasswordScreen), findsOneWidget);
        expect(find.byType(ResetPasswordScreen), findsNothing);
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

            final session = PasswordRecoverySession(
              email: 'user@example.com',
              recoveryToken: 'token-abc',
            );
            await tester.pumpWidget(
              MaterialApp(home: ResetPasswordScreen(session: session)),
            );
            await tester.pumpAndSettle();

            expect(tester.takeException(), isNull);
          },
        );
      }
    });
  });
}
