import 'package:aran/modules/rescuelink/sos/services/sos_auto_sms_service.dart';
import 'package:aran/modules/rescuelink/sos/widgets/sos_sms_permission_actions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _generic = 'The mobile network rejected the SMS (generic failure). '
    'SMS gateway: the server SMS gateway is not set up';

Future<({List<String> opened, List<int> resends, List<int> asks})> _pump(
  WidgetTester tester,
  List<SosSmsRecipientResult> results,
) async {
  final opened = <String>[];
  final resends = <int>[];
  final asks = <int>[];
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: SosSmsPermissionActions(
        results: results,
        message: 'ARAN SOS',
        onResend: () async => resends.add(1),
        requestPermission: () async {
          asks.add(1);
          return true;
        },
        openSmsApp: (recipients, message) async {
          opened.addAll(recipients);
          return true;
        },
      ),
    ),
  ));
  return (opened: opened, resends: resends, asks: asks);
}

void main() {
  testWidgets('network failure: Resend SMS without a permission prompt, and Open SMS app',
      (tester) async {
    final results = [
      const SosSmsRecipientResult.failed('0741602266', _generic),
      const SosSmsRecipientResult.failed('0764780489', _generic),
    ];
    expect(SosSmsPermissionActions.isNeeded(results), isTrue);
    final calls = await _pump(tester, results);

    expect(find.text('Resend SMS'), findsOneWidget);
    expect(find.text('Allow SMS & resend'), findsNothing);
    expect(find.textContaining('could not send the SMS'), findsOneWidget);

    await tester.tap(find.byKey(const Key('sos_sms_allow_resend_button')));
    await tester.pumpAndSettle();
    expect(calls.resends, [1]);
    expect(calls.asks, isEmpty);

    await tester.tap(find.byKey(const Key('sos_sms_open_app_button')));
    await tester.pumpAndSettle();
    expect(calls.opened, ['0741602266', '0764780489']);
  });

  testWidgets('permission failure keeps "Allow SMS & resend"', (tester) async {
    final calls = await _pump(tester, [
      const SosSmsRecipientResult.failed('0741602266', 'SMS permission was denied'),
    ]);
    expect(find.text('Allow SMS & resend'), findsOneWidget);
    await tester.tap(find.byKey(const Key('sos_sms_allow_resend_button')));
    await tester.pumpAndSettle();
    expect(calls.asks, [1]);
    expect(calls.resends, [1]);
  });

  test('timed-out or sent numbers alone do not show the actions', () {
    expect(
      SosSmsPermissionActions.isNeeded(const [
        SosSmsRecipientResult(
            recipient: '0741602266', state: SosSmsRecipientState.notConfirmed),
        SosSmsRecipientResult(
            recipient: '0764780489', state: SosSmsRecipientState.sent),
      ]),
      isFalse,
    );
  });
}
