import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:my_quran/app/models/sarf.dart';

/// Loads the bundled morphology (صرف) of the Quran, fully offline.
///
/// Ships one gzip-compressed JSON document per surah so only the requested
/// surah is decompressed and kept in memory.
class SarfService {
  SarfService._();

  static final SarfService instance = SarfService._();

  static const int _maxCachedSurahs = 6;

  final Map<int, SarfSurah?> _cache = {};

  static String _assetPath(int surah) =>
      'assets/sarf/${surah.toString().padLeft(3, '0')}.json.gz';

  /// Returns the bundled morphology of [surah], or null when absent.
  Future<SarfSurah?> load(int surah) async {
    if (_cache.containsKey(surah)) return _cache[surah];

    SarfSurah? content;
    try {
      final data = await rootBundle.load(_assetPath(surah));
      final bytes = const GZipDecoder().decodeBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
      content = SarfSurah.fromJson(
        jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>,
      );
    } catch (error) {
      debugPrint('SarfService load error ($surah): $error');
      content = null;
    }

    _cache[surah] = content;
    if (_cache.length > _maxCachedSurahs) {
      _cache.remove(_cache.keys.first);
    }
    return content;
  }
}
