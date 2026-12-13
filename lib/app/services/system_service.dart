import 'package:flutter/services.dart';

/// Bridges the native helpers used to keep notifications and the adhan working
/// while the app is in the background.
class SystemService {
  const SystemService();

  static const MethodChannel _channel = MethodChannel(
    'com.quran.techcsl/system',
  );

  /// Whether the app is already exempt from battery optimizations.
  Future<bool> isIgnoringBatteryOptimizations() async {
    try {
      return await _channel.invokeMethod<bool>(
            'isIgnoringBatteryOptimizations',
          ) ??
          true;
    } catch (_) {
      return true;
    }
  }

  /// Asks the system to show the battery optimization exemption dialog.
  Future<bool> requestIgnoreBatteryOptimizations() async {
    try {
      return await _channel.invokeMethod<bool>(
            'requestIgnoreBatteryOptimizations',
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<void> openAppSettings() async {
    try {
      await _channel.invokeMethod<bool>('openAppSettings');
    } catch (_) {}
  }

  Future<void> openNotificationSettings() async {
    try {
      await _channel.invokeMethod<bool>('openNotificationSettings');
    } catch (_) {}
  }

  Future<void> openAutoStartSettings() async {
    try {
      await _channel.invokeMethod<bool>('openAutoStartSettings');
    } catch (_) {}
  }

  /// Whether the app may toggle system "Do Not Disturb".
  Future<bool> isDndAccessGranted() async {
    try {
      return await _channel.invokeMethod<bool>('isDndAccessGranted') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Opens the system screen where the user grants "Do Not Disturb" access.
  Future<void> openDndAccessSettings() async {
    try {
      await _channel.invokeMethod<bool>('openDndAccessSettings');
    } catch (_) {}
  }

  /// Silences notifications and calls for the duration of the adhan.
  Future<bool> enableAdhanDnd() async {
    try {
      return await _channel.invokeMethod<bool>('enableAdhanDnd') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Restores notifications and the ringer after the adhan.
  Future<bool> disableAdhanDnd() async {
    try {
      return await _channel.invokeMethod<bool>('disableAdhanDnd') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Whether the app identified by [package] is installed on the device.
  Future<bool> isAppInstalled(String package) async {
    try {
      return await _channel.invokeMethod<bool>('isAppInstalled', {
            'package': package,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  /// Shares [text] straight into [package]'s own share target, skipping the
  /// system chooser. Returns false when that app isn't installed.
  Future<bool> shareTextToApp(String text, String package) async {
    try {
      return await _channel.invokeMethod<bool>('shareTextToApp', {
            'text': text,
            'package': package,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  /// Arms native alarms that silence the phone at each clock time in [times]
  /// (local time, only hour/minute are used) for [durationMinutes], so the
  /// adhan is silenced for the whole phone even if the app is fully closed
  /// when the prayer notification fires. Replaces any previously scheduled
  /// times.
  Future<void> scheduleAdhanDnd(
    List<DateTime> times, {
    int durationMinutes = 3,
  }) async {
    try {
      await _channel.invokeMethod<bool>('scheduleAdhanDnd', {
        'minutesOfDay': [
          for (final time in times) time.hour * 60 + time.minute,
        ],
        'durationMinutes': durationMinutes,
      });
    } catch (_) {}
  }

  /// Cancels every alarm armed by [scheduleAdhanDnd].
  Future<void> cancelAdhanDnd() async {
    try {
      await _channel.invokeMethod<bool>('cancelAdhanDnd');
    } catch (_) {}
  }
}
