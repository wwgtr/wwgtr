import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// A supported city for prayer-time calculation.
@immutable
class PrayerCity {
  const PrayerCity({
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.timezone,
  });

  final String name;
  final double latitude;
  final double longitude;

  /// Fixed UTC offset in hours (e.g. 3 for Iraq, 3.5 for Iran).
  final double timezone;
}

/// Preset cities focused on the Arab world and the holy sites.
const List<PrayerCity> prayerCities = [
  PrayerCity(
    name: 'النجف الأشرف',
    latitude: 31.9884,
    longitude: 44.3153,
    timezone: 3,
  ),
  PrayerCity(
    name: 'كربلاء المقدسة',
    latitude: 32.616,
    longitude: 44.0249,
    timezone: 3,
  ),
  PrayerCity(name: 'بغداد', latitude: 33.3152, longitude: 44.3661, timezone: 3),
  PrayerCity(
    name: 'البصرة',
    latitude: 30.5081,
    longitude: 47.7835,
    timezone: 3,
  ),
  PrayerCity(
    name: 'قم المقدسة',
    latitude: 34.6416,
    longitude: 50.8746,
    timezone: 3.5,
  ),
  PrayerCity(
    name: 'مشهد المقدسة',
    latitude: 36.2605,
    longitude: 59.6168,
    timezone: 3.5,
  ),
  PrayerCity(name: 'بيروت', latitude: 33.8938, longitude: 35.5018, timezone: 3),
  PrayerCity(name: 'دمشق', latitude: 33.5138, longitude: 36.2765, timezone: 3),
  PrayerCity(name: 'صنعاء', latitude: 15.3694, longitude: 44.191, timezone: 3),
  PrayerCity(
    name: 'المنامة',
    latitude: 26.2285,
    longitude: 50.586,
    timezone: 3,
  ),
  PrayerCity(
    name: 'القطيف',
    latitude: 26.5196,
    longitude: 50.0115,
    timezone: 3,
  ),
  PrayerCity(
    name: 'الكويت',
    latitude: 29.3759,
    longitude: 47.9774,
    timezone: 3,
  ),
  PrayerCity(name: 'مسقط', latitude: 23.588, longitude: 58.3829, timezone: 4),
];

/// A calculation convention.
@immutable
class PrayerMethod {
  const PrayerMethod({
    required this.name,
    required this.label,
    required this.fajrAngle,
    required this.isha,
    required this.maghrib,
    required this.midnight,
  });

  final String name;
  final String label;
  final double fajrAngle;

  /// Either an angle in degrees or a minute string such as "90 min".
  final Object isha;
  final Object maghrib;
  final String midnight;
}

const List<PrayerMethod> prayerMethods = [
  PrayerMethod(
    name: 'Jafari',
    label: 'الجعفري (معهد لوفا، قم)',
    fajrAngle: 16,
    isha: 14,
    maghrib: 4,
    midnight: 'Jafari',
  ),
  PrayerMethod(
    name: 'Tehran',
    label: 'معهد الجيوفيزياء، طهران',
    fajrAngle: 17.7,
    isha: 14,
    maghrib: 4.5,
    midnight: 'Jafari',
  ),
  PrayerMethod(
    name: 'MWL',
    label: 'رابطة العالم الإسلامي',
    fajrAngle: 18,
    isha: 17,
    maghrib: '0 min',
    midnight: 'Standard',
  ),
  PrayerMethod(
    name: 'Karachi',
    label: 'جامعة العلوم الإسلامية، كراتشي',
    fajrAngle: 18,
    isha: 18,
    maghrib: '0 min',
    midnight: 'Standard',
  ),
  PrayerMethod(
    name: 'Egypt',
    label: 'الهيئة المصرية العامة للمساحة',
    fajrAngle: 19.5,
    isha: 17.5,
    maghrib: '0 min',
    midnight: 'Standard',
  ),
  PrayerMethod(
    name: 'Makkah',
    label: 'جامعة أم القرى، مكة المكرمة',
    fajrAngle: 18.5,
    isha: '90 min',
    maghrib: '0 min',
    midnight: 'Standard',
  ),
  PrayerMethod(
    name: 'ISNA',
    label: 'الجمعية الإسلامية لأمريكا الشمالية',
    fajrAngle: 15,
    isha: 15,
    maghrib: '0 min',
    midnight: 'Standard',
  ),
];

