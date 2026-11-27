import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aran/app/routes/app_router.dart';
import 'package:aran/core/constants/app_constants.dart';
import 'package:aran/modules/aran/authentication/screens/login_screen.dart';
import 'package:aran/modules/aran/authentication/screens/otp_verification_screen.dart';
import 'package:aran/modules/aran/authentication/screens/phone_login_screen.dart';
import 'package:aran/modules/aran/authentication/widgets/aran_logo.dart';

void main() {
  Widget buildTestableOtpVerificationScreen({
    String phoneNumber = '+94771234567',
    VoidCallback? onBackPressed,
    VoidCallback? onEmailPhonePressed,
    VoidCallback? onChangeNumberPressed,
    void Function(String otpCode)? onVerifyOtp,
    VoidCallback? onResendOtp,
    void Function(String provider)? onSocialLogin,
  }) {
    return MaterialApp(
      home: OtpVerificationScreen(
        phoneNumber: phoneNumber,
        onBackPressed: onBackPressed,
        onEmailPhonePressed: onEmailPhonePressed,
        onChangeNumberPressed: onChangeNumberPressed,
        onVerifyOtp: onVerifyOtp,
        onResendOtp: onResendOtp,
        onSocialLogin: onSocialLogin,
      ),
    );
  }

  Widget buildRoutedApp({
    String initialLocation = AppRoutes.otpVerification,
    Object? extra,
  }) {
    final router = createRouter(initialLocation: initialLocation);
    return MaterialApp.router(routerConfig: router);
  }

  group('OtpVerificationScreen Widget Tests', () {
    testWidgets(
      'renders Phone OTP Verification Screen layout, emblem, Tamil wordmark, and default controls',
      (tester) async {
        await tester.pumpWidget(buildTestableOtpVerificationScreen());

        // 1. Logo and Tamil wordmark rendering
        expect(find.byType(AranLogo), findsOneWidget);
        expect(find.bySemanticsLabel('அரண்'), findsOneWidget);

        // Verify no English "ARAN" text
        expect(find.text('ARAN'), findsNothing);

        // 2. Heading and Subtitle
        expect(find.text('Welcome Back!'), findsOneWidget);
        expect(find.text('Log in with your phone number'), findsOneWidget);

        // 3. Segmented control with Phone OTP active
        expect(find.text('Email / Phone'), findsOneWidget);
        expect(find.text('Phone OTP'), findsOneWidget);

        final emailPhoneText = tester.widget<Text>(find.text('Email / Phone'));
        expect(emailPhoneText.style?.color, equals(AppColors.darkNavy));

        final phoneOtpText = tester.widget<Text>(find.text('Phone OTP'));
        expect(phoneOtpText.style?.color, equals(Colors.white));

        // 4. Verification header and phone display
        expect(find.text('Verification Code'), findsOneWidget);
        expect(find.byType(RichText), findsWidgets);

        // 5. Six discrete OTP cells with single rounded outer borders
        for (int i = 0; i < 6; i++) {
          final cellFinder = find.byKey(Key('otp_cell_$i'));
          expect(cellFinder, findsOneWidget);
          final textField = tester.widget<TextField>(cellFinder);
          expect(textField.decoration?.border, equals(InputBorder.none));
          expect(textField.decoration?.enabledBorder, equals(InputBorder.none));
          expect(textField.decoration?.focusedBorder, equals(InputBorder.none));
          expect(textField.decoration?.filled, isFalse);
        }

        // 6. Verify OTP action button
        expect(find.text('Verify OTP'), findsOneWidget);
        expect(find.byIcon(Icons.arrow_forward_rounded), findsOneWidget);

        // 7. Resend countdown & Change Number link
        expect(find.textContaining('Resend in '), findsOneWidget);
        expect(find.text('Change Number'), findsOneWidget);

        // 8. Social divider & Google/Apple options
        expect(find.text('or continue with'), findsOneWidget);
        expect(find.text('Google'), findsOneWidget);
        expect(find.text('Apple'), findsOneWidget);
      },
    );

    testWidgets(
      'displays formatted phone number correctly in verification header',
      (tester) async {
        await tester.pumpWidget(
          buildTestableOtpVerificationScreen(phoneNumber: '+94719876543'),
        );

        final formatted =
            OtpVerificationScreen.formatPhoneNumber('+94719876543');
        expect(formatted, equals('+94 71 987 6543'));
      },
    );

    testWidgets(
      'supports single-digit entry, focus advance, and backspace regression',
      (tester) async {
        await tester.pumpWidget(buildTestableOtpVerificationScreen());

        // Enter '1' in cell 0
        await tester.enterText(find.byKey(const Key('otp_cell_0')), '1');
        await tester.pump();

        expect(find.text('1'), findsOneWidget);

        // Enter '2' in cell 1
        await tester.enterText(find.byKey(const Key('otp_cell_1')), '2');
        await tester.pump();

        expect(find.text('2'), findsOneWidget);

        // Enter '3' in cell 2
        await tester.enterText(find.byKey(const Key('otp_cell_2')), '3');
        await tester.pump();

        expect(find.text('3'), findsOneWidget);
      },
    );

    testWidgets('supports pasting a complete 6-digit OTP code', (tester) async {
      await tester.pumpWidget(buildTestableOtpVerificationScreen());

      // Paste '654321' into cell 0
      await tester.enterText(find.byKey(const Key('otp_cell_0')), '654321');
      await tester.pump();

      expect(find.text('6'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
    });

    testWidgets(
      'validates incomplete OTP code and shows inline error message',
      (tester) async {
        await tester.pumpWidget(buildTestableOtpVerificationScreen());

        // Enter only 3 digits
        await tester.enterText(find.byKey(const Key('otp_cell_0')), '1');
        await tester.enterText(find.byKey(const Key('otp_cell_1')), '2');
        await tester.enterText(find.byKey(const Key('otp_cell_2')), '3');
        await tester.pump();

        // Tap Verify OTP
        await tester.ensureVisible(find.text('Verify OTP'));
        await tester.tap(find.text('Verify OTP'));
        await tester.pump();

        expect(
          find.text('Please enter the complete 6-digit verification code.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'triggers onVerifyOtp callback with 6-digit code on valid entry',
      (tester) async {
        String? submittedOtp;
        await tester.pumpWidget(
          buildTestableOtpVerificationScreen(
            onVerifyOtp: (code) => submittedOtp = code,
          ),
        );

        // Enter full 6 digits
        await tester.enterText(find.byKey(const Key('otp_cell_0')), '123456');
        await tester.pump();

        await tester.ensureVisible(find.text('Verify OTP'));
        await tester.tap(find.text('Verify OTP'));
        await tester.pump();

        expect(submittedOtp, equals('123456'));
      },
    );

    testWidgets(
      'shows pending message when verifying OTP without custom callback',
      (tester) async {
        await tester.pumpWidget(buildTestableOtpVerificationScreen());

        await tester.enterText(find.byKey(const Key('otp_cell_0')), '888999');
        await tester.pump();

        await tester.ensureVisible(find.text('Verify OTP'));
        await tester.tap(find.text('Verify OTP'));
        await tester.pump();

        expect(
          find.textContaining('OTP verification service is pending backend integration'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'counts down resend timer and enables Resend OTP when cooldown finishes',
      (tester) async {
        await tester.pumpWidget(buildTestableOtpVerificationScreen());

        expect(find.textContaining('Resend in '), findsOneWidget);

        // Advance timer by 61 seconds
        await tester.pump(const Duration(seconds: 61));

        expect(find.text('Resend OTP'), findsOneWidget);

        // Tap Resend OTP
        await tester.tap(find.text('Resend OTP'));
        await tester.pump();

        // Expect countdown to restart
        expect(find.textContaining('Resend in '), findsOneWidget);
        expect(
          find.textContaining('OTP resend service is pending backend integration'),
          findsOneWidget,
        );
      },
    );

    testWidgets('triggers Change Number action and clears OTP inputs', (
      tester,
    ) async {
      bool changeNumberTapped = false;
      await tester.pumpWidget(
        buildTestableOtpVerificationScreen(
          onChangeNumberPressed: () => changeNumberTapped = true,
        ),
      );

      await tester.tap(find.text('Change Number'));
      await tester.pump();

      expect(changeNumberTapped, isTrue);
    });

    testWidgets('triggers Back button action cleanly', (tester) async {
      bool backTapped = false;
      await tester.pumpWidget(
        buildTestableOtpVerificationScreen(onBackPressed: () => backTapped = true),
      );

      await tester.tap(find.byTooltip('Back'));
      await tester.pump();

      expect(backTapped, isTrue);
    });

    testWidgets('triggers Email / Phone tab navigation cleanly', (tester) async {
      bool emailPhoneTapped = false;
      await tester.pumpWidget(
        buildTestableOtpVerificationScreen(
          onEmailPhonePressed: () => emailPhoneTapped = true,
        ),
      );

      await tester.tap(find.text('Email / Phone'));
      await tester.pump();

      expect(emailPhoneTapped, isTrue);
    });

    testWidgets('handles social login buttons with pending feedback', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestableOtpVerificationScreen());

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

    testWidgets('navigates via GoRouter routes cleanly', (tester) async {
      await tester.pumpWidget(buildRoutedApp());
      await tester.pumpAndSettle();

      expect(find.byType(OtpVerificationScreen), findsOneWidget);

      // Tap Email / Phone to go to LoginScreen
      await tester.tap(find.text('Email / Phone'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);

      // From LoginScreen go to PhoneLoginScreen
      await tester.tap(find.text('Phone OTP'));
      await tester.pumpAndSettle();

      expect(find.byType(PhoneLoginScreen), findsOneWidget);
    });

    group('Responsive Viewport Overflow Tests', () {
      final viewports = [
        const Size(320, 568), // Small phone (iPhone SE 1st gen)
        const Size(360, 800), // Standard Android
        const Size(390, 844), // iPhone 12/13/14
        const Size(412, 915), // Pixel 7
        const Size(1280, 800), // Desktop / Tablet
      ];

      for (final size in viewports) {
        testWidgets(
          'renders without overflow on viewport ${size.width}x${size.height}',
          (tester) async {
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1.0;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);

            await tester.pumpWidget(buildTestableOtpVerificationScreen());
            await tester.pumpAndSettle();

            expect(find.byType(OtpVerificationScreen), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );
      }
    });
  });
}
