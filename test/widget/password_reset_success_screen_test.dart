import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aran/app/routes/app_router.dart';
import 'package:aran/modules/aran/authentication/screens/forgot_password_screen.dart';
import 'package:aran/modules/aran/authentication/screens/login_screen.dart';
import 'package:aran/modules/aran/authentication/screens/password_reset_success_screen.dart';
import 'package:aran/modules/aran/authentication/services/password_recovery_service.dart';
import 'package:aran/modules/aran/authentication/widgets/aran_logo.dart';

void main() {
  group('PasswordResetSuccessScreen Widget Tests', () {
    testWidgets(
      'renders genuine password reset success without back button or debug banner',
      (tester) async {
        final session = PasswordRecoverySession(
          email: 'user@example.com',
          isCompleted: true,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: PasswordResetSuccessScreen(
              session: session,
              isGenuineReset: true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byTooltip('Back'), findsNothing);
        expect(find.byType(AranLogo), findsOneWidget);
        expect(find.byIcon(Icons.check_rounded), findsOneWidget);
        expect(find.text('Password Reset Successful!'), findsOneWidget);
        expect(
          find.text(
            'Your password has been updated successfully. You can now log in with your new password.',
          ),
          findsOneWidget,
        );
        expect(find.text('Back to Login'), findsOneWidget);
        expect(find.textContaining('Simulated Preview'), findsNothing);
      },
    );

    testWidgets(
      'marks simulated preview explicitly when isGenuineReset is false',
      (tester) async {
        final debugSession =
            PasswordRecoverySession.debugPreview(email: 'user@example.com');

        await tester.pumpWidget(
          MaterialApp(
            home: PasswordResetSuccessScreen(
              session: debugSession,
              isGenuineReset: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('Simulated Preview'), findsOneWidget);
      },
    );

    testWidgets(
      'Back to Login invokes callback or navigates to LoginScreen via GoRouter',
      (tester) async {
        var backToLoginCalled = false;
        final session = PasswordRecoverySession(
          email: 'user@example.com',
          isCompleted: true,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: PasswordResetSuccessScreen(
              session: session,
              isGenuineReset: true,
              onBackToLoginPressed: () => backToLoginCalled = true,
            ),
          ),
        );

        await tester.ensureVisible(
          find.byKey(
            const Key('password_reset_success_back_to_login_button'),
          ),
        );
        await tester.tap(
          find.byKey(
            const Key('password_reset_success_back_to_login_button'),
          ),
        );
        await tester.pumpAndSettle();
        expect(backToLoginCalled, isTrue);
      },
    );

    testWidgets(
      'direct navigation to /forgot-password/success without completed session redirects to ForgotPasswordScreen',
      (tester) async {
        final router = createRouter(
          initialLocation: AppRoutes.forgotPasswordSuccess,
        );
        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();

        expect(find.byType(ForgotPasswordScreen), findsOneWidget);
        expect(find.byType(PasswordResetSuccessScreen), findsNothing);
      },
    );

    testWidgets(
      'GoRouter navigation from completed success screen Back to Login opens LoginScreen',
      (tester) async {
        final session = PasswordRecoverySession(
          email: 'user@example.com',
          isCompleted: true,
        );
        final router = createRouter(initialLocation: AppRoutes.login);
        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();

        router.go(AppRoutes.forgotPasswordSuccess, extra: session);
        await tester.pumpAndSettle();
        expect(find.byType(PasswordResetSuccessScreen), findsOneWidget);

        await tester.ensureVisible(
          find.byKey(
            const Key('password_reset_success_back_to_login_button'),
          ),
        );
        await tester.tap(
          find.byKey(
            const Key('password_reset_success_back_to_login_button'),
          ),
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

            final session = PasswordRecoverySession(
              email: 'user@example.com',
              isCompleted: true,
            );
            await tester.pumpWidget(
              MaterialApp(
                home: PasswordResetSuccessScreen(
                  session: session,
                  isGenuineReset: true,
                ),
              ),
            );
            await tester.pumpAndSettle();

            expect(tester.takeException(), isNull);
          },
        );
      }
    });
  });
}
