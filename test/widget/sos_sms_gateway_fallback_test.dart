import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aran/modules/aran/home/screens/aran_sos_emergency_screen.dart';
import 'package:aran/modules/rescuelink/home/models/rescue_user_profile_model.dart';
import 'package:aran/modules/rescuelink/home/repositories/rescue_profile_repository.dart';
import 'package:aran/modules/rescuelink/sos/repositories/rescue_request_repository.dart';
import 'package:aran/modules/rescuelink/sos/services/sos_auto_sms_service.dart';
import 'package:aran/modules/rescuelink/volunteers/l10n/volunteer_registration_l10n.dart';
import 'package:aran/modules/rescuelink/volunteers/models/volunteer_registration_models.dart';
import 'package:aran/modules/rescuelink/volunteers/widgets/volunteer_emergency_sos_popup.dart';

const _a = '0741602266';
const _b = '0764780489';

SosSmsRecipientResult _sent(String r) =>
    SosSmsRecipientResult(recipient: r, state: SosSmsRecipientState.sent);
SosSmsRecipientResult _denied(String r) =>
    SosSmsRecipientResult.failed(r, 'SMS permission was denied');

final _details = SosSmsDetails(
  emergencyType: 'Flood',
  reporterName: 'Test User',
  latitude: 6.9271,
  longitude: 79.8612,
  sentAt: DateTime(2026, 12, 14, 1, 45),
);

/// Records gateway calls; answers with [status] for every number.
class _FakeGateway {
  final calls = <({String id, List<String> recipients, SosSmsDetails details})>[];
  String status = 'SubmittedToGateway';
  Object? error;

  Future<List<SosSmsRecipientResult>> send(
    String id,
    List<String> recipients,
    SosSmsDetails details,
  ) async {
    calls.add((id: id, recipients: List.of(recipients), details: details));
    if (error != null) throw error!;
    return [
      for (final r in recipients) SosSmsDispatcher.fromGatewayStatus(r, status),
    ];
  }
}

