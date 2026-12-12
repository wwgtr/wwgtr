import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_quran/app/pages/islamic_hub_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('hub page finishes loading without error', (tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.runAsync(() async {
      await tester.pumpWidget(const MaterialApp(home: IslamicHubPage()));
      await Future<void>.delayed(const Duration(seconds: 3));
    });
    await tester.pump();

    if (find.text('تعذّر تحميل البيانات').evaluate().isNotEmpty) {
      final errorText = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.data)
          .whereType<String>()
          .join(' | ');
      fail('hub page showed error screen: $errorText');
    }

    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
