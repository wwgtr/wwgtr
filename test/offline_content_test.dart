import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_quran/app/models/mafatih.dart';
import 'package:my_quran/app/models/offline_tafsir.dart';

Map<String, dynamic> _loadGz(String path) {
  final bytes = const GZipDecoder().decodeBytes(File(path).readAsBytesSync());
  return jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
}

String _surahPath(String dir, int surah, {String prefix = ''}) =>
    'assets/$dir/$prefix${surah.toString().padLeft(3, '0')}.json.gz';

void main() {
  test('tafsir catalogue lists every bundled book', () {
    final raw = File('assets/tafsir/books.json').readAsStringSync();
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final books = (decoded['books'] as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(TafsirBookInfo.fromJson)
        .toList();

    expect(books.length, 5);
    expect(
      books.map((book) => book.id),
      containsAll(<String>['mizan', 'amthal', 'majma', 'noor', 'akhar']),
    );
    for (final book in books) {
      expect(book.title, isNotEmpty);
      expect(book.surahCount, 114);
    }
  });

  test('mizan surah 1 covers al-Fatiha verses', () {
    final content = TafsirSurahContent.fromJson(
      _loadGz(_surahPath('tafsir/mizan', 1)),
    );

    expect(content.book, 'mizan');
    expect(content.surah, 1);
    expect(content.forAyah(1), isNotEmpty);
    expect(content.forAyah(2), isNotEmpty);
    expect(content.forAyah(7).first.text, contains('صِراطَ'));
  });

  test("Karbasi i'rab parses the word-by-word analysis", () {
    final surah = IrabSurah.fromJson(_loadGz(_surahPath('irab', 1)));

    final ayah = surah.forAyah(2);
    expect(ayah, isNotNull);
    expect(ayah!.words, isNotEmpty);
    expect(ayah.words.first.word, isNotEmpty);
    expect(ayah.words.first.irab, isNotEmpty);
    expect(ayah.text, contains('ٱلْحَمْدُ'));
  });

  test('all bundled surah files exist', () {
    for (final book in <String>['mizan', 'amthal', 'majma', 'noor', 'akhar']) {
      for (var surah = 1; surah <= 114; surah++) {
        final path = _surahPath('tafsir/$book', surah);
        expect(File(path).existsSync(), isTrue, reason: path);
      }
    }
    for (var surah = 1; surah <= 114; surah++) {
      final path = _surahPath('irab', surah);
      expect(File(path).existsSync(), isTrue, reason: path);
    }
  });

  test('mafatih index lists every part and section', () {
    final raw = File('assets/mafatih/index.json').readAsStringSync();
    final info = MafatihInfo.fromJson(jsonDecode(raw) as Map<String, dynamic>);

    expect(info.title, contains('مفاتيح'));
    expect(info.author, isNotEmpty);
    expect(info.parts.length, greaterThanOrEqualTo(10));
    final groups = info.parts.map((part) => part.group).toSet();
    expect(
      groups,
      containsAll(<String>[
        'المقدمات',
        'مفاتيح الجنان',
        'الباقيات الصالحات',
        'الفهارس',
      ]),
    );
    for (final part in info.parts) {
      expect(part.title, isNotEmpty);
      expect(part.title, isNot(startsWith('#')));
    }
    final sections = info.parts.expand((part) => part.sections).toList();
    expect(sections.length, greaterThanOrEqualTo(100));
    for (final section in sections) {
      expect(section.id, isNotEmpty);
      expect(section.title, isNotEmpty);
    }
  });

  test('mafatih book bundles the full copyable text', () {
    final book = MafatihBook.fromJson(
      _loadGz('assets/mafatih/mafatih.json.gz'),
    );

    expect(book.parts.length, greaterThanOrEqualTo(10));
    var sectionCount = 0;
    var totalChars = 0;
    for (final part in book.parts) {
      for (final section in part.sections) {
        sectionCount++;
        totalChars += section.intro.length;
        totalChars += section.items.fold<int>(
          0,
          (sum, item) => sum + item.text.length,
        );
      }
    }
    expect(sectionCount, greaterThanOrEqualTo(100));
    expect(totalChars, greaterThan(500000));

    final items = book.parts
        .expand((part) => part.sections)
        .expand((section) => section.items)
        .toList();
    expect(
      items.where((item) => item.type.isNotEmpty).length,
      greaterThan(500),
    );
    expect(
      items.where((item) => item.footnotes.isNotEmpty).length,
      greaterThan(50),
    );
  });
}