void main() {
  group('Shared SIM + gateway dispatcher', () {
    test('permission allowed: SIM sends, gateway is never used', () async {
      final gateway = _FakeGateway();
      final results = await SosSmsDispatcher.deliver(
        recipients: [_a, _b],
        clientSmsId: 'sos-1',
        details: _details,
        sim: (recipients, _) async => [for (final r in recipients) _sent(r)],
        gateway: gateway.send,
      );
      expect(results.map((r) => r.state), everyElement(SosSmsRecipientState.sent));
      expect(gateway.calls, isEmpty);
    });

    test('permission denied: the same SOS goes through the SMS gateway', () async {
      final gateway = _FakeGateway();
      final results = await SosSmsDispatcher.deliver(
        recipients: [_a, _b],
        clientSmsId: 'sos-1',
        details: _details,
        sim: (recipients, _) async => [for (final r in recipients) _denied(r)],
        gateway: gateway.send,
      );
      expect(
        results.map((r) => r.state),
        everyElement(SosSmsRecipientState.gatewayAccepted),
      );
      expect(results.every((r) => r.isSent), isTrue);
      expect(results.any((r) => r.needsSmsPermission), isFalse);
      expect(gateway.calls.single.recipients, [_a, _b]);
      expect(gateway.calls.single.details.emergencyType, 'Flood');
    });

    test('duplicates: only numbers the SIM clearly did not send reach the gateway', () async {
      final gateway = _FakeGateway();
      final results = await SosSmsDispatcher.deliver(
        recipients: [_a, _b, '0770000000'],
        clientSmsId: 'sos-1',
        details: _details,
        sim: (recipients, _) async => [
          _sent(_a),
          // No result in time: the SIM may have sent it, so never resend it.
          const SosSmsRecipientResult(
            recipient: _b,
            state: SosSmsRecipientState.notConfirmed,
            reason: 'The phone did not report a result within 30 seconds',
          ),
          _denied('0770000000'),
        ],
        gateway: gateway.send,
      );
      expect(gateway.calls.single.recipients, ['0770000000']);
      expect(results.map((r) => r.state), [
        SosSmsRecipientState.sent,
        SosSmsRecipientState.notConfirmed,
        SosSmsRecipientState.gatewayAccepted,
      ]);
    });

    test('duplicates: a retry reuses the SOS id and AlreadySubmitted counts as done', () async {
      final gateway = _FakeGateway()..status = 'AlreadySubmitted';
      final results = await SosSmsDispatcher.deliver(
        recipients: [_a],
        clientSmsId: 'sos-1',
        details: _details,
        sim: (recipients, _) async => [_denied(_a)],
        gateway: gateway.send,
      );
      expect(gateway.calls.single.id, 'sos-1');
      expect(results.single.isSent, isTrue);
    });

    test('offline: gateway unreachable keeps the honest failure and the permission fix', () async {
      final gateway = _FakeGateway()..error = Exception('offline');
      final results = await SosSmsDispatcher.deliver(
        recipients: [_a],
        clientSmsId: 'sos-1',
        details: _details,
        sim: (recipients, _) async => [_denied(_a)],
        gateway: gateway.send,
      );
      expect(results.single.state, SosSmsRecipientState.failed);
      expect(results.single.reason, contains('SMS permission was denied'));
      expect(results.single.reason, contains('could not be reached'));
      expect(results.single.needsSmsPermission, isTrue);
    });

    test('gateway failure and missing gateway setup are reported per number', () async {
      for (final (status, text) in [
        ('GatewayFailed', 'could not send it'),
        ('GatewayNotConfigured', 'not set up'),
        ('RateLimited', 'too many SMS requests'),
      ]) {
        final gateway = _FakeGateway()..status = status;
        final results = await SosSmsDispatcher.deliver(
          recipients: [_a],
          clientSmsId: 'sos-1',
          details: _details,
          sim: (recipients, _) async => [_denied(_a)],
          gateway: gateway.send,
        );
        expect(results.single.state, SosSmsRecipientState.failed);
        expect(results.single.reason, contains(text));
      }
    });

    test('without a gateway the SIM result is returned unchanged', () async {
      final results = await SosSmsDispatcher.deliver(
        recipients: [_a],
        clientSmsId: 'sos-1',
        details: _details,
        sim: (recipients, _) async => [_denied(_a)],
      );
      expect(results.single.reason, 'SMS permission was denied');
    });
  });

  group('User SOS uses the gateway when the SIM cannot send', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      RescueRequestRepository.instance.clear();
      RescueProfileRepository.instance.updateProfile(
        const RescueUserProfileModel(
          name: 'Test User',
          contactNumber: '0711111111',
          preferredLanguage: 'English',
        ),
      );
    });

    testWidgets('permission denied shows Submitted to the ARAN SMS gateway', (
      tester,
    ) async {
      final gateway = _FakeGateway();
      await tester.pumpWidget(
        MaterialApp(
          home: AranSosEmergencyScreen(
            autoSms: true,
            animateSosBadge: false,
            sendSms: (recipients, _) async => [
              for (final r in recipients) _denied(r),
            ],
            smsGateway: gateway.send,
            smsRecipients: const [_a, _b],
            isLocationServiceEnabled: () async => true,
            checkLocationPermission: () async => LocationPermission.whileInUse,
            requestLocationPermission: () async => LocationPermission.denied,
            getCurrentPosition: () async => Position(
              longitude: 79.8612,
              latitude: 6.9271,
              timestamp: DateTime(2026, 12, 14, 1, 44),
              accuracy: 6,
              altitude: 0,
              altitudeAccuracy: 0,
              heading: 0,
              headingAccuracy: 0,
              speed: 0,
              speedAccuracy: 0,
            ),
            getLastKnownPosition: () async => null,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final category = find.byKey(const Key('aran_sos_category_Flood'));
      await tester.ensureVisible(category);
      await tester.tap(category);
      await tester.pumpAndSettle();

      final call = gateway.calls.single;
      expect(call.recipients, [_a, _b]);
      expect(call.details.emergencyType, 'Flood');
      expect(call.details.reporterName, 'Test User');
      expect(call.details.latitude, 6.9271);
      expect(
        find.textContaining('Submitted to the ARAN SMS gateway'),
        findsNWidgets(2),
      );
      expect(find.byKey(const Key('sos_sms_permission_actions')), findsNothing);
      expect(find.textContaining('does not confirm delivery or rescue'), findsOneWidget);

      // Tapping the same emergency again never texts anyone twice.
      await tester.ensureVisible(category);
      await tester.tap(category);
      await tester.pumpAndSettle();
      expect(gateway.calls, hasLength(1));
    });
  });

  group('Volunteer SOS uses the same gateway path', () {
    setUp(() => RescueRequestRepository.instance.clear());

    testWidgets('offline volunteer SOS: SIM denied, gateway unreachable, server SOS stays Not sent', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(420, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final gateway = _FakeGateway()..error = Exception('offline');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VolunteerEmergencySosPopup(
              applicationRecord: VolunteerApplicationRecord(
                applicationId: 'APP-1',
                applicantName: 'Nimali Perera',
                district: 'Kandy',
                dsDivision: 'Yatinuwara',
                selectedSkills: const ['first_aid'],
                idType: VolunteerIdType.nic,
                submittedAt: DateTime(2026, 12, 1),
                status: VolunteerApplicationStatus.approved,
                volunteerId: 'RL-KD-0192',
                hasApprovedVolunteerRole: true,
              ),
              l10n: const VolunteerRegistrationL10n(VolunteerLanguage.en),
              hasInternetConnection: false,
              onDetectGpsLocation: () async => null,
              autoSms: true,
              sendSms: (recipients, _) async => [
                for (final r in recipients) _denied(r),
              ],
              smsGateway: gateway.send,
              smsRecipients: const [_a, _b],
              requestSmsPermission: () async => false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('volunteer_sos_type_medical')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('volunteer_sos_send_button')));
      await tester.pumpAndSettle();

      expect(gateway.calls.single.details.emergencyType, 'Medical (Volunteer SOS)');
      expect(
        gateway.calls.single.details.reporterName,
        'Nimali Perera (Volunteer ID RL-KD-0192)',
      );
      expect(find.byKey(const Key('volunteer_sos_popup_not_sent_state')), findsOneWidget);
      expect(
        RescueRequestRepository.instance.requests.single.transmissionStatus,
        'Not sent',
      );
      expect(find.textContaining('could not be reached'), findsNWidgets(2));
      expect(find.byKey(const Key('sos_sms_permission_actions')), findsOneWidget);
      expect(find.byKey(const Key('sos_sms_open_app_button')), findsOneWidget);
    });

    testWidgets('volunteer gateway success after SIM denial', (tester) async {
      tester.view.physicalSize = const Size(420, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final gateway = _FakeGateway();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VolunteerEmergencySosPopup(
              applicationRecord: VolunteerApplicationRecord(
                applicationId: 'APP-1',
                applicantName: 'Nimali Perera',
                district: 'Kandy',
                dsDivision: 'Yatinuwara',
                selectedSkills: const ['first_aid'],
                idType: VolunteerIdType.nic,
                submittedAt: DateTime(2026, 12, 1),
                status: VolunteerApplicationStatus.approved,
                hasApprovedVolunteerRole: true,
              ),
              l10n: const VolunteerRegistrationL10n(VolunteerLanguage.en),
              hasInternetConnection: false,
              onDetectGpsLocation: () async => null,
              autoSms: true,
              sendSms: (recipients, _) async => [
                for (final r in recipients) _denied(r),
              ],
              smsGateway: gateway.send,
              smsRecipients: const [_a, _b],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('volunteer_sos_type_trapped')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('volunteer_sos_send_button')));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Submitted to the ARAN SMS gateway'),
        findsNWidgets(2),
      );
      expect(find.byKey(const Key('sos_sms_permission_actions')), findsNothing);
      expect(find.textContaining('Neither confirms delivery or rescue'), findsOneWidget);
    });
  });
}
