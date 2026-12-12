import 'package:flutter/foundation.dart';

/// A single day inside the Jaafari hijri calendar.
@immutable
class HijriDay {
  const HijriDay({
    required this.hijriDay,
    required this.dayOfWeek,
    required this.gregorianDate,
    required this.isoDate,
    required this.events,
  });

  factory HijriDay.fromJson(Map<String, dynamic> json) {
    final rawEvents = json['events'] as List<dynamic>? ?? const [];
    return HijriDay(
      hijriDay: json['hijri_day'] as int? ?? 0,
      dayOfWeek: json['day_of_week'] as String? ?? '',
      gregorianDate: json['gregorian_date'] as String? ?? '',
      isoDate: json['iso_date'] as String? ?? '',
      events: rawEvents.map((e) => e as String).toList(growable: false),
    );
  }

  final int hijriDay;
  final String dayOfWeek;
  final String gregorianDate;
  final String isoDate;
  final List<String> events;

  bool get hasEvents => events.isNotEmpty;
}

/// A hijri month with all of its days.
@immutable
class HijriMonth {
  const HijriMonth({
    required this.monthOrder,
    required this.name,
    required this.yearHijri,
    required this.totalDays,
    required this.gregorianPeriod,
    required this.days,
  });

  factory HijriMonth.fromJson(Map<String, dynamic> json) {
    final rawDays = json['days'] as List<dynamic>? ?? const [];
    return HijriMonth(
      monthOrder: json['month_order'] as int? ?? 0,
      name: json['name'] as String? ?? '',
      yearHijri: json['year_hijri'] as int? ?? 0,
      totalDays: json['total_days'] as int? ?? 0,
      gregorianPeriod: json['gregorian_period'] as String? ?? '',
      days: rawDays
          .map((e) => HijriDay.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  final int monthOrder;
  final String name;
  final int yearHijri;
  final int totalDays;
  final String gregorianPeriod;
  final List<HijriDay> days;
}

/// Result of locating a gregorian date inside the hijri calendar.
@immutable
class HijriDateInfo {
  const HijriDateInfo({required this.month, required this.day});

  final HijriMonth month;
  final HijriDay day;
}

/// An upcoming event occurrence.
@immutable
class HijriEvent {
  const HijriEvent({
    required this.monthName,
    required this.hijriDay,
    required this.gregorianDate,
    required this.isoDate,
    required this.events,
  });

  final String monthName;
  final int hijriDay;
  final String gregorianDate;
  final String isoDate;
  final List<String> events;
}

/// The full Jaafari calendar (currently the 1448 AH edition).
@immutable
class HijriCalendar {
  const HijriCalendar({
    required this.title,
    required this.source,
    required this.yearHijri,
    required this.yearGregorian,
    required this.generalInfo,
    required this.months,
  });

  factory HijriCalendar.fromJson(Map<String, dynamic> json) {
    final rawMonths = json['months'] as List<dynamic>? ?? const [];
    return HijriCalendar(
      title: json['title'] as String? ?? '',
      source: json['source'] as String? ?? '',
      yearHijri: json['year_hijri'] as int? ?? 0,
      yearGregorian: json['year_gregorian']?.toString() ?? '',
      generalInfo: json['general_info'] as Map<String, dynamic>? ?? const {},
      months: rawMonths
          .map((e) => HijriMonth.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  final String title;
  final String source;
  final int yearHijri;
  final String yearGregorian;
  final Map<String, dynamic> generalInfo;
  final List<HijriMonth> months;

  /// Locates [date] inside the calendar, if the calendar covers it.
  HijriDateInfo? locate(DateTime date) {
    final iso = formatIso(date);
    for (final month in months) {
      for (final day in month.days) {
        if (day.isoDate == iso) {
          return HijriDateInfo(month: month, day: day);
        }
      }
    }
    return null;
  }

  /// Returns the next [limit] event days starting from [from].
  List<HijriEvent> upcomingEvents(DateTime from, {int limit = 12}) {
    final results = <HijriEvent>[];
    for (final month in months) {
      for (final day in month.days) {
        if (!day.hasEvents) continue;
        final parsed = DateTime.tryParse(day.isoDate);
        if (parsed == null) continue;
        if (parsed.isBefore(DateTime(from.year, from.month, from.day))) {
          continue;
        }
        results.add(
          HijriEvent(
            monthName: month.name,
            hijriDay: day.hijriDay,
            gregorianDate: day.gregorianDate,
            isoDate: day.isoDate,
            events: day.events,
          ),
        );
      }
    }
    results.sort((a, b) => a.isoDate.compareTo(b.isoDate));
    return results.take(limit).toList(growable: false);
  }

  static String formatIso(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
