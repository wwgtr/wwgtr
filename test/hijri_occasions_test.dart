import 'package:flutter_test/flutter_test.dart';
import 'package:my_quran/app/services/hijri_calendar_service.dart';

void main() {
  group('HijriCalendarService.isOccasion', () {
    test('keeps religious occasions', () {
      expect(
        HijriCalendarService.isOccasion(
          'واقعة الطف واستشهاد الإمام الحسين (ع)',
        ),
        isTrue,
      );
      expect(
        HijriCalendarService.isOccasion('مولد الإمام علي (ع) في الكعبة'),
        isTrue,
      );
      expect(
        HijriCalendarService.isOccasion('اليوم الأول من بداية السنة الهجرية'),
        isTrue,
      );
    });

    test('drops astronomical notes that do not recur yearly', () {
      expect(
        HijriCalendarService.isOccasion(
          'دخول القمر برج العقرب الساعة 9:44 صباحاً',
        ),
        isFalse,
      );
      expect(
        HijriCalendarService.isOccasion('تعامد الشمس على الكعبة المشرفة'),
        isFalse,
      );
      expect(
        HijriCalendarService.isOccasion('خروج القمر من برج العقرب الساعة 9:41'),
        isFalse,
      );
    });
  });
}
