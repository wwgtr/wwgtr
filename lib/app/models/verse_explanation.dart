/// A single translation/tafsir entry for a verse.
class VerseExplanationEntry {
  const VerseExplanationEntry({
    required this.id,
    required this.title,
    required this.text,
    required this.language,
  });

  final String id;
  final String title;
  final String text;
  final String language;

  bool get isArabic => language.startsWith('ar');
}

/// Translation(s) and tafsir(s) of a single verse.
class VerseExplanation {
  const VerseExplanation({
    required this.surah,
    required this.ayah,
    required this.entries,
  });

  final int surah;
  final int ayah;
  final List<VerseExplanationEntry> entries;
}
