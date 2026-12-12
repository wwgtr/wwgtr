import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:my_quran/app/models/hijri.dart';
import 'package:my_quran/app/services/hijri_engine.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Which source is used to determine the hijri date.
enum HijriSource {
  /// The exact Najaf (Sistani office) 1448 AH table shipped with the app.
  najaf,

  /// Arithmetic (calculated) conversion, valid for any year.
  calculated,
}

@immutable
class HijriPreference {
  const HijriPreference({required this.source, required this.offsetDays});

  final HijriSource source;

  /// Manual adjustment in days (positive shifts the date forward).
  final int offsetDays;

  HijriPreference copyWith({HijriSource? source, int? offsetDays}) =>
      HijriPreference(
        source: source ?? this.source,
        offsetDays: offsetDays ?? this.offsetDays,
      );
}

/// A fully resolved hijri date ready for display.
@immutable
class ResolvedHijri {
  const ResolvedHijri({
    required this.year,
    required this.month,
    required this.day,
    required this.monthName,
    required this.weekdayName,
    required this.events,
    required this.fromAsset,
  });

  final int year;
  final int month;
  final int day;
  final String monthName;
  final String weekdayName;
  final List<String> events;
  final bool fromAsset;

  bool get hasEvents => events.isNotEmpty;

  String get formatted => '$day $monthName $year هـ';
}

/// A single day cell used by the month grid.
@immutable
class HijriDayCell {
  const HijriDayCell({
    required this.hijriDay,
    required this.gregorian,
    required this.events,
  });

  final int hijriDay;
  final DateTime gregorian;
  final List<String> events;

  bool get hasEvents => events.isNotEmpty;
}

/// Loads the shipped Najaf table, resolves dates from either source and keeps
/// the user's source/offset preference.
class HijriCalendarService {
  factory HijriCalendarService() => _instance;
  HijriCalendarService._internal();
  static final HijriCalendarService _instance =
      HijriCalendarService._internal();

  static const String assetPath = 'assets/data/hijri_1448.json';
  static const String _sourceKey = 'hijri_source';
  static const String _offsetKey = 'hijri_offset_days';

  HijriCalendar? _cache;
  Map<String, HijriDateInfo>? _index;

  /// Occasions keyed by `month * 100 + day`, derived from the shipped table so
  /// they recur on the same hijri date every year.
  Map<int, List<String>>? _recurringEvents;

  /// Markers that identify an astronomical note rather than a religious
  /// occasion. Such notes are tied to a specific year and must not recur.
  static const List<String> _astronomicalMarkers = [
    'برج',
    'بروج',
    'القمر',
    'الشمس',
    'الهلال',
    'هلال',
    'فلك',
    'كوكب',
    'نجم',
    'نجوم',
    'الساعة',
    'دقائق',
    'ساعات',
    'زوال',
    'اقتران',
    'تربيع',
    'محاق',
    'الأوج',
    'الحضيض',
  ];

  /// Whether [event] is a recurring religious occasion (not an astronomical
  /// note).
  static bool isOccasion(String event) =>
      !_astronomicalMarkers.any(event.contains);

  Future<HijriCalendar> load() async {
    final cached = _cache;
    if (cached != null) return cached;

    final raw = await rootBundle.loadString(assetPath);
    final calendar = HijriCalendar.fromJson(
      jsonDecode(raw) as Map<String, dynamic>,
    );
    _cache = calendar;
    _buildIndex(calendar);
    _buildRecurringEvents(calendar);
    return calendar;
  }

  void _buildIndex(HijriCalendar calendar) {
    final index = <String, HijriDateInfo>{};
    for (final month in calendar.months) {
      for (final day in month.days) {
        index[day.isoDate] = HijriDateInfo(month: month, day: day);
      }
    }
    _index = index;
  }

  void _buildRecurringEvents(HijriCalendar calendar) {
    final recurring = <int, List<String>>{};
    for (final month in calendar.months) {
      for (final day in month.days) {
        final occasions = day.events.where(isOccasion).toList();
        if (occasions.isEmpty) continue;
        recurring[month.monthOrder * 100 + day.hijriDay] = occasions;
      }
    }
    _recurringEvents = recurring;
  }

