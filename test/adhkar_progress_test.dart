import 'package:flutter_test/flutter_test.dart';
import 'package:my_quran/app/models/study.dart';
import 'package:my_quran/app/services/adhkar_progress_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

AdhkarCategory _category(String id, {List<AdhkarItem>? items}) =>
    AdhkarCategory(
      id: id,
      title: id,
      icon: 'auto_awesome',
      items:
          items ??
          <AdhkarItem>[AdhkarItem(id: '${id}_one', text: 'ذكر', repeat: 2)],
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AdhkarProgressService service;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    service = AdhkarProgressService.instance;
    service.debugResetInMemory();
  });

  test('increments persist and clamp at the recommended count', () async {
    const item = AdhkarItem(id: 'item_a', text: 'ذكر', repeat: 2);
    final now = DateTime(2026, 10, 20, 9);

    expect(await service.increment(item, now: now), isFalse);
    expect(service.countFor(item), 1);
    expect(await service.increment(item, now: now), isTrue);
    expect(service.countFor(item), 2);
    expect(await service.increment(item, now: now), isTrue);
    expect(service.countFor(item), 2);
    expect(service.isComplete(item), isTrue);

    service.debugResetInMemory();
    await service.ensureInitialized(now: now);
    expect(service.countFor(item), 2);
    expect(service.day, '2026-10-20');
  });

  test('resets counters on a new day and keeps the log', () async {
    const item = AdhkarItem(id: 'item_b', text: 'ذكر', repeat: 3);
    final dayOne = DateTime(2026, 10, 20, 9);
    final dayTwo = DateTime(2026, 10, 21, 9);

    await service.increment(item, now: dayOne);
    await service.increment(item, now: dayOne);
    expect(service.countFor(item), 2);
    expect(service.log['2026-10-20'], 2);

    await service.ensureInitialized(now: dayTwo);
    expect(service.countFor(item), 0);
    expect(service.day, '2026-10-21');
    expect(service.log['2026-10-20'], 2);
    expect(service.log['2026-10-21'], 0);

    await service.increment(item, now: dayTwo);
    expect(service.countFor(item), 1);
    expect(service.log['2026-10-21'], 1);
  });

  test('decrement and reset item update progress', () async {
    const item = AdhkarItem(id: 'item_c', text: 'ذكر', repeat: 2);
    final now = DateTime(2026, 10, 20, 9);

    await service.increment(item, now: now);
    await service.increment(item, now: now);
    await service.decrement(item, now: now);
    expect(service.countFor(item), 1);
    expect(service.isComplete(item), isFalse);

    await service.resetItem(item);
    expect(service.countFor(item), 0);
  });

  test('daily goal awards a streak once per day', () async {
    final morning = _category('morning');
    final evening = _category('evening');
    final categories = <AdhkarCategory>[morning, evening];
    final dayOne = DateTime(2026, 10, 20, 9);
    final dayTwo = DateTime(2026, 10, 21, 9);

    await service.ensureInitialized(now: dayOne);
    for (final category in categories) {
      for (final item in category.items) {
        for (var i = 0; i < item.effectiveRepeat; i++) {
          await service.increment(item, now: dayOne);
        }
      }
    }
    await service.syncToday(categories, now: dayOne);
    expect(service.isCategoryComplete(morning), isTrue);
    expect(service.isCategoryComplete(evening), isTrue);
    expect(service.streak, 1);

    await service.syncToday(categories, now: dayOne);
    expect(service.streak, 1);

    await service.ensureInitialized(now: dayTwo);
    for (final category in categories) {
      for (final item in category.items) {
        for (var i = 0; i < item.effectiveRepeat; i++) {
          await service.increment(item, now: dayTwo);
        }
      }
    }
    await service.syncToday(categories, now: dayTwo);
    expect(service.streak, 2);
  });

  test('font size is clamped and stored', () async {
    await service.ensureInitialized(now: DateTime(2026, 10, 20, 9));
    await service.setFontSize(50);
    expect(service.fontSize, 36);
    await service.setFontSize(10);
    expect(service.fontSize, 14);

    service.debugResetInMemory();
    await service.ensureInitialized(now: DateTime(2026, 10, 20, 9));
    expect(service.fontSize, 14);
  });

  test('restart today clears counters but keeps the streak', () async {
    final morning = _category('morning');
    final evening = _category('evening');
    final categories = <AdhkarCategory>[morning, evening];
    final now = DateTime(2026, 10, 20, 9);

    await service.ensureInitialized(now: now);
    for (final category in categories) {
      for (final item in category.items) {
        await service.increment(item, now: now);
        await service.increment(item, now: now);
      }
    }
    await service.syncToday(categories, now: now);
    expect(service.streak, 1);

    await service.restartToday(now: now);
    expect(service.counts, isEmpty);
    expect(service.streak, 1);
  });
}
