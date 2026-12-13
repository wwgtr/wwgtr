import 'package:flutter_test/flutter_test.dart';
import 'package:my_quran/app/services/quran_reference_resolver.dart';
import 'package:my_quran/quran/quran.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('QuranReferenceResolver', () {
    testWidgets('resolves an unambiguous quote to its real verse', (
      tester,
    ) async {
      await tester.runAsync(() => Quran.instance.initialize());

      // "إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ" is Al-Fatiha 1:5, quoted
      // the way the bundled tafsirs write it (plain orthography, a space
      // after the "و" conjunction rather than joined to the next word).
      final target = QuranReferenceResolver.instance.resolve(
        'إِيَّاكَ نَعْبُدُ وَ إِيَّاكَ نَسْتَعِينُ',
      );
      expect(target, (surah: 1, ayah: 5));
    });

    test('never resolves a quote shorter than the confidence floor', () {
      expect(QuranReferenceResolver.instance.resolve('قال'), isNull);
    });

    test('normalizes away diacritics, hamza and Persian letter forms', () {
      const withTashkeel = 'الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ';
      const plain = 'الحمد لله رب العالمين';
      expect(
        QuranReferenceResolver.normalize(withTashkeel),
        QuranReferenceResolver.normalize(plain),
      );
      expect(
        QuranReferenceResolver.normalize('علی'),
        QuranReferenceResolver.normalize('علي'),
      );
    });
  });
}
