import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_quran/app/models/study.dart';
import 'package:my_quran/app/pages/adhkar/adhkar_category_page.dart';
import 'package:my_quran/app/pages/adhkar/adhkar_widgets.dart';
import 'package:my_quran/app/services/adhkar_progress_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    AdhkarProgressService.instance.debugResetInMemory();
  });

  testWidgets('tapping a dhikr card increments and completes it', (
    tester,
  ) async {
    const category = AdhkarCategory(
      id: 'test',
      title: 'اختبار',
      icon: 'auto_awesome',
      items: [
        AdhkarItem(id: 'test_one', text: 'سُبْحَانَ اللَّهِ.', repeat: 2),
      ],
    );

    await tester.pumpWidget(
      const MaterialApp(home: AdhkarCategoryPage(category: category)),
    );
    await tester.pumpAndSettle();

    expect(find.byType(DhikrCard), findsOneWidget);
    expect(find.text('٠ / ٢'), findsOneWidget);

    await tester.tap(find.byType(DhikrCard));
    await tester.pumpAndSettle();
    expect(find.text('١ / ٢'), findsOneWidget);

    await tester.tap(find.byType(DhikrCard));
    await tester.pumpAndSettle();
    expect(find.text('٢ / ٢'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
  });
}