/// Keys of the returned times in display order.
const List<String> prayerKeys = [
  'imsak',
  'fajr',
  'sunrise',
  'dhuhr',
  'asr',
  'sunset',
  'maghrib',
  'isha',
  'midnight',
];

/// Obigatory prayers used to pick the "next prayer".
const List<String> mainPrayerKeys = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];

const Map<String, String> prayerLabels = {
  'imsak': 'الإمساك',
  'fajr': 'الفجر',
  'sunrise': 'الشروق',
  'dhuhr': 'الظهر',
  'asr': 'العصر',
  'sunset': 'الغروب',
  'maghrib': 'المغرب',
  'isha': 'العشاء',
  'midnight': 'منتصف الليل',
};

/// The computed prayer times for a given day and city.
@immutable
class PrayerTimesResult {
  const PrayerTimesResult({
    required this.date,
    required this.city,
    required this.methodLabel,
    required this.times,
    required this.source,
  });

  final DateTime date;
  final PrayerCity city;
  final String methodLabel;
  final Map<String, DateTime> times;

  /// 'local' or 'api'.
  final String source;

  /// The next obligatory prayer after [now] (rolls to fajr tomorrow).
  MapEntry<String, DateTime>? nextPrayer(DateTime now) {
    for (final key in mainPrayerKeys) {
      final time = times[key];
      if (time != null && time.isAfter(now)) {
        return MapEntry(key, time);
      }
    }
    final fajr = times['fajr'];
    if (fajr == null) return null;
    return MapEntry('fajr', fajr.add(const Duration(days: 1)));
  }
}

/// Offline Jaafari prayer-time engine compatible with the hmomen web client,
/// plus an optional attempt to read the documented public JSON endpoint.
class PrayerTimesService {
  factory PrayerTimesService() => _instance;
  PrayerTimesService._internal();
  static final PrayerTimesService _instance = PrayerTimesService._internal();

  static const String _cityKey = 'prayer_city_index';
  static const String _methodKey = 'prayer_method_index';
  static const String _customLatKey = 'prayer_custom_lat';
  static const String _customLngKey = 'prayer_custom_lng';
  static const String _customNameKey = 'prayer_custom_name';
  static const String _apiBase = 'https://hq.alkafeel.net/Api/init/init.php';

  // ── Persisted selection ──

