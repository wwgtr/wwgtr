import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_quran/app/widgets/tech_castle_dialog.dart';

void main() {
  testWidgets('renders the invitation title, message and both actions', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: TechCastleDialog())),
    );

    expect(find.text('قلعة التقنيات'), findsOneWidget);
    expect(
      find.text('اشترك للمزيد من التطبيقات الفريدة والمميزة والمجانية تماماً'),
      findsOneWidget,
    );
    expect(find.text('اشتراك'), findsOneWidget);
    expect(find.text('لاحقاً'), findsOneWidget);
  });

  testWidgets('the "later" action closes the dialog', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => const TechCastleDialog(),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('قلعة التقنيات'), findsOneWidget);

    await tester.tap(find.text('لاحقاً'));
    await tester.pumpAndSettle();
    expect(find.text('قلعة التقنيات'), findsNothing);
  });
}
