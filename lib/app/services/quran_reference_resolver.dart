import 'package:my_quran/quran/quran.dart';

/// Resolves a quoted Qur'an fragment -- as it appears quoted with «»
/// guillemets inside the bundled tafsir books' own commentary, cross-
/// referencing another verse -- to the single verse it names.
///
/// The bundled tafsirs were digitized from Persian-sourced editions (mixed
/// Arabic/Persian ي/ی and ك/ک, stray zero-width joiners) and quote verses in
/// plain modern orthography, while the app's own Qur'an text keeps the
/// Uthmani rasm spelling -- so a normalized *substring* match is used rather
/// than requiring an exact one. A quote is only resolved when it matches
/// exactly one verse; an ambiguous or unmatched quote is left as plain text
/// rather than risk linking to the wrong place, the same principle used for
/// the Mafatih al-Jinan index.
class QuranReferenceResolver {
  QuranReferenceResolver._();
  static final QuranReferenceResolver instance = QuranReferenceResolver._();

  List<_IndexedVerse>? _verses;

  List<_IndexedVerse> _ensureIndex() {
    final cached = _verses;
    if (cached != null) return cached;
    final built = <_IndexedVerse>[];
    for (var surah = 1; surah <= 114; surah++) {
      final count = Quran.instance.getVerseCount(surah);
      for (var ayah = 1; ayah <= count; ayah++) {
        final text = Quran.instance.getVerseInPlainText(surah, ayah);
        if (text.isEmpty) continue;
        built.add(_IndexedVerse(surah, ayah, normalize(text)));
      }
    }
    _verses = built;
    return built;
  }

  /// Returns the single verse [quote] names, or `null` when it matches no
  /// verse or more than one.
  ({int surah, int ayah})? resolve(String quote) {
    final normalized = normalize(quote);
    if (normalized.length < 8) return null;
    ({int surah, int ayah})? found;
    for (final verse in _ensureIndex()) {
      final isMatch =
          verse.normalized == normalized ||
          verse.normalized.contains(normalized);
      if (isMatch) {
        if (found != null) return null;
        found = (surah: verse.surah, ayah: verse.ayah);
      }
    }
    return found;
  }

  static final RegExp _tashkeel = RegExp(
    '[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u08D4-\u08FF]',
  );
  static final RegExp _hamza = RegExp('[ءأؤإئٱ]');
  static final RegExp _whitespace = RegExp(r'\s+');

  /// Strips diacritics, unifies hamza forms and Arabic/Persian letter
  /// variants, drops zero-width joiners, and removes whitespace entirely --
  /// spacing around a conjunction like "و" varies between how the Qur'an is
  /// typeset and how tafsir authors quote it.
  static String normalize(String input) {
    var value = input.replaceAll(_tashkeel, '');
    value = value.replaceAll(_hamza, 'ا').replaceAll('آ', 'ا');
    value = value
        .replaceAll('ى', 'ي')
        .replaceAll('ی', 'ي')
        .replaceAll('ة', 'ه')
        .replaceAll('ک', 'ك')
        .replaceAll('ـ', '');
    value = String.fromCharCodes(
      value.runes.where((rune) {
        // Drop zero-width joiners/non-joiners and other invisible marks
        // that some digitized editions leave in the text.
        return rune != 0x200c &&
            rune != 0x200d &&
            rune != 0x200e &&
            rune != 0x200f;
      }),
    );
    value = value.replaceAll(_whitespace, '');
    return value.toLowerCase();
  }
}

class _IndexedVerse {
  const _IndexedVerse(this.surah, this.ayah, this.normalized);

  final int surah;
  final int ayah;
  final String normalized;
}