  List<String> _occasionsFor(int month, int day) =>
      _recurringEvents?[month * 100 + day] ?? const [];

  /// Merges the table's events with the recurring occasions for the same hijri
  /// date, de-duplicating so the 1448 table never lists them twice.
  List<String> _mergeEvents(List<String> tableEvents, int month, int day) {
    final recurring = _occasionsFor(month, day);
    if (recurring.isEmpty) return tableEvents;
    final merged = <String>[...tableEvents];
    for (final event in recurring) {
      if (!merged.contains(event)) merged.add(event);
    }
    return merged;
  }

  Future<HijriCalendar?> maybeCalendar() async {
    if (_cache != null) return _cache;
    try {
      return await load();
    } catch (_) {
      return null;
    }
  }

  HijriDateInfo? _lookup(DateTime date) =>
      _index?[HijriCalendar.formatIso(date)];

  // ── Preferences ──

  Future<HijriPreference> loadPreference() async {
    final prefs = await SharedPreferences.getInstance();
    final sourceName = prefs.getString(_sourceKey);
    final source = sourceName == HijriSource.calculated.name
        ? HijriSource.calculated
        : HijriSource.najaf;
    return HijriPreference(
      source: source,
      offsetDays: prefs.getInt(_offsetKey) ?? 0,
    );
  }

  Future<void> savePreference(HijriPreference preference) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sourceKey, preference.source.name);
    await prefs.setInt(_offsetKey, preference.offsetDays);
  }

  // ── Resolution ──

  Future<ResolvedHijri> resolve(
    DateTime date, {
    HijriPreference? preference,
  }) async {
    final pref = preference ?? await loadPreference();
    await maybeCalendar();
    final effective = date.add(Duration(days: pref.offsetDays));
    final info = _lookup(effective);
    final weekday = hijriWeekdayName(date.weekday);

    if (pref.source == HijriSource.najaf && info != null) {
      return ResolvedHijri(
        year: info.month.yearHijri,
        month: info.month.monthOrder,
        day: info.day.hijriDay,
        monthName: info.month.name,
        weekdayName: weekday,
        events: _mergeEvents(
          info.day.events,
          info.month.monthOrder,
          info.day.hijriDay,
        ),
        fromAsset: true,
      );
    }

    final hijri = gregorianToHijri(effective);
    return ResolvedHijri(
      year: hijri.year,
      month: hijri.month,
      day: hijri.day,
      monthName: hijri.monthName,
      weekdayName: weekday,
      events: _mergeEvents(
        info?.day.events ?? const [],
        hijri.month,
        hijri.day,
      ),
      fromAsset: info != null,
    );
  }

  /// Days of a hijri month, used by the grid calendar.
  Future<List<HijriDayCell>> monthDays(int year, int monthOrder) async {
    final calendar = await maybeCalendar();

    if (calendar != null && year == calendar.yearHijri) {
      HijriMonth? match;
      for (final m in calendar.months) {
        if (m.monthOrder == monthOrder) {
          match = m;
          break;
        }
      }
      if (match != null) {
        return [
          for (final day in match.days)
            HijriDayCell(
              hijriDay: day.hijriDay,
              gregorian: DateTime.tryParse(day.isoDate) ?? DateTime.now(),
              events: _mergeEvents(day.events, match.monthOrder, day.hijriDay),
            ),
        ];
      }
    }

    final length = hijriMonthLength(year, monthOrder);
    return [
      for (var day = 1; day <= length; day++)
        _calculatedCell(year, monthOrder, day),
    ];
  }

  HijriDayCell _calculatedCell(int year, int month, int day) {
    final gregorian = hijriToGregorian(year, month, day);
    final info = _lookup(gregorian);
    return HijriDayCell(
      hijriDay: day,
      gregorian: gregorian,
      events: _mergeEvents(info?.day.events ?? const [], month, day),
    );
  }

  /// The month that contains [date] for the current source.
  Future<int> monthOf(DateTime date) async {
    final resolved = await resolve(date);
    return resolved.month;
  }

  static String formatIso(DateTime date) => HijriCalendar.formatIso(date);
}
