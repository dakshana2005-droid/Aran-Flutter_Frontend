import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aran/modules/rescuelink/sos/models/rescue_request_model.dart';
import 'package:aran/modules/rescuelink/sos/repositories/rescue_request_repository.dart';
import 'package:aran/modules/rescuelink/volunteers/l10n/volunteer_registration_l10n.dart';
import 'package:aran/modules/rescuelink/volunteers/models/volunteer_registration_models.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_emergency_sos_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_home_dashboard_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_offline_sos_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_sos_sent_screen.dart';

void main() {
  setUp(() {
    RescueRequestRepository.instance.clear();
  });

  VolunteerApplicationRecord buildApprovedVolunteer() {
    return VolunteerApplicationRecord(
      applicationId: 'APP-SOS-01',
      applicantName: 'Nimali Perera',
      maskedPhoneNumber: '+94 71 ••• 4422',
      district: 'Kandy',
      dsDivision: 'Yatinuwara',
      selectedSkills: const ['first_aid'],
      availability: 'anytime',
      travelDistance: 'up_to_25_km',
      idType: VolunteerIdType.nic,
      maskedDocumentNumber: '••••••••9012',
      submittedAt: DateTime(2026, 12, 1, 9, 0),
      status: VolunteerApplicationStatus.approved,
      volunteerId: 'RL-KD-0192',
      approvedAt: DateTime(2026, 12, 2, 10, 0),
      hasApprovedVolunteerRole: true,
    );
  }

  group('Screen 13 & 14 Volunteer Emergency SOS', () {
    testWidgets(
      '3-second SOS hold on offline Dashboard opens Emergency SOS without immediate send; Cancel returns safely preserving tasks',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerHomeDashboardScreen(
              applicationRecord: buildApprovedVolunteer(),
              initialState: const VolunteerDashboardState(
                availability: VolunteerAvailabilityStatus.offline,
                hasInternetConnection: true,
                activeTask: VolunteerTaskItem(
                  id: 'active_1',
                  title: 'Water pack delivery',
                  generalArea: 'Yatinuwara',
                  category: VolunteerTaskCategory.reliefDelivery,
                  isAssigned: true,
                ),
              ),
              onDetectSosGpsLocation: () async =>
                  const VolunteerSosLocationSnapshot(isGpsUnavailable: true),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final sosBtn = find.byKey(const Key('volunteer_nav_sos_button'));
        // Release early (< 3s) cancels navigation
        final earlyGesture = await tester.startGesture(tester.getCenter(sosBtn));
        await tester.pump(const Duration(milliseconds: 1200));
        await earlyGesture.up();
        await tester.pumpAndSettle();
        expect(find.byType(VolunteerEmergencySosScreen), findsNothing);

        // Continuous 3-second hold while volunteer is offline opens Screen 13
        final fullGesture = await tester.startGesture(tester.getCenter(sosBtn));
        await tester.pump(const Duration(milliseconds: 3100));
        await fullGesture.up();
        await tester.pumpAndSettle();

        expect(find.byType(VolunteerEmergencySosScreen), findsOneWidget);
        expect(find.text('Emergency SOS'), findsOneWidget);
        expect(
          find.text(
            "Tell us what's happening. Share your location with your emergency request.",
          ),
          findsOneWidget,
        );
        expect(RescueRequestRepository.instance.requests, isEmpty);

        // Header omits language selector & shows notification bell; bottom nav marks Active
        expect(
          find.byKey(const Key('volunteer_reg_language_button')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('volunteer_sos_notification_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('volunteer_nav_sos_active_ring')),
          findsOneWidget,
        );
        expect(find.text('Active'), findsOneWidget);

        // Cancel returns cleanly to Dashboard retaining active task & offline availability
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_sos_cancel_button')),
        );
        await tester.tap(find.byKey(const Key('volunteer_sos_cancel_button')));
        await tester.pumpAndSettle();

        expect(find.byType(VolunteerHomeDashboardScreen), findsOneWidget);
        expect(find.text('Water pack delivery'), findsOneWidget);
        expect(find.text("You're offline"), findsWidgets);
        expect(RescueRequestRepository.instance.requests, isEmpty);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'requires Emergency Type, handles GPS unavailable + manual Change location, supports multi-details, and Undo cancels countdown cleanly',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        var submitCalls = 0;

        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('volunteer_sos_case_b_app'),
            home: VolunteerEmergencySosScreen(
              applicationRecord: buildApprovedVolunteer(),
              hasInternetConnection: true,
              onDetectGpsLocation: () async =>
                  const VolunteerSosLocationSnapshot(isPermissionDenied: true),
              onSubmitSos: (draft, isOnline) async {
                submitCalls++;
                return draft.copyWith(transmissionStatus: 'Received');
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Connectivity badge shows network Online & no emergency category preselected
        expect(
          find.byKey(const Key('volunteer_sos_connectivity_pill')),
          findsOneWidget,
        );
        expect(find.text('Online'), findsOneWidget);
        expect(
          find.byKey(const Key('volunteer_sos_type_check_medical')),
          findsNothing,
        );

        // GPS denied does not fabricate coordinates or accuracy
        expect(find.text('Location not set'), findsOneWidget);
        expect(find.textContaining('±'), findsNothing);
        expect(
          find.textContaining('Location permission denied'),
          findsOneWidget,
        );

        // Send SOS without type shows validation error
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_sos_send_button')),
        );
        await tester.tap(find.byKey(const Key('volunteer_sos_send_button')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_sos_validation_error')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('volunteer_sos_countdown_sheet')),
          findsNothing,
        );

        // Change location manually
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_sos_change_location_button')),
        );
        await tester.tap(
          find.byKey(const Key('volunteer_sos_change_location_button')),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('volunteer_sos_landmark_field')),
          'Peradeniya Road',
        );
        await tester.tap(
          find.byKey(const Key('volunteer_sos_confirm_location_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Peradeniya Road, Kandy'), findsOneWidget);

        // Select Medical + switch cleanly + pick Medical & both More Details
        await tester.tap(find.byKey(const Key('volunteer_sos_type_accident')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_sos_type_check_accident')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('volunteer_sos_type_medical')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_sos_type_check_medical')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('volunteer_sos_type_check_accident')),
          findsNothing,
        );

        await tester.ensureVisible(
          find.byKey(const Key('volunteer_sos_detail_twoOrMorePeople')),
        );
        await tester.tap(
          find.byKey(const Key('volunteer_sos_detail_twoOrMorePeople')),
        );
        await tester.tap(
          find.byKey(const Key('volunteer_sos_detail_someoneInjured')),
        );
        await tester.pumpAndSettle();

        // Tap Send SOS -> Screen 14 Countdown opens at 5
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_sos_send_button')),
        );
        await tester.tap(find.byKey(const Key('volunteer_sos_send_button')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('volunteer_sos_countdown_sheet')),
          findsOneWidget,
        );
        expect(find.text('Sending SOS in...'), findsOneWidget);
        expect(find.text('5'), findsOneWidget);
        expect(find.text('Medical · Peradeniya Road, Kandy'), findsOneWidget);

        // Ticks every second -> 4, then 3
        await tester.pump(const Duration(seconds: 2));
        expect(find.text('3'), findsOneWidget);

        // Undo cancels immediately without submitting
        await tester.tap(find.byKey(const Key('volunteer_sos_undo_button')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_sos_countdown_sheet')),
          findsNothing,
        );
        await tester.pump(const Duration(seconds: 5));
        expect(submitCalls, 0);
        expect(RescueRequestRepository.instance.requests, isEmpty);

        // Preserves Medical & Peradeniya Road on form after Undo
        expect(
          find.byKey(const Key('volunteer_sos_type_check_medical')),
          findsOneWidget,
        );
        expect(find.text('Peradeniya Road, Kandy'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Send now submits once immediately, countdown reaching zero submits once, and offline queues Not sent without server acknowledgment',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        var onlineSubmitCount = 0;
        RescueRequestModel? capturedDraft;

        // Case A: Online Send now submits once immediately
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('volunteer_sos_case_b_app'),
            home: VolunteerEmergencySosScreen(
              applicationRecord: buildApprovedVolunteer(),
              hasInternetConnection: true,
              initialLocation: VolunteerSosLocationSnapshot(
                area: 'Nallur',
                district: 'Jaffna',
                latitude: 9.67,
                longitude: 80.03,
                accuracyMeters: 10,
                updatedAt: DateTime(2026, 12, 2, 10, 0),
              ),
              nowProvider: () => DateTime(2026, 12, 2, 10, 0),
              onSubmitSos: (draft, isOnline) async {
                onlineSubmitCount++;
                capturedDraft = draft;
                return draft.copyWith(
                  serverRequestId: 'RL-SRV-901',
                  transmissionStatus: 'Received',
                  acknowledgedAt: DateTime(2026, 12, 2, 10, 0, 2),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('GPS accuracy ±10 m · Updated just now'),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('volunteer_sos_type_trapped')));
        await tester.tap(
          find.byKey(const Key('volunteer_sos_detail_twoOrMorePeople')),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('volunteer_sos_type_medical')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_sos_send_button')),
        );
        await tester.tap(find.byKey(const Key('volunteer_sos_send_button')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('volunteer_sos_send_now_button')));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 6));
        await tester.pumpAndSettle();

        expect(onlineSubmitCount, 1);
        expect(capturedDraft?.affectedPersonCount, 2);
        expect(
          RescueRequestRepository.instance.latestRequest?.serverRequestId,
          'RL-SRV-901',
        );
        expect(find.byType(VolunteerSosSentScreen), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const Key('volunteer_sos_sent_reference_pill')),
            matching: find.textContaining('RL-SRV-901'),
          ),
          findsOneWidget,
        );

        // Case B: Countdown completion (5 -> 0) submits once on a fresh Emergency SOS screen
        RescueRequestRepository.instance.clear();
        onlineSubmitCount = 0;

        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('volunteer_sos_case_b_fresh_app'),
            home: VolunteerEmergencySosScreen(
              applicationRecord: buildApprovedVolunteer(),
              hasInternetConnection: true,
              initialLocation: VolunteerSosLocationSnapshot(
                area: 'Nallur',
                district: 'Jaffna',
                latitude: 9.67,
                longitude: 80.03,
                accuracyMeters: 10,
                updatedAt: DateTime(2026, 12, 2, 10, 0),
              ),
              nowProvider: () => DateTime(2026, 12, 2, 10, 0),
              onSubmitSos: (draft, isOnline) async {
                onlineSubmitCount++;
                return draft.copyWith(
                  serverRequestId: 'RL-SRV-902',
                  transmissionStatus: 'Received',
                  acknowledgedAt: DateTime(2026, 12, 2, 10, 0, 5),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('volunteer_sos_type_medical')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_sos_send_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('volunteer_sos_send_button')));
        await tester.pumpAndSettle();
        for (int s = 0; s < 5; s++) {
          await tester.pump(const Duration(seconds: 1));
        }
        await tester.pumpAndSettle();
        expect(onlineSubmitCount, 1);
        expect(find.byType(VolunteerSosSentScreen), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const Key('volunteer_sos_sent_reference_pill')),
            matching: find.textContaining('RL-SRV-902'),
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'offline mode displays Offline pill, queues Not sent without server acknowledgment, and renders Sinhala at 393x852',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        var onlineApiCalledWhenOffline = false;
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('volunteer_sos_case_b_app'),
            home: VolunteerEmergencySosScreen(
              applicationRecord: buildApprovedVolunteer(),
              initialLanguage: VolunteerLanguage.si,
              hasInternetConnection: false,
              initialLocation: VolunteerSosLocationSnapshot(
                area: 'Galle Fort',
                district: 'Galle',
                updatedAt: DateTime(2026, 12, 2, 10, 0),
                isManual: true,
              ),
              onSubmitSos: (draft, isOnline) async {
                onlineApiCalledWhenOffline = true;
                return draft;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        const l10nSi = VolunteerRegistrationL10n(VolunteerLanguage.si);
        expect(find.text(l10nSi.offlineStatusLabel), findsOneWidget);

        await tester.tap(find.byKey(const Key('volunteer_sos_type_other')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_sos_send_button')),
        );
        await tester.tap(find.byKey(const Key('volunteer_sos_send_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('volunteer_sos_send_now_button')));
        await tester.pumpAndSettle();

        expect(onlineApiCalledWhenOffline, isFalse);
        expect(
          RescueRequestRepository.instance.latestRequest?.transmissionStatus,
          'Not sent',
        );
        expect(find.byType(VolunteerOfflineSosScreen), findsOneWidget);
        expect(
          find.byKey(const Key('volunteer_offline_sos_status_card')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
