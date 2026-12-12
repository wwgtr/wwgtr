import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_quran/app/models/adhan.dart';
import 'package:my_quran/app/models/ahkam.dart';
import 'package:my_quran/app/models/duaa.dart';
import 'package:my_quran/app/models/hijri.dart';

void main() {
  Map<String, dynamic> readJson(String name) {
    final file = File('assets/data/$name');
    return jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  }

  test('hijri calendar asset parses and locates today', () {
    final calendar = HijriCalendar.fromJson(readJson('hijri_1448.json'));

    expect(calendar.yearHijri, 1448);
    expect(calendar.months, hasLength(12));
    expect(calendar.yearGregorian, isNotEmpty);

    final first = calendar.months.first;
    expect(first.days, isNotEmpty);
    expect(first.days.first.isoDate, matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));

    final located = calendar.locate(DateTime(2026, 9, 12));
    expect(located, isNotNull);
    expect(located!.day.hijriDay, 29);

    expect(calendar.upcomingEvents(DateTime(2026, 9, 12)), isNotEmpty);
  });

  test('ahkam book asset parses with the full wisdom count', () {
    final book = AhkamBook.fromJson(readJson('ahkam_ali.json'));

    expect(book.chapters, isNotEmpty);
    expect(book.total, greaterThan(0));
    expect(book.all, hasLength(book.total));
    expect(book.all.first.text, isNotEmpty);
    expect(book.hekmaOfDay(DateTime(2026, 9, 12)), isNotNull);
  });

  test('adhan reciter catalogue parses with valid urls', () {
    final raw = File('assets/data/adhan_reciters.json').readAsStringSync();
    final decoded = jsonDecode(raw) as List<dynamic>;
    final reciters = decoded
        .whereType<Map<String, dynamic>>()
        .map(AdhanReciter.fromJson)
        .toList();

    expect(reciters, isNotEmpty);
    expect(reciters.length, greaterThanOrEqualTo(100));
    final ids = <String>{};
    for (final reciter in reciters) {
      expect(reciter.id, isNotEmpty);
      expect(reciter.name, isNotEmpty);
      expect(reciter.audioUrl, startsWith('https://'));
      expect(ids.add(reciter.id), isTrue, reason: 'duplicate id ${reciter.id}');
      expect(
        RegExp(r'\.(mp3|m4a|ogg|wav|aac)$').hasMatch(reciter.audioUrl),
        isTrue,
        reason: 'unexpected audio format for ${reciter.id}',
      );
    }
    expect(
      AdhanReciter.fromJson(decoded.first as Map<String, dynamic>).name,
      isNotEmpty,
    );
  });

  test('duas and ziyarat catalogue parses without duplicates', () {
    final book = DuaaBook.fromJson(readJson('duaas.json'));

    expect(book.items, hasLength(greaterThan(50)));
    expect(book.duas, isNotEmpty);
    expect(book.ziyarat, isNotEmpty);
    final sahifa = book.items
        .where((entry) => entry.category == DuaaCategory.sahifa)
        .toList();
    final munajat = book.items
        .where((entry) => entry.category == DuaaCategory.munajat)
        .toList();
    final wasaya = book.items
        .where((entry) => entry.category == DuaaCategory.wasaya)
        .toList();
    expect(sahifa, hasLength(54));
    expect(munajat, hasLength(15));
    expect(wasaya, hasLength(6));
    for (final entry in [...sahifa, ...munajat, ...wasaya]) {
      expect(entry.hasSource, isTrue, reason: entry.id);
      expect(entry.hasImam, isTrue, reason: entry.id);
    }
    expect(book.imams, isNotEmpty);
    expect(book.imams.first, 'النبي محمد (ص)');
    for (final entry in book.ziyarat.where((entry) => entry.hasAudio)) {
      expect(entry.audioUrl, isNotEmpty);
    }

    final titles = book.items.map((entry) => normalizeArabic(entry.title));
    expect(titles.toSet(), hasLength(book.items.length));

    for (final entry in book.items) {
      expect(entry.id, isNotEmpty);
      expect(entry.title, isNotEmpty);
      expect(entry.text.length, greaterThan(50));
    }

    expect(normalizeArabic('وَلِيِّ'), 'ولي');
  });

  test('adhkar catalogue is complete with balanced verse markers', () {
    final data = readJson('adhkar.json');
    final categories = (data['categories'] as List<dynamic>)
        .cast<Map<String, dynamic>>();
    expect(categories.length, greaterThanOrEqualTo(20));

    for (final category in categories) {
      final id = category['id'] as String;
      final items = (category['items'] as List<dynamic>)
          .cast<Map<String, dynamic>>();
      expect(items, isNotEmpty, reason: id);
      for (final item in items) {
        final itemId = item['id'] as String;
        final text = item['text'] as String;
        expect(text.trim(), isNotEmpty, reason: itemId);
        expect(
          text.contains('...'),
          isFalse,
          reason: '$itemId still contains an ellipsis omission',
        );
        expect(
          '\uFD3F'.allMatches(text).length,
          '\uFD3E'.allMatches(text).length,
          reason: '$itemId has unbalanced Quranic verse markers',
        );
        expect((item['repeat'] as num).toInt(), greaterThan(0), reason: itemId);
      }
    }
  });
}
