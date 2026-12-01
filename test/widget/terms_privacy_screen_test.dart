import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aran/app/routes/app_router.dart';
import 'package:aran/modules/aran/authentication/screens/create_account_screen.dart';
import 'package:aran/modules/aran/authentication/screens/terms_privacy_screen.dart';
import 'package:aran/modules/aran/authentication/widgets/aran_logo.dart';

void main() {
  group('TermsPrivacyScreen Widget Tests', () {
    testWidgets(
      'renders branding, shield icon, heading, draft notice, two tabs, and Back to Registration button',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(home: TermsPrivacyScreen()),
        );
        await tester.pumpAndSettle();

        expect(find.byType(AranLogo), findsOneWidget);
        expect(find.bySemanticsLabel('அரண்'), findsOneWidget);
        expect(find.byIcon(Icons.shield_outlined), findsOneWidget);
        expect(find.text('Terms & Privacy Policy'), findsOneWidget);
        expect(
          find.text('Your trust, safety and privacy matter to us.'),
          findsOneWidget,
        );
        expect(find.text('Draft — Pending Approval'), findsOneWidget);
        expect(find.text('Terms of Service'), findsOneWidget);
        expect(find.text('Privacy Policy'), findsOneWidget);
        expect(find.text('Back to Registration'), findsOneWidget);

        // Terms of Service content visible by default
        expect(find.text('1. Introduction to ARAN'), findsOneWidget);
        expect(find.text('6. Payments and Commission'), findsOneWidget);
        expect(find.textContaining('10% on the first LKR 10,000'), findsOneWidget);
        expect(
          find.textContaining('does not mean rescue dispatch'),
          findsOneWidget,
        );
      },
    );

    testWidgets('switches cleanly between Terms of Service and Privacy Policy tabs', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(home: TermsPrivacyScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('1. Introduction to ARAN'), findsOneWidget);
      expect(find.text('1. Information Collected'), findsNothing);

      await tester.tap(find.byKey(const Key('terms_privacy_tab_privacy')));
      await tester.pumpAndSettle();

      expect(find.text('1. Information Collected'), findsOneWidget);
      expect(
        find.text('7. Data Sharing and Authorized Access'),
        findsOneWidget,
      );
      expect(find.text('11. Privacy Policy Updates'), findsOneWidget);
      expect(find.text('1. Introduction to ARAN'), findsNothing);

      await tester.tap(find.byKey(const Key('terms_privacy_tab_terms')));
      await tester.pumpAndSettle();
      expect(find.text('1. Introduction to ARAN'), findsOneWidget);
    });

    testWidgets(
      'navigating from CreateAccountScreen to TermsPrivacyScreen and returning preserves details and keeps checkbox unchecked',
      (tester) async {
        final router = createRouter(initialLocation: AppRoutes.register);
        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();

        expect(find.byType(CreateAccountScreen), findsOneWidget);

        // Enter registration details & select Service Provider role
        await tester.enterText(
          find.byKey(const Key('create_account_name_field')),
          'Kavindi Silva',
        );
        await tester.enterText(
          find.byKey(const Key('create_account_email_field')),
          'kavindi@example.com',
        );
        await tester.ensureVisible(
          find.byKey(const Key('role_card_service_provider')),
        );
        await tester.tap(find.byKey(const Key('role_card_service_provider')));
        await tester.pumpAndSettle();

        // Ensure checkbox starts unchecked
        var checkbox = tester.widget<Checkbox>(
          find.byKey(const Key('create_account_terms_checkbox')),
        );
        expect(checkbox.value, isFalse);

        // Open Terms & Privacy Policy
        await tester.ensureVisible(find.text('Terms & Privacy Policy.'));
        await tester.tap(find.text('Terms & Privacy Policy.'));
        await tester.pumpAndSettle();

        expect(find.byType(TermsPrivacyScreen), findsOneWidget);

        // Switch tab, then return via Back to Registration
        await tester.tap(find.byKey(const Key('terms_privacy_tab_privacy')));
        await tester.pumpAndSettle();

        final backToRegBtn = find.byKey(
          const Key('terms_privacy_back_to_registration_button'),
        );
        await tester.ensureVisible(backToRegBtn);
        await tester.tap(backToRegBtn);
        await tester.pumpAndSettle();

        // Back on CreateAccountScreen with entered details & role preserved
        expect(find.byType(CreateAccountScreen), findsOneWidget);
        expect(find.text('Kavindi Silva'), findsOneWidget);
        expect(find.text('kavindi@example.com'), findsOneWidget);

        // Agreement checkbox MUST still be unchecked
        checkbox = tester.widget<Checkbox>(
          find.byKey(const Key('create_account_terms_checkbox')),
        );
        expect(checkbox.value, isFalse);

        // Submitting without ticking checkbox still triggers agreement validation
        final submitBtn = find.byKey(
          const Key('create_account_next_button'),
        );
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();
        expect(
          find.text('Please agree to the Terms & Privacy Policy to continue.'),
          findsOneWidget,
        );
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
          'renders cleanly on ${size.width.toInt()} x ${size.height.toInt()} without overflow',
          (tester) async {
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1.0;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);

            await tester.pumpWidget(
              const MaterialApp(home: TermsPrivacyScreen()),
            );
            await tester.pumpAndSettle();

            expect(tester.takeException(), isNull);
          },
        );
      }
    });
  });
}
