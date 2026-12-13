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

  /// The `group` value of the part(s) holding the printed book's own table
  /// of contents (currently a single part, "الفهرس").
  static const String indexGroup = 'الفهارس';

  MafatihInfo? _info;
  MafatihBook? _book;
  Map<String, MafatihIndexTarget>? _indexTargets;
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

  /// Resolves each entry of the printed book's own "فهرس" (table of
  /// contents) to the section -- and, when the match is unambiguous, the
  /// exact item -- it actually refers to, keyed by the index entry's own id.
  ///
  /// The index was written for a paginated book and otherwise just shows a
  /// page number that means nothing inside the app. Matching is by exact
  /// title (ignoring diacritics, alef/yeh/taa-marbuta spelling variants and
  /// surrounding punctuation); an entry is only resolved when that title
  /// occurs in exactly one place in the rest of the book, so a tap never
  /// lands somewhere wrong -- an entry with no match, or more than one, is
  /// left unresolved rather than guessed.
  Future<Map<String, MafatihIndexTarget>> indexTargets() async {
    final cached = _indexTargets;
    if (cached != null) return cached;

    final book = await this.book();
    final candidates = <String, List<MafatihIndexTarget>>{};
    for (final part in book.parts) {
      if (part.group == indexGroup) continue;
      for (final section in part.sections) {
        final sectionKey = _indexKey(section.title);
        if (sectionKey.isNotEmpty) {
          (candidates[sectionKey] ??= []).add(
            MafatihIndexTarget(partTitle: part.title, section: section),
          );
        }
        for (final item in section.items) {
          final itemKey = _indexKey(item.title);
          if (itemKey.isEmpty) continue;
          (candidates[itemKey] ??= []).add(
            MafatihIndexTarget(
              partTitle: part.title,
              section: section,
              itemId: item.id,
            ),
          );
        }
      }
    }

    final resolved = <String, MafatihIndexTarget>{};
    for (final part in book.parts) {
      if (part.group != indexGroup) continue;
      for (final section in part.sections) {
        for (final item in section.items) {
          final matches = candidates[_indexKey(item.title)];
          if (matches != null && matches.length == 1) {
            resolved[item.id] = matches.single;
          }
        }
      }
    }
    return _indexTargets = resolved;
  }

  static final RegExp _indexPunctuation = RegExp('[()«»"“”]');
  static final RegExp _indexWhitespace = RegExp(r'\s+');

  static String _indexKey(String title) {
    final stripped = title.replaceAll(_indexPunctuation, '');
    return normalizeArabic(stripped).trim().replaceAll(_indexWhitespace, ' ');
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
