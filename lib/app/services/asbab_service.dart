import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:my_quran/app/models/study.dart';

/// Loads the bundled occasions of revelation (أسباب النزول), fully offline.
class AsbabService {
  AsbabService._();

  static final AsbabService instance = AsbabService._();

  static const String _asset = 'assets/data/asbab.json.gz';

  Map<String, List<String>>? _data;

  static String _key(int surah, int ayah) => '$surah:$ayah';

  Future<Map<String, List<String>>> _ensure() async {
    final cached = _data;
    if (cached != null) return cached;

    try {
      final raw = await rootBundle.load(_asset);
      final bytes = const GZipDecoder().decodeBytes(
        raw.buffer.asUint8List(raw.offsetInBytes, raw.lengthInBytes),
      );
      final decoded = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      final map = <String, List<String>>{
        for (final entry in decoded.entries)
          entry.key: (entry.value as List<dynamic>).whereType<String>().toList(
            growable: false,
          ),
      };
      _data = map;
      return map;
    } catch (error) {
      debugPrint('AsbabService load error: $error');
      return const {};
    }
  }

  /// Returns the occasions of revelation of a verse (may be empty).
  Future<AsbabEntry> load(int surah, int ayah) async {
    final data = await _ensure();
    return AsbabEntry(
      surah: surah,
      ayah: ayah,
      occasions: data[_key(surah, ayah)] ?? const [],
    );
  }
}
