import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Keeps the Android home-screen "next prayer" widget in sync with the
/// app's own prayer-time calculations.
class HomeWidgetSyncService {
  static const MethodChannel _channel = MethodChannel(
    'com.quran.techcsl/system',
  );
  static const String _labelKey = 'widget_next_prayer_label';
  static const String _timeKey = 'widget_next_prayer_time';

  /// Writes the next prayer's name and formatted time, then asks the native
  /// side to redraw the widget immediately.
  ///
  /// Uses the legacy, synchronous `SharedPreferences` API on purpose, not
  /// `SharedPreferencesAsync`: only the legacy API persists to the native
  /// Android `FlutterSharedPreferences` file that the widget's
  /// `AppWidgetProvider` reads directly under the `flutter.` key prefix --
  /// the newer async API stores through a different (DataStore) backend
  /// that a plain native widget can't read the same way.
  Future<void> update({required String label, required String time}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_labelKey, label);
      await prefs.setString(_timeKey, time);
      await _channel.invokeMethod<void>('refreshNextPrayerWidget');
    } catch (_) {
      // Best-effort only: the widget is a bonus, never allowed to affect
      // the app itself.
    }
  }
}
