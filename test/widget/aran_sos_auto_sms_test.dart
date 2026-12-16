import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aran/modules/aran/home/screens/aran_sos_emergency_screen.dart';
import 'package:aran/modules/rescuelink/home/models/rescue_user_profile_model.dart';
import 'package:aran/modules/rescuelink/home/repositories/rescue_profile_repository.dart';
import 'package:aran/modules/rescuelink/sos/models/rescue_request_model.dart';
import 'package:aran/modules/rescuelink/sos/repositories/rescue_request_repository.dart';
import 'package:aran/modules/rescuelink/sos/services/sos_auto_sms_service.dart';

const _first = '0741602266';
const _second = '0764780489';

Position _position(double lat, double lng, {DateTime? at}) => Position(
  longitude: lng,
  latitude: lat,
  timestamp: at ?? DateTime(2026, 12, 13, 9, 59),
  accuracy: 6.4,
  altitude: 0,
  altitudeAccuracy: 0,
  heading: 0,
  headingAccuracy: 0,
  speed: 0,
  speedAccuracy: 0,
);

SosSmsRecipientResult _sent(String recipient) => SosSmsRecipientResult(
  recipient: recipient,
  state: SosSmsRecipientState.sent,
);

/// Records every SMS batch instead of sending it.
class _FakeSms {
  final calls = <({List<String> recipients, String message})>[];
  Completer<void>? gate;
  SosSmsRecipientResult Function(String recipient, int call) outcome = (
    recipient,
    _,
  ) => _sent(recipient);

  Future<List<SosSmsRecipientResult>> send(
    List<String> recipients,
    String message,
  ) async {
    calls.add((recipients: List.of(recipients), message: message));
    final call = calls.length;
    if (gate != null) await gate!.future;
    return [for (final recipient in recipients) outcome(recipient, call)];
  }
}

Widget _screen(
  _FakeSms sms, {
  bool gpsPermitted = true,
  Future<Position> Function()? getCurrentPosition,
  Future<Position?> Function()? getLastKnownPosition,
  Future<SosTransmissionResult> Function(RescueRequestModel request)?
  onSubmitSos,
  DateTime Function()? now,
  bool? animateSosBadge,
  bool reduceMotion = false,
  Stream<Position> Function()? watchPosition,
  Duration locationFollowUpLimit = const Duration(minutes: 5),
}) {
  return MaterialApp(
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
      child: child!,
    ),
    home: AranSosEmergencyScreen(
      animateSosBadge: animateSosBadge,
      watchPosition: watchPosition,
      locationFollowUpLimit: locationFollowUpLimit,
      autoSms: true,
      sendSms: sms.send,
      isLocationServiceEnabled: () async => true,
      checkLocationPermission: () async => gpsPermitted
          ? LocationPermission.whileInUse
          : LocationPermission.denied,
      requestLocationPermission: () async => LocationPermission.denied,
      getCurrentPosition:
          getCurrentPosition ?? () async => _position(6.9271, 79.8612),
      getLastKnownPosition: getLastKnownPosition ?? () async => null,
      onSubmitSos: onSubmitSos,
      now: now,
    ),
  );
}

Future<void> _tapCategory(WidgetTester tester, String id) async {
  final category = find.byKey(Key('aran_sos_category_$id'));
  await tester.ensureVisible(category);
  await tester.tap(category);
}

String _status(WidgetTester tester, String recipient) => tester
    .widget<Text>(find.byKey(Key('aran_sos_sms_status_$recipient')))
    .data!;

