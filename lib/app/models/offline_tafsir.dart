/// Catalogue entry for a bundled (offline) tafsir book.
class TafsirBookInfo {
  const TafsirBookInfo({
    required this.id,
    required this.title,
    required this.author,
    required this.surahCount,
  });

  factory TafsirBookInfo.fromJson(Map<String, dynamic> json) => TafsirBookInfo(
    id: json['id'] as String,
    title: json['title'] as String,
    author: json['author'] as String? ?? '',
    surahCount: json['surahs'] as int? ?? 0,
  );

  final String id;
  final String title;
  final String author;
  final int surahCount;
}

/// A single tafsir passage covering one or more verses.
class TafsirEntry {
  const TafsirEntry({
    required this.start,
    required this.end,
    required this.text,
  });

  factory TafsirEntry.fromJson(Map<String, dynamic> json) => TafsirEntry(
    start: json['start'] as int,
    end: json['end'] as int,
    text: json['text'] as String,
  );

  final int start;
  final int end;
  final String text;

  bool get isRange => start != end;
  bool covers(int ayah) => ayah >= start && ayah <= end;
}

/// The bundled tafsir content of a single surah.
class TafsirSurahContent {
  const TafsirSurahContent({
    required this.book,
    required this.surah,
    required this.intro,
    required this.entries,
  });

  factory TafsirSurahContent.fromJson(Map<String, dynamic> json) =>
      TafsirSurahContent(
        book: json['book'] as String,
        surah: json['surah'] as int,
        intro: json['intro'] as String? ?? '',
        entries: (json['entries'] as List<dynamic>)
            .whereType<Map<String, dynamic>>()
            .map(TafsirEntry.fromJson)
            .toList(growable: false),
      );

  final String book;
  final int surah;
  final String intro;
  final List<TafsirEntry> entries;

  bool get isEmpty => intro.isEmpty && entries.isEmpty;

  List<TafsirEntry> forAyah(int ayah) =>
      entries.where((entry) => entry.covers(ayah)).toList(growable: false);
}

/// One analyzed word and its grammatical explanation.
class IrabWord {
  const IrabWord({required this.word, required this.irab});

  factory IrabWord.fromJson(Map<String, dynamic> json) =>
      IrabWord(word: json['word'] as String, irab: json['irab'] as String);

  final String word;
  final String irab;
}

/// The i'rab of a single verse.
class IrabAyah {
  const IrabAyah({required this.ayah, required this.text, required this.words});

  factory IrabAyah.fromJson(Map<String, dynamic> json) => IrabAyah(
    ayah: json['ayah'] as int,
    text: json['text'] as String? ?? '',
    words: (json['words'] as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(IrabWord.fromJson)
        .toList(growable: false),
  );

  final int ayah;
  final String text;
  final List<IrabWord> words;
}

/// Bundled i'rab content of a single surah.
class IrabSurah {
  const IrabSurah({required this.surah, required this.ayahs});

  factory IrabSurah.fromJson(Map<String, dynamic> json) => IrabSurah(
    surah: json['surah'] as int,
    ayahs: (json['ayahs'] as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(IrabAyah.fromJson)
        .toList(growable: false),
  );

  final int surah;
  final List<IrabAyah> ayahs;

  IrabAyah? forAyah(int ayah) {
    for (final item in ayahs) {
      if (item.ayah == ayah) return item;
    }
    return null;
  }
}
