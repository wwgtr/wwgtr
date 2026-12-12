import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:my_quran/app/models/verse_explanation.dart';
import 'package:path_provider/path_provider.dart';

/// Fetches tafsir and translations for a verse from the public
/// AlQuran Cloud API, caching results on disk for offline reuse.
class TafsirService {
  TafsirService();

  static const String apiBase = 'https://api.alquran.cloud/v1/ayah';

  /// Editions requested together, in display order.
  static const List<({String id, String title})> editions = [
    (id: 'quran-simple', title: 'النص القرآني'),
    (id: 'ar.muyassar', title: 'التفسير الميسّر'),
    (id: 'ar.jalalayn', title: 'تفسير الجلالين'),
    (id: 'en.sahih', title: 'Saheeh International (EN)'),
  ];

  static String editionsParam = editions.map((e) => e.id).join(',');

  final Map<String, VerseExplanation> _memoryCache = {};

  static String _key(int surah, int ayah) => '$surah:$ayah';

  Future<File?> _cacheFile(int surah, int ayah) async {
    if (kIsWeb) return null;
    try {
      final dir = await getApplicationSupportDirectory();
      final cacheDir = Directory('${dir.path}/tafsir');
      if (!cacheDir.existsSync()) cacheDir.createSync(recursive: true);
      return File('${cacheDir.path}/${surah}_$ayah.json');
    } catch (error) {
      debugPrint('TafsirService cache dir error: $error');
      return null;
    }
  }

  /// Loads the explanation, preferring memory → disk → network.
  Future<VerseExplanation> load(int surah, int ayah) async {
    final key = _key(surah, ayah);
    final cached = _memoryCache[key];
    if (cached != null) return cached;

    final local = await _readCache(surah, ayah);
    if (local != null) {
      _memoryCache[key] = local;
      return local;
    }

    final remote = await _fetch(surah, ayah);
    _memoryCache[key] = remote;
    await _writeCache(surah, ayah, remote);
    return remote;
  }

  Future<VerseExplanation?> _readCache(int surah, int ayah) async {
    final file = await _cacheFile(surah, ayah);
    if (file == null || !file.existsSync()) return null;
    try {
      final raw = jsonDecode(await file.readAsString());
      return _parse(surah, ayah, raw as Map<String, dynamic>);
    } catch (error) {
      debugPrint('TafsirService cache read error: $error');
      return null;
    }
  }

  Future<void> _writeCache(
    int surah,
    int ayah,
    VerseExplanation explanation,
  ) async {
    final file = await _cacheFile(surah, ayah);
    if (file == null) return;
    try {
      await file.writeAsString(
        jsonEncode({
          'data': [
            for (final entry in explanation.entries)
              {
                'edition': {'identifier': entry.id, 'language': entry.language},
                'text': entry.text,
              },
          ],
        }),
      );
    } catch (error) {
      debugPrint('TafsirService cache write error: $error');
    }
  }

  Future<VerseExplanation> _fetch(int surah, int ayah) async {
    final uri = Uri.parse('$apiBase/$surah:$ayah/editions/$editionsParam');
    final response = await http.get(uri).timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) {
      throw HttpException('HTTP ${response.statusCode}');
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    return _parse(surah, ayah, decoded as Map<String, dynamic>);
  }

  VerseExplanation _parse(int surah, int ayah, Map<String, dynamic> json) =>
      parseEditions(surah, ayah, json);

  /// Parses an AlQuran Cloud `editions` payload. Exposed for unit testing.
  static VerseExplanation parseEditions(
    int surah,
    int ayah,
    Map<String, dynamic> json,
  ) {
    final data = json['data'];
    final entries = <VerseExplanationEntry>[];
    if (data is List) {
      for (final item in data) {
        if (item is! Map) continue;
        final edition = item['edition'];
        final id = edition is Map ? '${edition['identifier']}' : '';
        final language = edition is Map ? '${edition['language']}' : '';
        final text = item['text'];
        if (text is! String || text.trim().isEmpty) continue;
        entries.add(
          VerseExplanationEntry(
            id: id,
            title: _titleFor(id),
            text: text.trim(),
            language: language,
          ),
        );
      }
    }
    return VerseExplanation(surah: surah, ayah: ayah, entries: entries);
  }

  static String _titleFor(String id) {
    for (final edition in editions) {
      if (edition.id == id) return edition.title;
    }
    return id;
  }
}
