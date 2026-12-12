import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:my_quran/app/tajweed.dart';

void main() {
  late Map<String, dynamic> medina;
  late Map<String, dynamic> hafs;

  setUpAll(() {
    medina =
        jsonDecode(File('assets/quran.json').readAsStringSync())
            as Map<String, dynamic>;
    hafs =
        jsonDecode(File('assets/kfgqpc_hafs.json').readAsStringSync())
            as Map<String, dynamic>;
  });

  test('real Uthmani text produces tajweed rules', () {
    var total = 0;
    for (final surah in medina.values) {
      for (final text in (surah as Map<String, dynamic>).values) {
        total += tajweedSpans(
          text as String,
        ).where((span) => span.rule != null).length;
      }
    }
    expect(total, greaterThan(0));
  });

  test('glyph-encoded Hafs text is mapped word by word', () {
    var verses = 0;
    var withRules = 0;

    for (final surahKey in medina.keys) {
      final surahMedina = medina[surahKey] as Map<String, dynamic>;
      final surahHafs = hafs[surahKey] as Map<String, dynamic>;
      for (final verseKey in surahMedina.keys) {
        final reference = surahMedina[verseKey] as String;
        final display = surahHafs[verseKey] as String;
        final spans = tajweedSpansForVerse(display, referenceText: reference);

        expect(
          spans.map((s) => display.substring(s.start, s.end)).join(),
          display,
          reason: 'spans must cover $surahKey:$verseKey',
        );

        verses++;
        if (spans.any((span) => span.rule != null)) withRules++;
      }
    }

    expect(verses, 6236);
    expect(withRules / verses, greaterThan(0.90));
  });
}
