import 'dart:async';

import 'package:flutter/widgets.dart';

/// How often an open booking screen re-reads the backend, so a customer sees
/// the provider's step (and the provider the customer's) within seconds.
const Duration liveBookingPollInterval = Duration(seconds: 3);

/// Re-runs [refresh] every [interval] while a booking screen is open, and at
/// once when the app returns to the foreground. A run never overlaps the
/// previous one: a tick that arrives while one is still running is skipped.
class LiveBookingPoller with WidgetsBindingObserver {
  LiveBookingPoller(
    this._refresh, {
    this.interval = liveBookingPollInterval,
  });

  final Future<void> Function() _refresh;
  final Duration interval;
  Timer? _timer;
  bool _running = false;
  bool _started = false;

  /// Refreshes now and then every [interval].
  void start() {
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(interval, (_) => refreshNow());
    refreshNow();
  }

  Future<void> refreshNow() async {
    if (_running || !_started) return;
    _running = true;
    try {
      await _refresh();
    } catch (_) {
      // Offline or signed out: the screen keeps its last known state.
    } finally {
      _running = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refreshNow();
  }

  void stop() {
    if (!_started) return;
    _started = false;
    _timer?.cancel();
    _timer = null;
    WidgetsBinding.instance.removeObserver(this);
  }
}
