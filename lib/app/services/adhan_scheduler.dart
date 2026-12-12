import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:my_quran/app/services/adhan_player_service.dart';
import 'package:my_quran/app/services/adhan_service.dart';
import 'package:my_quran/app/services/prayer_times_service.dart';

/// Plays the adhan at prayer times while the app process is alive, and
/// reschedules itself whenever the app returns to the foreground.
///
/// Notifications (scheduled through `NotificationService`) remain the
/// fallback when the app has been terminated.
class AdhanScheduler {
  factory AdhanScheduler() => _instance;
  AdhanScheduler._internal();
  static final AdhanScheduler _instance = AdhanScheduler._internal();

  final PrayerTimesService _prayerService = PrayerTimesService();
  final AdhanService _adhanService = AdhanService();

  Timer? _timer;
  AppLifecycleListener? _lifecycle;
  bool _started = false;

  Future<void> start() async {
    if (_started) return;
    _started = true;
    _lifecycle = AppLifecycleListener(onResume: () => unawaited(reschedule()));
    await reschedule();
  }

  /// Recomputes the next adhan timer from the current settings and location.
  Future<void> reschedule() async {
    _timer?.cancel();
    _timer = null;

    if (!await _adhanService.enabled()) return;

    final enabled = await _adhanService.enabledPrayers();
    if (enabled.isEmpty) return;

    final cityIndex = await _prayerService.loadCityIndex();
    final methodIndex = await _prayerService.loadMethodIndex();
    final custom = await _prayerService.loadCustomLocation();
    final city = custom ?? prayerCities[cityIndex];
    final method = prayerMethods[methodIndex];

    final now = DateTime.now();
    final times = _prayerService.calculate(
      date: now,
      city: city,
      method: method,
    );

    DateTime? next;
    for (final key in mainPrayerKeys) {
      if (!enabled.contains(key)) continue;
      final time = times.times[key];
      if (time == null || !time.isAfter(now)) continue;
      if (next == null || time.isBefore(next)) next = time;
    }
    if (next == null) return;

    _timer = Timer(next.difference(now), () async {
      final reciter = await _adhanService.selectedReciter();
      if (reciter != null) {
        await AdhanPlayerService().play(reciter, silence: true);
      }
      unawaited(reschedule());
    });
  }

  Future<void> stopPlayback() => AdhanPlayerService().stop();

  void dispose() {
    _timer?.cancel();
    _lifecycle?.dispose();
  }
}
