import 'package:flutter_test/flutter_test.dart';
import 'package:my_quran/app/pages/adhkar/adhkar_context.dart';
import 'package:my_quran/app/services/prayer_times_service.dart';

PrayerTimesResult _times(DateTime fajr) => PrayerTimesResult(
  date: DateTime(fajr.year, fajr.month, fajr.day),
  city: prayerCities.first,
  methodLabel: 'اختبار',
  times: <String, DateTime>{'fajr': fajr},
  source: 'local',
);

void main() {
  test('clock selects morning, evening and sleep windows', () {
    expect(
      resolveAdhkarMoment(DateTime(2026, 10, 20, 8)),
      AdhkarMoment.morning,
    );
    expect(
      resolveAdhkarMoment(DateTime(2026, 10, 20, 19)),
      AdhkarMoment.evening,
    );
    expect(resolveAdhkarMoment(DateTime(2026, 10, 20, 23)), AdhkarMoment.sleep);
    expect(resolveAdhkarMoment(DateTime(2026, 10, 20, 2)), AdhkarMoment.sleep);
  });

  test('Friday and Ramadan take their own windows', () {
    final friday = DateTime(2026, 10, 23, 10);
    expect(friday.weekday, DateTime.friday);
    expect(resolveAdhkarMoment(friday, isFriday: true), AdhkarMoment.friday);
    expect(
      resolveAdhkarMoment(DateTime(2026, 2, 20, 10), isRamadan: true),
      AdhkarMoment.ramadan,
    );
  });

  test('the 45 minutes after a prayer win over the clock', () {
    final fajr = DateTime(2026, 10, 20, 5);
    expect(
      resolveAdhkarMoment(DateTime(2026, 10, 20, 5, 20), times: _times(fajr)),
      AdhkarMoment.afterPrayer,
    );
    expect(
      resolveAdhkarMoment(DateTime(2026, 10, 20, 5, 46), times: _times(fajr)),
      isNot(AdhkarMoment.afterPrayer),
    );
  });
}
