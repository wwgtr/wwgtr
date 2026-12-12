import 'package:flutter/foundation.dart';

import 'package:my_quran/app/services/hijri_engine.dart';

/// A recurring hijri occasion and the number of days left until it.
@immutable
class UpcomingOccasion {
  const UpcomingOccasion({
    required this.name,
    required this.gregorianDate,
    required this.daysRemaining,
    required this.hijriDay,
    required this.hijriMonth,
  });

  final String name;
  final DateTime gregorianDate;
  final int daysRemaining;
  final int hijriDay;
  final int hijriMonth;

  bool get isToday => daysRemaining == 0;

  String get monthName => hijriMonthNames[(hijriMonth - 1).clamp(0, 11)];
}

/// Finds the nearest upcoming religious occasion using the arithmetic hijri
/// calendar. The result is approximate to within a day, like the calendar
/// itself, and is used only for a dashboard countdown.
class HijriOccasionService {
  const HijriOccasionService();

  static const List<({String name, int month, int day})> occasions = [
    (name: 'عاشوراء', month: 1, day: 10),
    (name: 'المبعث النبوي', month: 7, day: 27),
    (name: 'النصف من شعبان', month: 8, day: 15),
    (name: 'شهر رمضان', month: 9, day: 1),
    (name: 'عيد الفطر', month: 10, day: 1),
    (name: 'يوم عرفة', month: 12, day: 9),
    (name: 'عيد الأضحى', month: 12, day: 10),
    (name: 'عيد الغدير', month: 12, day: 18),
  ];

  /// The closest occasion on or after [now], or null if [hijriYear] is
  /// invalid.
  UpcomingOccasion? next({required DateTime now, required int hijriYear}) {
    if (hijriYear < 1300 || hijriYear > 1600) return null;
    final today = DateTime(now.year, now.month, now.day);

    UpcomingOccasion? best;
    for (final occasion in occasions) {
      var candidate = _date(hijriYear, occasion.month, occasion.day);
      if (candidate.isBefore(today)) {
        candidate = _date(hijriYear + 1, occasion.month, occasion.day);
      }
      final days = candidate.difference(today).inDays;
      final upcoming = UpcomingOccasion(
        name: occasion.name,
        gregorianDate: candidate,
        daysRemaining: days,
        hijriDay: occasion.day,
        hijriMonth: occasion.month,
      );
      if (best == null || upcoming.daysRemaining < best.daysRemaining) {
        best = upcoming;
      }
    }
    return best;
  }

  DateTime _date(int year, int month, int day) {
    final date = hijriToGregorian(year, month, day);
    return DateTime(date.year, date.month, date.day);
  }
}
