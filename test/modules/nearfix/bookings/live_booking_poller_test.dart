import 'dart:async';

import 'package:aran/modules/nearfix/bookings/repositories/live_booking_poller.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('booking screens re-read the backend every 3 seconds', () {
    expect(liveBookingPollInterval, const Duration(seconds: 3));
  });

  testWidgets('refreshes at once, then on every tick, until stopped', (
    tester,
  ) async {
    var calls = 0;
    final poller = LiveBookingPoller(() async => calls++);
    poller.start();
    expect(calls, 1);
    await tester.pump(liveBookingPollInterval);
    expect(calls, 2);
    await tester.pump(liveBookingPollInterval);
    expect(calls, 3);
    poller.stop();
    await tester.pump(liveBookingPollInterval * 3);
    expect(calls, 3);
  });

  testWidgets('a slow refresh is never overlapped by the next tick', (
    tester,
  ) async {
    var calls = 0;
    final pending = Completer<void>();
    final poller = LiveBookingPoller(() {
      calls++;
      return pending.future;
    });
    poller.start();
    await tester.pump(liveBookingPollInterval * 3);
    expect(calls, 1);
    pending.complete();
    await tester.pump(liveBookingPollInterval);
    expect(calls, 2);
    poller.stop();
  });

  testWidgets('refreshes as soon as the app returns to the foreground', (
    tester,
  ) async {
    var calls = 0;
    final poller = LiveBookingPoller(() async => calls++);
    poller.start();
    await tester.pump();
    expect(calls, 1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(calls, 2);
    poller.stop();
  });
}
