import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aran/modules/rescuelink/sos/models/rescue_request_model.dart';
import 'package:aran/modules/rescuelink/sos/repositories/rescue_request_repository.dart';
import 'package:aran/modules/rescuelink/volunteers/l10n/volunteer_registration_l10n.dart';
import 'package:aran/modules/rescuelink/volunteers/models/volunteer_registration_models.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_offline_sos_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_sos_sent_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_task_details_screen.dart';

void main() {
  setUp(() {
    RescueRequestRepository.instance.clear();
  });

  VolunteerApplicationRecord buildApprovedVolunteer({
    List<String> selectedSkills = const ['Driving', 'First aid / Medical'],
  }) {
    return VolunteerApplicationRecord(
      applicationId: 'APP-TST-01',
      applicantName: 'Nimali Perera',
      maskedPhoneNumber: '+94 71 ••• 4422',
      district: 'Galle',
      dsDivision: 'Fort',
      selectedSkills: selectedSkills,
      availability: 'anytime',
      travelDistance: 'up_to_25_km',
      idType: VolunteerIdType.nic,
      maskedDocumentNumber: '••••••••9012',
      submittedAt: DateTime(2026, 12, 1, 9, 0),
      status: VolunteerApplicationStatus.approved,
      volunteerId: 'RL-GL-0192',
      approvedAt: DateTime(2026, 12, 2, 10, 0),
      hasApprovedVolunteerRole: true,
    );
  }

  group('Screen 15 Volunteer SOS Sent', () {
    testWidgets(
      'displays actual server ref ID, category, conditional coordinator copy, hotline 117 callback, and preserves record on cancel failure & cancel success',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final ackedRequest = RescueRequestModel(
          localReferenceId: 'LOCAL-SOS-881',
          serverRequestId: 'RL-GL-9081',
          emergencyCategory: 'Trapped',
          location: 'Galle Fort, Galle',
          description: 'Trapped in flooded ground floor',
          contactNumber: '+94 71 000 0000',
          createdAt: DateTime(2026, 12, 2, 14, 10),
          transmissionStatus: 'Received',
          acknowledgedAt: DateTime(2026, 12, 2, 14, 11),
        );
        RescueRequestRepository.instance.addRequest(ackedRequest);

        String? dialedHotline;
        var cancelSucceeded = false;

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerSosSentScreen(
              applicationRecord: buildApprovedVolunteer(),
              sosRequest: ackedRequest,
              hasInternetConnection: true,
              isCoordinatorNotified: true,
              isMatchingActive: true,
              onCallHotline: (number) async {
                dialedHotline = number;
                return true;
              },
              onCancelSos: (current) async {
                if (!cancelSucceeded) return null;
                return current.copyWith(transmissionStatus: 'Cancelled');
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('SOS sent'), findsOneWidget);
        expect(find.text('Ref · RL-GL-9081'), findsOneWidget);
        expect(find.textContaining('SOS-1202-0147'), findsNothing);
        expect(find.text('Trapped'), findsOneWidget);
        expect(find.text('Medical'), findsNothing);
        expect(
          find.textContaining('Coordinators in Galle Fort, Galle'),
          findsOneWidget,
        );
        expect(find.text('Finding the nearest volunteer'), findsOneWidget);
        expect(
          find.byKey(const Key('volunteer_reg_language_button')),
          findsNothing,
        );

        // Hotline tap invokes callback with DMC 117 without fabricating call state
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_sos_sent_hotline_button')),
        );
        await tester.tap(
          find.byKey(const Key('volunteer_sos_sent_hotline_button')),
        );
        await tester.pumpAndSettle();
        expect(dialedHotline, '117');

        // False alarm cancel failure keeps status Received and record logged
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_sos_false_alarm_cancel_button')),
        );
        await tester.tap(
          find.byKey(const Key('volunteer_sos_false_alarm_cancel_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('volunteer_sos_confirm_cancel_dialog_button')),
        );
        await tester.pumpAndSettle();
        expect(
          RescueRequestRepository.instance.latestRequest?.transmissionStatus,
          'Received',
        );

        // Dismiss error banner, then succeed cancellation while preserving original record
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        cancelSucceeded = true;
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_sos_false_alarm_cancel_button')),
        );
        await tester.tap(
          find.byKey(const Key('volunteer_sos_false_alarm_cancel_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('volunteer_sos_confirm_cancel_dialog_button')),
        );
        await tester.pumpAndSettle();
        expect(
          RescueRequestRepository.instance.latestRequest?.transmissionStatus,
          'Cancelled',
        );
        expect(RescueRequestRepository.instance.requests.length, 1);
        expect(find.text('Cancelled'), findsNWidgets(2));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'unacknowledged SOS refuses false confirmation and uses neutral copy when coordinator/matching flags are false',
      (WidgetTester tester) async {
        final unacked = RescueRequestModel(
          localReferenceId: 'LOCAL-UNACK-1',
          emergencyCategory: 'Accident',
          location: 'Matara',
          description: 'Road accident assistance',
          contactNumber: '+94 71 000 0000',
          createdAt: DateTime(2026, 12, 2, 11, 0),
          transmissionStatus: 'Sending',
        );

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerSosSentScreen(
              applicationRecord: buildApprovedVolunteer(),
              sosRequest: unacked,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('volunteer_sos_unacknowledged_guard')),
          findsOneWidget,
        );
        expect(find.text('SOS sent'), findsNothing);

        final neutralAck = unacked.copyWith(
          serverRequestId: 'RL-MT-22',
          transmissionStatus: 'Received',
          acknowledgedAt: DateTime(2026, 12, 2, 11, 1),
        );
        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerSosSentScreen(
              applicationRecord: buildApprovedVolunteer(),
              sosRequest: neutralAck,
              isCoordinatorNotified: false,
              isMatchingActive: false,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byKey(const Key('volunteer_sos_sent_status_card')),
            matching: find.text(
              'Your SOS has been received. Please wait for further updates.',
            ),
          ),
          findsOneWidget,
        );
        expect(find.text('Awaiting coordinator review'), findsOneWidget);
        expect(find.text('Finding the nearest volunteer'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Screen 16 Volunteer Offline SOS', () {
    testWidgets(
      'displays Not sent yet, dynamic queue count, SMS safety gating, and Retry preserves localReferenceId and transitions to Screen 15 on ACK',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final queued1 = RescueRequestModel(
          localReferenceId: 'LOCAL-OFF-101',
          emergencyCategory: 'Other Emergency',
          location: 'Chavakachcheri, Jaffna',
          description: 'Emergency support needed',
          contactNumber: '+94 71 000 0000',
          latitude: 9.66,
          longitude: 80.16,
          createdAt: DateTime(2026, 12, 2, 15, 0),
          transmissionStatus: 'Not sent',
        );
        final queued2 = RescueRequestModel(
          localReferenceId: 'LOCAL-OFF-102',
          emergencyCategory: 'Medical',
          location: 'Jaffna Town',
          description: 'Medical emergency offline queue',
          contactNumber: '+94 71 000 0000',
          createdAt: DateTime(2026, 12, 2, 15, 2),
          transmissionStatus: 'Not sent',
        );
        RescueRequestRepository.instance.addRequest(queued1);
        RescueRequestRepository.instance.addRequest(queued2);

        String? retriedLocalId;
        String? dialedNumber;

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerOfflineSosScreen(
              applicationRecord: buildApprovedVolunteer(),
              sosRequest: queued1,
              locationSnapshot: VolunteerSosLocationSnapshot(
                area: 'Chavakachcheri',
                district: 'Jaffna',
                latitude: 9.66,
                longitude: 80.16,
                accuracyMeters: 12,
                updatedAt: DateTime(2026, 12, 2, 14, 59),
              ),
              hasInternetConnection: false,
              isSavedLocally: true,
              verifiedSmsRecipient: null, // disabled without verified recipient
              onCallHotline: (number) async {
                dialedNumber = number;
                return true;
              },
              onRetrySubmitSos: (draft, isOnline) async {
                retriedLocalId = draft.localReferenceId;
                return draft.copyWith(
                  serverRequestId: 'RL-JAF-777',
                  transmissionStatus: 'Received',
                  acknowledgedAt: DateTime(2026, 12, 2, 15, 5),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Offline'), findsOneWidget);
        expect(find.text('Not sent yet'), findsOneWidget);
        expect(find.text('2 SOS waiting'), findsOneWidget);
        expect(find.text('1 SOS waiting'), findsNothing);
        expect(find.text('Other'), findsOneWidget);
        expect(find.textContaining('Last GPS fix ·'), findsOneWidget);

        // SMS button is disabled when verifiedSmsRecipient & onSendSms are null
        final ElevatedButton smsButton = tester.widget<ElevatedButton>(
          find.byKey(const Key('volunteer_offline_sos_sms_button')),
        );
        expect(smsButton.onPressed, isNull);

        // Call 117 works cleanly
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_sos_offline_call_button')),
        );
        await tester.tap(
          find.byKey(const Key('volunteer_sos_offline_call_button')),
        );
        await tester.pumpAndSettle();
        expect(dialedNumber, '117');

        // Offline retry refuses to hit server while still offline
        await tester.tap(find.byKey(const Key('volunteer_sos_retry_button')));
        await tester.pumpAndSettle();
        expect(retriedLocalId, isNull);
        expect(find.byType(VolunteerOfflineSosScreen), findsOneWidget);
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();

        // Once internet reconnects, Retry uses same localReferenceId, deduplicates repo entry, and routes to Screen 15
        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerOfflineSosScreen(
              applicationRecord: buildApprovedVolunteer(),
              sosRequest: queued1,
              locationSnapshot: VolunteerSosLocationSnapshot(
                area: 'Chavakachcheri',
                district: 'Jaffna',
                latitude: 9.66,
                longitude: 80.16,
                accuracyMeters: 12,
                updatedAt: DateTime(2026, 12, 2, 14, 59),
              ),
              hasInternetConnection: true,
              isSavedLocally: true,
              verifiedSmsRecipient: null,
              onCallHotline: (number) async {
                dialedNumber = number;
                return true;
              },
              onRetrySubmitSos: (draft, isOnline) async {
                retriedLocalId = draft.localReferenceId;
                return draft.copyWith(
                  serverRequestId: 'RL-JAF-777',
                  transmissionStatus: 'Received',
                  acknowledgedAt: DateTime(2026, 12, 2, 15, 5),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('volunteer_sos_retry_button')));
        await tester.pumpAndSettle();

        expect(retriedLocalId, 'LOCAL-OFF-101');
        expect(RescueRequestRepository.instance.requests.length, 2);
        expect(find.byType(VolunteerSosSentScreen), findsOneWidget);
        expect(find.text('Ref · RL-JAF-777'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Screen 17 Volunteer Task Details', () {
    testWidgets(
      'displays dynamic Local delivery details, masks private address/phone before accept, submits report, and preserves state on Not now',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final task = VolunteerTaskItem(
          id: 'tsk-4082',
          referenceCode: 'Task DN-4082',
          title: 'Medical relief parcel transport',
          generalArea: 'Galle Fort',
          category: VolunteerTaskCategory.reliefDelivery,
          distanceLabel: '2.1 km',
          timeAgoLabel: '10 min ago',
          quantityAndWeightLabel: '15 boxes · about 12 kg',
          priority: VolunteerTaskPriority.urgent,
          deliveryMethod: VolunteerDeliveryMethod.localDelivery,
          requiredSkills: const ['Driving'],
          requiredVehicleLabel: 'three-wheeler',
          completionWindow: const Duration(hours: 3),
          protectedPickupAddress: 'SECRET PICKUP 99 Harbor St',
          protectedDropoffAddress: 'SECRET DROPOFF Ward 4',
          protectedContactPhone: '+94 77 999 8888',
        );

        var acceptCalled = 0;
        var problemReported = '';
        VolunteerTaskItem? returnedTask = task;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    key: const Key('test_open_task_details_btn'),
                    onPressed: () async {
                      returnedTask = await Navigator.of(context)
                          .push<VolunteerTaskItem?>(
                        MaterialPageRoute<VolunteerTaskItem?>(
                          builder: (_) => VolunteerTaskDetailsScreen(
                            applicationRecord: buildApprovedVolunteer(
                              selectedSkills: const ['Driving'],
                            ),
                            task: task,
                            isVolunteerAvailable: true,
                            onReportProblem: (t, reason) async {
                              problemReported = reason;
                              return true;
                            },
                            onAcceptTask: (t) async {
                              acceptCalled++;
                              return t.copyWith(
                                isAssigned: true,
                                status: VolunteerTaskStatus.assigned,
                              );
                            },
                          ),
                        ),
                      );
                    },
                    child: const Text('Launch Details'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.byKey(const Key('test_open_task_details_btn')));
        await tester.pumpAndSettle();

        expect(find.text('Open'), findsOneWidget);
        expect(find.text('Medical relief parcel transport'), findsOneWidget);
        expect(find.text('15 boxes · about 12 kg'), findsOneWidget);
        expect(find.text('Urgent'), findsOneWidget);
        expect(find.text('Local delivery'), findsOneWidget);
        expect(find.text('Posted 10 min ago · Galle Fort'), findsOneWidget);
        expect(find.text('Task DN-4082'), findsOneWidget);
        expect(find.text('Matches your skills: Driving'), findsOneWidget);
        expect(find.text('Vehicle needed: three-wheeler'), findsOneWidget);
        expect(
          find.text('Complete within 3 hours of accepting.'),
          findsOneWidget,
        );
        // Zero hardcoded values from reference mockup
        expect(find.text('Food packs'), findsNothing);
        expect(find.textContaining('2 hours'), findsNothing);

        // Private details strictly hidden before acceptance
        expect(find.textContaining('SECRET PICKUP'), findsNothing);
        expect(find.textContaining('SECRET DROPOFF'), findsNothing);
        expect(find.textContaining('+94 77 999 8888'), findsNothing);
        expect(
          find.byKey(const Key('volunteer_task_privacy_locked_notice')),
          findsOneWidget,
        );

        // Report a problem dialog submits cleanly
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_task_report_problem_link')),
        );
        await tester.tap(
          find.byKey(const Key('volunteer_task_report_problem_link')),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('volunteer_task_problem_reason_field')),
          'Road blocked near rampart gate',
        );
        await tester.tap(
          find.byKey(const Key('volunteer_task_problem_submit_button')),
        );
        await tester.pumpAndSettle();
        expect(problemReported, 'Road blocked near rampart gate');
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();

        // Not now returns without modifying task state or calling accept
        await tester.ensureVisible(
          find.byKey(const Key('volunteer_task_not_now_button')),
        );
        await tester.tap(
          find.byKey(const Key('volunteer_task_not_now_button')),
        );
        await tester.pumpAndSettle();
        expect(acceptCalled, 0);
        expect(returnedTask, isNull);
        expect(
          find.byKey(const Key('test_open_task_details_btn')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'displays Hub transfer, disables Accept task on skill mismatch, and renders Tamil/Sinhala without overflow at 393x852',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final hubTask = VolunteerTaskItem(
          id: 'tsk-hub-2',
          referenceCode: 'Task HB-900',
          title: 'Hospital generator cable relay',
          generalArea: 'Matara',
          category: VolunteerTaskCategory.fieldAssistance,
          deliveryMethod: VolunteerDeliveryMethod.hubTransfer,
          requiredSkills: const ['Swimming / Water rescue'],
          completionWindow: const Duration(minutes: 90),
        );
        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerTaskDetailsScreen(
              applicationRecord: buildApprovedVolunteer(
                selectedSkills: const ['First aid / Medical'],
              ),
              task: hubTask,
              isVolunteerAvailable: true,
              onAcceptTask: (t) async => t.copyWith(isAssigned: true),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Hub transfer'), findsOneWidget);
        expect(
          find.textContaining('Requires skills not in your profile:'),
          findsOneWidget,
        );
        final ElevatedButton disabledAccept = tester.widget<ElevatedButton>(
          find.byKey(const Key('volunteer_task_accept_button')),
        );
        expect(disabledAccept.onPressed, isNull);

        for (final lang in [VolunteerLanguage.ta, VolunteerLanguage.si]) {
          await tester.pumpWidget(
            MaterialApp(
              key: ValueKey('task_details_l10n_${lang.name}'),
              home: VolunteerTaskDetailsScreen(
                applicationRecord: buildApprovedVolunteer(),
                task: hubTask,
                isVolunteerAvailable: true,
                initialLanguage: lang,
              ),
            ),
          );
          await tester.pumpAndSettle();
          final l10n = VolunteerRegistrationL10n(lang);
          expect(find.text(l10n.taskDetailsTitle), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );
  });
}
