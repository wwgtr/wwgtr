import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:my_quran/app/models/study.dart';
import 'package:my_quran/app/models/duaa.dart' show normalizeArabic;
import 'package:my_quran/app/models/sarf.dart';

/// Loads the bundled Quranic root lexicon (معجم الجذور), fully offline.
class LexiconService {
  LexiconService._();

  static final LexiconService instance = LexiconService._();

  static const String _asset = 'assets/data/lexicon.json.gz';

  Map<String, LexiconRoot>? _roots;

  Future<Map<String, LexiconRoot>> _ensure() async {
    final cached = _roots;
    if (cached != null) return cached;

    try {
      final raw = await rootBundle.load(_asset);
      final bytes = const GZipDecoder().decodeBytes(
        raw.buffer.asUint8List(raw.offsetInBytes, raw.lengthInBytes),
      );
      final decoded = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      final roots = <String, LexiconRoot>{
        for (final entry in decoded.entries)
          entry.key: LexiconRoot.fromJson(
            entry.key,
            entry.value as Map<String, dynamic>,
          ),
      };
      _roots = roots;
      return roots;
    } catch (error) {
      debugPrint('LexiconService load error: $error');
      return const {};
    }
  }

  /// Looks up a single root, or null when unknown.
  Future<LexiconRoot?> lookup(String root) async {
    final roots = await _ensure();
    return roots[root];
  }

  /// Searches roots whose spelling or one of their lemmas contains [query].
  Future<List<LexiconRoot>> search(String query, {int limit = 60}) async {
    final q = normalizeArabic(query.trim());
    if (q.isEmpty) return const [];
    final roots = await _ensure();
    final results = <LexiconRoot>[];
    for (final entry in roots.values) {
      if (normalizeArabic(entry.root).contains(q) ||
          entry.lemmas.any((l) => normalizeArabic(l).contains(q))) {
        results.add(entry);
        if (results.length >= limit) break;
      }
    }
    results.sort((a, b) => b.count.compareTo(a.count));
    return results;
  }

  /// All roots with their data, sorted by frequency (descending).
  Future<List<LexiconRoot>> all() async {
    final roots = await _ensure();
    final list = roots.values.toList()
      ..sort((a, b) => b.count.compareTo(a.count));
    return list;
  }

  /// Resolves the lexicon entry for every word of an analyzed verse.
  Future<List<LexiconWord>> forVerse(SarfAyah ayah) async {
    final roots = await _ensure();
    return [
      for (final word in ayah.words)
        LexiconWord(
          word: word.text,
          root: word.root,
          lemma: word.lemma,
          entry: word.root == null ? null : roots[word.root],
        ),
    ];
  }
}
