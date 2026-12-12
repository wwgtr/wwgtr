import 'package:flutter_test/flutter_test.dart';
import 'package:my_quran/app/services/reading_stats_service.dart';

void main() {
  group('ReadingStats derived metrics', () {
    test('coverage reflects the distinct pages over the mushaf total', () {
      const stats = ReadingStats(
        todayPages: 5,
        totalUniquePages: 151,
        cumulativePages: 320,
        streakDays: 4,
        longestStreakDays: 12,
        activeDays: 40,
        bestDayPages: 22,
        last7Days: [3, 0, 5, 2, 8, 1, 5],
        todayMinutes: 30,
        totalMinutes: 1200,
        todayVerses: 50,
        totalVerses: 1500,
      );

      expect(stats.coverage, closeTo(151 / 604, 1e-9));
      expect(stats.coveragePercent, 25);
    });

    test('coverage is clamped to the [0, 1] range', () {
      const over = ReadingStats(
        todayPages: 0,
        totalUniquePages: 700,
        cumulativePages: 0,
        streakDays: 0,
        longestStreakDays: 0,
        activeDays: 0,
        bestDayPages: 0,
        last7Days: [0, 0, 0, 0, 0, 0, 0],
        todayMinutes: 0,
        totalMinutes: 0,
        todayVerses: 0,
        totalVerses: 0,
      );

      expect(over.coverage, 1.0);
      expect(over.coveragePercent, 100);
    });

    test('empty stats start at zero coverage', () {
      expect(ReadingStats.empty.coverage, 0);
      expect(ReadingStats.empty.coveragePercent, 0);
    });
  });
}
