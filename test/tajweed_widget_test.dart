import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:my_quran/app/font_size_controller.dart';
import 'package:my_quran/app/pages/home_page.dart';
import 'package:my_quran/app/settings_controller.dart';
import 'package:my_quran/app/services/settings_service.dart';
import 'package:my_quran/app/tajweed.dart';
import 'package:my_quran/quran/quran.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  testWidgets('tajweed colours reach the rendered spans', (tester) async {
    debugPrint('STEP init quran');
    final fontSizes = FontSizeController();
    final settings = SettingsController(settingsService: SettingsService());
    await tester.runAsync(() async {
      await Quran.instance.initialize();
      await fontSizes.initialize();
    });
    debugPrint('STEP quran ready');

    final highlighted = ValueNotifier<({int surah, int verse})?>(null);
    final revision = ValueNotifier<int>(0);

    Widget build() => MaterialApp(
      theme: ThemeData.light(),
      home: Scaffold(
        body: QuranPageWidget(
          scaleFactor: 1,
          fontSizeController: fontSizes,
          pageNumber: 1,
          settingsController: settings,
          highlightedVerseListenable: highlighted,
          highlightedBlockKey: GlobalKey(),
          bookmarkRevision: revision,
          onVerseTap: (_, _) {},
          onJumpToAyah: (_, _) async {},
          onBookmarkChanged: () {},
        ),
      ),
    );

    await tester.pumpWidget(build());
    await tester.pump();
    debugPrint('STEP pumped');

    Set<Color> tajweedColoursInTree() {
      final colours = <Color>{};
      for (final rich in tester.widgetList<RichText>(find.byType(RichText))) {
        rich.text.visitChildren((span) {
          if (span is TextSpan && span.style?.color != null) {
            colours.add(span.style!.color!);
          }
          return true;
        });
      }
      return colours;
    }

    final lightColours = TajweedRule.values
        .map((rule) => rule.colorFor(Brightness.light))
        .toSet();

    expect(tajweedColoursInTree().intersection(lightColours), isEmpty);

    settings.tajweedColors = true;
    await tester.pump();
    await tester.pump();
    debugPrint('STEP toggled');

    expect(tajweedColoursInTree().intersection(lightColours), isNotEmpty);
  });
}
