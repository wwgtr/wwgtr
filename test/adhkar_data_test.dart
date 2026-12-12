import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_quran/app/models/study.dart';

void main() {
  late List<AdhkarCategory> categories;

  setUpAll(() {
    final file = File('assets/data/adhkar.json');
    final decoded = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    categories = (decoded['categories'] as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(AdhkarCategory.fromJson)
        .toList(growable: false);
  });

  test('catalogue is complete and well formed', () {
    expect(categories.length, greaterThanOrEqualTo(20));
    final allItems = categories.expand((category) => category.items).toList();
    expect(allItems.length, greaterThanOrEqualTo(80));

    final categoryIds = <String>{};
    final itemIds = <String>{};
    for (final category in categories) {
      expect(category.id, isNotEmpty);
      expect(category.title, isNotEmpty);
      expect(category.items, isNotEmpty);
      expect(categoryIds.add(category.id), isTrue);
      expect(category.description, isNotNull);
      expect(
        category.timeWindow,
        isIn(const [
          'morning',
          'evening',
          'prayer',
          'sleep',
          'wake',
          'friday',
          'ramadan',
          'any',
        ]),
      );

      for (final item in category.items) {
        expect(item.id, isNotEmpty, reason: '${category.id} item id');
        expect(itemIds.add(item.id), isTrue, reason: 'duplicate ${item.id}');
        expect(item.text.trim(), isNotEmpty, reason: item.id);
        expect(item.repeat, greaterThanOrEqualTo(1), reason: item.id);
        expect(item.sourceLine.trim(), isNotEmpty, reason: item.id);
        expect(item.text, isNot(contains('...')), reason: item.id);
        expect(item.text, isNot(contains('…')), reason: item.id);
        expect(
          item.text.startsWith('قراءة '),
          isFalse,
          reason: '${item.id} is an instruction, not a dhikr',
        );
        if (item.isQuran) {
          expect(item.text.trim().startsWith('﴿'), isTrue, reason: item.id);
        }
      }
    }
  });

  test('sleep and prayer categories carry the full texts', () {
    AdhkarCategory category(String id) =>
        categories.firstWhere((entry) => entry.id == id);

    final sleep = category('sleep');
    final prayer = category('prayer');
    final sleepAyat = sleep.items.firstWhere(
      (item) => item.id == 'sleep_ayat_kursi',
    );
    final prayerAyat = prayer.items.firstWhere(
      (item) => item.id == 'prayer_ayat_kursi',
    );
    expect(sleepAyat.text, contains('وَسِعَ كُرْسِيُّهُ'));
    expect(prayerAyat.text, contains('وَسِعَ كُرْسِيُّهُ'));
    expect(sleepAyat.text.length, greaterThan(300));
    expect(prayerAyat.text, sleepAyat.text);

    for (final id in ['sleep_muawwidhat', 'prayer_muawwidhat']) {
      final item = (id.startsWith('sleep') ? sleep : prayer).items.firstWhere(
        (entry) => entry.id == id,
      );
      expect(item.text, contains('الْفَلَقِ'));
      expect(item.text, contains('النَّاسِ'));
    }
  });

  test('new categories are present in a stable order', () {
    final ids = categories.map((category) => category.id).toList();
    expect(ids, containsAll(<String>['wudu', 'adhan', 'food', 'travel']));
    expect(ids, containsAll(<String>['illness', 'ruqyah', 'tasbeeh']));
    final orders = categories.map((category) => category.order).toList();
    expect(orders, orderedEquals(<int>[...orders]..sort()));
  });
}
