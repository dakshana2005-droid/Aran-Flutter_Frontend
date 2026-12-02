import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aran/modules/rescuelink/home/repositories/rescue_profile_repository.dart';
import 'package:aran/modules/rescuelink/volunteers/data/sri_lanka_ds_divisions.dart';
import 'package:aran/modules/rescuelink/volunteers/l10n/volunteer_registration_l10n.dart';
import 'package:aran/modules/rescuelink/volunteers/models/volunteer_registration_models.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_application_submitted_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_identity_verification_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_registration_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_skills_availability_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/volunteer_screens.dart'
    show kSriLankaDistricts;
import 'package:aran/modules/rescuelink/volunteers/widgets/volunteer_email_otp_dialog.dart';
import 'package:aran/rescuelink_volunteer_preview.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    RescueProfileRepository.instance.reset();
  });

  group('Official Sri Lanka DS Divisions Dataset', () {
    test('Covers all 25 districts in kSriLankaDistricts with non-empty official DS divisions', () {
      expect(kSriLankaDistricts.length, 25);
      expect(kSriLankaDsDivisionsByDistrict.length, 25);
      for (final district in kSriLankaDistricts) {
        final divisions = kSriLankaDsDivisionsByDistrict[district];
        expect(divisions, isNotNull, reason: 'Missing DS divisions for $district');
        expect(
          divisions!.isNotEmpty,
          isTrue,
          reason: 'Empty DS divisions for $district',
        );
      }
      expect(
        kSriLankaDsDivisionsByDistrict['Colombo'],
        containsAll(['Colombo', 'Dehiwala', 'Kaduwela', 'Maharagama']),
      );
      expect(
        kSriLankaDsDivisionsByDistrict['Mannar'],
        containsAll(['Madhu', 'Mannar Town', 'Manthai West', 'Musali', 'Nanaddan']),
      );
    });
  });

  group('VOL-01 Preview, Header & Locked State', () {
    testWidgets(
      'Preview renders header (back arrow above logo row, globe + EN + chevron), locked form, and unlocks after simulated preview OTP at 393x852',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393 * 2, 852 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(const RescueLinkVolunteerPreviewApp());
        await tester.pumpAndSettle();

        // 1. Header hierarchy: back arrow above RescueLink LK logo; right globe + EN + chevron; no bell
        final backFinder = find.byKey(const Key('volunteer_reg_back_button'));
        final logoRowText = find.textContaining('RescueLink');
        final langFinder =
            find.byKey(const Key('volunteer_reg_language_button'));

        expect(backFinder, findsOneWidget);
        expect(logoRowText, findsOneWidget);
        expect(langFinder, findsOneWidget);
        expect(find.byIcon(Icons.language_rounded), findsOneWidget);
        expect(find.text('EN'), findsOneWidget);
        expect(
          find.descendant(
            of: langFinder,
            matching: find.byIcon(Icons.keyboard_arrow_down_rounded),
          ),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.notifications_outlined), findsNothing);
        expect(find.byIcon(Icons.notifications_none_rounded), findsNothing);

        expect(
          tester.getBottomLeft(backFinder).dy,
          lessThanOrEqualTo(tester.getTopLeft(logoRowText).dy),
        );
        expect(
          tester.getCenter(langFinder).dx,
          greaterThan(tester.getCenter(logoRowText).dx),
        );

        // 2. Preview card & locked form controls
        expect(find.text('SK'), findsOneWidget);
        expect(find.text('Suresh Kumar'), findsOneWidget);
        expect(find.text('ku•••@gmail.com'), findsOneWidget);
        expect(
          find.text('Verify your email to unlock the form below.'),
          findsOneWidget,
        );

        // District & Add Contact & Continue remain locked before OTP
        await tester.tap(find.byKey(const Key('volunteer_district_dropdown')));
        await tester.pumpAndSettle();
        expect(find.text('Select District'), findsNothing);

        final continueBtn = find.byKey(const Key('volunteer_continue_button'));
        await tester.ensureVisible(continueBtn);
        expect(tester.widget<InkWell>(continueBtn).onTap, isNull);

        // 3. Open Volunteer_02 Email Verification popup
        final sendOtpBtn = find.byKey(const Key('volunteer_send_otp_button'));
        await tester.ensureVisible(sendOtpBtn);
        await tester.tap(sendOtpBtn);
        await tester.pumpAndSettle();

        expect(find.byType(VolunteerEmailOtpDialog), findsOneWidget);
        expect(find.text('EMAIL VERIFICATION'), findsOneWidget);
        expect(find.text('Check your inbox'), findsOneWidget);
        expect(
          find.text('Enter the 6-digit code we sent to'),
          findsOneWidget,
        );
        expect(find.text('ku•••@gmail.com'), findsNWidgets(2));
        expect(find.byKey(const Key('volunteer_otp_close_button')), findsOneWidget);
        for (int i = 0; i < 6; i++) {
          final boxFinder = find.byKey(Key('volunteer_otp_box_$i'));
          expect(boxFinder, findsOneWidget);
          expect(tester.widget<TextField>(boxFinder).controller?.text, isEmpty);
        }

        // Verify disabled until 6 digits entered
        final verifyBtn = find.byKey(const Key('volunteer_otp_verify_button'));
        expect(tester.widget<InkWell>(verifyBtn).onTap, isNull);

        // Countdown ticks to 0:59
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('0:59'), findsOneWidget);
        expect(find.text(' · Expires in 5 min'), findsOneWidget);

        // Enter 6 digits across individual boxes (auto-advances) & verify
        const sampleDigits = ['1', '2', '3', '4', '5', '6'];
        for (int i = 0; i < 6; i++) {
          await tester.enterText(
            find.byKey(Key('volunteer_otp_box_$i')),
            sampleDigits[i],
          );
          await tester.pump();
        }
        expect(tester.widget<InkWell>(verifyBtn).onTap, isNotNull);

        await tester.tap(verifyBtn);
        await tester.pumpAndSettle();

        // Popup closes, Send OTP replaced with top-right Verified pill, lock banner removed, form unlocked
        expect(find.byType(VolunteerEmailOtpDialog), findsNothing);
        expect(
          find.byKey(const Key('volunteer_email_verified_badge')),
          findsOneWidget,
        );
        expect(find.text('Verified'), findsOneWidget);
        expect(find.text('Send OTP'), findsNothing);
        expect(
          find.text('Verify your email to unlock the form below.'),
          findsNothing,
        );
        expect(
          tester
              .widget<TextField>(
                find.byKey(const Key('volunteer_current_address_field')),
              )
              .enabled,
          isTrue,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Production widget isolates sample data and never bypasses pending email OTP backend',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(home: VolunteerRegistrationScreen()),
        );
        await tester.pumpAndSettle();

        expect(find.text('Suresh Kumar'), findsNothing);
        expect(find.text('ku•••@gmail.com'), findsNothing);

        await tester.tap(find.byKey(const Key('volunteer_send_otp_button')));
        await tester.pumpAndSettle();

        expect(
          find.text('Verify your email to unlock the form below.'),
          findsOneWidget,
        );
        expect(
          find.text(
            'Email OTP verification service is pending backend integration.',
          ),
          findsOneWidget,
        );
      },
    );
  });

  group('VOL-01 Interactive Form, Dependent DS Divisions, Contacts & Localization', () {
    Future<VolunteerRegistrationScreen> buildUnlockedScreen({
      ValueChanged<VolunteerPersonalDetailsData>? onContinue,
    }) async {
      return VolunteerRegistrationScreen(
        account: const VolunteerAccountSummary(
          fullName: 'Nadia Fernando',
          phoneNumber: '+94 71 555 8899',
          email: 'nadia.fernando@example.com',
          isEmailVerified: true,
        ),
        onContinue: onContinue,
      );
    }

    testWidgets(
      'District & dependent DS Division dropdowns display all 25 districts and reset DS Division when district changes',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393 * 2, 852 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(home: await buildUnlockedScreen()),
        );
        await tester.pumpAndSettle();

        // DS Division disabled before district chosen
        await tester.tap(find.byKey(const Key('volunteer_ds_division_dropdown')));
        await tester.pumpAndSettle();
        expect(find.text('Select DS Division'), findsNothing);

        // Open District dropdown -> verify first and last of all 25 alphabetical districts
        await tester.tap(find.byKey(const Key('volunteer_district_dropdown')));
        await tester.pumpAndSettle();
        expect(find.text('Ampara'), findsOneWidget);
        expect(find.text('Colombo'), findsOneWidget);

        final sheetList = find.byType(ListView);
        await tester.drag(sheetList, const Offset(0, -1200));
        await tester.pumpAndSettle();
        expect(find.text('Vavuniya'), findsOneWidget);

        // Select Vavuniya
        await tester.tap(find.text('Vavuniya'));
        await tester.pumpAndSettle();
        expect(find.text('Vavuniya'), findsOneWidget);

        // DS Division now enabled with Vavuniya divisions
        await tester.tap(find.byKey(const Key('volunteer_ds_division_dropdown')));
        await tester.pumpAndSettle();
        expect(find.text('Vavuniya North'), findsOneWidget);
        await tester.tap(find.text('Vavuniya North'));
        await tester.pumpAndSettle();
        expect(find.text('Vavuniya North'), findsOneWidget);

        // Change District to Colombo -> resets Vavuniya North DS Division
        await tester.tap(find.byKey(const Key('volunteer_district_dropdown')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Colombo'));
        await tester.pumpAndSettle();

        expect(find.text('Vavuniya North'), findsNothing);
        expect(find.text('Select DS Division'), findsOneWidget);

        // Colombo divisions shown
        await tester.tap(find.byKey(const Key('volunteer_ds_division_dropdown')));
        await tester.pumpAndSettle();
        expect(find.text('Dehiwala'), findsOneWidget);
        expect(find.text('Vavuniya North'), findsNothing);
      },
    );

    testWidgets(
      'Relationship 11 options + Other field, dynamic Add/Remove contacts (first non-removable), and Continue validation',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393 * 2, 852 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        VolunteerPersonalDetailsData? submittedPayload;
        await tester.pumpWidget(
          MaterialApp(
            home: await buildUnlockedScreen(
              onContinue: (data) => submittedPayload = data,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Fill Location
        await tester.tap(find.byKey(const Key('volunteer_district_dropdown')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Colombo'));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('volunteer_ds_division_dropdown')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Dehiwala'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('volunteer_current_address_field')),
          '42 Galle Road, Dehiwala',
        );
        await tester.pumpAndSettle();

        // Primary contact: Tamil/Unicode name accepted; no remove icon on first contact
        expect(find.byKey(const Key('volunteer_remove_contact_0')), findsNothing);
        await tester.enterText(
          find.byKey(const Key('volunteer_emergency_name_field_0')),
          'சுரேஷ் குமார்',
        );

        // Relationship dropdown: verify all 11 options and choose Other
        final rel0 = find.byKey(
          const Key('volunteer_emergency_relationship_dropdown_0'),
        );
        await tester.ensureVisible(rel0);
        await tester.tap(rel0);
        await tester.pumpAndSettle();

        for (final rel in ['Father', 'Mother', 'Brother', 'Sister', 'Spouse', 'Son', 'Daughter', 'Relative']) {
          expect(find.text(rel), findsOneWidget);
        }
        await tester.drag(find.byType(ListView), const Offset(0, -400));
        await tester.pumpAndSettle();
        expect(find.text('Friend'), findsOneWidget);
        expect(find.text('Guardian'), findsOneWidget);
        expect(find.text('Other'), findsOneWidget);

        await tester.tap(find.text('Other'));
        await tester.pumpAndSettle();

        // Specify relationship field appears when Other selected
        final otherRelField = find.byKey(
          const Key('volunteer_emergency_other_relationship_field_0'),
        );
        expect(otherRelField, findsOneWidget);
        await tester.enterText(otherRelField, 'Neighbor');

        // Enter local 077 format phone -> normalized to +9477... on submit
        await tester.enterText(
          find.byKey(const Key('volunteer_emergency_phone_field_0')),
          '077 123 4567',
        );
        await tester.pumpAndSettle();

        // Add second contact -> preserves first contact values and adds removable second block
        final addContactBtn = find.byKey(const Key('volunteer_add_contact_button'));
        await tester.ensureVisible(addContactBtn);
        await tester.tap(addContactBtn);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('volunteer_emergency_name_field_1')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('volunteer_remove_contact_1')), findsOneWidget);
        expect(find.byKey(const Key('volunteer_remove_contact_0')), findsNothing);
        expect(find.text('சுரேஷ் குமார்'), findsOneWidget);

        // Continue disabled while second contact is empty
        final continueBtn = find.byKey(const Key('volunteer_continue_button'));
        await tester.ensureVisible(continueBtn);
        expect(tester.widget<InkWell>(continueBtn).onTap, isNull);

        // Fill second contact with Sinhala name -> Continue becomes enabled
        await tester.enterText(
          find.byKey(const Key('volunteer_emergency_name_field_1')),
          'කමල් පෙරේරා',
        );
        final rel1 = find.byKey(
          const Key('volunteer_emergency_relationship_dropdown_1'),
        );
        await tester.ensureVisible(rel1);
        await tester.tap(rel1);
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView), const Offset(0, -350));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Friend'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('volunteer_emergency_phone_field_1')),
          '+94 71 222 3344',
        );
        await tester.pumpAndSettle();

        // Add & remove a 3rd contact without disturbing 1st & 2nd
        await tester.ensureVisible(addContactBtn);
        await tester.tap(addContactBtn);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_emergency_name_field_2')),
          findsOneWidget,
        );
        final remove2 = find.byKey(const Key('volunteer_remove_contact_2'));
        await tester.ensureVisible(remove2);
        await tester.tap(remove2);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_emergency_name_field_2')),
          findsNothing,
        );

        // Submit valid form -> Continue triggers with normalized phones & data
        await tester.ensureVisible(continueBtn);
        await tester.pumpAndSettle();
        await tester.tap(continueBtn);
        await tester.pumpAndSettle();

        expect(submittedPayload, isNotNull);
        expect(submittedPayload!.district, 'Colombo');
        expect(submittedPayload!.dsDivision, 'Dehiwala');
        expect(submittedPayload!.currentAddress, '42 Galle Road, Dehiwala');
        expect(submittedPayload!.emergencyContacts.length, 2);
        expect(
          submittedPayload!.emergencyContacts[0].effectiveRelationship,
          'Neighbor',
        );
        expect(
          submittedPayload!.emergencyContacts[0].phoneNumber,
          '+94771234567',
        );
        expect(
          submittedPayload!.emergencyContacts[1].phoneNumber,
          '+94712223344',
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Language switcher translates EN / TA / SI cleanly at 393x852 while preserving all entered form values',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393 * 2, 852 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(home: await buildUnlockedScreen()),
        );
        await tester.pumpAndSettle();

        // Enter values in English
        await tester.tap(find.byKey(const Key('volunteer_district_dropdown')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Colombo'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('volunteer_current_address_field')),
          'No 10 Main Street',
        );
        await tester.pumpAndSettle();

        // Open Language menu -> verify English — EN, தமிழ் — TA, සිංහල — SI
        await tester.tap(find.byKey(const Key('volunteer_reg_language_button')));
        await tester.pumpAndSettle();
        expect(find.text('English — EN'), findsOneWidget);
        expect(find.text('தமிழ் — TA'), findsOneWidget);
        expect(find.text('සිංහල — SI'), findsOneWidget);

        // Switch to Tamil
        await tester.tap(find.text('தமிழ் — TA'));
        await tester.pumpAndSettle();

        final taL10n = const VolunteerRegistrationL10n(VolunteerLanguage.ta);
        expect(find.text('TA'), findsOneWidget);
        expect(find.text(taL10n.personalDetailsTitle), findsOneWidget);
        expect(find.text(taL10n.locationSectionTitle), findsOneWidget);
        // Entered values survive language change
        expect(find.text('Colombo'), findsOneWidget);
        expect(find.text('No 10 Main Street'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Switch to Sinhala
        await tester.tap(find.byKey(const Key('volunteer_reg_language_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('සිංහල — SI'));
        await tester.pumpAndSettle();

        final siL10n = const VolunteerRegistrationL10n(VolunteerLanguage.si);
        expect(find.text('SI'), findsOneWidget);
        expect(find.text(siL10n.personalDetailsTitle), findsOneWidget);
        expect(find.text(siL10n.locationSectionTitle), findsOneWidget);
        // Entered values still preserved
        expect(find.text('Colombo'), findsOneWidget);
        expect(find.text('No 10 Main Street'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('VOL-02 Email OTP Popup Behaviour, Countdown, Expiry, Keyboard & L10n', () {
    testWidgets(
      'Close icon dismisses popup keeping form locked; wrong OTP shows error; paste 6 digits works; resend countdown invalidates old OTP',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393 * 2, 852 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(const RescueLinkVolunteerPreviewApp());
        await tester.pumpAndSettle();

        // Open popup and dismiss via close (X) icon -> stays locked
        await tester.tap(find.byKey(const Key('volunteer_send_otp_button')));
        await tester.pumpAndSettle();
        expect(find.byType(VolunteerEmailOtpDialog), findsOneWidget);

        await tester.tap(find.byKey(const Key('volunteer_otp_close_button')));
        await tester.pumpAndSettle();
        expect(find.byType(VolunteerEmailOtpDialog), findsNothing);
        expect(
          find.text('Verify your email to unlock the form below.'),
          findsOneWidget,
        );

        // Re-open popup -> paste wrong 6-digit OTP -> error shown & stays locked
        await tester.tap(find.byKey(const Key('volunteer_send_otp_button')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('volunteer_otp_box_0')),
          '999999',
        );
        await tester.pump();
        expect(
          tester
              .widget<TextField>(find.byKey(const Key('volunteer_otp_box_5')))
              .controller
              ?.text,
          '9',
        );

        await tester.tap(find.byKey(const Key('volunteer_otp_verify_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('volunteer_otp_error_text')), findsOneWidget);
        expect(find.byType(VolunteerEmailOtpDialog), findsOneWidget);

        // Wait 60 seconds -> Resend code becomes enabled; tapping it invalidates 123456 and issues 654321
        await tester.pump(const Duration(seconds: 60));
        expect(find.byKey(const Key('volunteer_otp_resend_button')), findsOneWidget);

        await tester.tap(find.byKey(const Key('volunteer_otp_resend_button')));
        await tester.pumpAndSettle();

        // Countdown restarted and boxes cleared
        expect(find.byKey(const Key('volunteer_otp_countdown_text')), findsOneWidget);
        expect(
          tester
              .widget<TextField>(find.byKey(const Key('volunteer_otp_box_0')))
              .controller
              ?.text,
          isEmpty,
        );

        // Old OTP (123456) is now rejected
        await tester.enterText(
          find.byKey(const Key('volunteer_otp_box_0')),
          '123456',
        );
        await tester.pump();
        await tester.tap(find.byKey(const Key('volunteer_otp_verify_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('volunteer_otp_error_text')), findsOneWidget);

        // New replacement OTP (654321) succeeds and unlocks form
        await tester.enterText(
          find.byKey(const Key('volunteer_otp_box_0')),
          '654321',
        );
        await tester.pump();
        await tester.tap(find.byKey(const Key('volunteer_otp_verify_button')));
        await tester.pumpAndSettle();

        expect(find.byType(VolunteerEmailOtpDialog), findsNothing);
        expect(
          find.byKey(const Key('volunteer_email_verified_badge')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Backspace navigation, expired 5-minute OTP rejection, keyboard-visible 393x852 zero overflow, and Tamil/Sinhala OTP popup localization',
      (WidgetTester tester) async {
        DateTime fakeNow = DateTime(2026, 12, 2, 14, 0, 0);

        tester.view.physicalSize = const Size(393 * 2, 852 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              // Simulate on-screen keyboard open (300px height) at 393x852
              data: const MediaQueryData(
                size: Size(393, 852),
                viewInsets: EdgeInsets.only(bottom: 300),
              ),
              child: VolunteerRegistrationScreen(
                account: const VolunteerAccountSummary(
                  fullName: 'Suresh Kumar',
                  phoneNumber: '+94 77 123 4521',
                  email: 'kumar@gmail.com',
                ),
                otpNowProvider: () => fakeNow,
                onVerifyEmailOtp: (otp) async =>
                    const VolunteerOtpVerificationResult.verified(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Switch to Tamil first to verify translated Volunteer_02 popup + keyboard open zero overflow
        await tester.tap(find.byKey(const Key('volunteer_reg_language_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('தமிழ் — TA'));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('volunteer_send_otp_button')));
        await tester.pumpAndSettle();

        final taL10n = const VolunteerRegistrationL10n(VolunteerLanguage.ta);
        expect(find.text(taL10n.emailVerificationEyebrow), findsOneWidget);
        expect(find.text(taL10n.checkYourInboxTitle), findsOneWidget);
        expect(find.text(taL10n.verifyButtonLabel), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Test Backspace navigation from empty box 1 back to box 0 clears box 0
        await tester.enterText(
          find.byKey(const Key('volunteer_otp_box_0')),
          '4',
        );
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        await tester.pump();
        expect(
          tester
              .widget<TextField>(find.byKey(const Key('volunteer_otp_box_0')))
              .controller
              ?.text,
          isEmpty,
        );

        // Advance time beyond 5 minutes -> OTP rejected as expired
        await tester.enterText(
          find.byKey(const Key('volunteer_otp_box_0')),
          '123456',
        );
        await tester.pump();
        fakeNow = fakeNow.add(const Duration(minutes: 5, seconds: 1));
        await tester.tap(find.byKey(const Key('volunteer_otp_verify_button')));
        await tester.pumpAndSettle();

        expect(find.text(taL10n.expiredOtpError), findsOneWidget);
        expect(find.byType(VolunteerEmailOtpDialog), findsOneWidget);

        // Close popup and check Sinhala translation too
        await tester.tap(find.byKey(const Key('volunteer_otp_close_button')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('volunteer_reg_language_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('සිංහල — SI'));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('volunteer_send_otp_button')));
        await tester.pumpAndSettle();

        final siL10n = const VolunteerRegistrationL10n(VolunteerLanguage.si);
        expect(find.text(siL10n.emailVerificationEyebrow), findsOneWidget);
        expect(find.text(siL10n.checkYourInboxTitle), findsOneWidget);
        expect(find.text(siL10n.verifyButtonLabel), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('VOL-03 -> VOL-04 Verified Personal Details & Skills/Availability', () {
    testWidgets(
      'VOL-03 displays top-right Verified pill next to user name, navigates to VOL-04 on Continue, and preserves state on back',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393 * 2, 852 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        VolunteerPersonalDetailsData? receivedPersonal;
        VolunteerSkillsAvailabilityData? receivedSkills;

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerRegistrationScreen(
              account: const VolunteerAccountSummary(
                fullName: 'Suresh Kumar',
                phoneNumber: '+94 77 123 4521',
                email: 'kumar@gmail.com',
                isEmailVerified: true,
              ),
              onSkillsContinue: (personal, skills) {
                receivedPersonal = personal;
                receivedSkills = skills;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Top-right Verified badge aligns horizontally with Suresh Kumar row
        final badgeFinder = find.byKey(const Key('volunteer_email_verified_badge'));
        expect(badgeFinder, findsOneWidget);
        expect(find.text('Verified'), findsOneWidget);
        expect(
          tester.getCenter(badgeFinder).dx,
          greaterThan(tester.getCenter(find.text('Suresh Kumar')).dx),
        );
        expect(
          tester.getTopLeft(badgeFinder).dy,
          lessThan(tester.getTopLeft(find.text('ku•••@gmail.com')).dy),
        );

        // Complete VOL-03 Personal Details
        await tester.tap(find.byKey(const Key('volunteer_district_dropdown')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Colombo'));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('volunteer_ds_division_dropdown')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Dehiwala'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('volunteer_current_address_field')),
          '42 Galle Road, Dehiwala',
        );
        await tester.enterText(
          find.byKey(const Key('volunteer_emergency_name_field_0')),
          'Kamal Kumar',
        );
        final rel0 = find.byKey(
          const Key('volunteer_emergency_relationship_dropdown_0'),
        );
        await tester.ensureVisible(rel0);
        await tester.tap(rel0);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Father'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('volunteer_emergency_phone_field_0')),
          '077 123 4567',
        );
        await tester.pumpAndSettle();

        // Continue navigates to VOL-04 Skills & Availability
        final continueBtn = find.byKey(const Key('volunteer_continue_button'));
        await tester.ensureVisible(continueBtn);
        await tester.tap(continueBtn);
        await tester.pumpAndSettle();

        expect(find.byType(VolunteerSkillsAvailabilityScreen), findsOneWidget);
        expect(find.text('Skills & availability'), findsOneWidget);
        expect(
          find.text('Step 2 of 3 · Helps us match you to the right tasks'),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('volunteer_step_completed_1')),
          findsOneWidget,
        );

        // All 5 skills, 4 availability options, and 4 travel options rendered
        for (final skill in kVolunteerSkillKeys) {
          expect(find.byKey(Key('volunteer_skill_chip_$skill')), findsOneWidget);
        }
        for (final avail in kVolunteerAvailabilityKeys) {
          expect(
            find.byKey(Key('volunteer_availability_pill_$avail')),
            findsOneWidget,
          );
        }
        for (final travel in kVolunteerTravelDistanceKeys) {
          expect(
            find.byKey(Key('volunteer_travel_pill_$travel')),
            findsOneWidget,
          );
        }

        // Conditional inputs hidden initially
        expect(
          find.byKey(const Key('volunteer_skills_vehicle_field')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('volunteer_skills_other_field')),
          findsNothing,
        );

        // Continue disabled until skills + availability chosen
        final step2Continue = find.byKey(const Key('volunteer_continue_button'));
        await tester.ensureVisible(step2Continue);
        expect(tester.widget<InkWell>(step2Continue).onTap, isNull);

        // Select First aid, Driving, Other -> reveals vehicle & other fields
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_skill_chip_First aid / Medical')),
        );
        await tester.tap(
          find.byKey(const Key('volunteer_skill_chip_First aid / Medical')),
        );
        await tester.tap(find.byKey(const Key('volunteer_skill_chip_Driving')));
        await tester.tap(find.byKey(const Key('volunteer_skill_chip_Other')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('volunteer_skills_vehicle_field')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('volunteer_skills_other_field')),
          findsOneWidget,
        );

        await tester.enterText(
          find.byKey(const Key('volunteer_skills_vehicle_field')),
          'Van',
        );
        await tester.enterText(
          find.byKey(const Key('volunteer_skills_other_field')),
          'Cooking',
        );

        // Select Anytime + Up to 25 km
        final anytimePill = find.byKey(
          const Key('volunteer_availability_pill_Anytime'),
        );
        await tester.ensureVisible(anytimePill);
        await tester.tap(anytimePill);
        final travelPill = find.byKey(
          const Key('volunteer_travel_pill_Up to 25 km'),
        );
        await tester.ensureVisible(travelPill);
        await tester.tap(travelPill);
        await tester.pumpAndSettle();

        // Back button returns to Step 1 preserving both Step 1 & Step 2 data
        await tester.tap(find.byKey(const Key('volunteer_reg_back_button')));
        await tester.pumpAndSettle();

        expect(find.byType(VolunteerRegistrationScreen), findsOneWidget);
        expect(find.text('Colombo'), findsOneWidget);
        expect(find.text('Dehiwala'), findsOneWidget);
        expect(find.text('42 Galle Road, Dehiwala'), findsOneWidget);

        // Return to Step 2 -> previously selected skills & fields still intact
        final step1Continue = find.byKey(const Key('volunteer_continue_button'));
        await tester.ensureVisible(step1Continue);
        await tester.tap(step1Continue);
        await tester.pumpAndSettle();

        expect(find.byType(VolunteerSkillsAvailabilityScreen), findsOneWidget);
        expect(find.text('Van'), findsOneWidget);
        expect(find.text('Cooking'), findsOneWidget);

        // Language switch to Tamil & Sinhala on Step 2 with zero overflow
        await tester.tap(find.byKey(const Key('volunteer_reg_language_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('தமிழ் — TA'));
        await tester.pumpAndSettle();
        expect(
          find.text(
            const VolunteerRegistrationL10n(VolunteerLanguage.ta)
                .skillsAvailabilityTitle,
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        await tester.tap(find.byKey(const Key('volunteer_reg_language_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('සිංහල — SI'));
        await tester.pumpAndSettle();
        expect(
          find.text(
            const VolunteerRegistrationL10n(VolunteerLanguage.si)
                .skillsAvailabilityTitle,
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        // Tap Continue on Step 2 -> delivers both Step 1 & Step 2 payloads
        final finalContinue = find.byKey(const Key('volunteer_continue_button'));
        await tester.ensureVisible(finalContinue);
        await tester.tap(finalContinue);
        await tester.pumpAndSettle();

        expect(receivedPersonal, isNotNull);
        expect(receivedPersonal!.district, 'Colombo');
        expect(receivedSkills, isNotNull);
        expect(
          receivedSkills!.selectedSkills,
          containsAll(['First aid / Medical', 'Driving', 'Other']),
        );
        expect(receivedSkills!.vehicleAvailable, 'Van');
        expect(receivedSkills!.otherSkillDetail, 'Cooking');
        expect(receivedSkills!.availability, 'Anytime');
        expect(receivedSkills!.travelDistance, 'Up to 25 km');
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('VOL-05 Validators, Image Guards & Application Record Safety', () {
    test('Sri Lankan NIC validator supports old (V/X case-insensitive), new 12-digit, and preserves leading zeros', () {
      expect(isValidSriLankanNic('912345678V'), isTrue);
      expect(isValidSriLankanNic('912345678x'), isTrue);
      expect(normalizeSriLankanNic('001234567v'), '001234567V');
      expect(isValidSriLankanNic('001234567v'), isTrue);
      expect(isValidSriLankanNic('200012345678'), isTrue);
      expect(isValidSriLankanNic('000012345678'), isTrue);
      expect(normalizeSriLankanNic(' 000012345678 '), '000012345678');

      expect(isValidSriLankanNic('12345V'), isFalse);
      expect(isValidSriLankanNic('12345678901'), isFalse);
      expect(isValidSriLankanNic('1234567890123'), isFalse);
      expect(isValidSriLankanNic('912345678Z'), isFalse);

      expect(
        isValidVolunteerDocumentNumber(VolunteerIdType.passport, 'N998877'),
        isTrue,
      );
      expect(
        isValidVolunteerDocumentNumber(VolunteerIdType.drivingLicence, 'B12345'),
        isTrue,
      );
      expect(
        isValidVolunteerDocumentNumber(VolunteerIdType.passport, '   '),
        isFalse,
      );
    });

    test('Document & photo image validator checks format, non-empty, and 5 MB max limit', () {
      final validPng = VolunteerPickedImage(
        bytes: base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
        ),
        fileName: 'front.png',
        mimeType: 'image/png',
      );
      expect(
        validateVolunteerPickedImage(validPng),
        VolunteerDocumentValidationError.none,
      );

      final unsupportedPdf = VolunteerPickedImage(
        bytes: Uint8List.fromList([1, 2, 3, 4]),
        fileName: 'doc.pdf',
        mimeType: 'application/pdf',
      );
      expect(
        validateVolunteerPickedImage(unsupportedPdf),
        VolunteerDocumentValidationError.unsupportedFormat,
      );

      final oversized = VolunteerPickedImage(
        bytes: Uint8List(kVolunteerDocumentMaxBytes + 1),
        fileName: 'huge.jpg',
        mimeType: 'image/jpeg',
      );
      expect(
        validateVolunteerPickedImage(oversized),
        VolunteerDocumentValidationError.fileTooLarge,
      );

      final empty = VolunteerPickedImage(
        bytes: Uint8List(0),
        fileName: 'empty.jpg',
      );
      expect(
        validateVolunteerPickedImage(empty),
        VolunteerDocumentValidationError.emptyOrMissing,
      );
    });

    test('Pending volunteer application record never grants Volunteer Dashboard access', () {
      final pending = VolunteerApplicationRecord(
        applicationId: 'APP-001',
        applicantName: 'Suresh Kumar',
        district: 'Colombo',
        dsDivision: 'Dehiwala',
        selectedSkills: const ['First aid / Medical'],
        idType: VolunteerIdType.nic,
        submittedAt: DateTime(2026, 12, 2, 14, 15),
      );
      expect(pending.status, VolunteerApplicationStatus.pendingAdminReview);
      expect(pending.canAccessVolunteerDashboard, isFalse);
      expect(
        pending.copyWith(status: VolunteerApplicationStatus.withdrawn)
            .canAccessVolunteerDashboard,
        isFalse,
      );
    });
  });

  group('VOL-05 Identity Verification Screen & Camera/Upload Validation', () {
    final samplePngBytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
    );

    const sampleAccount = VolunteerAccountSummary(
      fullName: 'Suresh Kumar',
      phoneNumber: '+94 77 123 4521',
      email: 'kumar@gmail.com',
      isEmailVerified: true,
    );

    final samplePersonal = VolunteerPersonalDetailsData(
      account: sampleAccount,
      languageCode: 'EN',
      district: 'Colombo',
      dsDivision: 'Dehiwala',
      currentAddress: '42 Galle Road',
      emergencyContacts: const [
        VolunteerEmergencyContactData(
          name: 'Kala Kumar',
          relationship: 'Mother',
          phoneNumber: '+94 77 222 3344',
        ),
      ],
    );

    const sampleSkills = VolunteerSkillsAvailabilityData(
      selectedSkills: {'First aid / Medical', 'Driving'},
      vehicleAvailable: 'Van',
      availability: 'Anytime',
      travelDistance: 'Up to 25 km',
    );

    testWidgets(
      'ID type switching updates labels/cards, NIC normalizes v/x, rejects bad/oversized files, handles face photo & Privacy Notice, and guards submit loading/failure/success',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393 * 2, 852 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        int pickCallCount = 0;
        int captureCallCount = 0;
        int submitCallCount = 0;
        bool shouldFailSubmit = true;
        Completer<VolunteerApplicationRecord?>? submitCompleter;

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerIdentityVerificationScreen(
              personalDetails: samplePersonal,
              skillsDetails: sampleSkills,
              onPickDocumentImage: (side, source) async {
                pickCallCount++;
                // 1st attempt on front: invalid format (.pdf)
                if (side == VolunteerDocumentSide.front && pickCallCount == 1) {
                  return VolunteerPickedImage(
                    bytes: Uint8List.fromList([1, 2, 3]),
                    fileName: 'id_scan.pdf',
                    mimeType: 'application/pdf',
                  );
                }
                // 2nd attempt on front: cancelled (null)
                if (side == VolunteerDocumentSide.front && pickCallCount == 2) {
                  return null;
                }
                // 3rd attempt: valid front NIC image
                if (side == VolunteerDocumentSide.front) {
                  return VolunteerPickedImage(
                    bytes: samplePngBytes,
                    fileName: 'front_nic.png',
                    mimeType: 'image/png',
                  );
                }
                // Back image: 1st attempt oversized (> 5 MB), 2nd valid
                if (side == VolunteerDocumentSide.back && pickCallCount == 4) {
                  return VolunteerPickedImage(
                    bytes: Uint8List(kVolunteerDocumentMaxBytes + 10),
                    fileName: 'back_huge.jpg',
                    mimeType: 'image/jpeg',
                  );
                }
                return VolunteerPickedImage(
                  bytes: samplePngBytes,
                  fileName: 'back_nic.png',
                  mimeType: 'image/png',
                );
              },
              onCaptureFacePhoto: () async {
                captureCallCount++;
                if (captureCallCount == 1) {
                  throw PlatformException(
                    code: 'camera_access_denied',
                    message: 'Permission denied',
                  );
                }
                return VolunteerPickedImage(
                  bytes: samplePngBytes,
                  fileName: 'live_face.png',
                  mimeType: 'image/png',
                );
              },
              onSubmitApplication: (personal, skills, identity) async {
                submitCallCount++;
                if (shouldFailSubmit) {
                  return null;
                }
                submitCompleter = Completer<VolunteerApplicationRecord?>();
                return submitCompleter!.future;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        // No notification bell on registration screen
        expect(find.byIcon(Icons.notifications_outlined), findsNothing);
        expect(find.text('Step 3 of 3 · Identity verification'), findsOneWidget);
        expect(find.text('Front of NIC'), findsOneWidget);
        expect(find.text('Back of NIC'), findsOneWidget);

        // Initial "Still needed" summary lists all 5 required items
        expect(
          find.byKey(const Key('volunteer_still_needed_text')),
          findsOneWidget,
        );
        expect(
          find.textContaining('Still needed: NIC number, front of NIC, back of NIC, face photo, confirmation'),
          findsOneWidget,
        );

        // Switch ID type -> Passport -> labels update dynamically
        await tester.tap(find.byKey(const Key('volunteer_id_type_dropdown')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Passport').last);
        await tester.pumpAndSettle();
        expect(find.text('Front of Passport'), findsOneWidget);
        expect(find.text('Back of Passport'), findsOneWidget);
        expect(find.text('Passport number *'), findsOneWidget);

        // Switch to Driving Licence
        await tester.tap(find.byKey(const Key('volunteer_id_type_dropdown')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Driving Licence').last);
        await tester.pumpAndSettle();
        expect(find.text('Front of Licence'), findsOneWidget);
        expect(find.text('Back of Licence'), findsOneWidget);

        // Switch back to National Identity Card (NIC)
        await tester.tap(find.byKey(const Key('volunteer_id_type_dropdown')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('National Identity Card (NIC)').last);
        await tester.pumpAndSettle();

        // Enter old format lowercase NIC with leading zeros -> invalid blocked first, valid normalized
        await tester.enterText(
          find.byKey(const Key('volunteer_document_number_field')),
          '00123',
        );
        await tester.pumpAndSettle();
        expect(
          find.text('Enter a valid NIC (9 digits + V/X or 12 digits)'),
          findsOneWidget,
        );

        await tester.enterText(
          find.byKey(const Key('volunteer_document_number_field')),
          '001234567v',
        );
        await tester.pumpAndSettle();

        // Front upload attempt 1: unsupported PDF -> rejected cleanly
        final frontCard = find.byKey(const Key('volunteer_doc_front_card'));
        final backCard = find.byKey(const Key('volunteer_doc_back_card'));
        await tester.ensureVisible(frontCard);
        await tester.tap(frontCard);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('volunteer_doc_source_gallery')));
        await tester.pumpAndSettle();
        expect(
          find.text('Unsupported file type. Use JPG, PNG, or WebP.'),
          findsOneWidget,
        );
        expect(find.text('Tap to upload or scan'), findsNWidgets(2));

        // Front upload attempt 2: cancelled -> stays empty
        await tester.ensureVisible(frontCard);
        await tester.tap(frontCard);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('volunteer_doc_source_gallery')));
        await tester.pumpAndSettle();
        expect(find.text('Tap to upload or scan'), findsNWidgets(2));

        // Front upload attempt 3: valid PNG -> shows uploaded state
        await tester.ensureVisible(frontCard);
        await tester.tap(frontCard);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('volunteer_doc_source_camera')));
        await tester.pumpAndSettle();
        expect(find.text('Uploaded · Tap to retake'), findsOneWidget);

        // Back upload attempt 1: oversized -> rejected
        await tester.ensureVisible(backCard);
        await tester.tap(backCard);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('volunteer_doc_source_gallery')));
        await tester.pumpAndSettle();
        expect(
          find.text('Image file is too large. Maximum size is 5 MB.'),
          findsOneWidget,
        );

        // Back upload attempt 2: valid
        await tester.ensureVisible(backCard);
        await tester.tap(backCard);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('volunteer_doc_source_gallery')));
        await tester.pumpAndSettle();
        expect(find.text('Uploaded · Tap to retake'), findsNWidgets(2));

        // Live Face Photo: 1st tap permission denied -> error SnackBar; 2nd tap succeeds
        final takeFaceBtn = find.byKey(
          const Key('volunteer_take_face_photo_button'),
        );
        await tester.ensureVisible(takeFaceBtn);
        await tester.tap(takeFaceBtn);
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Camera permission denied'),
          findsOneWidget,
        );

        await tester.tap(takeFaceBtn);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_face_photo_preview_card')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('volunteer_retake_face_photo_button')),
          findsOneWidget,
        );

        // Open Privacy Notice -> shows truthful pending official approval dialog
        final privacyLink = find.byKey(
          const Key('volunteer_privacy_notice_link'),
        );
        await tester.ensureVisible(privacyLink);
        await tester.tap(privacyLink);
        await tester.pumpAndSettle();
        expect(
          find.text('Terms & Privacy Policy content is pending official approval.'),
          findsOneWidget,
        );
        await tester.tap(find.text('Close'));
        await tester.pumpAndSettle();

        // Still needed should now only list confirmation
        expect(
          find.text('Still needed: confirmation'),
          findsOneWidget,
        );

        // Check confirmation -> "Still needed" disappears and Submit unlocks
        final confirmBox = find.byKey(
          const Key('volunteer_confirmation_checkbox'),
        );
        await tester.ensureVisible(confirmBox);
        await tester.tap(confirmBox);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_still_needed_text')),
          findsNothing,
        );

        // Failure on 1st submit attempt preserves data and resets loading state
        await tester.tap(find.byKey(const Key('volunteer_submit_button')));
        await tester.pumpAndSettle();
        expect(submitCallCount, 1);
        expect(
          find.textContaining('Could not submit application'),
          findsOneWidget,
        );
        expect(find.text('001234567V'), findsOneWidget);

        // Duplicate tap prevention during in-flight async submit -> succeeds -> VOL-06
        shouldFailSubmit = false;
        await tester.tap(find.byKey(const Key('volunteer_submit_button')));
        await tester.pump();
        expect(find.text('Submitting...'), findsOneWidget);
        // Second tap while submitting is ignored
        await tester.tap(find.byKey(const Key('volunteer_submit_button')));
        await tester.pump();
        expect(submitCallCount, 2);

        submitCompleter!.complete(
          VolunteerApplicationRecord(
            applicationId: 'APP-2026-01',
            applicantName: 'Suresh Kumar',
            district: 'Colombo',
            dsDivision: 'Dehiwala',
            selectedSkills: const ['First aid / Medical', 'Driving'],
            availability: 'Anytime',
            travelDistance: 'Up to 25 km',
            idType: VolunteerIdType.nic,
            submittedAt: DateTime(2026, 12, 2, 14, 20),
            isSimulatedPreview: true,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(VolunteerApplicationSubmittedScreen), findsOneWidget);
        expect(find.text('Application Submitted'), findsOneWidget);
        // Safe summary hides raw NIC & emergency phone numbers
        expect(find.textContaining('001234567'), findsNothing);
        expect(find.textContaining('+94 77 222 3344'), findsNothing);
        expect(find.text('2026-12-02 · 14:20'), findsOneWidget);
        expect(find.text('Pending Admin Review'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('VOL-06 Application Submitted, Back-Navigation Preservation & Responsive L10n', () {
    final samplePngBytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
    );

    testWidgets(
      'Full Steps 1->2->3->Back->2->Back->1 preserves all data, handles Tamil/Sinhala & keyboard-open 393x852, and Withdraw dialog works cleanly on VOL-06',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393 * 2, 852 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        bool goToHomeCalled = false;
        bool withdrawnCalled = false;

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerRegistrationScreen(
              account: const VolunteerAccountSummary(
                fullName: 'Suresh Kumar',
                phoneNumber: '+94 77 123 4521',
                email: 'kumar@gmail.com',
                isEmailVerified: true,
              ),
              onPickDocumentImage: (side, source) async => VolunteerPickedImage(
                bytes: samplePngBytes,
                fileName: '${side.name}.png',
                mimeType: 'image/png',
              ),
              onCaptureFacePhoto: () async => VolunteerPickedImage(
                bytes: samplePngBytes,
                fileName: 'face.png',
                mimeType: 'image/png',
              ),
              onSubmitApplication: (personal, skills, identity) async {
                return VolunteerApplicationRecord(
                  applicationId: 'APP-99',
                  applicantName: personal.account.fullName,
                  district: personal.district,
                  dsDivision: personal.dsDivision,
                  selectedSkills: skills.selectedSkills.toList(),
                  availability: skills.availability,
                  travelDistance: skills.travelDistance,
                  idType: identity.idType,
                  submittedAt: DateTime(2026, 12, 2, 14, 30),
                  isSimulatedPreview: true,
                );
              },
              onApplicationCompletedGoHome: () {
                goToHomeCalled = true;
              },
              onWithdrawApplication: (record) async {
                withdrawnCalled = true;
                return true;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Fill Step 1
        await tester.tap(find.byKey(const Key('volunteer_district_dropdown')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Colombo'));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('volunteer_ds_division_dropdown')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Dehiwala'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('volunteer_current_address_field')),
          '15 Station Road',
        );
        final contactName = find.byKey(
          const Key('volunteer_emergency_name_field_0'),
        );
        await tester.ensureVisible(contactName);
        await tester.enterText(contactName, 'Kala Kumar');
        final relDropdown = find.byKey(
          const Key('volunteer_emergency_relationship_dropdown_0'),
        );
        await tester.ensureVisible(relDropdown);
        await tester.tap(relDropdown);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Mother'));
        await tester.pumpAndSettle();
        final ecPhone = find.byKey(
          const Key('volunteer_emergency_phone_field_0'),
        );
        await tester.ensureVisible(ecPhone);
        await tester.enterText(ecPhone, '+94 77 999 0001');
        await tester.pumpAndSettle();

        final step1Continue = find.byKey(const Key('volunteer_continue_button'));
        await tester.ensureVisible(step1Continue);
        await tester.tap(step1Continue);
        await tester.pumpAndSettle();

        // Fill Step 2
        await tester.tap(
          find.byKey(const Key('volunteer_skill_chip_First aid / Medical')),
        );
        final anytimePill = find.byKey(
          const Key('volunteer_availability_pill_Anytime'),
        );
        await tester.ensureVisible(anytimePill);
        await tester.tap(anytimePill);
        await tester.pumpAndSettle();

        final step2Continue = find.byKey(const Key('volunteer_continue_button'));
        await tester.ensureVisible(step2Continue);
        await tester.tap(step2Continue);
        await tester.pumpAndSettle();

        // On Step 3: enter NIC + Front NIC, then navigate Back -> Step 2 -> Back -> Step 1
        expect(
          find.byType(VolunteerIdentityVerificationScreen),
          findsOneWidget,
        );
        await tester.enterText(
          find.byKey(const Key('volunteer_document_number_field')),
          '200012345678',
        );
        final step3Front = find.byKey(const Key('volunteer_doc_front_card'));
        await tester.ensureVisible(step3Front);
        await tester.tap(step3Front);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('volunteer_doc_source_gallery')));
        await tester.pumpAndSettle();

        // Back from Step 3 -> Step 2
        await tester.tap(find.byKey(const Key('volunteer_step3_back_button')));
        await tester.pumpAndSettle();
        expect(find.byType(VolunteerSkillsAvailabilityScreen), findsOneWidget);

        // Back from Step 2 -> Step 1
        await tester.tap(find.byKey(const Key('volunteer_reg_back_button')));
        await tester.pumpAndSettle();
        expect(find.byType(VolunteerRegistrationScreen), findsOneWidget);
        expect(find.text('15 Station Road'), findsOneWidget);

        // Navigate forward Step 1 -> Step 2 -> Step 3 -> verify Step 3 data preserved!
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_continue_button')),
        );
        await tester.tap(find.byKey(const Key('volunteer_continue_button')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_continue_button')),
        );
        await tester.tap(find.byKey(const Key('volunteer_continue_button')));
        await tester.pumpAndSettle();

        expect(find.text('200012345678'), findsOneWidget);
        expect(find.text('Uploaded · Tap to retake'), findsOneWidget);

        // Complete Step 3 & switch languages before submitting
        final step3Back = find.byKey(const Key('volunteer_doc_back_card'));
        await tester.ensureVisible(step3Back);
        await tester.tap(step3Back);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('volunteer_doc_source_gallery')));
        await tester.pumpAndSettle();

        final takeFaceBtn = find.byKey(
          const Key('volunteer_take_face_photo_button'),
        );
        await tester.ensureVisible(takeFaceBtn);
        await tester.tap(takeFaceBtn);
        await tester.pumpAndSettle();

        final confirmBox = find.byKey(
          const Key('volunteer_confirmation_checkbox'),
        );
        await tester.ensureVisible(confirmBox);
        await tester.tap(confirmBox);
        await tester.pumpAndSettle();

        // Switch language to Tamil then Sinhala -> preserves NIC & uploads with zero overflow
        final langBtn = find.byKey(const Key('volunteer_reg_language_button'));
        await tester.ensureVisible(langBtn);
        await tester.tap(langBtn);
        await tester.pumpAndSettle();
        await tester.tap(find.text('தமிழ் — TA'));
        await tester.pumpAndSettle();
        expect(find.text('200012345678'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.ensureVisible(langBtn);
        await tester.tap(langBtn);
        await tester.pumpAndSettle();
        await tester.tap(find.text('සිංහල — SI'));
        await tester.pumpAndSettle();
        expect(find.text('200012345678'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Switch back to EN and submit -> VOL-06
        await tester.ensureVisible(langBtn);
        await tester.tap(langBtn);
        await tester.pumpAndSettle();
        await tester.tap(find.text('English — EN'));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('volunteer_submit_button')));
        await tester.pumpAndSettle();

        expect(find.byType(VolunteerApplicationSubmittedScreen), findsOneWidget);
        // Close X icon present instead of back arrow
        expect(
          find.byKey(const Key('volunteer_submitted_close_button')),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);

        // Tap Withdraw -> Cancel keeps application pending
        final withdrawLink = find.byKey(
          const Key('volunteer_withdraw_report_link'),
        );
        await tester.ensureVisible(withdrawLink);
        await tester.tap(withdrawLink);
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('volunteer_withdraw_dialog_cancel')),
        );
        await tester.pumpAndSettle();
        expect(withdrawnCalled, isFalse);
        expect(find.text('Pending Admin Review'), findsOneWidget);

        // Tap Withdraw -> Confirm runs callback and updates status
        await tester.tap(withdrawLink);
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('volunteer_withdraw_dialog_confirm')),
        );
        await tester.pumpAndSettle();
        expect(withdrawnCalled, isTrue);
        expect(find.text('Withdrawn'), findsOneWidget);

        // Tap Go to Home -> triggers clean exit callback without modifying user
        await tester.tap(
          find.byKey(const Key('volunteer_submitted_go_home_button')),
        );
        await tester.pumpAndSettle();
        expect(goToHomeCalled, isTrue);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'VOL-05 renders without overflow at 393x852 with simulated on-screen keyboard open',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(393, 852),
                viewInsets: EdgeInsets.only(bottom: 300),
              ),
              child: VolunteerIdentityVerificationScreen(
                personalDetails: VolunteerPersonalDetailsData(
                  account: const VolunteerAccountSummary(
                    fullName: 'Suresh Kumar',
                    phoneNumber: '+94 77 123 4521',
                    email: 'kumar@gmail.com',
                    isEmailVerified: true,
                  ),
                  languageCode: 'EN',
                  district: 'Colombo',
                  dsDivision: 'Dehiwala',
                  currentAddress: '42 Galle Road',
                  emergencyContacts: const [
                    VolunteerEmergencyContactData(
                      name: 'Kala Kumar',
                      relationship: 'Mother',
                      phoneNumber: '+94 77 222 3344',
                    ),
                  ],
                ),
                skillsDetails: const VolunteerSkillsAvailabilityData(
                  selectedSkills: {'First aid / Medical'},
                  availability: 'Anytime',
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(VolunteerIdentityVerificationScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
