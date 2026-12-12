import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:my_quran/app/models/offline_tafsir.dart';

/// Loads the bundled i'rab (grammatical analysis) of the Quran, fully offline.
class IrabService {
  IrabService._();

  static final IrabService instance = IrabService._();

  static const int _maxCachedSurahs = 6;

  final Map<int, IrabSurah?> _cache = {};

  static String _assetPath(int surah) =>
      'assets/irab/${surah.toString().padLeft(3, '0')}.json.gz';

  /// Returns the bundled i'rab of [surah], or null when absent.
  Future<IrabSurah?> load(int surah) async {
    if (_cache.containsKey(surah)) return _cache[surah];

    IrabSurah? content;
    try {
      final data = await rootBundle.load(_assetPath(surah));
      final bytes = const GZipDecoder().decodeBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
      content = IrabSurah.fromJson(
        jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>,
      );
    } catch (error) {
      debugPrint('IrabService load error ($surah): $error');
      content = null;
    }

    _cache[surah] = content;
    if (_cache.length > _maxCachedSurahs) {
      _cache.remove(_cache.keys.first);
    }
    return content;
  }
}
