import 'dart:async';

import 'package:flutter/widgets.dart';

import 'package:my_quran/app/services/reading_stats_service.dart';

/// Tracks active reading time while the Quran reader is open.
///
/// A lightweight heartbeat adds fixed slices to [ReadingStatsService] only
/// while the app is in the foreground and the user has interacted recently.
/// This avoids counting time spent in the background or while the device is
/// idle, which keeps the reported reading minutes trustworthy.
class ReadingSessionTracker with WidgetsBindingObserver {
  ReadingSessionTracker._();

  static final ReadingSessionTracker instance = ReadingSessionTracker._();

  /// How often active time is flushed to the stats service.
  static const Duration _tick = Duration(seconds: 15);

  /// Time after the last interaction before the session is considered idle.
  static const Duration _idleTimeout = Duration(seconds: 120);

  Timer? _timer;
  DateTime? _lastActivity;
  bool _attached = false;
  bool _foreground = true;

  bool get isTracking => _attached;

  /// Starts tracking. Safe to call multiple times.
  void attach() {
    if (_attached) return;
    _attached = true;
    _foreground = true;
    _lastActivity = DateTime.now();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(_tick, (_) => _onTick());
  }

  /// Stops tracking and releases resources.
  void detach() {
    if (!_attached) return;
    _attached = false;
    _timer?.cancel();
    _timer = null;
    WidgetsBinding.instance.removeObserver(this);
  }

  /// Marks user interaction (page change, tap, scroll) to keep the session
  /// alive.
  void markActivity() {
    _lastActivity = DateTime.now();
  }

  void _onTick() {
    if (!_attached || !_foreground) return;
    final last = _lastActivity;
    if (last == null) return;
    if (DateTime.now().difference(last) > _idleTimeout) return;
    unawaited(ReadingStatsService.instance.recordSeconds(_tick.inSeconds));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground) _lastActivity = DateTime.now();
  }
}
