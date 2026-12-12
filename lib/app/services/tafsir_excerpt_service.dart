import 'package:flutter/foundation.dart';
import 'package:my_quran/app/services/offline_tafsir_service.dart';

/// A rhetorical or reflective excerpt extracted from a bundled tafsir book.
@immutable
class TafsirExcerpt {
  const TafsirExcerpt({
    required this.book,
    required this.bookTitle,
    required this.text,
  });

  final String book;
  final String bookTitle;
  final String text;
}

const Map<String, String> _bookTitles = {
  'amthal': 'الأمثل',
  'mizan': 'الميزان',
  'majma': 'مجمع البيان',
  'noor': 'النور',
  'akhar': 'تفسير آخر',
};

const List<String> _balaghaKeywords = [
  'بلاغة',
  'البلاغة',
  'بيانية',
  'البيان',
  'استعارة',
  'تشبيه',
  'كناية',
  'مجاز',
  'إعجاز',
  'الإعجاز',
  'فصاحة',
  'أسلوب',
  'الأسلوب',
  'تعبير',
  'نكتة',
  'لطيفة',
  'جمال',
  'إيجاز',
  'إطناب',
  'قصر',
  'تقديم',
  'تأخير',
  'التفات',
  'تشابه',
];

const List<String> _fawaidKeywords = [
  'فائدة',
  'فوائد',
  'لطيفة',
  'لطائف',
  'نكتة',
  'نكت',
  'تنبيه',
  'هداية',
  'درة',
  'درر',
  'عبرة',
  'حكمة',
  'إشارة',
  'إشارات',
  'درس',
  'دروس',
  'تنبيهات',
  'توجيه',
  'حكم',
];

/// Extracts بلاغة and فوائد paragraphs from the bundled tafsir books.
class TafsirExcerptService {
  TafsirExcerptService._();

  static final TafsirExcerptService instance = TafsirExcerptService._();

  static const Set<String> _balaghaBooks = {'amthal', 'majma'};
  static const Set<String> _fawaidBooks = {'mizan', 'akhar'};

  Future<List<TafsirExcerpt>> balagha(int surah, int ayah) =>
      _extract(surah, ayah, _balaghaBooks, _balaghaKeywords);

  Future<List<TafsirExcerpt>> fawaid(int surah, int ayah) =>
      _extract(surah, ayah, _fawaidBooks, _fawaidKeywords);

  Future<List<TafsirExcerpt>> _extract(
    int surah,
    int ayah,
    Set<String> books,
    List<String> keywords,
  ) async {
    final service = OfflineTafsirService.instance;
    final excerpts = <TafsirExcerpt>[];

    for (final book in books) {
      final content = await service.load(book, surah);
      if (content == null) continue;
      final title = _bookTitles[book] ?? book;
      for (final entry in content.forAyah(ayah)) {
        for (final paragraph in _paragraphs(entry.text)) {
          if (keywords.any(paragraph.contains)) {
            excerpts.add(
              TafsirExcerpt(book: book, bookTitle: title, text: paragraph),
            );
          }
        }
      }
    }
    return excerpts;
  }

  static List<String> _paragraphs(String text) => text
      .split(RegExp(r'\n\s*\n'))
      .map((p) => p.trim())
      .where((p) => p.length >= 40)
      .toList(growable: false);
}
