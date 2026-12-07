import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aran/app/routes/app_router.dart' show AppRoutes;
import 'package:aran/modules/rescuelink/home/models/rescue_user_profile_model.dart';
import 'package:aran/modules/rescuelink/home/repositories/rescue_notification_repository.dart';
import 'package:aran/modules/rescuelink/home/repositories/rescue_profile_repository.dart';
import 'package:aran/modules/rescuelink/home/screens/my_profile_screen.dart';
import 'package:aran/modules/rescuelink/home/screens/my_requests_screen.dart';
import 'package:aran/modules/rescuelink/home/screens/rescuelink_home_screen.dart';
import 'package:aran/modules/rescuelink/widgets/rescuelink_background.dart';
import 'package:aran/modules/rescuelink/volunteers/models/volunteer_registration_models.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_application_submitted_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_home_dashboard_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_registration_screen.dart';
import 'package:aran/rescuelink_volunteer_preview.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    RescueProfileRepository.instance.reset();
    RescueNotificationRepository.instance.reset();
  });

  VolunteerApplicationRecord buildPendingRecord() {
    return VolunteerApplicationRecord(
      applicationId: 'APP-GO-HOME-1',
      applicantName: 'Suresh Kumar',
      maskedPhoneNumber: '+94 77 ••• 4521',
      district: 'Jaffna',
      dsDivision: 'Nallur',
      selectedSkills: const ['First aid / Medical', 'Driving'],
      availability: 'anytime',
      travelDistance: 'up_to_25_km',
      idType: VolunteerIdType.nic,
      maskedDocumentNumber: '••••••••1234',
      submittedAt: DateTime(2026, 12, 1, 9, 41),
      status: VolunteerApplicationStatus.pendingAdminReview,
    );
  }

  group('Volunteer Application Submitted -> RescueLink User Home Navigation', () {
    testWidgets(
      'Go to Home opens existing RescueLinkHomeScreen without onGoToHome, clears registration stack, preserves user session & pending status, and supports Home/My Requests/Profile tabs',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final record = buildPendingRecord();
        RescueProfileRepository.instance.updateProfile(
          const RescueUserProfileModel(
            name: 'Suresh Kumar',
            contactNumber: '+94 77 123 4521',
            preferredLanguage: 'English',
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerApplicationSubmittedScreen(
              applicationRecord: record,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final goHomeBtn = find.byKey(
          const Key('volunteer_submitted_go_home_button'),
        );
        await tester.ensureVisible(goHomeBtn);
        await tester.tap(goHomeBtn);
        await tester.pumpAndSettle();

        // Destination is the actual existing RescueLink LK normal User Home
        expect(find.byType(RescueLinkHomeScreen), findsOneWidget);
        expect(find.byType(VolunteerApplicationSubmittedScreen), findsNothing);
        expect(find.byType(VolunteerRegistrationScreen), findsNothing);
        expect(find.byType(VolunteerHomeDashboardScreen), findsNothing);
        expect(find.textContaining('DEV PREVIEW'), findsNothing);
        expect(find.byType(RescueLinkBackground), findsNothing);
        expect(
          find.text('Notifications screen is not connected yet.'),
          findsNothing,
        );
        expect(find.textContaining('RescueLink LK'), findsWidgets);
        expect(find.text('Hello! How Can We Help?'), findsOneWidget);
        expect(find.text('Stay Alert,\nStay Prepared'), findsOneWidget);
        expect(
          find.byKey(const Key('rescuelink_home_back_button')),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.notifications_outlined), findsOneWidget);
        expect(find.byIcon(Icons.person_rounded), findsOneWidget);
        expect(find.text('Request\nHelp'), findsOneWidget);
        expect(find.text('Disaster\nUpdates'), findsOneWidget);
        expect(find.text('Find\nShelters'), findsOneWidget);
        expect(find.text('Safety\nGuide'), findsOneWidget);

        // Pending application & dashboard lock remain intact
        expect(record.status, VolunteerApplicationStatus.pendingAdminReview);
        expect(record.canAccessVolunteerDashboard, isFalse);

        // Cannot pop back into registration or submitted screens
        final NavigatorState navState = tester.state<NavigatorState>(
          find.byType(Navigator),
        );
        expect(navState.canPop(), isFalse);

        // Bottom navigation works cleanly: My Requests -> Profile -> Home
        await tester.tap(find.text('My Requests'));
        await tester.pumpAndSettle();
        expect(find.byType(MyRequestsScreen), findsOneWidget);

        await tester.tap(find.text('Profile'));
        await tester.pumpAndSettle();
        expect(find.byType(MyProfileScreen), findsOneWidget);
        expect(find.text('Suresh Kumar'), findsOneWidget);
        expect(find.text('+94 77 123 4521'), findsOneWidget);

        await tester.tap(find.text('Home'));
        await tester.pumpAndSettle();
        expect(find.text('Hello! How Can We Help?'), findsOneWidget);
        expect(find.text('Stay Alert,\nStay Prepared'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'top-left X close button opens the same RescueLinkHomeScreen via GoRouter as well as Navigator',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final record = buildPendingRecord();
        final router = GoRouter(
          initialLocation: '/volunteer-submitted',
          routes: [
            GoRoute(
              path: '/volunteer-submitted',
              builder: (_, _) => VolunteerApplicationSubmittedScreen(
                applicationRecord: record,
              ),
            ),
            GoRoute(
              path: AppRoutes.rescueLinkHome,
              builder: (_, _) => const RescueLinkHomeScreen(),
            ),
          ],
        );

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('volunteer_submitted_close_button')),
        );
        await tester.pumpAndSettle();

        expect(find.byType(RescueLinkHomeScreen), findsOneWidget);
        expect(find.byType(VolunteerApplicationSubmittedScreen), findsNothing);
        expect(record.status, VolunteerApplicationStatus.pendingAdminReview);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'RescueLinkVolunteerPreviewApp Go to Home & Close X navigate directly to existing RescueLinkHomeScreen (not DEV PREVIEW placeholder) while keeping session and pending state',
      (WidgetTester tester) async {
        final previewPng = base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
        );

        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          RescueLinkVolunteerPreviewApp(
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

        // Step 1 -> OTP
        await tester.tap(find.byKey(const Key('volunteer_send_otp_button')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('volunteer_otp_box_0')),
          '123456',
        );
        await tester.pump();
        await tester.tap(find.byKey(const Key('volunteer_otp_verify_button')));
        await tester.pumpAndSettle();

        // Let floating DEV PREVIEW OTP SnackBar dismiss
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();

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
        await tester.enterText(contactName, 'Kavitha Kumar');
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
        await tester.enterText(ecPhone, '077 445 6677');
        await tester.pumpAndSettle();

        final step1Continue = find.byKey(const Key('volunteer_continue_button'));
        await tester.ensureVisible(step1Continue);
        await tester.tap(step1Continue);
        await tester.pumpAndSettle();

        // Step 2 -> Continue
        await tester.tap(
          find.byKey(const Key('volunteer_skill_chip_First aid / Medical')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('volunteer_skill_chip_Driving')),
        );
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
        final step2Continue = find.byKey(const Key('volunteer_continue_button'));
        expect(tester.widget<InkWell>(step2Continue).onTap, isNull);

        final vehicleField = find.byKey(
          const Key('volunteer_skills_vehicle_field'),
        );
        await tester.ensureVisible(vehicleField);
        await tester.enterText(vehicleField, 'Car (CAB-1234)');
        await tester.pumpAndSettle();

        expect(tester.widget<InkWell>(step2Continue).onTap, isNotNull);
        await tester.ensureVisible(step2Continue);
        await tester.tap(step2Continue);
        await tester.pumpAndSettle();

        // Step 3 -> Submit
        await tester.enterText(
          find.byKey(const Key('volunteer_document_number_field')),
          '912345678v',
        );
        await tester.pumpAndSettle();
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

        // Tap top-left X -> navigates straight to RescueLinkHomeScreen
        expect(find.byType(VolunteerApplicationSubmittedScreen), findsOneWidget);
        await tester.tap(
          find.byKey(const Key('volunteer_submitted_close_button')),
        );
        await tester.pumpAndSettle();

        expect(find.byType(RescueLinkHomeScreen), findsOneWidget);
        expect(find.byType(RescueLinkBackground), findsNothing);
        expect(
          find.text('Notifications screen is not connected yet.'),
          findsNothing,
        );
        expect(find.text('RescueLink Home (DEV PREVIEW)'), findsNothing);
        expect(find.textContaining('DEV PREVIEW'), findsNothing);
        expect(find.byType(VolunteerHomeDashboardScreen), findsNothing);
        expect(find.byType(VolunteerRegistrationScreen), findsNothing);

        // User session preserved in Profile tab
        await tester.tap(find.text('Profile'));
        await tester.pumpAndSettle();
        expect(find.byType(MyProfileScreen), findsOneWidget);
        expect(find.text('Suresh Kumar'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
