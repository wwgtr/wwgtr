import 'package:flutter/foundation.dart';

/// One morphological segment (stem, prefix or suffix) of an analyzed word.
@immutable
class SarfSegment {
  const SarfSegment({
    required this.form,
    required this.type,
    this.root,
    this.lemma,
    this.features = const [],
  });

  factory SarfSegment.fromJson(Map<String, dynamic> json) => SarfSegment(
    form: json['f'] as String? ?? '',
    type: json['t'] as String? ?? '',
    root: json['r'] as String?,
    lemma: json['l'] as String?,
    features:
        (json['x'] as List<dynamic>?)?.whereType<String>().toList(
          growable: false,
        ) ??
        const [],
  );

  final String form;
  final String type;
  final String? root;
  final String? lemma;
  final List<String> features;
}

/// A single analyzed word, made of one or more [segments].
@immutable
class SarfWord {
  const SarfWord({required this.segments});

  factory SarfWord.fromJson(List<dynamic> json) => SarfWord(
    segments: json
        .whereType<Map<String, dynamic>>()
        .map(SarfSegment.fromJson)
        .toList(growable: false),
  );

  final List<SarfSegment> segments;

  String get text => segments.map((s) => s.form).join();

  /// The first root found among the segments, if any.
  String? get root {
    for (final segment in segments) {
      final value = segment.root;
      if (value != null && value.isNotEmpty) return value;
    }
    return null;
  }

  /// The first lemma found among the segments, if any.
  String? get lemma {
    for (final segment in segments) {
      final value = segment.lemma;
      if (value != null && value.isNotEmpty) return value;
    }
    return null;
  }

  Iterable<String> get types => segments.map((s) => s.type);

  List<String> get features => [
    for (final segment in segments) ...segment.features,
  ];
}

/// The morphology of a single verse.
@immutable
class SarfAyah {
  const SarfAyah({required this.ayah, required this.words});

  factory SarfAyah.fromJson(Map<String, dynamic> json) => SarfAyah(
    ayah: json['a'] as int,
    words: (json['w'] as List<dynamic>)
        .whereType<List<dynamic>>()
        .map(SarfWord.fromJson)
        .toList(growable: false),
  );

  final int ayah;
  final List<SarfWord> words;

  String get text => words.map((w) => w.text).join(' ');
}

/// Bundled morphology of a single surah.
@immutable
class SarfSurah {
  const SarfSurah({required this.surah, required this.ayahs});

  factory SarfSurah.fromJson(Map<String, dynamic> json) => SarfSurah(
    surah: json['surah'] as int,
    ayahs: (json['ayahs'] as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(SarfAyah.fromJson)
        .toList(growable: false),
  );

  final int surah;
  final List<SarfAyah> ayahs;

  SarfAyah? forAyah(int ayah) {
    for (final item in ayahs) {
      if (item.ayah == ayah) return item;
    }
    return null;
  }
}
