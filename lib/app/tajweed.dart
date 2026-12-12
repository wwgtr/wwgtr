import 'package:flutter/material.dart';

/// The tajweed rules the reader can colour.
///
/// Detection is heuristic and works on the Uthmani text itself (letters plus
/// their combining marks), so no extra dataset is needed and the same code
/// works for every riwayah. It intentionally covers the rules that are most
/// useful while reading; it is a reading aid, not a substitute for a teacher.
enum TajweedRule {
  madd,
  ghunnah,
  qalqalah,
  idgham,
  ikhfa,
  iqlab,
  izhar;

  String get label => switch (this) {
    TajweedRule.madd => 'المد',
    TajweedRule.ghunnah => 'الغنة',
    TajweedRule.qalqalah => 'القلقلة',
    TajweedRule.idgham => 'الإدغام',
    TajweedRule.ikhfa => 'الإخفاء',
    TajweedRule.iqlab => 'الإقلاب',
    TajweedRule.izhar => 'الإظهار',
  };

  /// A colour that stays legible on both light and dark reader backgrounds.
  Color colorFor(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    return switch (this) {
      TajweedRule.madd =>
        dark ? const Color(0xFF82B1FF) : const Color(0xFF1565C0),
      TajweedRule.ghunnah =>
        dark ? const Color(0xFF81C784) : const Color(0xFF2E7D32),
      TajweedRule.qalqalah =>
        dark ? const Color(0xFFFF8A80) : const Color(0xFFC62828),
      TajweedRule.idgham =>
        dark ? const Color(0xFFCE93D8) : const Color(0xFF6A1B9A),
      TajweedRule.ikhfa =>
        dark ? const Color(0xFF80CBC4) : const Color(0xFF00695C),
      TajweedRule.iqlab =>
        dark ? const Color(0xFFFFCC80) : const Color(0xFFB26A00),
      TajweedRule.izhar =>
        dark ? const Color(0xFFB0BEC5) : const Color(0xFF455A64),
    };
  }
}

/// A contiguous piece of text that carries [rule], or `null` for plain text.
@immutable
class TajweedSpan {
  const TajweedSpan({required this.start, required this.end, this.rule});

  final int start;
  final int end;
  final TajweedRule? rule;
}

/// Splits [text] into contiguous spans, each tagged with a tajweed rule when
/// one applies. The returned spans always cover the whole string in order, so
/// `text.substring(span.start, span.end)` reproduces it exactly.
List<TajweedSpan> tajweedSpans(String text) {
  if (text.isEmpty) return const [];

  final tokens = _tokenize(text);
  if (tokens.isEmpty) return const [];

  final spans = <TajweedSpan>[];
  int runStart = tokens.first.start;
  TajweedRule? runRule = _ruleFor(tokens, 0);

  for (var i = 1; i < tokens.length; i++) {
    final rule = _ruleFor(tokens, i);
    if (rule == runRule) continue;
    spans.add(
      TajweedSpan(start: runStart, end: tokens[i].start, rule: runRule),
    );
    runStart = tokens[i].start;
    runRule = rule;
  }
  spans.add(TajweedSpan(start: runStart, end: tokens.last.end, rule: runRule));
  return spans;
}

/// Like [tajweedSpans], but also supports visual texts that are not encoded
/// as normal Arabic letters.
///
/// Some mushaf fonts (for example the KFGQPC "smart" Hafs font) map each glyph
/// to a Private Use Area code point, so the verse text carries no letters or
/// marks that can be analysed. In that case the rules are detected on
/// [referenceText] (the standard Uthmani text of the same verse) and mapped
/// word by word onto [displayText].
List<TajweedSpan> tajweedSpansForVerse(
  String displayText, {
  String? referenceText,
}) {
  final direct = tajweedSpans(displayText);
  if (direct.any((span) => span.rule != null)) return direct;
  if (referenceText == null || referenceText.trim().isEmpty) return direct;

  final mapped = _mapSpansFromReference(displayText, referenceText);
  return mapped ?? direct;
}

