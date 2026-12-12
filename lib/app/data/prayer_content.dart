// Quranic verse strings are intentionally kept on single lines so they are
// never broken/reflowed, which would alter the sacred text rendering.
// ignore_for_file: lines_longer_than_80_chars

import 'package:flutter/foundation.dart';

/// A verse about prayer that is attached to the pre-prayer notification.
@immutable
class PrayerVerse {
  const PrayerVerse({required this.text, required this.reference});

  final String text;
  final String reference;
}

/// A curated selection of verses that encourage establishing the prayer.
const List<PrayerVerse> prayerVerses = [
  PrayerVerse(
    text:
        'وَأَقِيمُوا الصَّلَاةَ وَآتُوا الزَّكَاةَ وَارْكَعُوا مَعَ الرَّاكِعِينَ',
    reference: 'البقرة: ٤٣',
  ),
  PrayerVerse(
    text:
        'وَاسْتَعِينُوا بِالصَّبْرِ وَالصَّلَاةِ ۚ وَإِنَّهَا لَكَبِيرَةٌ إِلَّا '
        'عَلَى الْخَاشِعِينَ',
    reference: 'البقرة: ٤٥',
  ),
  PrayerVerse(
    text:
        'حَافِظُوا عَلَى الصَّلَوَاتِ وَالصَّلَاةِ الْوُسْطَىٰ وَقُومُوا لِلَّهِ '
        'قَانِتِينَ',
    reference: 'البقرة: ٢٣٨',
  ),
  PrayerVerse(
    text: 'إِنَّ الصَّلَاةَ كَانَتْ عَلَى الْمُؤْمِنِينَ كِتَابًا مَّوْقُوتًا',
    reference: 'النساء: ١٠٣',
  ),
  PrayerVerse(
    text:
        'قَدْ أَفْلَحَ الْمُؤْمِنُونَ ۝ الَّذِينَ هُمْ فِي صَلَاتِهِمْ '
        'خَاشِعُونَ',
    reference: 'المؤمنون: ١-٢',
  ),
  PrayerVerse(
    text: 'إِنَّ الصَّلَاةَ تَنْهَىٰ عَنِ الْفَحْشَاءِ وَالْمُنكَرِ',
    reference: 'العنكبوت: ٤٥',
  ),
  PrayerVerse(text: 'وَأَقِمِ الصَّلَاةَ لِذِكْرِي', reference: 'طه: ١٤'),
  PrayerVerse(
    text: 'رَبِّ اجْعَلْنِي مُقِيمَ الصَّلَاةِ وَمِن ذُرِّيَّتِي',
    reference: 'إبراهيم: ٤٠',
  ),
  PrayerVerse(
    text: 'وَأَقِيمُوا الصَّلَاةَ وَلَا تَكُونُوا مِنَ الْمُشْرِكِينَ',
    reference: 'الروم: ٣١',
  ),
  PrayerVerse(
    text: 'وَالَّذِينَ هُمْ عَلَىٰ صَلَاتِهِمْ يُحَافِظُونَ',
    reference: 'المؤمنون: ٩',
  ),
];

/// Picks a verse deterministically so each prayer gets a different one.
PrayerVerse prayerVerseFor(int seed) =>
    prayerVerses[seed.abs() % prayerVerses.length];

/// The content of the weekly Friday (Surah Al-Kahf) reminder.
const String kahfReminderTitle = 'تذكير يوم الجمعة';
const String kahfReminderBody =
    'لا تنسَ قراءة سورة الكهف اليوم؛ فهي نورٌ ما بين الجمعتين.';
