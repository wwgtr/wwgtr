import 'package:flutter_test/flutter_test.dart';
import 'package:my_quran/app/services/dashboard_preferences_service.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    DashboardPreferencesService.instance.debugResetInMemory();
  });

  group('DashboardPreferences', () {
    test('defaults show every section in the curated order', () {
      const prefs = DashboardPreferences();

      expect(prefs.visibleOrder, DashboardPreferences.defaultOrder);
      expect(prefs.compact, isFalse);
      expect(prefs.smartOrder, isTrue);
    });

    test('json round-trips order, hidden sections and flags', () {
      const prefs = DashboardPreferences(
        order: [DashboardSection.adhkar, DashboardSection.continueReading],
        hidden: {DashboardSection.events},
        compact: true,
        smartOrder: false,
      );

      final restored = DashboardPreferences.fromJson(prefs.toJson());

      expect(restored.normalizedOrder.take(2), [
        DashboardSection.adhkar,
        DashboardSection.continueReading,
      ]);
      expect(restored.hidden, const {DashboardSection.events});
      expect(restored.compact, isTrue);
      expect(restored.smartOrder, isFalse);
    });

    test('missing sections are appended and unknown names ignored', () {
      final prefs = DashboardPreferences.fromJson(const {
        'order': ['adhkar', 'unknown', 'adhkar', 'journey'],
        'hidden': ['events', 'nope'],
      });

      expect(prefs.normalizedOrder.first, DashboardSection.adhkar);
      expect(prefs.normalizedOrder[1], DashboardSection.journey);
      expect(prefs.normalizedOrder.toSet(), DashboardSection.values.toSet());
      expect(prefs.hidden, {DashboardSection.events});
      expect(prefs.smartOrder, isTrue);
    });

    test('visibleOrder drops hidden sections without changing order', () {
      const prefs = DashboardPreferences(
        hidden: {DashboardSection.adhkar, DashboardSection.quickActions},
      );

      expect(prefs.visibleOrder, isNot(contains(DashboardSection.adhkar)));
      expect(
        prefs.visibleOrder,
        isNot(contains(DashboardSection.quickActions)),
      );
      expect(prefs.visibleOrder.first, DashboardSection.continueReading);
    });

    test('empty or malformed json falls back to defaults', () {
      final prefs = DashboardPreferences.fromJson(const {
        'order': 'not-a-list',
        'hidden': 3,
      });

      expect(prefs.normalizedOrder, DashboardPreferences.defaultOrder);
      expect(prefs.hidden, isEmpty);
    });
  });

  group('DashboardPreferencesService', () {
    test('reorders using the adjusted onReorderItem index', () async {
      final service = DashboardPreferencesService.instance;

      await service.reorder(0, 2);

      expect(service.value.normalizedOrder.take(3), [
        DashboardSection.adhkar,
        DashboardSection.prayerTimes,
        DashboardSection.continueReading,
      ]);
    });

    test('persists visibility, density and order across reloads', () async {
      final service = DashboardPreferencesService.instance;
      await service.setCompact(true);
      await service.toggleHidden(DashboardSection.events, true);
      await service.reorder(0, 1);

      service.debugResetInMemory();
      await service.ensureInitialized();

      expect(service.value.compact, isTrue);
      expect(service.value.hidden, {DashboardSection.events});
      expect(service.value.normalizedOrder.first, DashboardSection.adhkar);
    });

    test('reset restores the defaults', () async {
      final service = DashboardPreferencesService.instance;
      await service.setCompact(true);
      await service.toggleHidden(DashboardSection.adhkar, true);

      await service.reset();

      expect(service.value.compact, isFalse);
      expect(service.value.hidden, isEmpty);
      expect(service.value.normalizedOrder, DashboardPreferences.defaultOrder);
    });
  });
}
