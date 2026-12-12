import 'package:flutter_test/flutter_test.dart';
import 'package:my_quran/app/data/rain_content.dart';
import 'package:my_quran/app/models/ahkam.dart';
import 'package:my_quran/app/services/weather_service.dart';

void main() {
  group('Hekma.stripTrailingNumber', () {
    test('removes the dot-prefixed ordinal', () {
      expect(
        Hekma.stripTrailingNumber(
          'الدِّينُ يَعْصِمُ، وَالدُّنْيَا تُسْلِمُ.(١)',
        ),
        'الدِّينُ يَعْصِمُ، وَالدُّنْيَا تُسْلِمُ',
      );
    });

    test('removes the ordinal even with a trailing dot', () {
      expect(Hekma.stripTrailingNumber('الْخِلَافُ(٢).'), 'الْخِلَافُ');
    });

    test('removes stacked ordinals from concatenated entries', () {
      expect(Hekma.stripTrailingNumber('خُرْقٌ(٩) (١٠).'), 'خُرْقٌ');
    });

    test('keeps a legitimate parenthetical word', () {
      expect(
        Hekma.stripTrailingNumber('حِفْظُ اللِّسَانِ (وقار).'),
        'حِفْظُ اللِّسَانِ (وقار).',
      );
    });

    test('leaves text without an ordinal untouched', () {
      expect(
        Hekma.stripTrailingNumber('الصَّمْتُ وَقَارٌ'),
        'الصَّمْتُ وَقَارٌ',
      );
    });
  });

  group('WeatherResult.isRaining', () {
    test('true when there is measurable precipitation', () {
      const result = WeatherResult(
        temperature: 20,
        weatherCode: 0,
        precipitation: 0.4,
        description: 'صحو',
      );
      expect(result.isRaining, isTrue);
    });

    test('true for a rain weather code', () {
      const result = WeatherResult(
        temperature: 18,
        weatherCode: 63,
        precipitation: 0,
        description: 'مطر',
      );
      expect(result.isRaining, isTrue);
    });

    test('false for clear weather', () {
      const result = WeatherResult(
        temperature: 30,
        weatherCode: 0,
        precipitation: 0,
        description: 'صحو',
      );
      expect(result.isRaining, isFalse);
    });
  });

  group('rainContentFor', () {
    test('is deterministic for the same day', () {
      final a = rainContentFor(DateTime(2026, 4, 12));
      final b = rainContentFor(DateTime(2026, 4, 12, 23));
      expect(identical(a, b), isTrue);
    });

    test('always returns content from the list', () {
      expect(rainContents.contains(rainContentFor(DateTime(2026))), isTrue);
    });
  });
}
