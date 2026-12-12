import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_quran/app/pages/adhkar/adhkar_home_page.dart';
import 'package:my_quran/app/services/adhkar_progress_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    AdhkarProgressService.instance.debugResetInMemory();
  });

  testWidgets('the adhkar hub lists the bundled categories', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: AdhkarHomePage(embedded: true))),
    );
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(seconds: 2));
    });
    await tester.pump();

    expect(find.text('أذكار الصباح'), findsWidgets);
    expect(find.text('المجموعات'), findsOneWidget);
  });
}
