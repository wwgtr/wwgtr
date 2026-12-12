import 'package:flutter/foundation.dart';

/// The authenticated occasions of revelation (أسباب النزول) of one verse.
@immutable
class AsbabEntry {
  const AsbabEntry({
    required this.surah,
    required this.ayah,
    required this.occasions,
  });

  final int surah;
  final int ayah;
  final List<String> occasions;

  bool get isEmpty => occasions.isEmpty;
}

/// Bundled lexicon entry: one Quranic root and where it occurs.
@immutable
class LexiconRoot {
  const LexiconRoot({
    required this.root,
    required this.count,
    required this.lemmas,
    required this.ayat,
  });

  factory LexiconRoot.fromJson(String root, Map<String, dynamic> json) =>
      LexiconRoot(
        root: root,
        count: json['c'] as int? ?? 0,
        lemmas:
            (json['lemmas'] as List<dynamic>?)?.whereType<String>().toList(
              growable: false,
            ) ??
            const [],
        ayat:
            (json['ayat'] as List<dynamic>?)?.whereType<String>().toList(
              growable: false,
            ) ??
            const [],
      );

  final String root;
  final int count;
  final List<String> lemmas;
  final List<String> ayat;
}

/// A verse word paired with its dictionary root (for the lexicon view).
@immutable
class LexiconWord {
  const LexiconWord({required this.word, this.root, this.lemma, this.entry});

  final String word;
  final String? root;
  final String? lemma;
  final LexiconRoot? entry;
}

/// A devotional category of adhkar (morning, evening, sleep...).
@immutable
class AdhkarCategory {
  const AdhkarCategory({
    required this.id,
    required this.title,
    required this.icon,
    required this.items,
    this.description,
    this.timeWindow,
    this.order = 0,
  });

  factory AdhkarCategory.fromJson(Map<String, dynamic> json) => AdhkarCategory(
    id: json['id'] as String? ?? '',
    title: json['title'] as String? ?? '',
    icon: json['icon'] as String? ?? 'auto_awesome',
    description: json['description'] as String?,
    timeWindow: json['timeWindow'] as String?,
    order: json['order'] as int? ?? 0,
    items:
        (json['items'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(AdhkarItem.fromJson)
            .toList(growable: false) ??
        const [],
  );

  final String id;
  final String title;
  final String icon;
  final String? description;

  /// One of: morning, evening, prayer, sleep, wake, friday, ramadan, any.
  final String? timeWindow;
  final int order;
  final List<AdhkarItem> items;

  int get repeatTotal => items.fold(
    0,
    (total, item) => total + (item.repeat < 1 ? 1 : item.repeat),
  );
}

/// A single dhikr with its recommended repetition count and reference.
@immutable
class AdhkarItem {
  const AdhkarItem({
    required this.id,
    required this.text,
    required this.repeat,
    this.reference,
    this.virtue,
    this.sourceBook,
    this.hadithNumber,
    this.grade,
    this.tags = const [],
    this.timeWindow,
    this.audioUrl,
    this.isQuran = false,
    this.order = 0,
  });

  factory AdhkarItem.fromJson(Map<String, dynamic> json) => AdhkarItem(
    id: json['id'] as String? ?? '',
    text: json['text'] as String? ?? '',
    repeat: json['repeat'] as int? ?? 1,
    reference: json['reference'] as String?,
    virtue: json['virtue'] as String?,
    sourceBook: json['sourceBook'] as String?,
    hadithNumber: json['hadithNumber'] as String?,
    grade: json['grade'] as String?,
    tags:
        (json['tags'] as List<dynamic>?)?.whereType<String>().toList(
          growable: false,
        ) ??
        const [],
    timeWindow: json['timeWindow'] as String?,
    audioUrl: json['audioUrl'] as String?,
    isQuran: json['isQuran'] as bool? ?? false,
    order: json['order'] as int? ?? 0,
  );

  final String id;
  final String text;
  final int repeat;
  final String? reference;
  final String? virtue;
  final String? sourceBook;
  final String? hadithNumber;
  final String? grade;
  final List<String> tags;
  final String? timeWindow;
  final String? audioUrl;
  final bool isQuran;
  final int order;

  int get effectiveRepeat => repeat < 1 ? 1 : repeat;

  String get sourceLine {
    final parts = <String>[
      if (sourceBook != null && sourceBook!.isNotEmpty) sourceBook!,
      if (hadithNumber != null && hadithNumber!.isNotEmpty)
        'حديث $hadithNumber',
      if (grade != null && grade!.isNotEmpty) grade!,
    ];
    if (parts.isNotEmpty) return parts.join(' — ');
    return reference ?? '';
  }
}
