import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aran/app/routes/app_router.dart';
import 'package:aran/modules/aran/authentication/models/registration_draft.dart';
import 'package:aran/modules/aran/authentication/screens/provider_approval_success_screen.dart';
import 'package:aran/modules/aran/authentication/screens/verification_pending_screen.dart';
import 'package:aran/modules/aran/authentication/widgets/aran_logo.dart';
import 'package:aran/modules/aran/home/screens/aran_home_screen.dart';
import 'package:aran/modules/nearfix/home/screens/provider_dashboard_screen.dart';

void main() {
  final sampleProviderDraft = RegistrationDraft(
    fullName: 'Sunil Wickramasinghe',
    phoneNumber: '+94771234567',
    email: 'sunil@example.com',
    password: 'Password123!',
    agreedToTerms: true,
    selectedRole: 'service_provider',
    selectedServices: const {'electrical'},
  );

  group('ProviderApprovalSuccessScreen Widget Tests', () {
    testWidgets(
      'renders branding, shield/checkmark, Account Approved heading, simulated 4-stage card, and Go to ARAN Home button in debug preview',
      (tester) async {
        final session = ProviderApprovalSession.debugPreview(
          draft: sampleProviderDraft,
        );

        await tester.pumpWidget(
          MaterialApp(home: ProviderApprovalSuccessScreen(session: session)),
        );
        await tester.pumpAndSettle();

        expect(find.byType(AranLogo), findsOneWidget);
        expect(find.bySemanticsLabel('அரண்'), findsOneWidget);
        expect(find.byIcon(Icons.shield_rounded), findsOneWidget);
        expect(find.byIcon(Icons.check_rounded), findsWidgets);
        expect(find.text('Account Approved!'), findsOneWidget);
        expect(
          find.text(
            'Your identity documents and service provider credentials have been verified, and your account is now active.',
          ),
          findsOneWidget,
        );

        // Debug preview notice and simulated badges
        expect(
          find.text(
            'Debug Preview — No real account has been approved or activated.',
          ),
          findsOneWidget,
        );
        expect(find.text('Email Verified'), findsOneWidget);
        expect(find.text('Identity Verified'), findsOneWidget);
        expect(find.text('Admin Approved'), findsOneWidget);
        expect(find.text('Account Activated'), findsOneWidget);
        expect(find.text('Simulated'), findsNWidgets(4));

        expect(find.text('Go to ARAN Home'), findsOneWidget);
      },
    );

    testWidgets(
      'genuine server-confirmed approval hides debug preview banner and simulated badges',
      (tester) async {
        final session = ProviderApprovalSession(
          draft: sampleProviderDraft,
          approvalToken: 'srv-approved-token-xyz',
          isDebugPreview: false,
        );

        await tester.pumpWidget(
          MaterialApp(home: ProviderApprovalSuccessScreen(session: session)),
        );
        await tester.pumpAndSettle();

        expect(find.text('Account Approved!'), findsOneWidget);
        expect(
          find.byKey(const Key('provider_approval_debug_banner')),
          findsNothing,
        );
        expect(find.text('Simulated'), findsNothing);
      },
    );

    testWidgets(
      'Go to ARAN Home from debug preview opens AranHomeScreen as unauthenticated guest and blocks NearFix',
      (tester) async {
        final router = createRouter(
          initialLocation: AppRoutes.verificationPending,
        );
        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();

        final previewBtn = find.byKey(
          const Key('verification_pending_preview_approved_button'),
        );
        await tester.ensureVisible(previewBtn);
        await tester.tap(previewBtn);
        await tester.pumpAndSettle();
        expect(find.byType(ProviderApprovalSuccessScreen), findsOneWidget);

        final goHomeBtn = find.byKey(
          const Key('provider_approval_go_home_button'),
        );
        await tester.ensureVisible(goHomeBtn);
        await tester.tap(goHomeBtn);
        await tester.pumpAndSettle();

        expect(find.byType(AranHomeScreen), findsOneWidget);
        expect(find.byType(ProviderDashboardScreen), findsNothing);

        final home = tester.widget<AranHomeScreen>(find.byType(AranHomeScreen));
        expect(home.isGuest, isTrue);
        expect(home.draft, isNull);

        // Selecting NearFix enforces guest/account restriction
        await tester.ensureVisible(find.byKey(const Key('nearfix_card_button')));
        await tester.tap(find.byKey(const Key('nearfix_card_button')));
        await tester.pumpAndSettle();
        expect(find.text('Account Required'), findsOneWidget);
        expect(find.byType(ProviderDashboardScreen), findsNothing);
      },
    );

    testWidgets(
      'unauthorized direct access to /register/verification-approved redirects to VerificationPendingScreen',
      (tester) async {
        final router = createRouter(
          initialLocation: AppRoutes.providerApprovalSuccess,
        );
        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();

        expect(find.byType(VerificationPendingScreen), findsOneWidget);
        expect(find.byType(ProviderApprovalSuccessScreen), findsNothing);
      },
    );

    testWidgets(
      'session without approvalToken and without debug flag cannot grant genuine approval',
      (tester) async {
        final unverifiedSession = ProviderApprovalSession(
          draft: sampleProviderDraft,
          approvalToken: null,
          isDebugPreview: false,
        );

        expect(unverifiedSession.isGenuineApproval, isFalse);
        expect(unverifiedSession.canAccess, isFalse);
      },
    );

    group('Responsive Viewport Tests', () {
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

            final session = ProviderApprovalSession.debugPreview(
              draft: sampleProviderDraft,
            );
            await tester.pumpWidget(
              MaterialApp(
                home: ProviderApprovalSuccessScreen(session: session),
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
