import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';

/// Adaptive polling for live booking screens.
///
/// The backend has no push channel, so screens poll. To keep cross-device
/// updates quick without loading the backend:
/// - polls every [fast] interval right after the screen opens and after
///   anything changes, then backs off to [medium] and [slow] while nothing
///   changes;
/// - never overlaps two requests (the next tick is scheduled only after the
///   current one finishes);
/// - pauses while the app is in the background and refreshes immediately
///   when it returns.
///
/// [onTick] returns a signature of what it read; an unchanged signature
/// counts towards backing off, a new one resets to [fast].
class LivePoller with WidgetsBindingObserver {
  LivePoller({
    required this.onTick,
    this.isVisible,
    this.fast = const Duration(seconds: 3),
    this.medium = const Duration(seconds: 6),
    this.slow = const Duration(seconds: 10),
    this.ticksPerStep = 20,
  });

  /// For screens where one side waits on the other's step (arrival,
  /// quotation, start, completion, payment). Every 2 s for the first minute
  /// after opening or after a change, then every 3 s, and never slower than
  /// every 5 s while the screen is in front. Each read is one booking's
  /// state only, so the extra load is small.
  LivePoller.activeBooking({required this.onTick, this.isVisible})
    : fast = const Duration(seconds: 2),
      medium = const Duration(seconds: 3),
      slow = const Duration(seconds: 5),
      ticksPerStep = 30;

  final Future<Object?> Function() onTick;

  /// False while the screen is covered by another route: no network read
  /// then, only a cheap re-check every [fast] interval, so the screen
  /// refreshes within [fast] of becoming visible again.
  final bool Function()? isVisible;
  final Duration fast;
  final Duration medium;
  final Duration slow;

  /// Unchanged ticks before stepping down to the next slower interval.
  final int ticksPerStep;

  Timer? _timer;
  bool _inFlight = false;
  /// A poke that arrived while a read was running: the screen asked for
  /// fresh data, so read again as soon as the running read ends instead of
  /// dropping it (the running read may have started before the change).
  bool _pokeQueued = false;
  bool _paused = false;
  bool _disposed = false;
  bool _hasSignature = false;
  Object? _lastSignature;
  int _unchanged = 0;

  Duration get currentInterval => _unchanged < ticksPerStep
      ? fast
      : (_unchanged < ticksPerStep * 2 ? medium : slow);

  /// Starts polling; reads immediately unless [immediate] is false.
  void start({bool immediate = true}) {
    WidgetsBinding.instance.addObserver(this);
    if (immediate) {
      // The opening read skips the visibility check: the screen is being
      // shown, and route lookups are not allowed during initState.
      _tick(checkVisible: false);
    } else {
      _schedule();
    }
  }

  /// Reads now and returns to the fast interval, e.g. after a user action.
  void poke() {
    _unchanged = 0;
    if (_inFlight) {
      _pokeQueued = true;
      return;
    }
    _timer?.cancel();
    _tick();
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_disposed) return;
    if (state == AppLifecycleState.resumed) {
      // Also fires on web when the window is focused or uncovered again:
      // a throttled background window catches up at once.
      _paused = false;
      poke();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached ||
        // In a browser "hidden" also means the window is merely covered by
        // another window (customer and provider side by side). Polling goes
        // on there so the page is already current when it is looked at;
        // on a phone hidden is the step into the background.
        (state == AppLifecycleState.hidden && !kIsWeb)) {
      _paused = true;
      _timer?.cancel();
    }
  }

  Future<void> _tick({bool checkVisible = true}) async {
    if (_disposed || _paused || _inFlight) return;
    final visible = isVisible;
    if (checkVisible && visible != null && !visible()) {
      _timer?.cancel();
      _timer = Timer(fast, _tick);
      return;
    }
    _inFlight = true;
    try {
      final signature = await onTick();
      if (_hasSignature && signature == _lastSignature) {
        _unchanged++;
      } else {
        _unchanged = 0;
        _lastSignature = signature;
        _hasSignature = true;
      }
    } catch (_) {
      // Offline or a failed read: keep the last state and back off.
      _unchanged++;
    } finally {
      _inFlight = false;
      if (_pokeQueued && !_disposed && !_paused) {
        _pokeQueued = false;
        _unchanged = 0;
        _timer?.cancel();
        _tick();
      } else {
        _schedule();
      }
    }
  }

  void _schedule() {
    _timer?.cancel();
    if (_disposed || _paused) return;
    _timer = Timer(currentInterval, _tick);
  }
}