List<TajweedSpan>? _mapSpansFromReference(String display, String reference) {
  final displayWords = _wordRanges(display, requireArabicLetter: false);
  final referenceWords = _wordRanges(reference, requireArabicLetter: true);
  if (displayWords.isEmpty || displayWords.length != referenceWords.length) {
    return null;
  }

  final referenceSpans = tajweedSpans(reference);
  final rules = List<TajweedRule?>.filled(display.length, null);

  for (var i = 0; i < referenceWords.length; i++) {
    final ref = referenceWords[i];
    final vis = displayWords[i];
    final refLength = ref.end - ref.start;
    final visLength = vis.end - vis.start;
    if (refLength <= 0 || visLength <= 0) continue;

    for (final span in referenceSpans) {
      final rule = span.rule;
      if (rule == null) continue;
      if (span.end <= ref.start || span.start >= ref.end) continue;

      final localStart =
          (span.start < ref.start ? ref.start : span.start) - ref.start;
      final localEnd = (span.end > ref.end ? ref.end : span.end) - ref.start;

      var start = vis.start + (localStart * visLength ~/ refLength);
      var end = vis.start + (localEnd * visLength ~/ refLength);
      if (start >= vis.end) start = vis.end - 1;
      if (end <= start) end = start + 1;
      if (end > vis.end) end = vis.end;
      for (var k = start; k < end; k++) {
        rules[k] = rule;
      }
    }
  }

  final spans = <TajweedSpan>[];
  var runStart = 0;
  TajweedRule? runRule = rules.first;
  for (var i = 1; i < display.length; i++) {
    if (rules[i] == runRule) continue;
    spans.add(TajweedSpan(start: runStart, end: i, rule: runRule));
    runStart = i;
    runRule = rules[i];
  }
  spans.add(TajweedSpan(start: runStart, end: display.length, rule: runRule));
  return spans;
}

List<({int start, int end})> _wordRanges(
  String text, {
  required bool requireArabicLetter,
}) {
  final ranges = <({int start, int end})>[];
  int? start;

  for (var i = 0; i <= text.length; i++) {
    final isSpace = i == text.length || _isWhitespace(text.codeUnitAt(i));
    if (!isSpace) {
      start ??= i;
      continue;
    }
    if (start == null) continue;

    final rawStart = start;
    start = null;
    var wordStart = rawStart;
    var wordEnd = i;
    while (wordStart < wordEnd && _isBidiControl(text.codeUnitAt(wordStart))) {
      wordStart++;
    }
    while (wordEnd > wordStart &&
        _isBidiControl(text.codeUnitAt(wordEnd - 1))) {
      wordEnd--;
    }
    if (wordStart >= wordEnd) continue;
    if (requireArabicLetter && !_hasArabicLetter(text, wordStart, wordEnd)) {
      continue;
    }
    ranges.add((start: wordStart, end: wordEnd));
  }
  return ranges;
}

bool _hasArabicLetter(String text, int start, int end) {
  for (var i = start; i < end; i++) {
    if (_isLetterUnit(text.codeUnitAt(i))) return true;
  }
  return false;
}

bool _isWhitespace(int unit) {
  return unit == 0x20 ||
      unit == 0x09 ||
      unit == 0x0A ||
      unit == 0x0D ||
      unit == 0xA0 ||
      unit == 0x2028 ||
      unit == 0x2029 ||
      unit == 0x202F ||
      unit == 0x205F ||
      unit == 0x3000 ||
      unit == 0xFEFF ||
      (unit >= 0x2000 && unit <= 0x200A);
}

bool _isBidiControl(int unit) {
  return unit == 0x061C ||
      unit == 0x200E ||
      unit == 0x200F ||
      (unit >= 0x202A && unit <= 0x202E) ||
      (unit >= 0x2066 && unit <= 0x2069);
}

class _Token {
  _Token({required this.start, required this.base}) : end = start + 1;

  final int start;
  int end;
  final String base;
  final StringBuffer marks = StringBuffer();

  bool has(String mark) => marks.toString().contains(mark);
}

List<_Token> _tokenize(String text) {
  final tokens = <_Token>[];
  for (var i = 0; i < text.length; i++) {
    final unit = text.codeUnitAt(i);
    if (_isMark(unit) && tokens.isNotEmpty) {
      tokens.last
        ..marks.writeCharCode(unit)
        ..end = i + 1;
    } else {
      tokens.add(_Token(start: i, base: String.fromCharCode(unit)));
    }
  }
  return tokens;
}

const String _sukun = '\u0652';
const String _shadda = '\u0651';
const String _superscriptAlef = '\u0670';
const String _maddah = '\u0653';
const String _smallHighMadda = '\u06E4';
const Set<String> _tanween = {'\u064B', '\u064C', '\u064D'};

