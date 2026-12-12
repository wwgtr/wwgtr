import 'package:flutter_test/flutter_test.dart';
import 'package:my_quran/app/tajweed.dart';

void main() {
  List<TajweedRule> rulesOf(String text) => [
    for (final span in tajweedSpans(text))
      if (span.rule != null) span.rule!,
  ];

  group('tajweedSpans', () {
    test('spans cover the whole text without gaps', () {
      const text = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ';
      final spans = tajweedSpans(text);
      expect(spans, isNotEmpty);
      expect(spans.first.start, 0);
      expect(spans.last.end, text.length);
      final rebuilt = spans.map((s) => text.substring(s.start, s.end)).join();
      expect(rebuilt, text);
      for (var i = 1; i < spans.length; i++) {
        expect(spans[i].start, spans[i - 1].end);
      }
    });

    test('detects madd with a superscript alef', () {
      expect(rulesOf('ٱلرَّحْمَـٰنِ'), contains(TajweedRule.madd));
    });

    test('detects madd on an alef with madda', () {
      expect(rulesOf('آمَنُوا'), contains(TajweedRule.madd));
    });

    test('detects ghunnah on a shadda noon', () {
      expect(rulesOf('إِنَّ'), contains(TajweedRule.ghunnah));
    });

    test('detects ghunnah on a shadda meem', () {
      expect(rulesOf('ثُمَّ'), contains(TajweedRule.ghunnah));
    });

    test('detects qalqalah on a qalqalah letter with sukun', () {
      expect(rulesOf('يَقْطَعُ'), contains(TajweedRule.qalqalah));
    });

    test('detects idgham after a sakin noon', () {
      expect(rulesOf('مِن رَّبِّهِمْ'), contains(TajweedRule.idgham));
    });

    test('detects iqlab before baa', () {
      expect(rulesOf('أَنبِئْهُم'), contains(TajweedRule.iqlab));
    });

    test('detects ikhfa before an ikhfa letter', () {
      expect(rulesOf('مِن قَبْلُ'), contains(TajweedRule.ikhfa));
    });

    test('detects izhar before a throat letter', () {
      expect(rulesOf('مِنْ هَادٍ'), contains(TajweedRule.izhar));
    });

    test('detects shafawi ikhfa from a sakin meem', () {
      expect(rulesOf('عَلَيْهِم بِ'), contains(TajweedRule.ikhfa));
    });

    test('detects shafawi idgham from a sakin meem', () {
      expect(rulesOf('لَهُم مَّا'), contains(TajweedRule.idgham));
    });

    test('plain text without marks yields no rules', () {
      expect(
        tajweedSpans('بِسْمِ'),
        everyElement(predicate<TajweedSpan>((s) => s.rule == null)),
      );
    });

    test('empty text yields no spans', () {
      expect(tajweedSpans(''), isEmpty);
    });
  });

  group('tajweedSpansForVerse', () {
    test('maps rules from Uthmani text onto glyph-encoded text', () {
      const reference = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ';
      const display =
          '\uEE4F\uE5A2\uEA16\uE21F \uEE4D '
          '\uEE8D\uE368 \uEE38\uE2AE\uE822\uE609\uE611\uE703';
      final spans = tajweedSpansForVerse(display, referenceText: reference);
      expect(spans.any((span) => span.rule != null), isTrue);
      expect(spans.first.start, 0);
      expect(spans.last.end, display.length);
      expect(
        spans.map((s) => display.substring(s.start, s.end)).join(),
        display,
      );
    });

    test('leaves the text plain when the word counts do not align', () {
      const display = '\uEE4F\uE5A2 \uEE4D';
      final spans = tajweedSpansForVerse(
        display,
        referenceText: 'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ',
      );
      expect(spans.every((span) => span.rule == null), isTrue);
    });

    test('uses direct detection when the text is already Uthmani', () {
      const reference = 'بِسْمِ ٱللَّهِ';
      final spans = tajweedSpansForVerse(
        'ٱلرَّحْمَـٰنِ',
        referenceText: reference,
      );
      expect(spans.any((span) => span.rule != null), isTrue);
    });
  });
}
