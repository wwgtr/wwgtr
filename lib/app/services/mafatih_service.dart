import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'package:my_quran/app/models/mafatih.dart';
import 'package:my_quran/app/models/duaa.dart' show normalizeArabic;

/// Loads the bundled full text of Mafatih al-Jinan lazily and keeps it in
/// memory so that navigating between sections stays instant.
class MafatihService {
  MafatihService._();

  static final MafatihService instance = MafatihService._();

  static const String _indexAsset = 'assets/mafatih/index.json';
  static const String _bookAsset = 'assets/mafatih/mafatih.json.gz';

  MafatihInfo? _info;
  MafatihBook? _book;
  Future<MafatihInfo>? _infoPending;
  Future<MafatihBook>? _bookPending;

  Future<MafatihInfo> info() {
    final cached = _info;
    if (cached != null) return Future<MafatihInfo>.value(cached);
    return _infoPending ??= rootBundle.loadString(_indexAsset).then((raw) {
      final info = MafatihInfo.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
      _info = info;
      return info;
    });
  }

  Future<MafatihBook> book() {
    final cached = _book;
    if (cached != null) return Future<MafatihBook>.value(cached);
    return _bookPending ??= rootBundle.load(_bookAsset).then((data) {
      final bytes = const GZipDecoder().decodeBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
      final book = MafatihBook.fromJson(
        jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>,
      );
      _book = book;
      return book;
    });
  }

  /// Flattens every section into a searchable record.
  Future<List<MafatihSection>> allSections() async {
    final book = await this.book();
    return [for (final part in book.parts) ...part.sections];
  }

  /// Normalized haystack for a section: title, intro and all item text.
  static String haystack(MafatihSection section) {
    final buffer = StringBuffer(section.title)
      ..write(' ')
      ..write(section.intro);
    for (final item in section.items) {
      buffer
        ..write(' ')
        ..write(item.title)
        ..write(' ')
        ..write(item.text);
      for (final narration in item.narrations) {
        buffer
          ..write(' ')
          ..write(narration);
      }
      for (final footnote in item.footnotes) {
        buffer
          ..write(' ')
          ..write(footnote.text);
      }
    }
    return normalizeArabic(buffer.toString());
  }
}
