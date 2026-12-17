import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aran/modules/nearfix/bookings/services/live_poller.dart';

void main() {
  testWidgets('polls fast, backs off while unchanged, resets on change', (
    tester,
  ) async {
    var calls = 0;
    Object? value = 'a';
    final poller = LivePoller(
      onTick: () async {
        calls++;
        return value;
      },
      ticksPerStep: 2,
    )..start();

    await tester.pump(); // immediate first read
    expect(calls, 1);
    expect(poller.currentInterval, const Duration(seconds: 3));

    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 3));
    expect(calls, 3); // two unchanged reads
    expect(poller.currentInterval, const Duration(seconds: 6));

    await tester.pump(const Duration(seconds: 6));
    await tester.pump(const Duration(seconds: 6));
    expect(poller.currentInterval, const Duration(seconds: 10));

    value = 'b'; // the other phone changed something
    await tester.pump(const Duration(seconds: 10));
    expect(poller.currentInterval, const Duration(seconds: 3));
    poller.dispose();
  });

  testWidgets('never runs two reads at once', (tester) async {
    var running = 0;
    var maxRunning = 0;
    final poller = LivePoller(
      onTick: () async {
        running++;
        maxRunning = running > maxRunning ? running : maxRunning;
        await Future<void>.delayed(const Duration(seconds: 5)); // slow network
        running--;
        return 'x';
      },
    )..start();

    poller.poke();
    poller.poke();
    await tester.pump(const Duration(seconds: 30));
    expect(maxRunning, 1);
    poller.dispose();
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('a poke during a running read reads again right after it', (
    tester,
  ) async {
    var calls = 0;
    final poller = LivePoller(
      onTick: () async {
        calls++;
        await Future<void>.delayed(const Duration(seconds: 2)); // slow network
        return 'same';
      },
    )..start();
    await tester.pump(const Duration(milliseconds: 100));
    expect(calls, 1);

    // The window is focused again while the first read is still running.
    poller.poke();
    await tester.pump(const Duration(seconds: 2));
    expect(calls, 2); // re-read at once, not after the next interval
    poller.dispose();
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('active booking screens poll every 2 s, never slower than 5 s', (
    tester,
  ) async {
    final poller = LivePoller.activeBooking(onTick: () async => 'same');
    expect(poller.fast, const Duration(seconds: 2));
    expect(poller.slow, const Duration(seconds: 5));
  });

  testWidgets('pauses in the background and reads on resume', (tester) async {
    var calls = 0;
    final poller = LivePoller(
      onTick: () async {
        calls++;
        return calls; // always changes
      },
    )..start();
    await tester.pump();
    expect(calls, 1);

    poller.didChangeAppLifecycleState(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 30));
    expect(calls, 1);

    poller.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.pump();
    expect(calls, 2);
    poller.dispose();
  });

  testWidgets('a failed read keeps polling, more slowly', (tester) async {
    var calls = 0;
    final poller = LivePoller(
      onTick: () async {
        calls++;
        throw StateError('offline');
      },
      ticksPerStep: 1,
    )..start();
    await tester.pump();
    expect(calls, 1);
    // One failure already backs off: no read at 3 s, the next one at 6 s.
    expect(poller.currentInterval, const Duration(seconds: 6));
    await tester.pump(const Duration(seconds: 3));
    expect(calls, 1);
    await tester.pump(const Duration(seconds: 3));
    expect(calls, 2);
    expect(poller.currentInterval, const Duration(seconds: 10));
    poller.dispose();
  });

  testWidgets('skips reads while the screen is covered', (tester) async {
    var calls = 0;
    var visible = true;
    final poller = LivePoller(
      onTick: () async {
        calls++;
        return calls;
      },
      isVisible: () => visible,
    )..start();
    await tester.pump();
    expect(calls, 1);

    visible = false; // another screen pushed on top
    await tester.pump(const Duration(seconds: 30));
    expect(calls, 1);

    visible = true; // back on this screen
    await tester.pump(const Duration(seconds: 3));
    expect(calls, 2);
    poller.dispose();
  });
}