void main() {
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

  group('SOS SMS configuration and message', () {
    test('sends to the two configured numbers in international format', () {
      expect(SosAutoSmsConfig.recipients, [_first, _second]);
      expect(SosAutoSmsConfig.parse(' 0741602266, ,0741602266,0764780489 '), [
        _first,
        _second,
      ]);
      expect(SosAutoSmsConfig.toDialable(_first), '+94741602266');
      expect(SosAutoSmsConfig.toDialable('076 478 0489'), '+94764780489');
      expect(SosAutoSmsConfig.toDialable('+94764780489'), '+94764780489');
    });

    test('message carries type, user details, map link, date and time', () {
      final message = SosAutoSmsMessage.build(
        emergencyType: 'Flood',
        reporterName: 'Test User',
        reporterPhone: '0711111111',
        latitude: 6.9271,
        longitude: 79.8612,
        accuracyMeters: 6.4,
        sentAt: DateTime(2026, 12, 13, 10, 42),
      );
      expect(message, startsWith('ARAN SOS - EMERGENCY HELP NEEDED\n'));
      expect(message, contains('Type: Flood'));
      expect(message, contains('Name: Test User'));
      expect(message, contains('Phone: 0711111111'));
      expect(
        message,
        contains('Location: https://maps.google.com/?q=6.927100,79.861200'),
      );
      expect(message, contains('Accuracy: about 6 m'));
      expect(message, contains('Time: 2026-12-13 10:42 (UTC'));
      expect(message, isNot(contains('UNAVAILABLE')));
      expect(message, isNot(contains('Last known')));
    });

    test(
      'message says honestly when location or sender details are missing',
      () {
        final message = SosAutoSmsMessage.build(
          emergencyType: 'Other',
          details: 'x' * 200,
          sentAt: DateTime(2026, 12, 13, 10, 42),
        );
        expect(
          message,
          contains('Location: UNAVAILABLE - GPS could not be captured.'),
        );
        expect(message, isNot(contains('maps.google.com')));
        expect(message, contains('Sender details: not available'));
        expect(message, contains('Details: ${'x' * 160}...'));

        final lastKnown = SosAutoSmsMessage.build(
          emergencyType: 'Fire',
          latitude: 7.2906,
          longitude: 80.6337,
          locationTime: DateTime(2026, 12, 13, 9, 30),
          isLastKnownLocation: true,
          sentAt: DateTime(2026, 12, 13, 10, 42),
        );
        expect(
          lastKnown,
          contains('Last known location from 2026-12-13 09:30 (UTC'),
        );
        expect(lastKnown, contains('may not be current.'));
      },
    );

    test('native results map to a separate state for each recipient', () {
      expect(
        SosAutoSmsService.resultFromNative(_first, 'sent').state,
        SosSmsRecipientState.sent,
      );
      final timeout = SosAutoSmsService.resultFromNative(_first, 'timeout');
      expect(timeout.state, SosSmsRecipientState.notConfirmed);
      final noService = SosAutoSmsService.resultFromNative(_first, 'failed:4');
      expect(noService.state, SosSmsRecipientState.failed);
      expect(noService.reason, 'No mobile service');
      expect(
        SosAutoSmsService.resultFromNative(_first, 'failed:exception').reason,
        'The phone could not send the SMS',
      );
      expect(
        SosAutoSmsService.resultFromNative(_first, null).state,
        SosSmsRecipientState.failed,
      );
    });
  });

  group('Android automatic SOS screen', () {
    testWidgets('shows only the header and the six emergency options', (
      tester,
    ) async {
      await tester.pumpWidget(_screen(_FakeSms()));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('aran_sos_back_button')), findsOneWidget);
      expect(
        find.textContaining('RescueLink LK', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('Emergency SOS'), findsOneWidget);
      expect(
        find.text('What kind of emergency are you facing?'),
        findsOneWidget,
      );
      for (final id in [
        'Flood',
        'Landslide',
        'Fire',
        'Medical',
        'Trapped',
        'Other',
      ]) {
        expect(find.byKey(Key('aran_sos_category_$id')), findsOneWidget);
      }

      expect(find.byKey(const Key('aran_sos_location_card')), findsNothing);
      expect(find.text('Your Location'), findsNothing);
      expect(find.byKey(const Key('aran_sos_details_toggle')), findsNothing);
      expect(find.text('Emergency Details (Optional)'), findsNothing);
      expect(find.byKey(const Key('aran_sos_send_button')), findsNothing);
      expect(find.text('Send SOS'), findsNothing);
      expect(find.byKey(const Key('aran_sos_other_card')), findsNothing);
      expect(find.byKey(const Key('aran_sos_sms_results_card')), findsNothing);
    });

    testWidgets(
      'tapping Flood captures GPS and sends one SMS to both numbers with a result for each',
      (tester) async {
        final sms = _FakeSms()
          ..outcome = (recipient, _) => recipient == _second
              ? SosAutoSmsService.resultFromNative(recipient, 'failed:4')
              : _sent(recipient);
        await tester.pumpWidget(_screen(sms));
        await tester.pumpAndSettle();

        await _tapCategory(tester, 'Flood');
        await tester.pumpAndSettle();

        expect(sms.calls, hasLength(1));
        expect(sms.calls.single.recipients, [_first, _second]);
        final message = sms.calls.single.message;
        expect(message, contains('Type: Flood'));
        expect(message, contains('Name: Test User'));
        expect(message, contains('Phone: 0711111111'));
        expect(
          message,
          contains('Location: https://maps.google.com/?q=6.927100,79.861200'),
        );
        expect(message, contains('Time: '));

        expect(_status(tester, _first), 'Sent to the mobile network');
        expect(_status(tester, _second), 'Not sent: No mobile service');
        expect(
          find.text('Location: GPS 6.92710, 79.86120 (about 6 m)'),
          findsOneWidget,
        );
        expect(
          find.textContaining('It does not confirm delivery or rescue.'),
          findsOneWidget,
        );

        // The existing server report still runs; offline it stays Not sent.
        final saved = RescueRequestRepository.instance.requests.single;
        expect(saved.emergencyCategory, 'Flood');
        expect(saved.latitude, 6.9271);
        expect(saved.longitude, 79.8612);
        expect(saved.transmissionStatus, 'Not sent');
        expect(find.textContaining('Status: Not sent'), findsOneWidget);
      },
    );

    testWidgets('server acknowledgement shows Received', (tester) async {
      final sms = _FakeSms();
      final server = Completer<SosTransmissionResult>();
      await tester.pumpWidget(_screen(sms, onSubmitSos: (_) => server.future));
      await tester.pumpAndSettle();

      await _tapCategory(tester, 'Medical');
      await tester.pumpAndSettle();
      expect(find.textContaining('Status: Received'), findsNothing);
      expect(find.textContaining('Status: Sending'), findsOneWidget);

      server.complete(
        SosTransmissionResult(
          outcome: SosTransmissionOutcome.received,
          serverRequestId: 'RLK-2026-0001',
          acknowledgedAt: DateTime(2026, 12, 13, 10, 1),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Status: Received'), findsOneWidget);
      expect(
        RescueRequestRepository.instance.requests.single.transmissionStatus,
        'Received',
      );
      expect(sms.calls, hasLength(1));
    });

    testWidgets('Other shows a text box and Send; only Send sends the SMS', (
      tester,
    ) async {
      final sms = _FakeSms();
      await tester.pumpWidget(_screen(sms));
      await tester.pumpAndSettle();

      await _tapCategory(tester, 'Other');
      await tester.pumpAndSettle();
      expect(sms.calls, isEmpty);
      expect(
        find.byKey(const Key('aran_sos_other_details_field')),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const Key('aran_sos_other_details_field')),
        'Elderly person cannot walk',
      );
      final send = find.byKey(const Key('aran_sos_other_send_button'));
      await tester.ensureVisible(send);
      await tester.tap(send);
      await tester.pumpAndSettle();

      expect(sms.calls, hasLength(1));
      expect(sms.calls.single.message, contains('Type: Other'));
      expect(
        sms.calls.single.message,
        contains('Details: Elderly person cannot walk'),
      );
      expect(
        RescueRequestRepository.instance.requests.single.description,
        'Elderly person cannot walk',
      );
    });

    testWidgets('without GPS the SMS still goes, marked location unavailable', (
      tester,
    ) async {
      final sms = _FakeSms();
      await tester.pumpWidget(_screen(sms, gpsPermitted: false));
      await tester.pumpAndSettle();

      await _tapCategory(tester, 'Trapped');
      await tester.pumpAndSettle();

      expect(sms.calls, hasLength(1));
      expect(
        sms.calls.single.message,
        contains('Location: UNAVAILABLE - GPS could not be captured.'),
      );
      expect(sms.calls.single.message, isNot(contains('maps.google.com')));
      expect(find.textContaining('Location: unavailable'), findsOneWidget);
      expect(RescueRequestRepository.instance.requests.single.latitude, isNull);
    });

    testWidgets(
      'a failed GPS reading falls back to a labelled last-known fix',
      (tester) async {
        final sms = _FakeSms();
        await tester.pumpWidget(
          _screen(
            sms,
            getCurrentPosition: () async => throw TimeoutException('no fix'),
            getLastKnownPosition: () async =>
                _position(7.2906, 80.6337, at: DateTime(2026, 12, 13, 9, 30)),
          ),
        );
        await tester.pumpAndSettle();

        await _tapCategory(tester, 'Landslide');
        await tester.pumpAndSettle();

        expect(
          sms.calls.single.message,
          contains('Last known location from 2026-12-13 09:30'),
        );
        expect(
          find.textContaining('Location: last known GPS position'),
          findsOneWidget,
        );
      },
    );

    testWidgets('taps while sending do not send a second SMS', (tester) async {
      final sms = _FakeSms()..gate = Completer<void>();
      await tester.pumpWidget(_screen(sms));
      await tester.pumpAndSettle();

      await _tapCategory(tester, 'Fire');
      await tester.pump();
      await tester.pump();
      expect(find.text('Sending SMS...'), findsOneWidget);
      expect(_status(tester, _first), 'Sending...');

      await _tapCategory(tester, 'Fire');
      await _tapCategory(tester, 'Medical');
      await tester.pump();
      expect(sms.calls, hasLength(1));

      sms.gate!.complete();
      await tester.pumpAndSettle();
      expect(sms.calls, hasLength(1));
      expect(_status(tester, _second), 'Sent to the mobile network');
    });

    testWidgets(
      'within 60 s a tap never resends to a number that sent, only retries failed ones',
      (tester) async {
        var clock = DateTime(2026, 12, 13, 10, 0, 0);
        final sms = _FakeSms()
          ..outcome = (recipient, call) => call == 1 && recipient == _second
              ? SosAutoSmsService.resultFromNative(recipient, 'failed:2')
              : _sent(recipient);
        await tester.pumpWidget(_screen(sms, now: () => clock));
        await tester.pumpAndSettle();

        await _tapCategory(tester, 'Flood');
        await tester.pumpAndSettle();
        expect(
          _status(tester, _second),
          'Not sent: Mobile radio is off (airplane mode?)',
        );

        // Second tap 20 s later: retries the failed number only, same message.
        clock = clock.add(const Duration(seconds: 20));
        await _tapCategory(tester, 'Flood');
        await tester.pumpAndSettle();
        expect(sms.calls, hasLength(2));
        expect(sms.calls[1].recipients, [_second]);
        expect(sms.calls[1].message, sms.calls[0].message);
        expect(_status(tester, _first), 'Sent to the mobile network');
        expect(_status(tester, _second), 'Sent to the mobile network');

        // Both sent: a third tap inside the window sends nothing.
        clock = clock.add(const Duration(seconds: 20));
        await _tapCategory(tester, 'Medical');
        await tester.pumpAndSettle();
        expect(sms.calls, hasLength(2));
        expect(
          find.textContaining(
            'This Flood SOS was already sent to every number',
          ),
          findsOneWidget,
        );
        expect(RescueRequestRepository.instance.requests, hasLength(1));

        // After the window a new SOS goes to both numbers again.
        clock = clock.add(const Duration(seconds: 25));
        await _tapCategory(tester, 'Medical');
        await tester.pumpAndSettle();
        expect(sms.calls, hasLength(3));
        expect(sms.calls[2].recipients, [_first, _second]);
        expect(sms.calls[2].message, contains('Type: Medical'));
        expect(find.byKey(const Key('aran_sos_auto_notice')), findsNothing);
      },
    );

    group('Responsive Layouts', () {
      for (final size in const [
        Size(320, 568),
        Size(360, 800),
        Size(1280, 800),
      ]) {
        testWidgets(
          'results and Other box fit on ${size.width.toInt()} x ${size.height.toInt()}',
          (tester) async {
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1.0;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
            final sms = _FakeSms()
              ..outcome = (recipient, _) => recipient == _second
                  ? SosAutoSmsService.resultFromNative(recipient, 'failed:1')
                  : _sent(recipient);

            await tester.pumpWidget(_screen(sms));
            await tester.pumpAndSettle();
            await _tapCategory(tester, 'Other');
            await tester.pumpAndSettle();
            final send = find.byKey(const Key('aran_sos_other_send_button'));
            await tester.ensureVisible(send);
            await tester.tap(send);
            await tester.pumpAndSettle();

            expect(tester.takeException(), isNull);
            expect(sms.calls, hasLength(1));
          },
        );
      }
    });
  });

  group('SOS header and badge', () {
    double scaleOf(WidgetTester tester) => tester
        .widget<Transform>(
          find
              .descendant(
                of: find.byKey(const Key('aran_sos_badge')),
                matching: find.byType(Transform),
              )
              .first,
        )
        .transform
        .getMaxScaleOnAxis();

    testWidgets('back button and RescueLink LK share one centred row', (
      tester,
    ) async {
      await tester.pumpWidget(_screen(_FakeSms()));
      await tester.pumpAndSettle();

      final back = tester.getCenter(
        find.byKey(const Key('aran_sos_back_button')),
      );
      final brand = tester.getCenter(
        find.textContaining('RescueLink LK', findRichText: true),
      );
      expect((back.dy - brand.dy).abs(), lessThan(2));
      expect(brand.dx, greaterThan(back.dx));
      final badge = tester.getRect(find.byKey(const Key('aran_sos_badge')));
      expect(badge.width, 150);
      expect(find.text('SOS'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the SOS badge pulses when animation is on', (tester) async {
      await tester.pumpWidget(_screen(_FakeSms(), animateSosBadge: true));
      await tester.pump();
      final start = scaleOf(tester);
      await tester.pump(const Duration(milliseconds: 270));
      expect(scaleOf(tester), greaterThan(start));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('reduce motion keeps the SOS badge still', (tester) async {
      await tester.pumpWidget(
        _screen(_FakeSms(), animateSosBadge: true, reduceMotion: true),
      );
      await tester.pumpAndSettle();
      expect(tester.hasRunningAnimations, isFalse);
      expect(find.text('SOS'), findsOneWidget);
    });
  });

  group('Location is always included when it can be found', () {
    testWidgets(
      'a live location watch supplies the location without waiting for GPS',
      (tester) async {
        final sms = _FakeSms();
        final watch = StreamController<Position>();
        addTearDown(watch.close);
        await tester.pumpWidget(
          _screen(
            sms,
            getCurrentPosition: () => Completer<Position>().future,
            watchPosition: () => watch.stream,
          ),
        );
        await tester.pump();
        watch.add(_position(9.684232, 80.020237));
        await tester.pumpAndSettle();

        await _tapCategory(tester, 'Flood');
        await tester.pumpAndSettle();

        expect(sms.calls, hasLength(1));
        expect(
          sms.calls.single.message,
          contains('Location: https://maps.google.com/?q=9.684232,80.020237'),
        );
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    testWidgets(
      'no location yet: the SOS goes now and a location SMS follows',
      (tester) async {
        final sms = _FakeSms();
        var reads = 0;
        await tester.pumpWidget(
          _screen(
            sms,
            getCurrentPosition: () async {
              reads++;
              if (reads <= 2) throw StateError('no GPS fix yet');
              return _position(9.684232, 80.020237);
            },
          ),
        );
        await tester.pumpAndSettle();

        await _tapCategory(tester, 'Medical');
        await tester.pumpAndSettle();

        expect(sms.calls, hasLength(2));
        final first = sms.calls.first.message;
        expect(
          first,
          contains('Location: being found - a location SMS will follow.'),
        );
        expect(first, isNot(contains('UNAVAILABLE')));
        final update = sms.calls.last;
        expect(update.recipients, [_first, _second]);
        expect(update.message, startsWith('ARAN SOS - LOCATION UPDATE'));
        expect(update.message, contains('Type: Medical'));
        expect(
          update.message,
          contains('Location: https://maps.google.com/?q=9.684232,80.020237'),
        );
        expect(update.message, contains('Accuracy: about 6 m'));
        expect(find.textContaining('Location SMS sent at'), findsOneWidget);
        expect(find.textContaining('Location: GPS 9.68423'), findsOneWidget);
      },
    );

    testWidgets('gives up honestly once the follow-up limit has passed', (
      tester,
    ) async {
      final sms = _FakeSms();
      var clock = DateTime(2026, 12, 14, 4);
      await tester.pumpWidget(
        _screen(
          sms,
          now: () => clock,
          locationFollowUpLimit: const Duration(seconds: 12),
          getCurrentPosition: () async => throw StateError('no GPS fix'),
        ),
      );
      await tester.pumpAndSettle();

      await _tapCategory(tester, 'Fire');
      await tester.pumpAndSettle();
      expect(sms.calls, hasLength(1));
      expect(sms.calls.single.message, contains('Location: being found'));
      expect(
        find.textContaining('Still looking for your location'),
        findsOneWidget,
      );

      clock = clock.add(const Duration(seconds: 15));
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      expect(sms.calls, hasLength(1));
      expect(
        find.textContaining('Your location could not be found'),
        findsOneWidget,
      );
    });
  });
}
