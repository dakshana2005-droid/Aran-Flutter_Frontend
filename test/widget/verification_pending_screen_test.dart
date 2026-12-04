import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aran/app/routes/app_router.dart';
import 'package:aran/modules/aran/authentication/models/registration_draft.dart';
import 'package:aran/modules/aran/authentication/screens/provider_approval_success_screen.dart';
import 'package:aran/modules/aran/authentication/screens/verification_pending_screen.dart';
import 'package:aran/modules/aran/authentication/widgets/aran_logo.dart';

void main() {
  final sampleProviderDraft = RegistrationDraft(
    fullName: 'Sunil Wickramasinghe',
    phoneNumber: '+94771234567',
    email: 'sunil@example.com',
    password: 'Password123!',
    agreedToTerms: true,
    selectedRole: 'service_provider',
    selectedServices: const {'electrical'},
    serviceArea: 'Colombo',
    experienceYears: '3–4 years',
    aboutYou: 'Qualified licensed electrician with 4 years experience.',
  );

  Widget buildTestableVerificationPendingScreen({
    RegistrationDraft? draft,
    VoidCallback? onBackPressed,
    VoidCallback? onCheckStatus,
    VoidCallback? onBackToLogin,
    VoidCallback? onResubmit,
    VoidCallback? onActivateAccount,
    ProviderVerificationStatus initialStatus =
        ProviderVerificationStatus.pending,
    String? rejectionReason,
    bool isGenuineVerification = false,
    bool isEmailVerified = false,
  }) {
    return MaterialApp(
      home: VerificationPendingScreen(
        draft: draft ?? sampleProviderDraft,
        onBackPressed: onBackPressed,
        onCheckStatus: onCheckStatus,
        onBackToLogin: onBackToLogin,
        onResubmit: onResubmit,
        onActivateAccount: onActivateAccount,
        initialStatus: initialStatus,
        rejectionReason: rejectionReason,
        isGenuineVerification: isGenuineVerification,
        isEmailVerified: isEmailVerified,
      ),
    );
  }

  group('VerificationPendingScreen Widget Tests', () {
    testWidgets(
      'renders layout, branding, illustration with clock, status badge, and 4-stage card with Email Verification',
      (tester) async {
        await tester.pumpWidget(
          buildTestableVerificationPendingScreen(isEmailVerified: true),
        );

        // 1. Branding: Emblem and Tamil wordmark (no English ARAN)
        expect(find.byType(AranLogo), findsOneWidget);
        expect(find.bySemanticsLabel('அரண்'), findsOneWidget);
        expect(find.text('ARAN'), findsNothing);

        // 2. Document review illustration with clock indicator
        expect(find.byIcon(Icons.schedule_rounded), findsWidgets);
        expect(find.byIcon(Icons.shield_outlined), findsOneWidget);

        // 3. Status pill badge
        expect(find.text('Pending Approval'), findsOneWidget);

        // 4. Heading and description
        expect(find.text('Verification in Progress'), findsOneWidget);
        expect(
          find.text(
            'Your application is awaiting review. Our admin team will review your identity documents and service provider details.',
          ),
          findsOneWidget,
        );

        // 5. Application Status Card with 4 stages
        expect(find.text('Application Status'), findsOneWidget);
        expect(find.text('Registration Submitted'), findsOneWidget);
        expect(find.text('Email Verification'), findsOneWidget);
        expect(find.text('Admin Verification'), findsOneWidget);
        expect(find.text('Account Activation'), findsOneWidget);

        // Old Phone Verification is completely removed
        expect(find.text('Phone Verification'), findsNothing);
        expect(
          find.text('Mobile number verified via SMS OTP.'),
          findsNothing,
        );

        // Subtitles for stages (intended verified state)
        expect(
          find.text('Personal & specialization details submitted.'),
          findsOneWidget,
        );
        expect(
          find.text('Email address verified successfully.'),
          findsOneWidget,
        );
        expect(
          find.text('NIC identity documents & credentials under review.'),
          findsOneWidget,
        );
        expect(
          find.text('Pending admin document verification.'),
          findsOneWidget,
        );

        // Completed check icons for Stage 1 & 2
        expect(find.byIcon(Icons.check_rounded), findsNWidgets(2));

        // 6. Verification that bottom section components are removed
        expect(find.text('Check Application Status'), findsNothing);
        expect(
          find.byKey(const Key('verification_pending_check_status_button')),
          findsNothing,
        );
        expect(find.text('Back to Login'), findsNothing);
        expect(
          find.byKey(const Key('verification_pending_back_to_login_button')),
          findsNothing,
        );
        expect(
          find.textContaining(
            'Preview Mode: Server-side admin verification',
          ),
          findsNothing,
        );
      },
    );

    testWidgets(
      'distinguishes unverified email from verified email without fabricating verification success',
      (tester) async {
        // When email verification is false (default/pending integration)
        await tester.pumpWidget(
          buildTestableVerificationPendingScreen(
            isEmailVerified: false,
            isGenuineVerification: false,
          ),
        );

        // Does NOT show successful verification description
        expect(
          find.text('Email address verified successfully.'),
          findsNothing,
        );

        // Reports pending backend integration truthfully
        expect(
          find.text('Email verification pending backend integration.'),
          findsOneWidget,
        );

        // Displays minimal non-intrusive debug preview label and button
        expect(
          find.textContaining('Debug Preview • Backend verification pending integration'),
          findsOneWidget,
        );
        expect(
          find.text('Preview Approved Screen (Debug)'),
          findsOneWidget,
        );

        // When isGenuineVerification is true and email is unverified
        await tester.pumpWidget(
          buildTestableVerificationPendingScreen(
            isEmailVerified: false,
            isGenuineVerification: true,
          ),
        );
        expect(find.text('Email verification pending.'), findsOneWidget);
        // Debug preview label and button are hidden when genuine verification is true
        expect(
          find.textContaining('Debug Preview • Backend verification pending integration'),
          findsNothing,
        );
        expect(
          find.text('Preview Approved Screen (Debug)'),
          findsNothing,
        );
      },
    );

    testWidgets(
      'triggers top-left circular Back button navigation callback',
      (tester) async {
        bool backTapped = false;

        await tester.pumpWidget(
          buildTestableVerificationPendingScreen(
            onBackPressed: () => backTapped = true,
          ),
        );

        // Tap Back button
        await tester.tap(find.byTooltip('Back'));
        await tester.pump();
        expect(backTapped, isTrue);
      },
    );

    testWidgets(
      'renders Approved verification state and does not render removed action buttons',
      (tester) async {
        await tester.pumpWidget(
          buildTestableVerificationPendingScreen(
            initialStatus: ProviderVerificationStatus.approved,
            isEmailVerified: true,
          ),
        );

        // Approved badge & heading
        expect(find.text('Approved'), findsOneWidget);
        expect(find.text('Verification Approved'), findsOneWidget);

        // All 4 stages completed (4 check icons)
        expect(find.byIcon(Icons.check_rounded), findsWidgets);

        // Removed buttons should not appear
        expect(find.text('Activate Account'), findsNothing);
        expect(find.text('Check Application Status'), findsNothing);
        expect(find.text('Back to Login'), findsNothing);
      },
    );

    testWidgets(
      'renders Rejected verification state with reason and does not render removed action buttons',
      (tester) async {
        const customReason =
            'NIC front photo was blurry. Please submit a clearer image.';

        await tester.pumpWidget(
          buildTestableVerificationPendingScreen(
            initialStatus: ProviderVerificationStatus.rejected,
            rejectionReason: customReason,
            isEmailVerified: true,
          ),
        );

        // Rejected badge & heading
        expect(find.text('Action Required'), findsOneWidget);
        expect(find.text('Verification Requires Action'), findsOneWidget);
        expect(find.text(customReason), findsOneWidget);

        // Cross icon for rejected stage
        expect(find.byIcon(Icons.close_rounded), findsWidgets);

        // Removed buttons should not appear
        expect(find.text('Resubmit Application'), findsNothing);
        expect(find.text('Check Application Status'), findsNothing);
        expect(find.text('Back to Login'), findsNothing);
      },
    );

    testWidgets(
      'Preview Approved Screen (Debug) navigates to ProviderApprovalSuccessScreen via GoRouter',
      (tester) async {
        final router = createRouter(
          initialLocation: AppRoutes.verificationPending,
        );
        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();

        expect(find.byType(VerificationPendingScreen), findsOneWidget);

        final previewBtn = find.byKey(
          const Key('verification_pending_preview_approved_button'),
        );
        await tester.ensureVisible(previewBtn);
        await tester.tap(previewBtn);
        await tester.pumpAndSettle();

        expect(find.byType(ProviderApprovalSuccessScreen), findsOneWidget);
        expect(find.text('Account Approved!'), findsOneWidget);
        expect(
          find.text(
            'Debug Preview — No real account has been approved or activated.',
          ),
          findsOneWidget,
        );
      },
    );

    group('Responsive Viewport Tests', () {
      final viewports = [
        const Size(320, 568), // Compact phone (iPhone SE 1st gen)
        const Size(360, 800), // Standard Android
        const Size(390, 844), // iPhone 12/13/14
        const Size(412, 915), // Pixel 7 target
        const Size(430, 932), // iPhone 14/15/16 Pro Max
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

            await tester.pumpWidget(
              buildTestableVerificationPendingScreen(isEmailVerified: true),
            );
            await tester.pumpAndSettle();

            expect(find.byType(VerificationPendingScreen), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );
      }
    });
  });
}
