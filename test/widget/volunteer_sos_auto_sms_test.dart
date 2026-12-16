import 'package:aran/modules/rescuelink/sos/repositories/rescue_request_repository.dart';
import 'package:aran/modules/rescuelink/sos/services/sos_auto_sms_service.dart';
import 'package:aran/modules/rescuelink/sos/widgets/sos_sms_permission_actions.dart';
import 'package:aran/modules/rescuelink/volunteers/l10n/volunteer_registration_l10n.dart';
import 'package:aran/modules/rescuelink/volunteers/models/volunteer_registration_models.dart';
import 'package:aran/modules/rescuelink/volunteers/widgets/volunteer_emergency_sos_popup.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() => RescueRequestRepository.instance.clear());

  VolunteerApplicationRecord volunteer() => VolunteerApplicationRecord(
    applicationId: 'APP-SOS-01',
    applicantName: 'Nimali Perera',
    district: 'Kandy',
    dsDivision: 'Yatinuwara',
    selectedSkills: const ['first_aid'],
    idType: VolunteerIdType.nic,
    submittedAt: DateTime(2026, 12, 1, 9),
    status: VolunteerApplicationStatus.approved,
    volunteerId: 'RL-KD-0192',
    hasApprovedVolunteerRole: true,
  );

  Future<void> pumpPopup(
    WidgetTester tester, {
    required bool online,
    required SosSmsBatchSender sendSms,
  }) async {
    tester.view.physicalSize = const Size(420, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VolunteerEmergencySosPopup(
            applicationRecord: volunteer(),
            l10n: const VolunteerRegistrationL10n(VolunteerLanguage.en),
            hasInternetConnection: online,
            onDetectGpsLocation: () async => VolunteerSosLocationSnapshot(
              area: 'Yatinuwara',
              district: 'Kandy',
              latitude: 7.2906,
              longitude: 80.6337,
              updatedAt: DateTime(2026, 12, 14, 1, 45),
            ),
            onSubmitSos: (draft, _) async => null,
            autoSms: true,
            sendSms: sendSms,
            smsRecipients: const ['0741602266', '0764780489'],
            requestSmsPermission: () async => true,
            nowProvider: () => DateTime(2026, 12, 14, 1, 45),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> sendMedicalSos(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('volunteer_sos_type_medical')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('volunteer_sos_send_button')));
    await tester.pumpAndSettle();
  }

  testWidgets('volunteer SOS texts every configured number, even offline', (
    tester,
  ) async {
    final sent = <List<String>>[];
    String? text;
    await pumpPopup(
      tester,
      online: false,
      sendSms: (recipients, message) async {
        sent.add(recipients);
        text = message;
        return [
          for (final r in recipients)
            SosSmsRecipientResult(
              recipient: r,
              state: SosSmsRecipientState.sent,
            ),
        ];
      },
    );
    await sendMedicalSos(tester);

    expect(sent, [
      ['0741602266', '0764780489'],
    ]);
    expect(text, contains('Type: Medical (Volunteer SOS)'));
    expect(text, contains('Nimali Perera (Volunteer ID RL-KD-0192)'));
    expect(text, contains('https://maps.google.com/?q=7.290600,80.633700'));
    expect(find.byKey(const Key('volunteer_sos_sms_results')), findsOneWidget);
    expect(find.textContaining('Sent to the mobile network'), findsNWidgets(2));
    expect(find.byKey(const Key('sos_sms_permission_actions')), findsNothing);
  });

  testWidgets('permission denied shows Allow & resend, which resends only failed numbers', (
    tester,
  ) async {
    final calls = <List<String>>[];
    await pumpPopup(
      tester,
      online: false,
      sendSms: (recipients, message) async {
        calls.add(recipients);
        return [
          for (final r in recipients)
            calls.length == 1
                ? SosSmsRecipientResult.failed(r, 'SMS permission was denied')
                : SosSmsRecipientResult(
                    recipient: r,
                    state: SosSmsRecipientState.sent,
                  ),
        ];
      },
    );
    await sendMedicalSos(tester);

    expect(find.byKey(const Key('sos_sms_permission_actions')), findsOneWidget);
    expect(find.byKey(const Key('sos_sms_open_app_button')), findsOneWidget);
    expect(
      RescueRequestRepository.instance.requests.single.transmissionStatus,
      'Not sent',
    );

    await tester.tap(find.byKey(const Key('sos_sms_allow_resend_button')));
    await tester.pumpAndSettle();
    expect(calls.length, 2);
    expect(calls.last, ['0741602266', '0764780489']);
    expect(find.textContaining('Sent to the mobile network'), findsNWidgets(2));
    expect(find.byKey(const Key('sos_sms_permission_actions')), findsNothing);
  });

  testWidgets('Allow SMS shows guidance when permission stays denied', (
    tester,
  ) async {
    var resent = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SosSmsPermissionActions(
            results: const [
              SosSmsRecipientResult.failed('0741602266', 'SMS permission was denied'),
            ],
            message: 'ARAN SOS',
            requestPermission: () async => false,
            onResend: () async => resent = true,
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('sos_sms_allow_resend_button')));
    await tester.pumpAndSettle();
    expect(resent, isFalse);
    expect(find.byKey(const Key('sos_sms_permission_note')), findsOneWidget);
  });

  test('needsSmsPermission is true only for permission failures', () {
    expect(
      const SosSmsRecipientResult.failed('1', 'SMS permission was denied')
          .needsSmsPermission,
      isTrue,
    );
    expect(
      const SosSmsRecipientResult.failed('1', 'No mobile service')
          .needsSmsPermission,
      isFalse,
    );
  });

}