  Future<int> loadCityIndex() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getInt(_cityKey) ?? 0;
    return value.clamp(0, prayerCities.length - 1);
  }

  Future<void> saveCityIndex(int index) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_cityKey, index);
  }

  Future<int> loadMethodIndex() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getInt(_methodKey) ?? 0;
    return value.clamp(0, prayerMethods.length - 1);
  }

  Future<void> saveMethodIndex(int index) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_methodKey, index);
  }

  // ── Custom (device) location ──

  Future<void> saveCustomLocation(
    double latitude,
    double longitude, {
    String? name,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_customLatKey, latitude);
    await prefs.setDouble(_customLngKey, longitude);
    if (name != null && name.trim().isNotEmpty) {
      await prefs.setString(_customNameKey, name.trim());
    } else {
      await prefs.remove(_customNameKey);
    }
  }

  Future<void> clearCustomLocation() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_customLatKey);
    await prefs.remove(_customLngKey);
    await prefs.remove(_customNameKey);
  }

  /// Returns the saved device location as a [PrayerCity], if any.
  Future<PrayerCity?> loadCustomLocation() async {
    final prefs = await SharedPreferences.getInstance();
    final latitude = prefs.getDouble(_customLatKey);
    final longitude = prefs.getDouble(_customLngKey);
    if (latitude == null || longitude == null) return null;

    final storedName = prefs.getString(_customNameKey)?.trim();
    final name = (storedName != null && storedName.isNotEmpty)
        ? storedName
        : 'موقعي الحالي';
    final offset =
        DateTime.now().timeZoneOffset.inMinutes / Duration.minutesPerHour;
    return PrayerCity(
      name: name,
      latitude: latitude,
      longitude: longitude,
      timezone: offset,
    );
  }

  // ── Calculation ──

  PrayerTimesResult calculate({
    required DateTime date,
    required PrayerCity city,
    PrayerMethod method = _defaultMethod,
  }) {
    const imsakSetting = '10 min';
    const dhuhrSetting = '0 min';
    const highLats = 'NightMiddle';

    final latitude = city.latitude;
    final longitude = city.longitude;
    final timezone = city.timezone;

    final jDate =
        _julianDate(date.year, date.month, date.day) - longitude / (15 * 24);

    _SunPosition sunPosition(double julian) {
      final d = julian - 2451545.0;
      final g = _fixAngle(357.529 + 0.98560028 * d);
      final q = _fixAngle(280.459 + 0.98564736 * d);
      final l = _fixAngle(q + 1.915 * _sin(g) + 0.02 * _sin(2 * g));
      final e = 23.439 - 0.00000036 * d;
      final rightAscension = _arctan2(_cos(e) * _sin(l), _cos(l)) / 15;
      return _SunPosition(
        declination: _arcsin(_sin(e) * _sin(l)),
        equation: q / 15 - _fixHour(rightAscension),
      );
    }

    double midDay(double time) =>
        _fixHour(12 - sunPosition(jDate + time).equation);

    double sunAngleTime(double angle, double time, {bool ccw = false}) {
      final declination = sunPosition(jDate + time).declination;
      final noon = midDay(time);
      final hours =
          (1 / 15) *
          _arccos(
            (-_sin(angle) - _sin(declination) * _sin(latitude)) /
                (_cos(declination) * _cos(latitude)),
          );
      return noon + (ccw ? -hours : hours);
    }

    double asrTime(double factor, double time) {
      final declination = sunPosition(jDate + time).declination;
      final angle = -_arccot(factor + _tan((latitude - declination).abs()));
      return sunAngleTime(angle, time);
    }

    Map<String, double> compute(Map<String, double> times) {
      const riseSetAngle = 0.833;
      final t = times.map((key, value) => MapEntry(key, value / 24));
      return {
        'imsak': sunAngleTime(_evaluate(imsakSetting), t['imsak']!, ccw: true),
        'fajr': sunAngleTime(method.fajrAngle, t['fajr']!, ccw: true),
        'sunrise': sunAngleTime(riseSetAngle, t['sunrise']!, ccw: true),
        'dhuhr': midDay(t['dhuhr']!),
        'asr': asrTime(1, t['asr']!),
        'sunset': sunAngleTime(riseSetAngle, t['sunset']!),
        'maghrib': sunAngleTime(_evaluate(method.maghrib), t['maghrib']!),
        'isha': sunAngleTime(_evaluate(method.isha), t['isha']!),
      };
    }

    double nightPortion(double angle, double night) {
      if (highLats == 'AngleBased') return (angle / 60) * night;
      if (highLats == 'OneSeventh') return night / 7;
      return night / 2;
    }

    double adjust(
      double time,
      double base,
      double angle,
      double night, {
      bool ccw = false,
    }) {
      final portion = nightPortion(angle, night);
      final difference = ccw ? _timeDiff(time, base) : _timeDiff(base, time);
      if (!time.isFinite || difference > portion) {
        return base + (ccw ? -portion : portion);
      }
      return time;
    }

    Map<String, double> adjustHighLatitudes(Map<String, double> times) {
      final night = _timeDiff(times['sunset']!, times['sunrise']!);
      return {
        ...times,
        'imsak': adjust(
          times['imsak']!,
          times['sunrise']!,
          _evaluate(imsakSetting),
          night,
          ccw: true,
        ),
        'fajr': adjust(
          times['fajr']!,
          times['sunrise']!,
          method.fajrAngle,
          night,
          ccw: true,
        ),
        'isha': adjust(
          times['isha']!,
          times['sunset']!,
          _evaluate(method.isha),
          night,
        ),
        'maghrib': adjust(
          times['maghrib']!,
          times['sunset']!,
          _evaluate(method.maghrib),
          night,
        ),
      };
    }

    var times = <String, double>{
      'imsak': 5,
      'fajr': 5,
      'sunrise': 6,
      'dhuhr': 12,
      'asr': 13,
      'sunset': 18,
      'maghrib': 18,
      'isha': 18,
    };
    times = compute(times);
    times = times.map(
      (key, value) => MapEntry(key, value + timezone - longitude / 15),
    );
    times = adjustHighLatitudes(times);

    if (_isMinutes(imsakSetting)) {
      times['imsak'] = times['fajr']! - _evaluate(imsakSetting) / 60;
    }
    if (_isMinutes(method.maghrib)) {
      times['maghrib'] = times['sunset']! + _evaluate(method.maghrib) / 60;
    }
    if (_isMinutes(method.isha)) {
      times['isha'] = times['maghrib']! + _evaluate(method.isha) / 60;
    }
    times['dhuhr'] = times['dhuhr']! + _evaluate(dhuhrSetting) / 60;
    times['midnight'] = method.midnight == 'Jafari'
        ? times['sunset']! + _timeDiff(times['sunset']!, times['fajr']!) / 2
        : times['sunset']! + _timeDiff(times['sunset']!, times['sunrise']!) / 2;

    return PrayerTimesResult(
      date: date,
      city: city,
      methodLabel: method.label,
      times: {
        for (final entry in times.entries)
          entry.key: _toDateTime(date, entry.value, timezone),
      },
      source: 'local',
    );
  }

  /// Tries the documented public JSON endpoint; returns null on any failure.
  Future<PrayerTimesResult?> fetchDocumented({
    required DateTime date,
    required PrayerCity city,
    PrayerMethod method = _defaultMethod,
  }) async {
    final uri = Uri.parse(_apiBase).replace(
      queryParameters: {
        'v': 'jsonPrayerTimes',
        'timezone': city.timezone.toString(),
        'long': city.longitude.toString(),
        'lati': city.latitude.toString(),
      },
    );

    try {
      final response = await http.get(uri).timeout(const Duration(seconds: 6));
      if (response.statusCode != 200) return null;
      final body = response.body.trim();
      if (body.isEmpty) return null;

      final data = jsonDecode(body);
      if (data is! Map<String, dynamic>) return null;

      final times = <String, DateTime>{};
      const mapping = {
        'fajr': 'fajir',
        'sunrise': 'sunrise',
        'dhuhr': 'doher',
        'sunset': 'sunset',
        'maghrib': 'maghrib',
      };
      for (final entry in mapping.entries) {
        final raw = data[entry.value];
        if (raw is! String || raw.trim().isEmpty) return null;
        final parsed = _parseApiTime(raw, date, city.timezone);
        if (parsed == null) return null;
        times[entry.key] = parsed;
      }

      return PrayerTimesResult(
        date: date,
        city: city,
        methodLabel: method.label,
        times: times,
        source: 'api',
      );
    } catch (_) {
      return null;
    }
  }

  DateTime? _parseApiTime(
    String value,
    DateTime date,
    double cityTimezoneOffsetHours,
  ) {
    final match = RegExp(
      r'(\d{1,2}):(\d{2})\s*(am|pm)?',
      caseSensitive: false,
    ).firstMatch(value);
    if (match == null) return null;
    var hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final meridiem = match.group(3)?.toLowerCase();
    if (meridiem == 'pm' && hour < 12) hour += 12;
    if (meridiem == 'am' && hour == 12) hour = 0;
    return _cityWallClockToLocal(date, hour, minute, cityTimezoneOffsetHours);
  }

  // ── Math helpers (port of the PrayTimes-style engine) ──

  /// Converts an hour/minute pair that is already expressed in the city's
  /// own fixed civil UTC offset into a correct absolute [DateTime].
  ///
  /// The calculation engine (and the remote API) both return wall-clock
  /// values for the *selected city*, via its own `timezone` field — not for
  /// wherever the device itself happens to be set. Building that straight
  /// into `DateTime(date.year, ..., hour, minute)` silently mislabels it as
  /// the device's own local time: the fields print correctly, but anything
  /// that compares the result against `DateTime.now()` (countdown to the
  /// next prayer, scheduling the adhan) is off by exactly the gap between
  /// the device's timezone and the chosen city's — invisible for a device
  /// already set to the same offset as its chosen city (e.g. an Iraqi phone
  /// with an Iraqi city), wrong for any other combination (a different
  /// region, or travel). Going through a true UTC instant and converting
  /// back to the device's local zone keeps the result correct either way.
  static DateTime _cityWallClockToLocal(
    DateTime date,
    int hour,
    int minute,
    double cityTimezoneOffsetHours,
  ) {
    final civilUtc = DateTime.utc(
      date.year,
      date.month,
      date.day,
      hour,
      minute,
    );
    final offset = Duration(minutes: (cityTimezoneOffsetHours * 60).round());
    return civilUtc.subtract(offset).toLocal();
  }

  static const PrayerMethod _defaultMethod = PrayerMethod(
    name: 'Jafari',
    label: 'الجعفري (معهد لوفا، قم)',
    fajrAngle: 16,
    isha: 14,
    maghrib: 4,
    midnight: 'Jafari',
  );

  static double _sin(double degrees) => math.sin(degrees * math.pi / 180);

  static double _cos(double degrees) => math.cos(degrees * math.pi / 180);

  static double _tan(double degrees) => math.tan(degrees * math.pi / 180);

  static double _arcsin(double value) => math.asin(value) * 180 / math.pi;

  static double _arccos(double value) => math.acos(value) * 180 / math.pi;

  static double _arctan2(double y, double x) =>
      math.atan2(y, x) * 180 / math.pi;

  static double _arccot(double value) => math.atan(1 / value) * 180 / math.pi;

  static double _fix(double value, double range) {
    final result = value - range * (value / range).floorToDouble();
    return result < 0 ? result + range : result;
  }

  static double _fixAngle(double value) => _fix(value, 360);

  static double _fixHour(double value) => _fix(value, 24);

  static double _timeDiff(double time1, double time2) =>
      _fix(time2 - time1, 24);

  static double _julianDate(int year, int month, int day) {
    var adjustedYear = year;
    var adjustedMonth = month;
    if (adjustedMonth <= 2) {
      adjustedYear -= 1;
      adjustedMonth += 12;
    }
    final a = (adjustedYear / 100).floorToDouble();
    return (365.25 * (adjustedYear + 4716)).floorToDouble() +
        (30.6001 * (adjustedMonth + 1)).floorToDouble() +
        day +
        (2 - a + (a / 4).floorToDouble()) -
        1524.5;
  }

  static double _evaluate(Object value) {
    if (value is num) return value.toDouble();
    final match = RegExp(r'-?\d+(\.\d+)?').firstMatch(value as String);
    return match == null ? double.nan : double.parse(match.group(0)!);
  }

  static bool _isMinutes(Object value) =>
      value is String && value.contains('min');

  static DateTime _toDateTime(
    DateTime date,
    double hours,
    double cityTimezoneOffsetHours,
  ) {
    final adjusted = _fixHour(hours + 0.5 / 60);
    final hour = adjusted.floor();
    final minute = ((adjusted - hour) * 60).floor();
    return _cityWallClockToLocal(date, hour, minute, cityTimezoneOffsetHours);
  }
}

@immutable
class _SunPosition {
  const _SunPosition({required this.declination, required this.equation});

  final double declination;
  final double equation;
}
