import 'dart:async';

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
import 'package:aran/modules/rescuelink/volunteers/widgets/volunteer_bottom_nav_bar.dart';
import 'package:aran/modules/rescuelink/volunteers/widgets/volunteer_emergency_sos_popup.dart';

void main() {
  setUp(() {
    RescueRequestRepository.instance.clear();
  });

  VolunteerApplicationRecord buildApprovedVolunteer({
    bool isSimulatedPreview = false,
  }) {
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
      isSimulatedPreview: isSimulatedPreview,
    );
  }

  Future<void> triggerThreeSecondSosHold(WidgetTester tester) async {
    final sosBtn = find.byKey(const Key('volunteer_nav_sos_button'));
    final gesture = await tester.startGesture(tester.getCenter(sosBtn));
    await tester.pump(const Duration(milliseconds: 3100));
    await gesture.up();
    await tester.pumpAndSettle();
  }

  group('Compact Volunteer Emergency SOS Popup Interaction', () {
    testWidgets(
      'Holding SOS <3s does not open popup; holding 3s opens compact popup instead of full-screen page; Cancel and Close X return cleanly without submitting',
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
              onSubmitSos: (draft, isOnline) async {
                submitCalls++;
                return draft;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        final sosBtn = find.byKey(const Key('volunteer_nav_sos_button'));

        // Releasing before 3 seconds must not open popup or submit SOS
        final earlyGesture = await tester.startGesture(tester.getCenter(sosBtn));
        await tester.pump(const Duration(milliseconds: 1200));
        await earlyGesture.up();
        await tester.pumpAndSettle();
        expect(find.byType(VolunteerEmergencySosPopup), findsNothing);
        expect(find.byType(VolunteerEmergencySosScreen), findsNothing);
        expect(submitCalls, 0);

        // Continuous 3-second hold opens compact popup over Dashboard (no full-screen push)
        await triggerThreeSecondSosHold(tester);

        expect(find.byType(VolunteerEmergencySosPopup), findsOneWidget);
        expect(find.byType(VolunteerEmergencySosScreen), findsNothing);
        expect(find.byType(VolunteerHomeDashboardScreen), findsOneWidget);

        // Popup header, subtitle, 4 options, disabled Send SOS, and Cancel/Close
        expect(find.text('Emergency SOS'), findsOneWidget);
        expect(find.text('Select emergency type'), findsOneWidget);
        expect(find.byKey(const Key('volunteer_sos_type_medical')), findsOneWidget);
        expect(find.byKey(const Key('volunteer_sos_type_accident')), findsOneWidget);
        expect(find.byKey(const Key('volunteer_sos_type_trapped')), findsOneWidget);
        expect(find.byKey(const Key('volunteer_sos_type_other')), findsOneWidget);
        final popup = find.byKey(const Key('volunteer_emergency_sos_popup'));
        expect(
          find.descendant(
            of: popup,
            matching: find.byIcon(Icons.medical_services_outlined),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: popup,
            matching: find.byIcon(Icons.directions_car_outlined),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: popup,
            matching: find.byIcon(Icons.person_outline_rounded),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: popup,
            matching: find.byIcon(Icons.more_horiz_rounded),
          ),
          findsOneWidget,
        );

        // Unnecessary full-screen sections and extra bottom nav are absent from popup
        expect(
          find.descendant(
            of: popup,
            matching: find.byType(VolunteerBottomNavBar),
          ),
          findsNothing,
        );
        expect(find.text('Change'), findsNothing);
        expect(find.text('MORE DETAILS'), findsNothing);

        // Nothing preselected -> Send SOS disabled
        expect(
          find.byKey(const Key('volunteer_sos_type_check_medical')),
          findsNothing,
        );
        expect(
          tester
              .widget<ElevatedButton>(
                find.byKey(const Key('volunteer_sos_send_button')),
              )
              .onPressed,
          isNull,
        );

        // Cancel returns cleanly without submitting and preserves dashboard state
        await tester.tap(find.byKey(const Key('volunteer_sos_cancel_button')));
        await tester.pumpAndSettle();
        expect(find.byType(VolunteerEmergencySosPopup), findsNothing);
        expect(find.text('Water pack delivery'), findsOneWidget);
        expect(find.text("You're offline"), findsWidgets);
        expect(submitCalls, 0);
        expect(RescueRequestRepository.instance.requests, isEmpty);

        // Open again and dismiss via Close (X) -> preserves dashboard without submitting
        await triggerThreeSecondSosHold(tester);
        expect(find.byType(VolunteerEmergencySosPopup), findsOneWidget);
        await tester.tap(
          find.byKey(const Key('volunteer_sos_popup_close_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(VolunteerEmergencySosPopup), findsNothing);
        expect(find.text('Water pack delivery'), findsOneWidget);
        expect(submitCalls, 0);
        expect(RescueRequestRepository.instance.requests, isEmpty);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'All four types selectable, Other shows/hides optional multiline EN/TA/SI description without leaking old Other text, and duplicate popup/submissions are prevented',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final submittedDrafts = <RescueRequestModel>[];
        Completer<RescueRequestModel?>? submitCompleter;

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerHomeDashboardScreen(
              applicationRecord: buildApprovedVolunteer(isSimulatedPreview: true),
              initialState: const VolunteerDashboardState(
                availability: VolunteerAvailabilityStatus.online,
                hasInternetConnection: true,
              ),
              nowProvider: () => DateTime(2026, 12, 4, 15, 0),
              onDetectSosGpsLocation: () async =>
                  const VolunteerSosLocationSnapshot(isPermissionDenied: true),
              onSubmitSos: (draft, isOnline) async {
                submittedDrafts.add(draft);
                submitCompleter = Completer<RescueRequestModel?>();
                return submitCompleter!.future;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        await triggerThreeSecondSosHold(tester);
        expect(find.byType(VolunteerEmergencySosPopup), findsOneWidget);
        expect(
          find.byKey(const Key('volunteer_sos_popup_simulated_badge')),
          findsOneWidget,
        );

        // Select each category cleanly
        await tester.tap(find.byKey(const Key('volunteer_sos_type_accident')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_sos_type_check_accident')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('volunteer_sos_other_description_field')),
          findsNothing,
        );

        await tester.tap(find.byKey(const Key('volunteer_sos_type_trapped')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_sos_type_check_trapped')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('volunteer_sos_other_description_field')),
          findsNothing,
        );

        // Selecting Other reveals optional multiline input with exact EN label & hint
        await tester.tap(find.byKey(const Key('volunteer_sos_type_other')));
        await tester.pumpAndSettle();
        expect(find.text('Specify emergency (optional)'), findsOneWidget);
        expect(
          find.text('Briefly describe your emergency...'),
          findsOneWidget,
        );
        final otherField = find.byKey(
          const Key('volunteer_sos_other_description_field'),
        );
        expect(otherField, findsOneWidget);

        // Type multilingual description, switch to Medical -> field hides and stale description is NOT submitted
        await tester.enterText(
          otherField,
          'Road blocked\nவெள்ளம் / ගංවතුර',
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('volunteer_sos_type_medical')));
        await tester.pumpAndSettle();
        expect(otherField, findsNothing);

        // Tap Send SOS rapidly twice while in-flight -> submits strictly once, no fabricated GPS coords
        final sendBtn = find.byKey(const Key('volunteer_sos_send_button'));
        await tester.tap(sendBtn);
        await tester.pump();
        await tester.tap(sendBtn);
        await tester.pump();

        expect(submittedDrafts, hasLength(1));
        expect(submittedDrafts.single.emergencyCategory, 'Medical');
        expect(submittedDrafts.single.description, isEmpty);
        expect(submittedDrafts.single.location, 'Yatinuwara, Kandy');
        expect(submittedDrafts.single.latitude, isNull);
        expect(submittedDrafts.single.longitude, isNull);

        // Complete server acknowledgement -> navigates cleanly to VolunteerSosSentScreen with simulated label
        submitCompleter!.complete(
          submittedDrafts.single.copyWith(
            serverRequestId: 'RL-SIM-101',
            transmissionStatus: 'Received',
            acknowledgedAt: DateTime(2026, 12, 4, 15, 0, 1),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(VolunteerEmergencySosPopup), findsNothing);
        expect(find.byType(VolunteerSosSentScreen), findsOneWidget);
        expect(
          find.byKey(const Key('volunteer_sos_sent_simulated_badge')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('volunteer_sos_sent_reference_pill')),
            matching: find.textContaining('RL-SIM-101'),
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Other can be submitted with or without description when online and server acknowledges',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final submitted = <RescueRequestModel>[];

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerHomeDashboardScreen(
              applicationRecord: buildApprovedVolunteer(),
              initialState: const VolunteerDashboardState(
                availability: VolunteerAvailabilityStatus.online,
                hasInternetConnection: true,
              ),
              onDetectSosGpsLocation: () async => VolunteerSosLocationSnapshot(
                area: 'Nallur',
                district: 'Jaffna',
                latitude: 9.67,
                longitude: 80.03,
                accuracyMeters: 12,
                updatedAt: DateTime(2026, 12, 4, 15, 5),
              ),
              onSubmitSos: (draft, isOnline) async {
                submitted.add(draft);
                return draft.copyWith(
                  serverRequestId: 'RL-SRV-${submitted.length}',
                  transmissionStatus: 'Received',
                  acknowledgedAt: DateTime(2026, 12, 4, 15, 5),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Case A: Submit Other WITHOUT description
        await triggerThreeSecondSosHold(tester);
        await tester.tap(find.byKey(const Key('volunteer_sos_type_other')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('volunteer_sos_send_button')));
        await tester.pumpAndSettle();

        expect(submitted, hasLength(1));
        expect(submitted.last.emergencyCategory, 'Other');
        expect(submitted.last.description, isEmpty);
        expect(submitted.last.latitude, 9.67);
        expect(submitted.last.longitude, 80.03);
        expect(find.byType(VolunteerSosSentScreen), findsOneWidget);

        // Return to Dashboard & Case B: Submit Other WITH Tamil/Sinhala/EN description
        await tester.tap(
          find.byKey(const Key('volunteer_sos_sent_back_button')),
        );
        await tester.pumpAndSettle();

        await triggerThreeSecondSosHold(tester);
        await tester.tap(find.byKey(const Key('volunteer_sos_type_other')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('volunteer_sos_other_description_field')),
          'Bridge collapsed · பாலம் இடிந்தது',
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('volunteer_sos_send_button')));
        await tester.pumpAndSettle();

        expect(submitted, hasLength(2));
        expect(submitted.last.emergencyCategory, 'Other');
        expect(
          submitted.last.description,
          'Bridge collapsed · பாலம் இடிந்தது',
        );
        expect(find.byType(VolunteerSosSentScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Offline & failed submissions show Not sent inside popup without opening Offline SOS screen, verify honest persistence failure, and retry deduplicates',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        var onlineCallWhenOffline = false;
        var shouldPersistSucceed = false;

        // Case 1: Offline with local persistence failure -> must NOT claim saved
        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerHomeDashboardScreen(
              applicationRecord: buildApprovedVolunteer(),
              initialState: const VolunteerDashboardState(
                availability: VolunteerAvailabilityStatus.offline,
                hasInternetConnection: false,
              ),
              onPersistOfflineSos: (_) async => shouldPersistSucceed,
              onSubmitSos: (draft, isOnline) async {
                onlineCallWhenOffline = true;
                return draft;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        await triggerThreeSecondSosHold(tester);
        await tester.tap(find.byKey(const Key('volunteer_sos_type_trapped')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('volunteer_sos_send_button')));
        await tester.pumpAndSettle();

        expect(onlineCallWhenOffline, isFalse);
        expect(find.byType(VolunteerOfflineSosScreen), findsNothing);
        expect(find.byType(VolunteerSosSentScreen), findsNothing);
        expect(
          find.byKey(const Key('volunteer_sos_popup_not_sent_state')),
          findsOneWidget,
        );
        expect(find.text('Not sent'), findsOneWidget);
        expect(
          find.textContaining('Could not save SOS locally on this device'),
          findsOneWidget,
        );
        expect(RescueRequestRepository.instance.requests, isEmpty);

        // Close popup cleanly
        await tester.tap(find.byKey(const Key('volunteer_sos_cancel_button')));
        await tester.pumpAndSettle();
        expect(find.byType(VolunteerEmergencySosPopup), findsNothing);

        // Case 2: Online failure -> shows Not sent inline, then Retry succeeds without duplicate entries
        var attemptCount = 0;
        String? firstRefId;
        String? retryRefId;

        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('online_retry_app'),
            home: VolunteerHomeDashboardScreen(
              applicationRecord: buildApprovedVolunteer(),
              initialState: const VolunteerDashboardState(
                availability: VolunteerAvailabilityStatus.online,
                hasInternetConnection: true,
              ),
              onPersistOfflineSos: (_) async => true,
              onSubmitSos: (draft, isOnline) async {
                attemptCount++;
                if (attemptCount == 1) {
                  firstRefId = draft.localReferenceId;
                  return null; // Server acknowledgement failed
                }
                retryRefId = draft.localReferenceId;
                return draft.copyWith(
                  serverRequestId: 'RL-RETRY-202',
                  transmissionStatus: 'Received',
                  acknowledgedAt: DateTime(2026, 12, 4, 15, 20),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        await triggerThreeSecondSosHold(tester);
        await tester.tap(find.byKey(const Key('volunteer_sos_type_medical')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('volunteer_sos_send_button')));
        await tester.pumpAndSettle();

        expect(find.byType(VolunteerOfflineSosScreen), findsNothing);
        expect(find.byType(VolunteerSosSentScreen), findsNothing);
        expect(find.text('Not sent'), findsOneWidget);
        expect(RescueRequestRepository.instance.requests, hasLength(1));

        // Tap Retry inside popup -> reuses same localReferenceId, deduplicates repo, opens VolunteerSosSentScreen
        await tester.tap(
          find.byKey(const Key('volunteer_sos_popup_retry_button')),
        );
        await tester.pumpAndSettle();

        expect(attemptCount, 2);
        expect(retryRefId, firstRefId);
        expect(RescueRequestRepository.instance.requests, hasLength(1));
        expect(
          RescueRequestRepository.instance.latestRequest?.isReceived,
          isTrue,
        );
        expect(find.byType(VolunteerSosSentScreen), findsOneWidget);
        expect(find.text('Ref · RL-RETRY-202'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Popup prevents multiple simultaneous instances when triggered repeatedly',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerEmergencySosPopup(
              applicationRecord: buildApprovedVolunteer(),
              l10n: const VolunteerRegistrationL10n(VolunteerLanguage.en),
              hasInternetConnection: true,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(VolunteerEmergencySosPopup), findsOneWidget);

        // Verify Dashboard SOS guard blocks concurrent popups cleanly
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('guard_dashboard_app'),
            home: VolunteerHomeDashboardScreen(
              applicationRecord: buildApprovedVolunteer(),
              initialState: const VolunteerDashboardState(
                availability: VolunteerAvailabilityStatus.offline,
                hasInternetConnection: false,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await triggerThreeSecondSosHold(tester);
        expect(find.byType(VolunteerEmergencySosPopup), findsOneWidget);

        // Attempting a gesture behind modal barrier or invoking onSosTriggered while open cannot stack a second popup
        final sosBtn = find.byKey(const Key('volunteer_nav_sos_button'));
        final secondAttempt = await tester.startGesture(
          tester.getCenter(sosBtn),
        );
        await tester.pump(const Duration(milliseconds: 3100));
        await secondAttempt.up();
        await tester.pumpAndSettle();

        final navBar = tester.widget<VolunteerBottomNavBar>(
          find.byType(VolunteerBottomNavBar),
        );
        navBar.onSosTriggered();
        navBar.onSosTriggered();
        await tester.pumpAndSettle();

        expect(find.byType(VolunteerEmergencySosPopup), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Popup localizes cleanly in English, Tamil, and Sinhala with Other field and mobile keyboard open without overflow',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        for (final lang in VolunteerLanguage.values) {
          final l10n = VolunteerRegistrationL10n(lang);
          await tester.pumpWidget(
            MaterialApp(
              key: ValueKey('popup_l10n_${lang.code}'),
              home: MediaQuery(
                data: const MediaQueryData(
                  size: Size(393, 852),
                  viewInsets: EdgeInsets.only(bottom: 300),
                ),
                child: VolunteerEmergencySosPopup(
                  applicationRecord: buildApprovedVolunteer(),
                  l10n: l10n,
                  hasInternetConnection: false,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text(l10n.emergencySosTitle), findsOneWidget);
          expect(find.text(l10n.selectEmergencyTypeSubtitle), findsOneWidget);
          for (final type in VolunteerSosType.values) {
            expect(find.text(l10n.sosTypeLabel(type)), findsOneWidget);
          }
          expect(find.text(l10n.sendSosButton), findsOneWidget);
          expect(find.text(l10n.availabilityCancelAction), findsOneWidget);

          // Select Other with open keyboard -> verify localized field without overflow
          await tester.tap(find.byKey(const Key('volunteer_sos_type_other')));
          await tester.pumpAndSettle();
          expect(find.text(l10n.specifyEmergencyOptionalLabel), findsOneWidget);
          expect(find.text(l10n.specifyEmergencyPlaceholder), findsOneWidget);

          // Offline submit shows localized Not sent state without overflow
          await tester.ensureVisible(
            find.byKey(const Key('volunteer_sos_send_button')),
          );
          await tester.tap(find.byKey(const Key('volunteer_sos_send_button')));
          await tester.pumpAndSettle();
          expect(find.text(l10n.sosNotSentLabel), findsOneWidget);
          expect(find.text(l10n.retryNowButton), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );
  });
}
