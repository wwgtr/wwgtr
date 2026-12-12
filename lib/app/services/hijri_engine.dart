import 'package:flutter/foundation.dart';

/// Standard month names used by the arithmetic (calculated) hijri calendar.
const List<String> hijriMonthNames = [
  'المحرم',
  'صفر',
  'ربيع الأول',
  'ربيع الآخر',
  'جمادى الأولى',
  'جمادى الآخرة',
  'رجب',
  'شعبان',
  'رمضان',
  'شوال',
  'ذو القعدة',
  'ذو الحجة',
];

/// Arabic weekday names indexed by [DateTime.weekday] (1 = Monday).
const List<String> hijriWeekdayNames = [
  '',
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];

/// A hijri date produced by the arithmetic engine.
@immutable
class HijriDate {
  const HijriDate({required this.year, required this.month, required this.day});

  final int year;
  final int month;
  final int day;

  String get monthName => hijriMonthNames[(month - 1).clamp(0, 11)];

  @override
  bool operator ==(Object other) =>
      other is HijriDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => '$day/$month/$year هـ';
}

/// Julian day number for a gregorian date (integer arithmetic).
///
/// Note: the `(month - 14) / 12` term must truncate toward zero (Dart `~/`),
/// not floor, otherwise dates before March are shifted by two days and the
/// conversion no longer round-trips with [hijriToGregorian].
int _gregorianToJulian(int year, int month, int day) {
  final a = (month - 14) ~/ 12;
  return (1461 * (year + 4800 + a)) ~/ 4 +
      (367 * (month - 2 - 12 * a)) ~/ 12 -
      (3 * ((year + 4900 + a) ~/ 100)) ~/ 4 +
      day -
      32075;
}

/// Converts a gregorian [date] to the arithmetic hijri date.
HijriDate gregorianToHijri(DateTime date) {
  final jd = _gregorianToJulian(date.year, date.month, date.day);
  var l = jd - 1948440 + 10632;
  final n = (l - 1) ~/ 10631;
  l = l - 10631 * n + 354;
  final j =
      ((10985 - l) ~/ 5316) * ((50 * l) ~/ 17719) +
      (l ~/ 5670) * ((43 * l) ~/ 15238);
  l =
      l -
      ((30 - j) ~/ 15) * ((17719 * j) ~/ 50) -
      (j ~/ 16) * ((15238 * j) ~/ 43) +
      29;
  final month = (24 * l) ~/ 709;
  final day = l - (709 * month) ~/ 24;
  final year = 30 * n + j - 30;
  return HijriDate(year: year, month: month, day: day);
}

/// Converts a hijri date to its gregorian equivalent.
DateTime hijriToGregorian(int year, int month, int day) {
  final jd =
      ((11 * year + 3) ~/ 30) +
      354 * year +
      30 * month -
      (month - 1) ~/ 2 +
      day +
      1948440 -
      385;
  var l = jd + 68569;
  final n = (4 * l) ~/ 146097;
  l = l - (146097 * n + 3) ~/ 4;
  final i = (4000 * (l + 1)) ~/ 1461001;
  l = l - (1461 * i) ~/ 4 + 31;
  final j = (80 * l) ~/ 2447;
  final gd = l - (2447 * j) ~/ 80;
  final m = j ~/ 11;
  final gm = j + 2 - 12 * m;
  final gy = 100 * (n - 49) + i + m;
  return DateTime(gy, gm, gd);
}

/// Number of days in a hijri month (29 or 30).
int hijriMonthLength(int year, int month) {
  final start = hijriToGregorian(year, month, 1);
  final nextMonth = month == 12 ? 1 : month + 1;
  final nextYear = month == 12 ? year + 1 : year;
  final next = hijriToGregorian(nextYear, nextMonth, 1);
  return next.difference(start).inDays;
}

/// Arabic weekday name for a [DateTime.weekday] value.
String hijriWeekdayName(int weekday) => hijriWeekdayNames[weekday.clamp(1, 7)];
