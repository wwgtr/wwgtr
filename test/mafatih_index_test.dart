import 'package:flutter_test/flutter_test.dart';
import 'package:my_quran/app/services/mafatih_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final service = MafatihService.instance;

  group('MafatihService.indexTargets', () {
    test('resolves a meaningful share of the index without guessing', () async {
      final book = await service.book();
      final targets = await service.indexTargets();

      final indexPart = book.parts.firstWhere(
        (part) => part.group == MafatihService.indexGroup,
      );
      final indexItemIds = {
        for (final section in indexPart.sections)
          for (final item in section.items) item.id,
      };

      // Every resolved id must actually belong to the index part, and every
      // target must point somewhere outside the index itself.
      for (final entry in targets.entries) {
        expect(indexItemIds.contains(entry.key), isTrue);
        expect(entry.value.section.id, isNot(indexPart.sections.first.id));
      }

      // The data has hundreds of entries with exact-title matches elsewhere
      // in the book; resolving none would mean the matching logic broke,
      // and resolving all of them would mean it stopped requiring a unique
      // match (i.e. it started guessing).
      expect(targets.length, greaterThan(100));
      expect(targets.length, lessThan(indexItemIds.length));
    });

    test('a target section genuinely contains the matched item', () async {
      final targets = await service.indexTargets();
      final withItem = targets.values.where((t) => t.itemId != null);
      expect(withItem, isNotEmpty);
      for (final target in withItem.take(25)) {
        final found = target.section.items.any(
          (item) => item.id == target.itemId,
        );
        expect(found, isTrue, reason: 'missing ${target.itemId}');
      }
    });
  });
}
