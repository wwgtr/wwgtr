import 'package:flutter_test/flutter_test.dart';
import 'package:my_quran/app/services/prayer_times_service.dart';

void main() {
  final service = PrayerTimesService();

  group('prayerMethods', () {
    test('Jafari method uses the Leva Institute angles (16/14/4)', () {
      final jafari = prayerMethods.firstWhere((m) => m.name == 'Jafari');
      expect(jafari.fajrAngle, 16);
      expect(jafari.isha, 14);
      expect(jafari.maghrib, 4);
    });
  });

  group('PrayerTimesService.calculate', () {
    // A fixed, arbitrary day — the exact date doesn't matter, only that it's
    // identical across both calls below.
    final date = DateTime(2026, 3, 15);

    const method = PrayerMethod(
      name: 'Test',
      label: 'test',
      fajrAngle: 18,
      isha: 17,
      // A few minutes after sunset, not exactly at it — so the ordering
      // check below (strictly before/after) has no same-instant edge case.
      maghrib: '4 min',
      midnight: 'Standard',
    );

    test('returns every prayer key in chronological order', () {
      const city = PrayerCity(
        name: 'Test city',
        latitude: 33.3152,
        longitude: 44.3661,
        timezone: 3,
      );

      final result = service.calculate(date: date, city: city, method: method);

      for (final key in prayerKeys) {
        expect(result.times.containsKey(key), isTrue, reason: key);
      }

      final order = [
        'imsak',
        'fajr',
        'sunrise',
        'dhuhr',
        'asr',
        'sunset',
        'maghrib',
        'isha',
      ];
      for (var i = 0; i < order.length - 1; i++) {
        final current = result.times[order[i]]!;
        final next = result.times[order[i + 1]]!;
        expect(
          current.isBefore(next),
          isTrue,
          reason: '${order[i]} should be before ${order[i + 1]}',
        );
      }
    });

    test(
      'the same solar event stays the same absolute instant regardless of '
      "which city timezone offset it's labeled with "
      '(regression for the device-timezone bug)',
      () {
        // Two cities at the exact same coordinates — physically the same
        // solar event — but declared with different fixed UTC offsets, as
        // if the same place were (incorrectly) configured two different
        // ways. Before the fix, each prayer time was built as a *local*
        // DateTime using the device's own timezone, so the city's
        // `timezone` field only shifted the printed wall-clock digits
        // without changing the represented instant — meaning two
        // "cities" 1 hour apart by convention would wrongly disagree by
        // 1 hour in absolute time instead of describing the same moment.
        const cityA = PrayerCity(
          name: 'A',
          latitude: 33.3152,
          longitude: 44.3661,
          timezone: 3,
        );
        const cityB = PrayerCity(
          name: 'B',
          latitude: 33.3152,
          longitude: 44.3661,
          timezone: 4,
        );

        final resultA = service.calculate(
          date: date,
          city: cityA,
          method: method,
        );
        final resultB = service.calculate(
          date: date,
          city: cityB,
          method: method,
        );

        for (final key in prayerKeys) {
          final instantA = resultA.times[key]!.toUtc();
          final instantB = resultB.times[key]!.toUtc();
          final diff = instantB.difference(instantA).abs();
          expect(
            diff,
            lessThanOrEqualTo(const Duration(minutes: 1)),
            reason:
                '$key should be the same absolute instant for both '
                'cities, not ${diff.inMinutes} minute(s) apart',
          );
        }
      },
    );
  });
}
