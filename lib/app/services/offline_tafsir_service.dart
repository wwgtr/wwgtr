import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:my_quran/app/models/offline_tafsir.dart';

/// Loads the tafsir books bundled with the app (fully offline, no download).
///
/// Each book ships one gzip-compressed JSON document per surah so only the
/// requested surah is decompressed and kept in memory.
class OfflineTafsirService {
  OfflineTafsirService._();

  static final OfflineTafsirService instance = OfflineTafsirService._();

  static const String _booksAsset = 'assets/tafsir/books.json';
  static const int _maxCachedSurahs = 6;

  List<TafsirBookInfo>? _books;

  /// Insertion-ordered cache used as a tiny LRU.
  final Map<String, TafsirSurahContent?> _cache = {};

  Future<List<TafsirBookInfo>> books() async {
    final cached = _books;
    if (cached != null) return cached;

    try {
      final raw = await rootBundle.loadString(_booksAsset);
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final list = (decoded['books'] as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(TafsirBookInfo.fromJson)
          .where((book) => book.id.isNotEmpty)
          .toList(growable: false);
      _books = list;
      return list;
    } catch (error) {
      debugPrint('OfflineTafsirService books error: $error');
      return const [];
    }
  }

  static String _assetPath(String bookId, int surah) =>
      'assets/tafsir/$bookId/${surah.toString().padLeft(3, '0')}.json.gz';

  /// Returns the bundled tafsir of [surah] for [bookId], or null when absent.
  Future<TafsirSurahContent?> load(String bookId, int surah) async {
    final key = '${bookId}_$surah';
    if (_cache.containsKey(key)) return _cache[key];

    TafsirSurahContent? content;
    try {
      final data = await rootBundle.load(_assetPath(bookId, surah));
      final bytes = const GZipDecoder().decodeBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
      content = TafsirSurahContent.fromJson(
        jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>,
      );
    } catch (error) {
      debugPrint('OfflineTafsirService load error ($bookId $surah): $error');
      content = null;
    }

    _cache[key] = content;
    if (_cache.length > _maxCachedSurahs) {
      _cache.remove(_cache.keys.first);
    }
    return content;
  }
}
