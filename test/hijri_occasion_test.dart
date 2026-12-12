import 'package:flutter_test/flutter_test.dart';
import 'package:my_quran/app/services/hijri_engine.dart';
import 'package:my_quran/app/services/hijri_occasion_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const service = HijriOccasionService();

  group('HijriOccasionService', () {
    test('picks the nearest upcoming occasion', () {
      final now = hijriToGregorian(1447, 8, 1);

      final next = service.next(now: now, hijriYear: 1447);

      expect(next, isNotNull);
      expect(next!.name, 'النصف من شعبان');
      expect(next.daysRemaining, 14);
      expect(next.hijriDay, 15);
      expect(next.hijriMonth, 8);
    });

    test('an occasion today has zero days remaining', () {
      final now = hijriToGregorian(1447, 9, 1);

      final next = service.next(now: now, hijriYear: 1447);

      expect(next!.name, 'شهر رمضان');
      expect(next.isToday, isTrue);
      expect(next.daysRemaining, 0);
    });

    test('rolls over to next hijri year after the last occasion', () {
      final now = hijriToGregorian(1447, 12, 20);

      final next = service.next(now: now, hijriYear: 1447);

      expect(next!.name, 'عاشوراء');
      expect(next.hijriMonth, 1);
      final expected = DateTime(
        hijriToGregorian(1448, 1, 10).year,
        hijriToGregorian(1448, 1, 10).month,
        hijriToGregorian(1448, 1, 10).day,
      );
      expect(next.gregorianDate, expected);
      expect(next.daysRemaining, greaterThan(0));
    });

    test('date comparison ignores the time of day', () {
      final day = hijriToGregorian(1447, 9, 1);
      final lateEvening = DateTime(day.year, day.month, day.day, 23, 59);

      final next = service.next(now: lateEvening, hijriYear: 1447);

      expect(next!.name, 'شهر رمضان');
      expect(next.daysRemaining, 0);
    });

    test('returns null for an implausible hijri year', () {
      expect(service.next(now: DateTime(2026), hijriYear: 0), isNull);
      expect(service.next(now: DateTime(2026), hijriYear: 5000), isNull);
    });

    test('every occasion has a valid month and day', () {
      for (final occasion in HijriOccasionService.occasions) {
        expect(occasion.month, inInclusiveRange(1, 12));
        expect(occasion.day, inInclusiveRange(1, 30));
        expect(occasion.name, isNotEmpty);
      }
    });
  });
}
