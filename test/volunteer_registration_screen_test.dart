import 'dart:async';
import 'dart:convert';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aran/app/theme/app_theme.dart';
import 'package:aran/modules/rescuelink/home/repositories/rescue_profile_repository.dart';
import 'package:aran/modules/rescuelink/home/screens/rescuelink_home_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/data/sri_lanka_ds_divisions.dart';
import 'package:aran/modules/rescuelink/volunteers/l10n/volunteer_registration_l10n.dart';
import 'package:aran/modules/rescuelink/volunteers/models/volunteer_registration_models.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_application_approved_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_application_submitted_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_emergency_sos_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_home_dashboard_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_identity_verification_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_registration_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_skills_availability_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/volunteer_screens.dart'
    show kSriLankaDistricts;
import 'package:aran/modules/rescuelink/volunteers/widgets/volunteer_email_otp_dialog.dart';
import 'package:aran/modules/rescuelink/volunteers/widgets/volunteer_face_camera_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/widgets/volunteer_registration_chrome.dart';
import 'package:aran/rescuelink_volunteer_preview.dart';

class _FakeVolunteerCameraController extends ValueNotifier<CameraValue>
    implements CameraController {
  final Uint8List capturedBytes;
  final CameraDescription cameraDescription;
  final Future<void>? initializeFuture;
  final VoidCallback? onInitialize;
  final VoidCallback? onDispose;

  _FakeVolunteerCameraController({
    required this.cameraDescription,
    required this.capturedBytes,
    this.initializeFuture,
    this.onInitialize,
    this.onDispose,
  }) : super(
          CameraValue.uninitialized(cameraDescription),
        );

  @override
  CameraDescription get description => cameraDescription;

  @override
  Future<void> initialize() async {
    onInitialize?.call();
    if (initializeFuture != null) {
      await initializeFuture;
    }
    value = value.copyWith(
      isInitialized: true,
      previewSize: const Size(640, 480),
    );
  }

  @override
  Future<XFile> takePicture() async {
    return XFile.fromData(
      capturedBytes,
      name: 'captured.jpg',
      mimeType: 'image/jpeg',
    );
  }

  @override
  Widget buildPreview() => const SizedBox(
        key: Key('fake_camera_preview_surface'),
        width: 300,
        height: 220,
      );

  @override
  Future<void> dispose() async {
    onDispose?.call();
    super.dispose();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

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
        // Entered values survive language change; district label translates
        expect(find.text(taL10n.districtDisplayName('Colombo')), findsOneWidget);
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
        // Entered values still preserved; district label translates
        expect(find.text(siL10n.districtDisplayName('Colombo')), findsOneWidget);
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
        // Language selector must be hidden on VOL-04 while branding remains centered
        expect(
          find.byKey(const Key('volunteer_reg_language_button')),
          findsNothing,
        );
        expect(find.textContaining('RescueLink'), findsOneWidget);

        // Return to Step 1, switch language to Tamil -> carries into Step 2 cleanly with zero overflow
        await tester.tap(find.byKey(const Key('volunteer_reg_back_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('volunteer_reg_language_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('தமிழ் — TA'));
        await tester.pumpAndSettle();
        final step1ContinueTa =
            find.byKey(const Key('volunteer_continue_button'));
        await tester.ensureVisible(step1ContinueTa);
        await tester.tap(step1ContinueTa);
        await tester.pumpAndSettle();
        expect(
          find.text(
            const VolunteerRegistrationL10n(VolunteerLanguage.ta)
                .skillsAvailabilityTitle,
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('volunteer_reg_language_button')),
          findsNothing,
        );
        expect(tester.takeException(), isNull);

        // Return to Step 1, switch to Sinhala -> carries into Step 2 cleanly with zero overflow
        await tester.tap(find.byKey(const Key('volunteer_reg_back_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('volunteer_reg_language_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('සිංහල — SI'));
        await tester.pumpAndSettle();
        final step1ContinueSi =
            find.byKey(const Key('volunteer_continue_button'));
        await tester.ensureVisible(step1ContinueSi);
        await tester.tap(step1ContinueSi);
        await tester.pumpAndSettle();
        expect(
          find.text(
            const VolunteerRegistrationL10n(VolunteerLanguage.si)
                .skillsAvailabilityTitle,
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('volunteer_reg_language_button')),
          findsNothing,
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
        isValidVolunteerDocumentNumber(VolunteerIdType.passport, 'P1234567'),
        isTrue,
      );
      expect(
        isValidVolunteerDocumentNumber(VolunteerIdType.passport, 'N998877'),
        isFalse,
      );
      expect(
        isValidVolunteerDocumentNumber(VolunteerIdType.drivingLicence, 'B1234567'),
        isTrue,
      );
      expect(
        isValidVolunteerDocumentNumber(VolunteerIdType.drivingLicence, 'B12345'),
        isFalse,
      );
      expect(
        isValidVolunteerDocumentNumber(VolunteerIdType.passport, '   '),
        isFalse,
      );
      expect(
        isValidVolunteerDocumentNumber(VolunteerIdType.drivingLicence, '   '),
        isFalse,
      );
    });

    test('Passport validator enforces P+7 digits, OL+digits, D+digits without stripping invalid characters', () {
      expect(isValidVolunteerPassport('P1234567'), isTrue);
      expect(isValidVolunteerPassport('p1234567'), isTrue);
      expect(normalizeVolunteerPassport('p1234567'), 'P1234567');
      expect(isValidVolunteerPassport('  P0012345  '), isTrue);

      expect(isValidVolunteerPassport('OL1234567'), isTrue);
      expect(isValidVolunteerPassport('ol1234567'), isTrue);
      expect(normalizeVolunteerPassport('ol1234567'), 'OL1234567');

      expect(isValidVolunteerPassport('D1234567'), isTrue);
      expect(isValidVolunteerPassport('d1234567'), isTrue);
      expect(normalizeVolunteerPassport('d1234567'), 'D1234567');

      // Rejects unsupported prefixes, wrong lengths, internal spaces, special chars, empty
      expect(isValidVolunteerPassport('N1234567'), isFalse);
      expect(isValidVolunteerPassport('A1234567'), isFalse);
      expect(isValidVolunteerPassport('P123456'), isFalse);
      expect(isValidVolunteerPassport('P12345678'), isFalse);
      expect(isValidVolunteerPassport('PL1234567'), isFalse);
      expect(isValidVolunteerPassport('OL'), isFalse);
      expect(isValidVolunteerPassport('OL12A45'), isFalse);
      expect(isValidVolunteerPassport('D'), isFalse);
      expect(isValidVolunteerPassport('DL1234567'), isFalse);
      expect(isValidVolunteerPassport('P 1234567'), isFalse);
      expect(isValidVolunteerPassport('OL 1234567'), isFalse);
      expect(isValidVolunteerPassport('P1234-567'), isFalse);
      expect(isValidVolunteerPassport('P1234/56'), isFalse);
      expect(isValidVolunteerPassport(''), isFalse);
      expect(isValidVolunteerPassport('   '), isFalse);

      // Does not silently strip invalid spaces/hyphens
      expect(normalizeVolunteerPassport('p 1234-567'), 'P 1234-567');
    });

    test('Driving Licence validator enforces 7 digits or 1 letter + 7 digits without stripping invalid characters', () {
      expect(isValidVolunteerDrivingLicence('1234567'), isTrue);
      expect(isValidVolunteerDrivingLicence('0012345'), isTrue);
      expect(isValidVolunteerDrivingLicence('B1234567'), isTrue);
      expect(isValidVolunteerDrivingLicence('b1234567'), isTrue);
      expect(normalizeVolunteerDrivingLicence('b1234567'), 'B1234567');
      expect(isValidVolunteerDrivingLicence('  x0123456  '), isTrue);

      // Rejects invalid lengths, multiple letters, internal spaces, special chars, empty
      expect(isValidVolunteerDrivingLicence('123456'), isFalse);
      expect(isValidVolunteerDrivingLicence('12345678'), isFalse);
      expect(isValidVolunteerDrivingLicence('B123456'), isFalse);
      expect(isValidVolunteerDrivingLicence('B12345678'), isFalse);
      expect(isValidVolunteerDrivingLicence('BB1234567'), isFalse);
      expect(isValidVolunteerDrivingLicence('1234567B'), isFalse);
      expect(isValidVolunteerDrivingLicence('B 1234567'), isFalse);
      expect(isValidVolunteerDrivingLicence('B-1234567'), isFalse);
      expect(isValidVolunteerDrivingLicence('B123456A'), isFalse);
      expect(isValidVolunteerDrivingLicence(''), isFalse);
      expect(isValidVolunteerDrivingLicence('   '), isFalse);

      // Does not silently strip invalid spaces/hyphens
      expect(normalizeVolunteerDrivingLicence('b 1234-567'), 'B 1234-567');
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
              onPickDocumentImage: (side) async {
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

        // Straight light-teal header (no wavy ClipPath) and no encrypted ID banner/lock icon
        expect(find.byType(ClipPath), findsNothing);
        expect(
          find.text(
            'Your ID and photo are encrypted and used only to confirm you are a real volunteer. They are never shown publicly.',
          ),
          findsNothing,
        );
        expect(find.byIcon(Icons.lock_outline_rounded), findsNothing);
        expect(find.text('Identity Document'), findsOneWidget);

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

        // Front camera capture attempt 1: unsupported PDF -> rejected cleanly
        final frontCard = find.byKey(const Key('volunteer_doc_front_card'));
        final backCard = find.byKey(const Key('volunteer_doc_back_card'));
        await tester.ensureVisible(frontCard);
        await tester.tap(frontCard);
        await tester.pumpAndSettle();
        expect(find.text('Choose from gallery'), findsNothing);
        expect(find.text('Unsupported file type. Use JPG, PNG, or WebP.'), findsOneWidget);
        expect(find.text('Tap to upload or scan'), findsNWidgets(2));

        // Front camera capture attempt 2: cancelled -> stays empty
        await tester.ensureVisible(frontCard);
        await tester.tap(frontCard);
        await tester.pumpAndSettle();
        expect(find.text('Tap to upload or scan'), findsNWidgets(2));

        // Front camera capture attempt 3: valid PNG -> shows uploaded state
        await tester.ensureVisible(frontCard);
        await tester.tap(frontCard);
        await tester.pumpAndSettle();
        expect(find.text('Uploaded · Tap to retake'), findsOneWidget);

        // Back camera capture attempt 1: oversized -> rejected
        await tester.ensureVisible(backCard);
        await tester.tap(backCard);
        await tester.pumpAndSettle();
        expect(
          find.text('Image file is too large. Maximum size is 5 MB.'),
          findsOneWidget,
        );

        // Back camera capture attempt 2: valid
        await tester.ensureVisible(backCard);
        await tester.tap(backCard);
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
            maskedPhoneNumber: maskVolunteerPhone(sampleAccount.phoneNumber),
            district: 'Colombo',
            dsDivision: 'Dehiwala',
            selectedSkills: const ['First aid / Medical', 'Driving'],
            availability: 'Anytime',
            travelDistance: 'Up to 25 km',
            idType: VolunteerIdType.nic,
            maskedDocumentNumber: maskVolunteerDocumentNumber('001234567V'),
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
        expect(find.text('2 Dec 2026 · 2:20 PM'), findsOneWidget);
        expect(find.text('+94 77 ••• 4521'), findsOneWidget);
        expect(find.text('NIC · ••••••567V'), findsOneWidget);
        expect(find.text('In review'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Passport and Driving Licence validation auto-uppercases, rejects invalid inputs without stripping, clears stale errors on ID type switch, blocks submit, and localizes in EN/TA/SI',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393 * 2, 852 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final validFront = VolunteerPickedImage(
          bytes: samplePngBytes,
          fileName: 'doc_front.png',
          mimeType: 'image/png',
        );
        final validBack = VolunteerPickedImage(
          bytes: samplePngBytes,
          fileName: 'doc_back.png',
          mimeType: 'image/png',
        );
        final validFace = VolunteerPickedImage(
          bytes: samplePngBytes,
          fileName: 'face.png',
          mimeType: 'image/png',
        );

        final submittedIdentities = <VolunteerIdentityVerificationData>[];
        Future<VolunteerApplicationRecord?> submitRecorder(
          VolunteerPersonalDetailsData personal,
          VolunteerSkillsAvailabilityData skills,
          VolunteerIdentityVerificationData identity,
        ) async {
          submittedIdentities.add(identity);
          return VolunteerApplicationRecord(
            applicationId: 'APP-2026-99',
            applicantName: personal.account.fullName,
            maskedPhoneNumber: maskVolunteerPhone(personal.account.phoneNumber),
            district: personal.district,
            dsDivision: personal.dsDivision,
            selectedSkills: skills.selectedSkills.toList(),
            availability: skills.availability,
            travelDistance: skills.travelDistance,
            idType: identity.idType,
            maskedDocumentNumber: maskVolunteerDocumentNumber(
              identity.documentNumber,
            ),
            submittedAt: DateTime(2026, 12, 4, 10, 30),
            isSimulatedPreview: true,
          );
        }

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerIdentityVerificationScreen(
              personalDetails: samplePersonal,
              skillsDetails: sampleSkills,
              initialData: VolunteerIdentityVerificationData(
                idType: VolunteerIdType.nic,
                frontDocument: validFront,
                backDocument: validBack,
                facePhoto: validFace,
                isConfirmed: true,
              ),
              onSubmitApplication: submitRecorder,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final dropdown = find.byKey(const Key('volunteer_id_type_dropdown'));
        final docField = find.byKey(const Key('volunteer_document_number_field'));
        final submitBtn = find.byKey(const Key('volunteer_submit_button'));

        // Switch to Passport -> verify label & placeholder
        await tester.tap(dropdown);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Passport').last);
        await tester.pumpAndSettle();
        expect(find.text('Passport number *'), findsOneWidget);
        expect(find.text('e.g. P1234567'), findsOneWidget);

        // Empty Passport blocks submit & appears in Still needed
        expect(find.textContaining('passport number'), findsOneWidget);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();
        expect(submittedIdentities, isEmpty);

        // Unsupported prefix / internal space / special char -> inline error & NOT stripped
        for (final badPassport in ['N1234567', 'p 1234567', 'p1234-567', '   ']) {
          await tester.enterText(docField, badPassport);
          await tester.pumpAndSettle();
          expect(
            find.text('Please enter a valid passport number.'),
            findsOneWidget,
          );
          await tester.tap(submitBtn);
          await tester.pumpAndSettle();
          expect(submittedIdentities, isEmpty);
        }

        // Switching to Driving Licence clears outdated Passport error immediately
        await tester.tap(dropdown);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Driving Licence').last);
        await tester.pumpAndSettle();
        expect(find.text('Driving licence number *'), findsOneWidget);
        expect(find.text('e.g. B1234567 or 1234567'), findsOneWidget);
        expect(
          find.text('Please enter a valid passport number.'),
          findsNothing,
        );
        expect(
          find.text('Please enter a valid driving licence number.'),
          findsNothing,
        );

        // Invalid Driving Licence formats -> inline error & blocked submit
        for (final badLicence in ['B123456', '123456', 'bb1234567', 'b 1234567']) {
          await tester.enterText(docField, badLicence);
          await tester.pumpAndSettle();
          expect(
            find.text('Please enter a valid driving licence number.'),
            findsOneWidget,
          );
          await tester.tap(submitBtn);
          await tester.pumpAndSettle();
          expect(submittedIdentities, isEmpty);
        }

        // Valid old 7-digit Driving Licence format clears inline error
        await tester.enterText(docField, '1234567');
        await tester.pumpAndSettle();
        expect(
          find.text('Please enter a valid driving licence number.'),
          findsNothing,
        );
        expect(
          find.byKey(const Key('volunteer_still_needed_text')),
          findsNothing,
        );

        // Lowercase Driving Licence auto-uppercases and allows submission when valid
        await tester.enterText(docField, 'b1234567');
        await tester.pumpAndSettle();
        expect(
          tester.widget<TextField>(docField).controller!.text,
          'B1234567',
        );
        expect(
          find.text('Please enter a valid driving licence number.'),
          findsNothing,
        );

        // Switch back to Passport, test lowercase 'ol1234567'/'d1234567' and submit 'p1234567'
        await tester.tap(dropdown);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Passport').last);
        await tester.pumpAndSettle();

        await tester.enterText(docField, 'ol1234567');
        await tester.pumpAndSettle();
        expect(
          tester.widget<TextField>(docField).controller!.text,
          'OL1234567',
        );
        expect(
          find.text('Please enter a valid passport number.'),
          findsNothing,
        );

        await tester.enterText(docField, 'd1234567');
        await tester.pumpAndSettle();
        expect(
          tester.widget<TextField>(docField).controller!.text,
          'D1234567',
        );
        expect(
          find.text('Please enter a valid passport number.'),
          findsNothing,
        );

        await tester.enterText(docField, 'p1234567');
        await tester.pumpAndSettle();
        expect(
          tester.widget<TextField>(docField).controller!.text,
          'P1234567',
        );
        expect(
          find.byKey(const Key('volunteer_still_needed_text')),
          findsNothing,
        );

        await tester.tap(submitBtn);
        await tester.pumpAndSettle();
        expect(submittedIdentities, hasLength(1));
        expect(submittedIdentities.single.idType, VolunteerIdType.passport);
        expect(submittedIdentities.single.documentNumber, 'P1234567');
        expect(find.byType(VolunteerApplicationSubmittedScreen), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Tamil & Sinhala UI localization for Passport and Driving Licence
        for (final lang in [VolunteerLanguage.ta, VolunteerLanguage.si]) {
          final l10n = VolunteerRegistrationL10n(lang);
          final localizedPersonal = VolunteerPersonalDetailsData(
            account: samplePersonal.account,
            languageCode: lang.code,
            district: samplePersonal.district,
            dsDivision: samplePersonal.dsDivision,
            currentAddress: samplePersonal.currentAddress,
            emergencyContacts: samplePersonal.emergencyContacts,
          );
          await tester.pumpWidget(
            MaterialApp(
              key: ValueKey(lang),
              home: VolunteerIdentityVerificationScreen(
                personalDetails: localizedPersonal,
                skillsDetails: sampleSkills,
                initialLanguage: lang,
              ),
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(dropdown);
          await tester.pumpAndSettle();
          await tester.tap(
            find.text(l10n.idTypeDisplayName(VolunteerIdType.passport)).last,
          );
          await tester.pumpAndSettle();
          expect(
            find.text('${l10n.documentNumberLabel(VolunteerIdType.passport)} *'),
            findsOneWidget,
          );
          expect(
            find.text(l10n.documentNumberHint(VolunteerIdType.passport)),
            findsOneWidget,
          );
          expect(
            find.text(l10n.documentNumberHelper(VolunteerIdType.passport)),
            findsOneWidget,
          );
          await tester.enterText(docField, 'bad#1');
          await tester.pumpAndSettle();
          expect(
            find.text(l10n.documentNumberError(VolunteerIdType.passport)),
            findsOneWidget,
          );

          await tester.tap(dropdown);
          await tester.pumpAndSettle();
          await tester.tap(
            find
                .text(l10n.idTypeDisplayName(VolunteerIdType.drivingLicence))
                .last,
          );
          await tester.pumpAndSettle();
          expect(
            find.text(
              '${l10n.documentNumberLabel(VolunteerIdType.drivingLicence)} *',
            ),
            findsOneWidget,
          );
          expect(
            find.text(l10n.documentNumberHint(VolunteerIdType.drivingLicence)),
            findsOneWidget,
          );
          expect(
            find.text(
              l10n.documentNumberHelper(VolunteerIdType.drivingLicence),
            ),
            findsOneWidget,
          );
          await tester.enterText(docField, 'BAD-1');
          await tester.pumpAndSettle();
          expect(
            find.text(
              l10n.documentNumberError(VolunteerIdType.drivingLicence),
            ),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        }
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
              onPickDocumentImage: (side) async => VolunteerPickedImage(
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

        final travelPill = find.byKey(
          const Key('volunteer_travel_pill_Up to 25 km'),
        );
        await tester.ensureVisible(travelPill);
        await tester.tap(travelPill);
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

        // Step 3 (VOL-05) hides language selector; Step 1 language choice propagates across Step 2, Step 3, and VOL-06
        expect(
          find.byKey(const Key('volunteer_reg_language_button')),
          findsNothing,
        );
        final step3LogoX =
            tester.getCenter(find.textContaining('RescueLink')).dx;
        expect((step3LogoX - 393.0 / 2.0).abs(), lessThan(18.0));

        // Back to Step 1 -> switch language to Tamil -> return to Step 3 -> check Tamil preserved & zero overflow
        await tester.tap(find.byKey(const Key('volunteer_step3_back_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('volunteer_reg_back_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('volunteer_reg_language_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('தமிழ் — TA'));
        await tester.pumpAndSettle();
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
        expect(
          find.text(
            const VolunteerRegistrationL10n(VolunteerLanguage.ta)
                .identityDocumentSectionTitle,
          ),
          findsOneWidget,
        );
        expect(find.text('200012345678'), findsOneWidget);
        expect(
          find.byKey(const Key('volunteer_reg_language_button')),
          findsNothing,
        );
        expect(tester.takeException(), isNull);

        // Back to Step 1 -> switch to EN cleanly before submitting so EN assertions match below
        await tester.tap(find.byKey(const Key('volunteer_step3_back_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('volunteer_reg_back_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('volunteer_reg_language_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('English — EN'));
        await tester.pumpAndSettle();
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

        final submitBtn = find.byKey(const Key('volunteer_submit_button'));
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(find.byType(VolunteerApplicationSubmittedScreen), findsOneWidget);
        // Language selector hidden on VOL-06 too and branding stays centered
        expect(
          find.byKey(const Key('volunteer_reg_language_button')),
          findsNothing,
        );
        final vol6LogoX = tester
            .getCenter(
              find.descendant(
                of: find.byType(VolunteerTopHeaderBar),
                matching: find.textContaining('RescueLink'),
              ),
            )
            .dx;
        expect((vol6LogoX - 393.0 / 2.0).abs(), lessThan(18.0));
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
        expect(find.text('In review'), findsOneWidget);

        // Tap Withdraw -> Confirm runs callback and shows simulated completion snackbar
        await tester.tap(withdrawLink);
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('volunteer_withdraw_dialog_confirm')),
        );
        await tester.pumpAndSettle();
        expect(withdrawnCalled, isTrue);
        expect(
          find.textContaining('Preview application withdrawn locally'),
          findsOneWidget,
        );

        // Tap Go to Home -> triggers clean exit callback without modifying user
        final goHomeBtn = find.byKey(
          const Key('volunteer_submitted_go_home_button'),
        );
        await tester.ensureVisible(goHomeBtn);
        await tester.tap(goHomeBtn);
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

  group('Minor UI Corrections: District Dropdown Styling & Language Selector Visibility', () {
    testWidgets(
      'District dropdown shows dark navy semi-bold filled borderless styling after OTP verification, remains disabled before OTP, and keeps DS Division locked until district picked',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393 * 2, 852 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(const RescueLinkVolunteerPreviewApp());
        await tester.pumpAndSettle();

        final districtFinder = find.byKey(
          const Key('volunteer_district_dropdown'),
        );

        // 1. Before email OTP verification: disabled, grey filled, pale placeholder, language selector visible
        expect(
          find.byKey(const Key('volunteer_reg_language_button')),
          findsOneWidget,
        );
        final Material preMaterial = tester.widget<Material>(
          find.ancestor(
            of: find.byKey(const Key('volunteer_district_dropdown')),
            matching: find.byType(Material),
          ).first,
        );
        expect(preMaterial.color, VolunteerRegPalette.disabledFill);
        final Text preText = tester.widget<Text>(
          find.descendant(
            of: districtFinder,
            matching: find.text('Select district'),
          ),
        );
        expect(preText.style?.color, VolunteerRegPalette.placeholder);
        expect(preText.style?.fontWeight, FontWeight.w400);

        // Complete OTP verification (language selector hidden in OTP popup)
        await tester.tap(find.byKey(const Key('volunteer_send_otp_button')));
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byType(VolunteerEmailOtpDialog),
            matching: find.byKey(const Key('volunteer_reg_language_button')),
          ),
          findsNothing,
        );

        await tester.enterText(
          find.byKey(const Key('volunteer_otp_box_0')),
          '123456',
        );
        await tester.pump();
        await tester.tap(find.byKey(const Key('volunteer_otp_verify_button')));
        await tester.pumpAndSettle();

        // 2. After email verification (VOL-03): language selector remains visible; District is grey-filled, borderless, dark navy + semi-bold
        expect(
          find.byKey(const Key('volunteer_reg_language_button')),
          findsOneWidget,
        );
        final Material postMaterial = tester.widget<Material>(
          find.ancestor(
            of: find.byKey(const Key('volunteer_district_dropdown')),
            matching: find.byType(Material),
          ).first,
        );
        expect(postMaterial.color, VolunteerRegPalette.disabledFill);

        final Container postContainer = tester.widget<Container>(
          find.descendant(
            of: districtFinder,
            matching: find.byType(Container),
          ).first,
        );
        final BoxDecoration postDecoration =
            postContainer.decoration! as BoxDecoration;
        expect(postDecoration.border, isNull);
        expect(postDecoration.borderRadius, BorderRadius.circular(12));

        final Text postPlaceholderText = tester.widget<Text>(
          find.descendant(
            of: districtFinder,
            matching: find.text('Select district'),
          ),
        );
        expect(postPlaceholderText.style?.color, VolunteerRegPalette.navy);
        expect(postPlaceholderText.style?.fontWeight, FontWeight.w600);

        // DS Division stays disabled until a district is selected
        await tester.tap(
          find.byKey(const Key('volunteer_ds_division_dropdown')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Select DS Division'), findsNothing);

        // Select a District -> selected value keeps same dark navy + semi-bold styling
        await tester.tap(districtFinder);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Colombo'));
        await tester.pumpAndSettle();

        final Text selectedDistrictText = tester.widget<Text>(
          find.descendant(
            of: districtFinder,
            matching: find.text('Colombo'),
          ),
        );
        expect(selectedDistrictText.style?.color, VolunteerRegPalette.navy);
        expect(selectedDistrictText.style?.fontWeight, FontWeight.w600);

        // Branding center X matches before/after and header height stays stable
        final logoCenterX =
            tester.getCenter(find.textContaining('RescueLink')).dx;
        expect((logoCenterX - 393.0 / 2.0).abs(), lessThan(18.0));
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('VOL-07 Application Approval Status Gating & Approved Screen', () {
    test('Application status model separates all 5 lifecycle states and restricts VOL-07 & Dashboard strictly to approved + authorized role', () {
      for (final status in [
        VolunteerApplicationStatus.none,
        VolunteerApplicationStatus.pendingAdminReview,
        VolunteerApplicationStatus.rejected,
        VolunteerApplicationStatus.withdrawn,
      ]) {
        final unapproved = VolunteerApplicationRecord(
          applicationId: 'APP-GATE',
          applicantName: 'Suresh Kumar',
          district: 'Jaffna',
          dsDivision: 'Nallur',
          selectedSkills: const ['First aid / Medical'],
          idType: VolunteerIdType.nic,
          submittedAt: DateTime(2026, 12, 1, 9, 41),
          status: status,
          volunteerId: 'RL-JF-0482',
          approvedAt: DateTime(2026, 12, 2),
          hasApprovedVolunteerRole: true,
        );
        expect(unapproved.isApproved, isFalse);
        expect(unapproved.canOpenApprovedScreen, isFalse);
        expect(unapproved.canAccessVolunteerDashboard, isFalse);
      }

      // Approved status without verified Volunteer role claim still blocks dashboard access
      final approvedWithoutRole = VolunteerApplicationRecord(
        applicationId: 'APP-OK-1',
        applicantName: 'Suresh Kumar',
        district: 'Jaffna',
        dsDivision: 'Nallur',
        selectedSkills: const ['First aid / Medical'],
        idType: VolunteerIdType.nic,
        submittedAt: DateTime(2026, 12, 1, 9, 41),
        status: VolunteerApplicationStatus.approved,
        volunteerId: 'RL-JF-0482',
        approvedAt: DateTime(2026, 12, 2),
        hasApprovedVolunteerRole: false,
      );
      expect(approvedWithoutRole.canOpenApprovedScreen, isTrue);
      expect(approvedWithoutRole.canAccessVolunteerDashboard, isFalse);

      // Approved + verified role claim unlocks both VOL-07 and Dashboard access
      final approvedWithRole =
          approvedWithoutRole.copyWith(hasApprovedVolunteerRole: true);
      expect(approvedWithRole.isApproved, isTrue);
      expect(approvedWithRole.canOpenApprovedScreen, isTrue);
      expect(approvedWithRole.canAccessVolunteerDashboard, isTrue);
    });

    testWidgets(
      'Pending, rejected, and withdrawn applications cannot render VOL-07 approved content or open dashboard',
      (WidgetTester tester) async {
        for (final blockedStatus in [
          VolunteerApplicationStatus.pendingAdminReview,
          VolunteerApplicationStatus.rejected,
          VolunteerApplicationStatus.withdrawn,
        ]) {
          final blockedRecord = VolunteerApplicationRecord(
            applicationId: 'APP-BLOCK-${blockedStatus.name}',
            applicantName: 'Suresh Kumar',
            district: 'Jaffna',
            dsDivision: 'Nallur',
            selectedSkills: const ['First aid / Medical'],
            idType: VolunteerIdType.nic,
            submittedAt: DateTime(2026, 12, 1, 9, 41),
            status: blockedStatus,
          );

          await tester.pumpWidget(
            MaterialApp(
              home: VolunteerApplicationApprovedScreen(
                applicationRecord: blockedRecord,
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.byKey(const Key('volunteer_approved_access_denied_card')),
            findsOneWidget,
          );
          expect(find.text("You're a volunteer!"), findsNothing);
          expect(
            find.byKey(const Key('volunteer_open_dashboard_button')),
            findsNothing,
          );
        }

        // VOL-06 keeps pending applications on Application Submitted (never auto-approves)
        final pendingRecord = VolunteerApplicationRecord(
          applicationId: 'APP-PENDING',
          applicantName: 'Suresh Kumar',
          district: 'Jaffna',
          dsDivision: 'Nallur',
          selectedSkills: const ['First aid / Medical'],
          idType: VolunteerIdType.nic,
          submittedAt: DateTime(2026, 12, 1, 9, 41),
          status: VolunteerApplicationStatus.pendingAdminReview,
        );
        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerApplicationSubmittedScreen(
              applicationRecord: pendingRecord,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Application Submitted'), findsOneWidget);
        expect(find.text("You're a volunteer!"), findsNothing);
      },
    );

    testWidgets(
      'VOL-07 renders dynamic profile chips, approval metadata, 2 numbered steps, hides language selector & bell, enforces role check on dashboard tap, preserves Close status, and supports TA/SI at 393x852',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393 * 2, 852 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final approvedRecord = VolunteerApplicationRecord(
          applicationId: 'APP-VOL-7',
          applicantName: 'Nimali Perera',
          district: 'Jaffna',
          dsDivision: 'Nallur',
          selectedSkills: const ['First aid / Medical', 'Driving'],
          travelDistance: 'Up to 25 km',
          idType: VolunteerIdType.nic,
          submittedAt: DateTime(2026, 12, 1, 9, 41),
          status: VolunteerApplicationStatus.approved,
          volunteerId: 'RL-JF-0482',
          approvedAt: DateTime(2026, 12, 2, 10, 0),
          hasApprovedVolunteerRole: true,
        );

        bool allowDashboardRole = false;
        bool dashboardOpened = false;
        bool closeToHomeCalled = false;

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerApplicationApprovedScreen(
              applicationRecord: approvedRecord,
              onCloseToHome: () {
                closeToHomeCalled = true;
              },
              onVerifyVolunteerRole: (_) async => allowDashboardRole,
              onOpenVolunteerDashboard: () {
                dashboardOpened = true;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Header checks: Close X, centered logo, NO language selector, NO bell
        expect(
          find.byKey(const Key('volunteer_approved_close_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('volunteer_reg_language_button')),
          findsNothing,
        );
        expect(find.byIcon(Icons.notifications_outlined), findsNothing);
        final headerLogoX = tester
            .getCenter(
              find.descendant(
                of: find.byType(VolunteerTopHeaderBar),
                matching: find.textContaining('RescueLink'),
              ),
            )
            .dx;
        expect((headerLogoX - 393.0 / 2.0).abs(), lessThan(18.0));

        // Hero & personalized message + dynamic chips + approval metadata
        expect(
          find.byKey(const Key('volunteer_approved_checkmark')),
          findsOneWidget,
        );
        expect(find.text("You're a volunteer!"), findsOneWidget);
        expect(find.textContaining('Thank you, Nimali Perera.'), findsOneWidget);
        expect(find.text('Your volunteer profile'), findsOneWidget);
        expect(find.text('First aid / Medical'), findsOneWidget);
        expect(find.text('Driving'), findsOneWidget);
        expect(find.text('Jaffna · Nallur'), findsOneWidget);
        expect(find.text('Up to 25 km'), findsOneWidget);
        expect(
          find.text('Approved on 2 Dec 2026 · Volunteer ID RL-JF-0482'),
          findsOneWidget,
        );

        // What happens next card (2 numbered items)
        expect(find.text('What happens next'), findsOneWidget);
        expect(find.text('1'), findsOneWidget);
        expect(find.text('2'), findsOneWidget);
        expect(
          find.textContaining('Eligible nearby assistance or donation tasks'),
          findsOneWidget,
        );

        // Role check blocks dashboard access when server/role check returns false
        final openDashBtn = find.byKey(
          const Key('volunteer_open_dashboard_button'),
        );
        await tester.tap(openDashBtn);
        await tester.pumpAndSettle();
        expect(dashboardOpened, isFalse);
        expect(
          find.textContaining('Approved Volunteer status and verified role'),
          findsOneWidget,
        );

        // Role check permits dashboard callback when authorized
        allowDashboardRole = true;
        await tester.tap(openDashBtn);
        await tester.pumpAndSettle();
        expect(dashboardOpened, isTrue);

        // Close button returns to Home without modifying approved status
        await tester.tap(
          find.byKey(const Key('volunteer_approved_close_button')),
        );
        await tester.pumpAndSettle();
        expect(closeToHomeCalled, isTrue);
        expect(approvedRecord.status, VolunteerApplicationStatus.approved);

        // Tamil & Sinhala pre-selected language preserved with zero overflow and no selector
        for (final lang in [VolunteerLanguage.ta, VolunteerLanguage.si]) {
          final l10n = VolunteerRegistrationL10n(lang);
          await tester.pumpWidget(
            MaterialApp(
              home: VolunteerApplicationApprovedScreen(
                applicationRecord: approvedRecord,
                initialLanguage: lang,
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text(l10n.applicationApprovedHeading), findsOneWidget);
          expect(
            find.byKey(const Key('volunteer_reg_language_button')),
            findsNothing,
          );
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'Development preview supports Application Submitted -> Simulated Admin Approval -> VOL-07 transition while preserving chosen language and approved state on close',
      (WidgetTester tester) async {
        final previewPng = base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
        );

        tester.view.physicalSize = const Size(393 * 2, 852 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          RescueLinkVolunteerPreviewApp(
            showDevControls: true,
            nowProvider: () => DateTime(2026, 12, 2, 15, 30),
            onPickDocumentImage: (side) async => VolunteerPickedImage(
              bytes: previewPng,
              fileName: 'preview_${side.name}.png',
              mimeType: 'image/png',
            ),
            onCaptureFacePhoto: () async => VolunteerPickedImage(
              bytes: previewPng,
              fileName: 'preview_face.png',
              mimeType: 'image/png',
              isSimulated: true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Verify email via simulated preview OTP (123456)
        await tester.tap(find.byKey(const Key('volunteer_send_otp_button')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('volunteer_otp_box_0')),
          '123456',
        );
        await tester.pump();
        await tester.tap(find.byKey(const Key('volunteer_otp_verify_button')));
        await tester.pumpAndSettle();

        // Fill Step 1 -> Step 2 -> Step 3 using preview dialogs for images
        await tester.tap(find.byKey(const Key('volunteer_district_dropdown')));
        await tester.pumpAndSettle();
        await tester.drag(
          find.descendant(
            of: find.byType(BottomSheet),
            matching: find.byType(Scrollable),
          ),
          const Offset(0, -220),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Jaffna'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('volunteer_ds_division_dropdown')),
        );
        await tester.pumpAndSettle();
        await tester.drag(
          find.descendant(
            of: find.byType(BottomSheet),
            matching: find.byType(Scrollable),
          ),
          const Offset(0, -220),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Nallur'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('volunteer_current_address_field')),
          '12 Temple Road, Nallur',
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
        await tester.enterText(ecPhone, '0771234567');
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const Key('volunteer_continue_button')),
        );
        await tester.tap(find.byKey(const Key('volunteer_continue_button')));
        await tester.pumpAndSettle();

        // Step 2: Skills & Travel distance
        await tester.tap(
          find.byKey(const Key('volunteer_skill_chip_First aid / Medical')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('volunteer_skill_chip_Driving')),
        );
        await tester.pumpAndSettle();
        final vehicleField = find.byKey(
          const Key('volunteer_skills_vehicle_field'),
        );
        await tester.ensureVisible(vehicleField);
        await tester.enterText(vehicleField, 'Three-wheeler');
        await tester.pumpAndSettle();
        final availPill = find.byKey(
          const Key('volunteer_availability_pill_Anytime'),
        );
        await tester.ensureVisible(availPill);
        await tester.tap(availPill);
        await tester.pumpAndSettle();
        final distPill = find.byKey(
          const Key('volunteer_travel_pill_Up to 25 km'),
        );
        await tester.ensureVisible(distPill);
        await tester.tap(distPill);
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_continue_button')),
        );
        await tester.tap(find.byKey(const Key('volunteer_continue_button')));
        await tester.pumpAndSettle();

        expect(
          find.byType(VolunteerIdentityVerificationScreen),
          findsOneWidget,
        );

        // Step 3 in preview: NIC + document & face camera capture -> Submit -> VOL-06
        await tester.enterText(
          find.byKey(const Key('volunteer_document_number_field')),
          '200012345678',
        );
        final frontCard = find.byKey(const Key('volunteer_doc_front_card'));
        await tester.ensureVisible(frontCard);
        await tester.tap(frontCard);
        await tester.pumpAndSettle();

        final backCard = find.byKey(const Key('volunteer_doc_back_card'));
        await tester.ensureVisible(backCard);
        await tester.tap(backCard);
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

        await tester.tap(find.byKey(const Key('volunteer_submit_button')));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();

        // Now on VOL-06 Pending Admin Review -> tap Go to Home
        expect(find.byType(VolunteerApplicationSubmittedScreen), findsOneWidget);
        expect(find.text('Application Submitted'), findsOneWidget);
        final goHomeBtn = find.byKey(
          const Key('volunteer_submitted_go_home_button'),
        );
        await tester.ensureVisible(goHomeBtn);
        await tester.tap(goHomeBtn);
        await tester.pumpAndSettle();

        // Lands directly on the real RescueLink LK normal User Home UI (no DEV PREVIEW placeholder)
        expect(find.byType(RescueLinkHomeScreen), findsOneWidget);
        expect(find.text('RescueLink Home (DEV PREVIEW)'), findsNothing);
        expect(find.text('Hello! How Can We Help?'), findsOneWidget);
        expect(find.text('Stay Alert,\nStay Prepared'), findsOneWidget);
        expect(find.text('Home'), findsOneWidget);
        expect(find.text('My Requests'), findsOneWidget);
        expect(find.text('Profile'), findsOneWidget);

        // On desktop preview width, DEV ONLY approval sidebar renders strictly outside User Home UI
        tester.view.physicalSize = const Size(1000 * 2, 852 * 2);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_preview_dev_sidebar')),
          findsOneWidget,
        );
        expect(find.textContaining('LOCKED'), findsOneWidget);
        await tester.tap(
          find.byKey(const Key('volunteer_preview_simulate_approval_button')),
        );
        await tester.pumpAndSettle();

        // Transitioned cleanly to VOL-07 with dynamic details and no language selector
        expect(find.byType(VolunteerApplicationApprovedScreen), findsOneWidget);
        expect(find.text("You're a volunteer!"), findsOneWidget);
        expect(find.textContaining('Thank you, Suresh Kumar.'), findsOneWidget);
        expect(find.text('First aid / Medical'), findsOneWidget);
        expect(find.text('Driving'), findsOneWidget);
        expect(find.text('Jaffna · Nallur'), findsOneWidget);
        expect(find.text('Up to 25 km'), findsOneWidget);
        expect(
          find.text('Approved on 2 Dec 2026 · Volunteer ID RL-SIM-0482'),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('volunteer_reg_language_button')),
          findsNothing,
        );

        // Close X returns to User Home while separate desktop dev sidebar shows Simulated Approved
        await tester.tap(
          find.byKey(const Key('volunteer_approved_close_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(RescueLinkHomeScreen), findsOneWidget);
        expect(find.textContaining('Simulated Approved'), findsOneWidget);
        expect(
          find.text('Open Application Approved (VOL-07)'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Direct Live Camera Capture (No Gallery / No DEV PREVIEW Popup)', () {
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
      selectedSkills: {'First aid / Medical'},
      availability: 'Anytime',
    );

    testWidgets(
      'Front NIC and Back NIC open live camera directly with zero gallery option and zero DEV PREVIEW popup; cancellation keeps Submit locked',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerIdentityVerificationScreen(
              personalDetails: samplePersonal,
              skillsDetails: sampleSkills,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Tapping Front of NIC opens VolunteerFaceCameraScreen directly (no gallery/preview popup)
        final frontCard = find.byKey(const Key('volunteer_doc_front_card'));
        await tester.ensureVisible(frontCard);
        await tester.tap(frontCard);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.byType(VolunteerFaceCameraScreen), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(VolunteerFaceCameraScreen),
            matching: find.text('Front of NIC'),
          ),
          findsOneWidget,
        );
        expect(find.text('Choose from gallery'), findsNothing);
        expect(find.textContaining('DEV PREVIEW'), findsNothing);
        expect(find.text('Use preview image'), findsNothing);

        // Close X cancels cleanly without completing Front of NIC
        await tester.tap(
          find.byKey(const Key('volunteer_camera_close_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(VolunteerFaceCameraScreen), findsNothing);
        expect(find.text('Tap to upload or scan'), findsNWidgets(2));
        expect(find.text('Uploaded · Tap to retake'), findsNothing);

        // Tapping Back of NIC also opens VolunteerFaceCameraScreen directly
        final backCard = find.byKey(const Key('volunteer_doc_back_card'));
        await tester.ensureVisible(backCard);
        await tester.tap(backCard);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.byType(VolunteerFaceCameraScreen), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(VolunteerFaceCameraScreen),
            matching: find.text('Back of NIC'),
          ),
          findsOneWidget,
        );
        expect(find.text('Choose from gallery'), findsNothing);
        expect(find.textContaining('DEV PREVIEW'), findsNothing);

        await tester.tap(
          find.byKey(const Key('volunteer_camera_close_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Tap to upload or scan'), findsNWidgets(2));
      },
    );

    testWidgets(
      'Document camera uses rear lens by default, face camera uses front lens strictly, and preview/retake/confirm/permission-denial behave accurately',
      (WidgetTester tester) async {
        const backCam = CameraDescription(
          name: 'rear_cam',
          lensDirection: CameraLensDirection.back,
          sensorOrientation: 90,
        );
        const frontCam = CameraDescription(
          name: 'front_cam',
          lensDirection: CameraLensDirection.front,
          sensorOrientation: 270,
        );

        CameraDescription? selectedDocLens;
        CameraDescription? selectedFaceLens;

        // 1. Rear document camera capture -> preview -> retake -> confirm
        VolunteerPickedImage? docResult;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () async {
                    docResult = await Navigator.of(context).push(
                      MaterialPageRoute<VolunteerPickedImage>(
                        builder: (_) => VolunteerFaceCameraScreen.document(
                          l10n: const VolunteerRegistrationL10n(
                            VolunteerLanguage.en,
                          ),
                          title: 'Front of NIC',
                          fileNamePrefix: 'nic_front',
                          availableCamerasLoader: () async =>
                              [frontCam, backCam],
                          controllerFactory: (desc) {
                            selectedDocLens = desc;
                            return _FakeVolunteerCameraController(
                              cameraDescription: desc,
                              capturedBytes: samplePngBytes,
                            );
                          },
                        ),
                      ),
                    );
                  },
                  child: const Text('Open Doc Camera'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Doc Camera'));
        await tester.pumpAndSettle();

        expect(selectedDocLens?.lensDirection, CameraLensDirection.back);
        expect(
          find.byKey(const Key('fake_camera_preview_surface')),
          findsOneWidget,
        );

        // Shutter transitions to preview mode (Retake + Use Photo)
        await tester.tap(
          find.byKey(const Key('volunteer_camera_shutter_button')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_camera_captured_preview')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('volunteer_camera_retake_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('volunteer_camera_confirm_button')),
          findsOneWidget,
        );

        // Retake returns to live viewfinder cleanly
        await tester.tap(
          find.byKey(const Key('volunteer_camera_retake_button')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_camera_shutter_button')),
          findsOneWidget,
        );

        // Second capture + Use Photo confirms and returns captured image
        await tester.tap(
          find.byKey(const Key('volunteer_camera_shutter_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('volunteer_camera_confirm_button')),
        );
        await tester.pumpAndSettle();

        expect(docResult, isNotNull);
        expect(docResult!.fileName, startsWith('nic_front_'));
        expect(docResult!.bytes, equals(samplePngBytes));

        // 2. Live Face camera selects front lens even when rear listed first
        VolunteerPickedImage? faceResult;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () async {
                    faceResult = await Navigator.of(context).push(
                      MaterialPageRoute<VolunteerPickedImage>(
                        builder: (_) => VolunteerFaceCameraScreen(
                          l10n: const VolunteerRegistrationL10n(
                            VolunteerLanguage.en,
                          ),
                          availableCamerasLoader: () async =>
                              [backCam, frontCam],
                          controllerFactory: (desc) {
                            selectedFaceLens = desc;
                            return _FakeVolunteerCameraController(
                              cameraDescription: desc,
                              capturedBytes: samplePngBytes,
                            );
                          },
                        ),
                      ),
                    );
                  },
                  child: const Text('Open Face Camera'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Face Camera'));
        await tester.pumpAndSettle();
        expect(selectedFaceLens?.lensDirection, CameraLensDirection.front);

        await tester.tap(
          find.byKey(const Key('volunteer_camera_shutter_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('volunteer_camera_confirm_button')),
        );
        await tester.pumpAndSettle();
        expect(faceResult, isNotNull);
        expect(faceResult!.fileName, startsWith('face_photo_'));

        // 3. Camera permission denial displays error and offers no gallery fallback
        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerFaceCameraScreen.document(
              l10n: const VolunteerRegistrationL10n(VolunteerLanguage.en),
              title: 'Front of NIC',
              fileNamePrefix: 'nic_front',
              availableCamerasLoader: () async {
                throw CameraException(
                  'CameraAccessDenied',
                  'Permission denied',
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_camera_error_text')),
          findsOneWidget,
        );
        expect(
          find.textContaining('Camera permission denied'),
          findsOneWidget,
        );
        expect(find.text('Choose from gallery'), findsNothing);
      },
    );
  });

  group('VOL-06 Reference UI & Phone/ID Masking Verification', () {
    test('Phone and document masking helpers mask sensitive prefixes properly', () {
      expect(maskVolunteerPhone('+94 77 123 4521'), '+94 77 ••• 4521');
      expect(maskVolunteerPhone('0771234521'), '+94 77 ••• 4521');
      expect(maskVolunteerDocumentNumber('200012341234'), '••••••••1234');
      expect(maskVolunteerDocumentNumber('912345678V'), '••••••678V');
    });

    testWidgets(
      'VOL-06 matches reference timeline card, white shadowed cards, exact 5 Submitted Details rows with dividers, masking, and bottom section at 393x852',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393 * 2, 852 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final record = VolunteerApplicationRecord(
          applicationId: 'APP-REF-06',
          applicantName: 'Suresh Kumar',
          maskedPhoneNumber: maskVolunteerPhone('+94 77 123 4521'),
          district: 'Jaffna',
          dsDivision: 'Nallur',
          selectedSkills: const ['First aid / Medical', 'Driving'],
          availability: 'Anytime',
          travelDistance: 'Up to 25 km',
          idType: VolunteerIdType.nic,
          maskedDocumentNumber: maskVolunteerDocumentNumber('200012341234'),
          submittedAt: DateTime(2026, 12, 2, 15, 43),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerApplicationSubmittedScreen(
              applicationRecord: record,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Header checks: Close X, centered RescueLink LK, NO language selector, NO bell
        expect(
          find.byKey(const Key('volunteer_submitted_close_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('volunteer_reg_language_button')),
          findsNothing,
        );
        expect(find.byIcon(Icons.notifications_outlined), findsNothing);

        // Above timeline: mint clock icon + Application Submitted + subtitle
        expect(
          find.byKey(const Key('volunteer_submitted_clock_icon')),
          findsOneWidget,
        );
        expect(find.text('Application Submitted'), findsOneWidget);

        // Timeline card: pure white surface with shadow, green check, teal center dot (no search icon), grey lock
        final timelineContainer = tester.widget<Container>(
          find.byKey(const Key('volunteer_submitted_timeline_card')),
        );
        final timelineDeco = timelineContainer.decoration! as BoxDecoration;
        expect(timelineDeco.color, Colors.white);
        expect(timelineDeco.boxShadow, isNotEmpty);

        expect(
          find.byKey(const Key('volunteer_timeline_check_indicator')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('volunteer_timeline_review_indicator')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('volunteer_timeline_locked_indicator')),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.manage_search_rounded), findsNothing);
        expect(find.text('Application submitted'), findsOneWidget);
        expect(find.text('2 Dec 2026 · 3:43 PM'), findsOneWidget);
        expect(find.text('Admin identity review'), findsOneWidget);
        expect(find.text('In review'), findsOneWidget);
        expect(find.textContaining('24–48 hours'), findsNothing);
        expect(find.text('Volunteer dashboard'), findsOneWidget);
        expect(find.text('Unlocks after approval'), findsOneWidget);

        // Submitted Details card: exact 5 rows in order with dividers, old rows & raw values absent
        final detailsCard = find.byKey(
          const Key('volunteer_submitted_details_card'),
        );
        final detailsContainer = tester.widget<Container>(detailsCard);
        final detailsDeco = detailsContainer.decoration! as BoxDecoration;
        expect(detailsDeco.color, Colors.white);
        expect(detailsDeco.boxShadow, isNotEmpty);

        expect(find.text('Submitted Details'), findsOneWidget);
        expect(find.text('Name'), findsOneWidget);
        expect(find.text('Phone'), findsOneWidget);
        expect(find.text('Location'), findsOneWidget);
        expect(find.text('Skills'), findsOneWidget);
        expect(find.text('ID'), findsOneWidget);

        expect(find.text('Applicant'), findsNothing);
        expect(find.text('Availability'), findsNothing);
        expect(find.text('Status'), findsNothing);
        expect(find.text('ID document'), findsNothing);
        expect(find.text('200012341234'), findsNothing);

        expect(find.text('Suresh Kumar'), findsOneWidget);
        expect(find.text('+94 77 ••• 4521'), findsOneWidget);
        expect(find.text('Jaffna · Nallur'), findsOneWidget);
        expect(find.text('First aid / Medical, Driving'), findsOneWidget);
        expect(find.text('NIC · ••••••••1234'), findsOneWidget);

        // Verify row order: Name < Phone < Location < Skills < ID
        expect(
          tester.getTopLeft(find.text('Name')).dy,
          lessThan(tester.getTopLeft(find.text('Phone')).dy),
        );
        expect(
          tester.getTopLeft(find.text('Phone')).dy,
          lessThan(tester.getTopLeft(find.text('Location')).dy),
        );
        expect(
          tester.getTopLeft(find.text('Location')).dy,
          lessThan(tester.getTopLeft(find.text('Skills')).dy),
        );
        expect(
          tester.getTopLeft(find.text('Skills')).dy,
          lessThan(tester.getTopLeft(find.text('ID')).dy),
        );

        // Dividers strictly between the 5 rows (4 dividers inside Submitted Details)
        expect(
          find.descendant(of: detailsCard, matching: find.byType(Divider)),
          findsNWidgets(4),
        );

        // Bottom section
        expect(
          find.text('You can keep using RescueLink while you wait.'),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('volunteer_submitted_go_home_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('volunteer_withdraw_report_link')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Live Face Photo Camera Lifecycle, Oval Preview & Repeated Retake Fixes', () {
    final samplePngBytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
    );

    testWidgets(
      'Shows loading state until initialized, renders unclipped live CameraPreview, displays captured photo in identical 210x270 oval frame without resize/shift, supports multiple retakes, confirms with full bytes, and disposes on close',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393 * 2, 852 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        const frontCam = CameraDescription(
          name: 'front_webcam',
          lensDirection: CameraLensDirection.front,
          sensorOrientation: 270,
        );

        int initCount = 0;
        int disposeCount = 0;
        Completer<void>? firstInitGate = Completer<void>();
        VolunteerPickedImage? confirmedResult;

        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () async {
                    confirmedResult = await Navigator.of(context).push(
                      MaterialPageRoute<VolunteerPickedImage>(
                        builder: (_) => VolunteerFaceCameraScreen(
                          l10n: const VolunteerRegistrationL10n(
                            VolunteerLanguage.en,
                          ),
                          availableCamerasLoader: () async => [frontCam],
                          controllerFactory: (desc) {
                            final currentGate = firstInitGate;
                            firstInitGate = null;
                            return _FakeVolunteerCameraController(
                              cameraDescription: desc,
                              capturedBytes: samplePngBytes,
                              initializeFuture: currentGate?.future,
                              onInitialize: () => initCount++,
                              onDispose: () => disposeCount++,
                            );
                          },
                        ),
                      ),
                    );
                  },
                  child: const Text('Launch Face Camera'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Launch Face Camera'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        // 1. Loading indicator shown and capture disabled while camera initializes
        expect(
          find.byKey(const Key('volunteer_camera_loading_indicator')),
          findsOneWidget,
        );
        final GestureDetector disabledShutter = tester.widget<GestureDetector>(
          find.byKey(const Key('volunteer_camera_shutter_button')),
        );
        expect(disabledShutter.onTap, isNull);

        // Complete initialization -> live camera preview appears unclipped (no ClipRRect ancestor)
        // Wait: trigger async completer cleanly
        expect(initCount, 1);

        // Rebuild cleanly after completing gate by pumping microtasks
        // Find our active controller via widget tree isn't needed—re-test with synchronous init right below for retakes,
        // and here close mid-init to verify close cleans up without leaks!
        await tester.tap(
          find.byKey(const Key('volunteer_camera_close_button')),
        );
        await tester.pumpAndSettle();
        expect(confirmedResult, isNull);

        // Re-open with immediate initialization to test oval rect parity, unclipped live stream, and 3 consecutive retakes
        initCount = 0;
        disposeCount = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () async {
                    confirmedResult = await Navigator.of(context).push(
                      MaterialPageRoute<VolunteerPickedImage>(
                        builder: (_) => VolunteerFaceCameraScreen(
                          l10n: const VolunteerRegistrationL10n(
                            VolunteerLanguage.en,
                          ),
                          availableCamerasLoader: () async => [frontCam],
                          controllerFactory: (desc) {
                            return _FakeVolunteerCameraController(
                              cameraDescription: desc,
                              capturedBytes: samplePngBytes,
                              onInitialize: () => initCount++,
                              onDispose: () => disposeCount++,
                            );
                          },
                        ),
                      ),
                    );
                  },
                  child: const Text('Launch Face Camera 2'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Launch Face Camera 2'));
        await tester.pumpAndSettle();

        expect(initCount, 1);
        expect(disposeCount, 0);
        expect(
          find.byKey(const Key('fake_camera_preview_surface')),
          findsOneWidget,
        );

        // Live CameraPreview must NOT be wrapped in ClipRRect (fixes black Web HtmlElementView stream)
        expect(
          find.ancestor(
            of: find.byType(CameraPreview),
            matching: find.byType(ClipRRect),
          ),
          findsNothing,
        );

        // Record exact position & size of live 210x270 oval guide
        final guideFinder = find.byKey(
          const Key('volunteer_camera_guide_frame'),
        );
        expect(guideFinder, findsOneWidget);
        final Rect liveOvalRect = tester.getRect(guideFinder);
        expect(liveOvalRect.width, 210);
        expect(liveOvalRect.height, 270);

        // Capture -> preview appears inside IDENTICAL 210x270 oval frame at exact same position
        await tester.tap(
          find.byKey(const Key('volunteer_camera_shutter_button')),
        );
        await tester.pumpAndSettle();

        final previewFinder = find.byKey(
          const Key('volunteer_camera_captured_preview'),
        );
        expect(previewFinder, findsOneWidget);
        final Rect capturedOvalRect = tester.getRect(previewFinder);
        expect(capturedOvalRect, equals(liveOvalRect));

        final Container previewContainer =
            tester.widget<Container>(previewFinder);
        final BoxDecoration previewBorder =
            previewContainer.foregroundDecoration! as BoxDecoration;
        expect(previewBorder.borderRadius, BorderRadius.circular(120));

        final Image previewImg = tester.widget<Image>(
          find.descendant(
            of: previewFinder,
            matching: find.byType(Image),
          ),
        );
        expect(previewImg.fit, BoxFit.cover);

        // Support 3 consecutive retakes, cleanly disposing & reinitializing controller each time
        for (int retakeRound = 1; retakeRound <= 3; retakeRound++) {
          await tester.tap(
            find.byKey(const Key('volunteer_camera_retake_button')),
          );
          await tester.pumpAndSettle();

          expect(disposeCount, retakeRound);
          expect(initCount, retakeRound + 1);
          expect(
            find.byKey(const Key('fake_camera_preview_surface')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('volunteer_camera_guide_frame')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('volunteer_camera_shutter_button')),
            findsOneWidget,
          );

          await tester.tap(
            find.byKey(const Key('volunteer_camera_shutter_button')),
          );
          await tester.pumpAndSettle();
          expect(tester.getRect(previewFinder), equals(liveOvalRect));
        }

        // Confirm with Use Photo -> returns original full captured bytes and disposes controller on pop
        await tester.tap(
          find.byKey(const Key('volunteer_camera_confirm_button')),
        );
        await tester.pumpAndSettle();

        expect(confirmedResult, isNotNull);
        expect(confirmedResult!.bytes, equals(samplePngBytes));
        expect(disposeCount, 4);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Complete Volunteer Localization & Fixed +94 Phone Input', () {
    const localVerifiedAccount = VolunteerAccountSummary(
      fullName: 'Suresh Kumar',
      phoneNumber: '+94 77 123 4521',
      email: 'kumar@gmail.com',
      isEmailVerified: true,
    );
    final localSamplePngBytes = Uint8List.fromList([
      0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
      0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
    ]);

    test(
      'All 25 districts and all DS divisions have non-empty Tamil and Sinhala translations',
      () {
        const taL10n = VolunteerRegistrationL10n(VolunteerLanguage.ta);
        const siL10n = VolunteerRegistrationL10n(VolunteerLanguage.si);

        expect(kSriLankaDistricts.length, 25);
        for (final district in kSriLankaDistricts) {
          final taDistrict = taL10n.districtDisplayName(district);
          final siDistrict = siL10n.districtDisplayName(district);
          expect(taDistrict.trim(), isNotEmpty, reason: 'Missing TA for $district');
          expect(siDistrict.trim(), isNotEmpty, reason: 'Missing SI for $district');
          expect(taDistrict, isNot(district), reason: 'Untranslated TA for $district');
          expect(siDistrict, isNot(district), reason: 'Untranslated SI for $district');

          final divisions = kSriLankaDsDivisionsByDistrict[district] ?? const [];
          expect(divisions, isNotEmpty, reason: 'Missing divisions for $district');
          for (final division in divisions) {
            final taDivision = taL10n.dsDivisionDisplayName(
              division,
              district: district,
            );
            final siDivision = siL10n.dsDivisionDisplayName(
              division,
              district: district,
            );
            expect(
              taDivision.trim(),
              isNotEmpty,
              reason: 'Missing TA for DS $division ($district)',
            );
            expect(
              siDivision.trim(),
              isNotEmpty,
              reason: 'Missing SI for DS $division ($district)',
            );
            expect(
              taDivision,
              isNot(division),
              reason: 'Untranslated TA for DS $division ($district)',
            );
            expect(
              siDivision,
              isNot(division),
              reason: 'Untranslated SI for DS $division ($district)',
            );
          }
        }
      },
    );

    test(
      'Sri Lankan phone normalization strips local 0, +94, 0094, 94, and duplicate prefixes',
      () {
        expect(
          VolunteerPersonalDetailsData.normalizeSriLankanNationalDigits('771234567'),
          '771234567',
        );
        expect(
          VolunteerPersonalDetailsData.normalizeSriLankanNationalDigits('077 123 4567'),
          '771234567',
        );
        expect(
          VolunteerPersonalDetailsData.normalizeSriLankanNationalDigits('+94 77 123 4567'),
          '771234567',
        );
        expect(
          VolunteerPersonalDetailsData.normalizeSriLankanNationalDigits('0094771234567'),
          '771234567',
        );
        expect(
          VolunteerPersonalDetailsData.normalizeSriLankanNationalDigits('+94 +94 0771234567'),
          '771234567',
        );
        expect(
          VolunteerPersonalDetailsData.normalizeSriLankanNationalDigits('94771234567'),
          '771234567',
        );
        expect(
          VolunteerPersonalDetailsData.normalizeSriLankanPhone('077 123 4567'),
          '+94771234567',
        );
        expect(
          VolunteerPersonalDetailsData.normalizeSriLankanPhone('+94 +94 712223344'),
          '+94712223344',
        );
      },
    );

    testWidgets(
      'Fixed +94 prefix is non-editable, enforces 9 numeric digits, normalizes pastes, applies to added contacts, and shows localized errors',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393 * 2, 852 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        RescueProfileRepository.instance.reset();
        VolunteerPersonalDetailsData? capturedPayload;

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerRegistrationScreen(
              account: localVerifiedAccount,
              onContinue: (payload) => capturedPayload = payload,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Authenticated account phone remains read-only (not a TextField)
        expect(find.text('+94 77 123 4521'), findsOneWidget);

        // Switch to Tamil to verify localized phone validation message too
        await tester.tap(find.byKey(const Key('volunteer_reg_language_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('தமிழ் — TA'));
        await tester.pumpAndSettle();
        const taL10n = VolunteerRegistrationL10n(VolunteerLanguage.ta);

        // Verify fixed +94 prefix widget exists and TextField uses numeric keyboard
        expect(
          find.byKey(const Key('volunteer_emergency_phone_prefix_0')),
          findsOneWidget,
        );
        expect(find.text('+94'), findsOneWidget);

        final phoneFinder0 = find.byKey(
          const Key('volunteer_emergency_phone_field_0'),
        );
        final phoneWidget0 = tester.widget<TextField>(phoneFinder0);
        expect(phoneWidget0.keyboardType, TextInputType.number);

        // Typing a non-digit character is rejected via formatter
        final formatter = phoneWidget0.inputFormatters!.first;
        final afterAlpha = formatter.formatEditUpdate(
          const TextEditingValue(text: '77'),
          const TextEditingValue(
            text: '77a',
            selection: TextSelection.collapsed(offset: 3),
          ),
        );
        expect(afterAlpha.text, '77');

        // Typing more than 9 digits is blocked
        final afterTenDigits = formatter.formatEditUpdate(
          const TextEditingValue(text: '771234567'),
          const TextEditingValue(
            text: '7712345678',
            selection: TextSelection.collapsed(offset: 10),
          ),
        );
        expect(afterTenDigits.text, '771234567');

        // Typing a single leading 0 is stripped so national number starts cleanly
        final afterLeadingZero = formatter.formatEditUpdate(
          TextEditingValue.empty,
          const TextEditingValue(
            text: '0',
            selection: TextSelection.collapsed(offset: 1),
          ),
        );
        expect(afterLeadingZero.text, '');

        // Invalid short number displays Tamil validation error
        await tester.ensureVisible(phoneFinder0);
        await tester.enterText(phoneFinder0, '77123');
        await tester.pumpAndSettle();
        expect(find.text(taL10n.contactPhoneRequiredError), findsOneWidget);

        // Paste international +94 +94 local/0 number -> normalized to 771234567
        await tester.enterText(phoneFinder0, '+94 +94 077 123 4567');
        await tester.pumpAndSettle();
        expect(
          tester.widget<TextField>(phoneFinder0).controller!.text,
          '771234567',
        );
        expect(find.text(taL10n.contactPhoneRequiredError), findsNothing);

        // Add 2nd emergency contact -> verify identical fixed +94 & normalization
        final addBtn = find.byKey(const Key('volunteer_add_contact_button'));
        await tester.ensureVisible(addBtn);
        await tester.tap(addBtn);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('volunteer_emergency_phone_prefix_1')),
          findsOneWidget,
        );
        final phoneFinder1 = find.byKey(
          const Key('volunteer_emergency_phone_field_1'),
        );
        final phoneWidget1 = tester.widget<TextField>(phoneFinder1);
        expect(phoneWidget1.keyboardType, TextInputType.number);
        await tester.ensureVisible(phoneFinder1);
        await tester.enterText(phoneFinder1, '0094 71 987 6543');
        await tester.pumpAndSettle();
        expect(
          tester.widget<TextField>(phoneFinder1).controller!.text,
          '719876543',
        );

        // Fill remaining required fields and continue -> payload gets +94771234567 & +94719876543
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_district_dropdown')),
        );
        await tester.tap(find.byKey(const Key('volunteer_district_dropdown')));
        await tester.pumpAndSettle();
        await tester.tap(find.text(taL10n.districtDisplayName('Colombo')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('volunteer_ds_division_dropdown')));
        await tester.pumpAndSettle();
        await tester.tap(find.text(taL10n.dsDivisionDisplayName('Maharagama')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('volunteer_current_address_field')),
          'No 12 Station Rd',
        );
        await tester.pumpAndSettle();
        final name0 = find.byKey(const Key('volunteer_emergency_name_field_0'));
        await tester.ensureVisible(name0);
        await tester.pumpAndSettle();
        await tester.enterText(name0, 'Kamala');
        await tester.pumpAndSettle();
        final rel0 = find.byKey(
          const Key('volunteer_emergency_relationship_dropdown_0'),
        );
        await tester.ensureVisible(rel0);
        await tester.pumpAndSettle();
        await tester.tap(rel0);
        await tester.pumpAndSettle();
        await tester.tap(find.text(taL10n.relationshipDisplayLabel('Mother')));
        await tester.pumpAndSettle();

        final name1 = find.byKey(const Key('volunteer_emergency_name_field_1'));
        await tester.ensureVisible(name1);
        await tester.pumpAndSettle();
        await tester.enterText(name1, 'Ravi');
        await tester.pumpAndSettle();
        final rel1 = find.byKey(
          const Key('volunteer_emergency_relationship_dropdown_1'),
        );
        await tester.ensureVisible(rel1);
        await tester.pumpAndSettle();
        await tester.tap(rel1);
        await tester.pumpAndSettle();
        await tester.tap(find.text(taL10n.relationshipDisplayLabel('Brother')));
        await tester.pumpAndSettle();

        final contBtn = find.byKey(const Key('volunteer_continue_button'));
        await tester.ensureVisible(contBtn);
        await tester.tap(contBtn);
        await tester.pumpAndSettle();

        expect(capturedPayload, isNotNull);
        expect(capturedPayload!.district, 'Colombo');
        expect(capturedPayload!.dsDivision, 'Maharagama');
        expect(capturedPayload!.emergencyContacts[0].phoneNumber, '+94771234567');
        expect(capturedPayload!.emergencyContacts[1].phoneNumber, '+94719876543');
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'District and DS Division bottom sheets translate cleanly in Tamil and Sinhala, preserve selections & propagate language across Steps 1->2->3->Submitted',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393 * 2, 852 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        RescueProfileRepository.instance.reset();
        addTearDown(() => RescueProfileRepository.instance.reset());

        const taL10n = VolunteerRegistrationL10n(VolunteerLanguage.ta);
        const siL10n = VolunteerRegistrationL10n(VolunteerLanguage.si);

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerRegistrationScreen(
              account: localVerifiedAccount,
              onPickDocumentImage: (_) async => VolunteerPickedImage(
                bytes: localSamplePngBytes,
                fileName: 'id_doc.png',
                mimeType: 'image/png',
              ),
              onCaptureFacePhoto: () async => VolunteerPickedImage(
                bytes: localSamplePngBytes,
                fileName: 'face.png',
                mimeType: 'image/png',
              ),
              onSubmitApplication: (personal, skills, identity) async {
                return VolunteerApplicationRecord(
                  applicationId: 'APP-L10N-01',
                  applicantName: personal.account.fullName,
                  maskedPhoneNumber: maskVolunteerPhone(personal.account.phoneNumber),
                  district: personal.district,
                  dsDivision: personal.dsDivision,
                  selectedSkills: skills.selectedSkills.toList(),
                  availability: skills.availability,
                  travelDistance: skills.travelDistance,
                  idType: identity.idType,
                  maskedDocumentNumber: '••••••••5678',
                  submittedAt: DateTime(2026, 12, 4, 10, 30),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Switch to Tamil -> open District sheet -> see Tamil district name
        await tester.tap(find.byKey(const Key('volunteer_reg_language_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('தமிழ் — TA'));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('volunteer_district_dropdown')));
        await tester.pumpAndSettle();
        expect(find.text(taL10n.selectDistrictModalTitle), findsWidgets);
        expect(find.text(taL10n.districtDisplayName('Colombo')), findsOneWidget);
        await tester.tap(find.text(taL10n.districtDisplayName('Colombo')));
        await tester.pumpAndSettle();

        // Open DS Division sheet -> see Tamil DS division names
        await tester.tap(find.byKey(const Key('volunteer_ds_division_dropdown')));
        await tester.pumpAndSettle();
        expect(find.text(taL10n.dsDivisionDisplayName('Dehiwala')), findsOneWidget);
        await tester.tap(find.text(taL10n.dsDivisionDisplayName('Maharagama')));
        await tester.pumpAndSettle();

        // Switch to Sinhala -> selected District & DS Division immediately translate
        await tester.tap(find.byKey(const Key('volunteer_reg_language_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('සිංහල — SI'));
        await tester.pumpAndSettle();

        expect(find.text(siL10n.districtDisplayName('Colombo')), findsOneWidget);
        expect(find.text(siL10n.dsDivisionDisplayName('Maharagama')), findsOneWidget);

        // Fill remaining fields and move Step 1 -> Step 2 -> Step 3 -> Submitted
        await tester.enterText(
          find.byKey(const Key('volunteer_current_address_field')),
          'No 45 Galle Rd',
        );
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_emergency_name_field_0')),
        );
        await tester.enterText(
          find.byKey(const Key('volunteer_emergency_name_field_0')),
          'Nimal',
        );
        final rel0 = find.byKey(
          const Key('volunteer_emergency_relationship_dropdown_0'),
        );
        await tester.ensureVisible(rel0);
        await tester.tap(rel0);
        await tester.pumpAndSettle();
        await tester.tap(find.text(siL10n.relationshipDisplayLabel('Father')));
        await tester.pumpAndSettle();

        final phone0 = find.byKey(const Key('volunteer_emergency_phone_field_0'));
        await tester.ensureVisible(phone0);
        await tester.enterText(phone0, '771234567');
        await tester.pumpAndSettle();

        final cont1 = find.byKey(const Key('volunteer_continue_button'));
        await tester.ensureVisible(cont1);
        await tester.tap(cont1);
        await tester.pumpAndSettle();

        // Step 2 stays in Sinhala, no language selector
        expect(find.byKey(const Key('volunteer_reg_language_button')), findsNothing);
        expect(find.text(siL10n.skillsAvailabilityTitle), findsOneWidget);
        await tester.tap(find.text(siL10n.skillDisplayLabel('First aid / Medical')));
        await tester.pumpAndSettle();
        final availPill = find.text(siL10n.availabilityDisplayLabel('Weekends'));
        await tester.ensureVisible(availPill);
        await tester.tap(availPill);
        await tester.pumpAndSettle();
        final travelPill = find.text(
          siL10n.travelDistanceDisplayLabel('Up to 25 km'),
        );
        await tester.ensureVisible(travelPill);
        await tester.tap(travelPill);
        await tester.pumpAndSettle();
        final cont2 = find.byKey(const Key('volunteer_continue_button'));
        await tester.ensureVisible(cont2);
        await tester.tap(cont2);
        await tester.pumpAndSettle();

        // Step 3 stays in Sinhala, no language selector
        expect(find.byKey(const Key('volunteer_reg_language_button')), findsNothing);
        expect(find.text(siL10n.step3Subtitle), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('volunteer_document_number_field')),
          '200012345678',
        );
        await tester.ensureVisible(find.byKey(const Key('volunteer_doc_front_card')));
        await tester.tap(find.byKey(const Key('volunteer_doc_front_card')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('volunteer_doc_back_card')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_take_face_photo_button')),
        );
        await tester.tap(find.byKey(const Key('volunteer_take_face_photo_button')));
        await tester.pumpAndSettle();
        final confirmBox = find.byKey(const Key('volunteer_confirmation_checkbox'));
        await tester.ensureVisible(confirmBox);
        await tester.tap(confirmBox);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('volunteer_submit_button')));
        await tester.pumpAndSettle();

        // Submitted screen stays in Sinhala with localized District & DS Division
        expect(find.text(siL10n.applicationSubmittedHeading), findsWidgets);
        expect(
          find.text(
            '${siL10n.districtDisplayName('Colombo')} · ${siL10n.dsDivisionDisplayName('Maharagama')}',
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Dashboard & Emergency SOS render localized locations and status cleanly in Tamil at 393x852 without overflow',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393 * 2, 852 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        const taL10n = VolunteerRegistrationL10n(VolunteerLanguage.ta);
        final approvedRecord = VolunteerApplicationRecord(
          applicationId: 'APP-TA-1',
          applicantName: 'Suresh Kumar',
          maskedPhoneNumber: '+94 77 ••• 4521',
          district: 'Jaffna',
          dsDivision: 'Nallur',
          selectedSkills: const ['First aid / Medical'],
          availability: 'Anytime',
          travelDistance: 'Whole district',
          idType: VolunteerIdType.nic,
          maskedDocumentNumber: '••••••••5678',
          submittedAt: DateTime(2026, 12, 1),
          status: VolunteerApplicationStatus.approved,
          approvedAt: DateTime(2026, 12, 2),
          volunteerId: 'RL-TA-01',
          hasApprovedVolunteerRole: true,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerHomeDashboardScreen(
              applicationRecord: approvedRecord,
              initialLanguage: VolunteerLanguage.ta,
              initialState: VolunteerDashboardState(
                availability: VolunteerAvailabilityStatus.online,
                onlineSessionStartedAt: DateTime(2026, 12, 4, 11, 0),
                isCoordinatorServiceConnected: true,
                hasLocationPermission: true,
                isLiveLocationSharingActive: true,
              ),
              nowProvider: () => DateTime(2026, 12, 4, 12, 20),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(
            '${taL10n.dsDivisionDisplayName('Nallur')}, ${taL10n.districtDisplayName('Jaffna')}',
          ),
          findsOneWidget,
        );
        expect(find.text(taL10n.volunteerNavHome), findsOneWidget);
        expect(find.text(taL10n.volunteerNavMyTasks), findsOneWidget);
        expect(find.text(taL10n.onlineStatusLabel), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerEmergencySosScreen(
              applicationRecord: approvedRecord,
              initialLanguage: VolunteerLanguage.ta,
              initialLocation: const VolunteerSosLocationSnapshot(
                area: 'Nallur',
                district: 'Jaffna',
                isManual: true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(
            '${taL10n.dsDivisionDisplayName('Nallur')}, ${taL10n.districtDisplayName('Jaffna')}',
          ),
          findsOneWidget,
        );
        expect(find.text(taL10n.sosTypeLabel(VolunteerSosType.medical)), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Email OTP popup renders 6 equal-sized single-border boxes without inner background/border under AppTheme, supports focus/error/paste/backspace, and fits 320px-430px cleanly',
      (WidgetTester tester) async {
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        for (final width in const [320.0, 360.0, 390.0, 430.0]) {
          tester.view.physicalSize = Size(width, 844);
          tester.view.devicePixelRatio = 1.0;

          await tester.pumpWidget(
            MaterialApp(
              key: ValueKey('otp_style_$width'),
              theme: AppTheme.lightTheme,
              home: Scaffold(
                body: VolunteerEmailOtpDialog(
                  l10n: const VolunteerRegistrationL10n(VolunteerLanguage.en),
                  maskedEmail: 'ku•••@gmail.com',
                  onVerifyOtp: (otp) async => otp == '123456'
                      ? const VolunteerOtpVerificationResult.verified()
                      : const VolunteerOtpVerificationResult.invalid(),
                  onResendOtp: () async => true,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final dialogRect = tester.getRect(
            find.byType(VolunteerEmailOtpDialog),
          );
          final boxRects = <Rect>[];
          for (var i = 0; i < 6; i++) {
            final fieldFinder = find.byKey(Key('volunteer_otp_box_$i'));
            final field = tester.widget<TextField>(fieldFinder);
            expect(field.textAlign, TextAlign.center);
            expect(field.textAlignVertical, TextAlignVertical.center);
            expect(field.decoration?.border, InputBorder.none);
            expect(field.decoration?.enabledBorder, InputBorder.none);
            expect(field.decoration?.focusedBorder, InputBorder.none);
            expect(field.decoration?.disabledBorder, InputBorder.none);
            expect(field.decoration?.errorBorder, InputBorder.none);
            expect(field.decoration?.focusedErrorBorder, InputBorder.none);
            expect(field.decoration?.filled, isFalse);

            final containerFinder = find
                .ancestor(
                  of: fieldFinder,
                  matching: find.byType(AnimatedContainer),
                )
                .first;
            boxRects.add(tester.getRect(containerFinder));
          }

          for (var i = 0; i < 6; i++) {
            expect(boxRects[i].left, greaterThanOrEqualTo(dialogRect.left));
            expect(boxRects[i].right, lessThanOrEqualTo(dialogRect.right));
            if (i > 0) {
              expect(boxRects[i].width, closeTo(boxRects[0].width, 0.5));
              expect(boxRects[i].height, closeTo(boxRects[0].height, 0.5));
              expect(boxRects[i].top, closeTo(boxRects[0].top, 0.5));
            }
          }
          final expectedGap = boxRects[1].left - boxRects[0].right;
          expect(expectedGap, greaterThan(0));
          for (var i = 2; i < 6; i++) {
            expect(
              boxRects[i].left - boxRects[i - 1].right,
              closeTo(expectedGap, 0.5),
            );
          }

          // Focus box 0 -> teal outer border; invalid submit -> red error state on all boxes
          await tester.tap(find.byKey(const Key('volunteer_otp_box_0')));
          await tester.pump();
          final focusedContainer = tester.widget<AnimatedContainer>(
            find
                .ancestor(
                  of: find.byKey(const Key('volunteer_otp_box_0')),
                  matching: find.byType(AnimatedContainer),
                )
                .first,
          );
          final focusedDec = focusedContainer.decoration! as BoxDecoration;
          expect(
            (focusedDec.border! as Border).top.color,
            const Color(0xFF00ACA5),
          );

          await tester.enterText(
            find.byKey(const Key('volunteer_otp_box_0')),
            '000000',
          );
          await tester.pump();
          await tester.tap(
            find.byKey(const Key('volunteer_otp_verify_button')),
          );
          await tester.pumpAndSettle();

          final errorContainer = tester.widget<AnimatedContainer>(
            find
                .ancestor(
                  of: find.byKey(const Key('volunteer_otp_box_0')),
                  matching: find.byType(AnimatedContainer),
                )
                .first,
          );
          final errorDec = errorContainer.decoration! as BoxDecoration;
          expect(errorDec.color, const Color(0xFFFEEEEE));
          expect(
            (errorDec.border! as Border).top.color,
            const Color(0xFFDC2626),
          );
          expect(
            tester
                .widget<TextField>(find.byKey(const Key('volunteer_otp_box_0')))
                .style
                ?.color,
            const Color(0xFF991B1B),
          );
          expect(tester.takeException(), isNull);
        }
      },
    );
  });

  group('Volunteer Registration Step 2 — Skills & Availability Validation', () {
    VolunteerPersonalDetailsData buildStep1PersonalDetails() {
      return const VolunteerPersonalDetailsData(
        account: VolunteerAccountSummary(
          fullName: 'Suresh Kumar',
          phoneNumber: '+94 77 123 4521',
          email: 'kumar@gmail.com',
          isEmailVerified: true,
        ),
        district: 'Jaffna',
        dsDivision: 'Nallur',
        currentAddress: '12 Temple Road, Nallur',
        emergencyContacts: [
          VolunteerEmergencyContactData(
            name: 'Kala Kumar',
            relationship: 'Mother',
            phoneNumber: '0771234567',
          ),
        ],
        languageCode: 'EN',
      );
    }

    bool isContinueEnabled(WidgetTester tester) {
      final btn = tester.widget<Material>(
        find.ancestor(
          of: find.byKey(const Key('volunteer_continue_button')),
          matching: find.byType(Material),
        ).first,
      );
      final inkWell = tester.widget<InkWell>(
        find.byKey(const Key('volunteer_continue_button')),
      );
      return btn.color == VolunteerRegPalette.accentTeal && inkWell.onTap != null;
    }

    testWidgets(
      'Enforces mandatory Skills, Availability, and Travel Distance, conditional Driving/Other fields, whitespace rejection, immediate updates, and Step 3 navigation',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerSkillsAvailabilityScreen(
              personalDetails: buildStep1PersonalDetails(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Initial Continue button disabled; conditional fields hidden; travel distance has red asterisk
        expect(isContinueEnabled(tester), isFalse);
        expect(
          find.byKey(const Key('volunteer_skills_vehicle_field')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('volunteer_skills_other_field')),
          findsNothing,
        );
        expect(
          find.textContaining('How far can you travel? *', findRichText: true),
          findsOneWidget,
        );

        // 2. Missing skill selection (only availability + travel selected) -> disabled
        final anytimePill = find.byKey(
          const Key('volunteer_availability_pill_Anytime'),
        );
        await tester.ensureVisible(anytimePill);
        await tester.tap(anytimePill);
        await tester.pump();
        final travelPill = find.byKey(
          const Key('volunteer_travel_pill_Up to 25 km'),
        );
        await tester.ensureVisible(travelPill);
        await tester.tap(travelPill);
        await tester.pump();
        expect(isContinueEnabled(tester), isFalse);

        // 3. Missing availability / missing travel distance -> disabled
        await tester.tap(travelPill); // deselect travel
        await tester.pump();
        final firstAidChip = find.byKey(
          const Key('volunteer_skill_chip_First aid / Medical'),
        );
        await tester.ensureVisible(firstAidChip);
        await tester.tap(firstAidChip);
        await tester.pump();
        expect(isContinueEnabled(tester), isFalse); // missing travel distance

        // 4. All three sections completed -> enabled immediately
        await tester.ensureVisible(travelPill);
        await tester.tap(travelPill);
        await tester.pump();
        expect(isContinueEnabled(tester), isTrue);

        // 5. Driving selected with empty or whitespace-only vehicle details -> disabled
        final drivingChip = find.byKey(
          const Key('volunteer_skill_chip_Driving'),
        );
        await tester.ensureVisible(drivingChip);
        await tester.tap(drivingChip);
        await tester.pump();
        final vehicleField = find.byKey(
          const Key('volunteer_skills_vehicle_field'),
        );
        expect(vehicleField, findsOneWidget);
        expect(
          find.textContaining(
            'Vehicle available (for driving) *',
            findRichText: true,
          ),
          findsOneWidget,
        );
        expect(isContinueEnabled(tester), isFalse);

        await tester.enterText(vehicleField, '   ');
        await tester.pump();
        expect(isContinueEnabled(tester), isFalse);

        await tester.enterText(vehicleField, 'Van');
        await tester.pump();
        expect(isContinueEnabled(tester), isTrue);

        // 6. Both Driving and Other selected -> requires both non-empty
        final otherChip = find.byKey(const Key('volunteer_skill_chip_Other'));
        await tester.ensureVisible(otherChip);
        await tester.tap(otherChip);
        await tester.pump();
        final otherField = find.byKey(
          const Key('volunteer_skills_other_field'),
        );
        expect(otherField, findsOneWidget);
        expect(
          find.textContaining('Please specify (for other) *', findRichText: true),
          findsOneWidget,
        );
        expect(isContinueEnabled(tester), isFalse);

        await tester.enterText(otherField, '   ');
        await tester.pump();
        expect(isContinueEnabled(tester), isFalse);

        await tester.enterText(otherField, 'Sign language');
        await tester.pump();
        expect(isContinueEnabled(tester), isTrue);

        // Clearing Driving field disables Continue even while Other is valid
        await tester.enterText(vehicleField, '');
        await tester.pump();
        expect(isContinueEnabled(tester), isFalse);

        // 7. Deselecting Driving & Other hides fields and removes conditional requirements
        await tester.ensureVisible(drivingChip);
        await tester.tap(drivingChip);
        await tester.pump();
        expect(
          find.byKey(const Key('volunteer_skills_vehicle_field')),
          findsNothing,
        );
        expect(isContinueEnabled(tester), isTrue);

        await tester.ensureVisible(otherChip);
        await tester.tap(otherChip);
        await tester.pump();
        expect(
          find.byKey(const Key('volunteer_skills_other_field')),
          findsNothing,
        );
        expect(isContinueEnabled(tester), isTrue);

        // 8. Navigate to Step 3 cleanly
        final continueBtn = find.byKey(
          const Key('volunteer_continue_button'),
        );
        await tester.ensureVisible(continueBtn);
        await tester.tap(continueBtn);
        await tester.pumpAndSettle();
        expect(
          find.byType(VolunteerIdentityVerificationScreen),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Preserves previously entered Step 2 selections and does not submit deselected conditional fields',
      (WidgetTester tester) async {
        VolunteerSkillsAvailabilityData? submitted;
        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerSkillsAvailabilityScreen(
              personalDetails: buildStep1PersonalDetails(),
              initialData: const VolunteerSkillsAvailabilityData(
                selectedSkills: {'Driving', 'Other'},
                vehicleAvailable: 'Three-wheeler',
                otherSkillDetail: 'Boat handling',
                availability: 'Weekends',
                travelDistance: 'Whole district',
              ),
              onContinue: (data) => submitted = data,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(isContinueEnabled(tester), isTrue);
        expect(find.text('Three-wheeler'), findsOneWidget);
        expect(find.text('Boat handling'), findsOneWidget);

        // Deselect Driving -> hides vehicle field & excludes irrelevant vehicleAvailable
        await tester.tap(find.byKey(const Key('volunteer_skill_chip_Driving')));
        await tester.pump();
        expect(
          find.byKey(const Key('volunteer_skills_vehicle_field')),
          findsNothing,
        );

        final continueBtn = find.byKey(
          const Key('volunteer_continue_button'),
        );
        await tester.ensureVisible(continueBtn);
        await tester.tap(continueBtn);
        await tester.pumpAndSettle();

        expect(submitted, isNotNull);
        expect(submitted!.selectedSkills, {'Other'});
        expect(submitted!.vehicleAvailable, isNull);
        expect(submitted!.otherSkillDetail, 'Boat handling');
        expect(submitted!.availability, 'Weekends');
        expect(submitted!.travelDistance, 'Whole district');
      },
    );
  });
}
