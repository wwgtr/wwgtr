import 'package:flutter/material.dart';

import 'package:my_quran/app/services/prayer_times_service.dart';

/// The time-sensitive adhkar window that should be highlighted right now.
enum AdhkarMoment { morning, evening, afterPrayer, sleep, friday, ramadan, any }

extension AdhkarMomentX on AdhkarMoment {
  String get label => switch (this) {
    AdhkarMoment.morning => 'أذكار الصباح',
    AdhkarMoment.evening => 'أذكار المساء',
    AdhkarMoment.afterPrayer => 'أذكار بعد الصلاة',
    AdhkarMoment.sleep => 'أذكار النوم',
    AdhkarMoment.friday => 'أذكار الجمعة',
    AdhkarMoment.ramadan => 'أذكار الصيام',
    AdhkarMoment.any => 'ذكر اليوم',
  };

  String get categoryId => switch (this) {
    AdhkarMoment.morning => 'morning',
    AdhkarMoment.evening => 'evening',
    AdhkarMoment.afterPrayer => 'prayer',
    AdhkarMoment.sleep => 'sleep',
    AdhkarMoment.friday => 'friday',
    AdhkarMoment.ramadan => 'ramadan',
    AdhkarMoment.any => 'general',
  };

  IconData get icon => switch (this) {
    AdhkarMoment.morning => Icons.wb_twilight,
    AdhkarMoment.evening => Icons.nightlight_outlined,
    AdhkarMoment.afterPrayer => Icons.mosque_outlined,
    AdhkarMoment.sleep => Icons.bedtime_outlined,
    AdhkarMoment.friday => Icons.event_outlined,
    AdhkarMoment.ramadan => Icons.nightlight_round,
    AdhkarMoment.any => Icons.auto_awesome,
  };

  String get hint => switch (this) {
    AdhkarMoment.morning => 'ابدأ يومك بذكر الله',
    AdhkarMoment.evening => 'اختم نهارك بذكر الله',
    AdhkarMoment.afterPrayer => 'أذكار ما بعد الصلاة',
    AdhkarMoment.sleep => 'أذكار ما قبل النوم',
    AdhkarMoment.friday => 'من سنن يوم الجمعة',
    AdhkarMoment.ramadan => 'أدعية الصيام والإفطار',
    AdhkarMoment.any => 'واصل وردك من الأذكار',
  };
}

/// Picks the most relevant adhkar moment. When prayer times are available,
/// the 45 minutes following a prayer take priority; otherwise the local clock
/// selects a sensible morning/evening/night window.
AdhkarMoment resolveAdhkarMoment(
  DateTime now, {
  PrayerTimesResult? times,
  bool isRamadan = false,
  bool isFriday = false,
}) {
  if (times != null) {
    for (final key in mainPrayerKeys) {
      final time = times.times[key];
      if (time == null) continue;
      final elapsed = now.difference(time);
      if (elapsed >= Duration.zero && elapsed <= const Duration(minutes: 45)) {
        return AdhkarMoment.afterPrayer;
      }
    }
  }
  if (isRamadan) return AdhkarMoment.ramadan;
  if (isFriday && now.hour >= 6 && now.hour < 20) {
    return AdhkarMoment.friday;
  }
  if (now.hour >= 21 || now.hour < 4) return AdhkarMoment.sleep;
  if (now.hour < 12) return AdhkarMoment.morning;
  if (now.hour < 18) return AdhkarMoment.any;
  return AdhkarMoment.evening;
}

/// Maps the icon name stored in `adhkar.json` to a Material icon.
IconData adhkarCategoryIcon(String name) => switch (name) {
  'wb_twilight' => Icons.wb_twilight,
  'nightlight' => Icons.nightlight_outlined,
  'nightlight_round' => Icons.nightlight_round,
  'mosque' => Icons.mosque_outlined,
  'bedtime' => Icons.bedtime_outlined,
  'water_drop' => Icons.water_drop_outlined,
  'campaign' => Icons.campaign_outlined,
  'home' => Icons.home_outlined,
  'wc' => Icons.wc_outlined,
  'restaurant' => Icons.restaurant_outlined,
  'flight' => Icons.flight_outlined,
  'healing' => Icons.healing_outlined,
  'self_improvement' => Icons.self_improvement_outlined,
  'explore' => Icons.explore_outlined,
  'shield' => Icons.shield_outlined,
  'event' => Icons.event_outlined,
  'cloud' => Icons.cloud_outlined,
  'sick' => Icons.sick_outlined,
  'spa' => Icons.spa_outlined,
  'wake' => Icons.wb_sunny_outlined,
  _ => Icons.auto_awesome,
};