const Set<String> _qalqalahLetters = {'ق', 'ط', 'ب', 'ج', 'د'};
const Set<String> _idghamLetters = {'ي', 'ر', 'م', 'ل', 'و', 'ن'};
const Set<String> _ikhfaLetters = {
  'ص',
  'ذ',
  'ث',
  'ك',
  'ج',
  'ش',
  'ق',
  'س',
  'د',
  'ط',
  'ز',
  'ف',
  'ت',
  'ض',
  'ظ',
};
const Set<String> _izharLetters = {'ء', 'ه', 'ع', 'ح', 'غ', 'خ'};

TajweedRule? _ruleFor(List<_Token> tokens, int index) {
  final token = tokens[index];
  final base = token.base;
  final marks = token.marks.toString();
  final hasTanween = marks.runes.any(
    (rune) => _tanween.contains(String.fromCharCode(rune)),
  );
  final hasShortVowel =
      marks.contains('\u064E') ||
      marks.contains('\u064F') ||
      marks.contains('\u0650');
  // Uthmani script often omits the sukun: a consonant with no short vowel,
  // shadda or tanween is silent by default.
  final sakin =
      marks.contains(_sukun) ||
      (!hasShortVowel && !hasTanween && !token.has(_shadda));

  // Madd: written with a maddah sign or a superscript alef.
  if (base == 'آ' ||
      marks.contains(_superscriptAlef) ||
      marks.contains(_maddah) ||
      marks.contains(_smallHighMadda)) {
    return TajweedRule.madd;
  }

  // Qalqalah: one of ق ط ب ج د carrying a sukun.
  if (sakin && _qalqalahLetters.contains(base)) {
    return TajweedRule.qalqalah;
  }

  // Ghunnah: noon or meem with a shadda.
  if (token.has(_shadda) && (base == 'ن' || base == 'م')) {
    return TajweedRule.ghunnah;
  }

  final noonSakin = base == 'ن' && sakin;
  final meemSakin = base == 'م' && sakin;

  if (!noonSakin && !hasTanween && !meemSakin) return null;

  final next = _nextLetterBase(tokens, index);
  if (next == null) return null;

  if (noonSakin || hasTanween) {
    if (_idghamLetters.contains(next)) return TajweedRule.idgham;
    if (next == 'ب') return TajweedRule.iqlab;
    if (_ikhfaLetters.contains(next)) return TajweedRule.ikhfa;
    if (_izharLetters.contains(next)) return TajweedRule.izhar;
    return null;
  }

  // Meem sakinah follows the shafawi (labial) variants.
  if (next == 'م') return TajweedRule.idgham;
  if (next == 'ب') return TajweedRule.ikhfa;
  return null;
}

/// Returns the base letter of the next token that actually carries a letter,
/// skipping spaces, pauses and other separators between words.
String? _nextLetterBase(List<_Token> tokens, int index) {
  for (var i = index + 1; i < tokens.length; i++) {
    final base = tokens[i].base;
    if (_isLetter(base)) return base;
  }
  return null;
}

bool _isLetter(String base) {
  if (base.isEmpty) return false;
  return _isLetterUnit(base.codeUnitAt(0));
}

bool _isLetterUnit(int unit) {
  return (unit >= 0x0621 && unit <= 0x064A) ||
      (unit >= 0x0671 && unit <= 0x06D3) ||
      (unit >= 0x06FA && unit <= 0x06FF);
}

bool _isMark(int unit) {
  return (unit >= 0x0610 && unit <= 0x061A) ||
      (unit >= 0x064B && unit <= 0x065F) ||
      unit == 0x0670 ||
      unit == 0x06D6 ||
      (unit >= 0x06D7 && unit <= 0x06ED) ||
      unit == 0x06E5 ||
      unit == 0x06E6 ||
      (unit >= 0x08D3 && unit <= 0x08FF) ||
      // Tatweel is a joiner; keeping it with the previous letter lets the
      // madd mark (superscript alef) colour the whole elongation.
      unit == 0x0640;
}

/// A compact colour key for the tajweed rules.
class TajweedLegend extends StatelessWidget {
  const TajweedLegend({this.rules = TajweedRule.values, super.key});

  final List<TajweedRule> rules;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final rule in rules)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: rule.colorFor(brightness).withValues(alpha: 0.12),
              border: Border.all(
                color: rule.colorFor(brightness).withValues(alpha: 0.5),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: rule.colorFor(brightness),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  rule.label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: rule.colorFor(brightness),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
