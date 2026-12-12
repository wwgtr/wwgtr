import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_quran/app/models.dart';
import 'package:my_quran/app/models/reciter.dart';
import 'package:my_quran/app/search/processor.dart';
import 'package:my_quran/app/services/adhan_service.dart';
import 'package:my_quran/app/services/hijri_engine.dart';
import 'package:my_quran/app/services/recitation_service.dart';
import 'package:my_quran/app/services/reading_position_bookmarks_service.dart';
import 'package:my_quran/app/services/tafsir_service.dart';
import 'package:my_quran/app/services/tech_castle_link.dart';
import 'package:my_quran/app/utils.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ReadingPosition', () {
    test('json round-trips all fields', () {
      const position = ReadingPosition(
        pageNumber: 42,
        surahNumber: 3,
        verseNumber: 17,
        juzNumber: 3,
        hizbNumber: 5,
        hizbQuarter: 2,
      );

      final restored = ReadingPosition.fromJson(position.toJson());

      expect(restored.pageNumber, 42);
      expect(restored.surahNumber, 3);
      expect(restored.verseNumber, 17);
      expect(restored.juzNumber, 3);
      expect(restored.hizbNumber, 5);
      expect(restored.hizbQuarter, 2);
    });

    test('json tolerates missing hizb fields (legacy data)', () {
      final restored = ReadingPosition.fromJson({
        'pageNumber': 1,
        'surahNumber': 1,
        'verseNumber': 1,
        'juzNumber': 1,
      });

      expect(restored.hizbNumber, 1);
      expect(restored.hizbQuarter, 1);
    });
  });

  group('models', () {
    test('VerseNote json round-trips', () {
      final note = VerseNote(
        id: 'n1',
        surah: 2,
        verse: 255,
        text: 'ملاحظة',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026, 1, 2),
      );

      final restored = VerseNote.fromJson(note.toJson());

      expect(restored.id, 'n1');
      expect(restored.surah, 2);
      expect(restored.verse, 255);
      expect(restored.text, 'ملاحظة');
      expect(restored.createdAt, DateTime(2026));
      expect(restored.updatedAt, DateTime(2026, 1, 2));
    });

    test('VerseBookmark keeps legacy note for migration', () {
      final bookmark = VerseBookmark(
        id: 'b1',
        surah: 1,
        verse: 1,
        pageNumber: 1,
        createdAt: DateTime(2026),
        // Legacy note field is still written and must survive a round-trip.
        // ignore: deprecated_member_use_from_same_package
        note: 'قديمة',
        categoryId: 'c1',
      );

      final restored = VerseBookmark.fromJson(bookmark.toJson());

      // Legacy note field is still read back for migration coverage.
      // ignore: deprecated_member_use_from_same_package
      expect(restored.note, 'قديمة');
      expect(restored.categoryId, 'c1');
      expect(restored.updatedAt, bookmark.createdAt);
    });

    test('BookmarkCategory equality is id based', () {
      const a = BookmarkCategory(id: 'x', title: 'أ', color: Color(0xFF000000));
      const b = BookmarkCategory(id: 'x', title: 'ب', color: Color(0xFFFFFFFF));

      expect(a, equals(b));
      expect(a.hashCode, b.hashCode);
    });

    test('FontFamily helpers behave as expected', () {
      expect(FontFamily.defaultFontFamily, FontFamily.hafs);
      expect(FontFamily.warsh.isWarsh, isTrue);
      expect(FontFamily.hafs.isWarsh, isFalse);
      expect(HizbDisplay.hidden.isHidden, isTrue);
      expect(HizbDisplay.replaceJuzWithQuarter.withQuarter, isTrue);
    });

    test('ReaderTint exposes a background/text pair for custom tints', () {
      expect(ReaderTint.theme.background, isNull);
      for (final tint in ReaderTint.values) {
        if (tint == ReaderTint.theme) continue;
        expect(tint.background, isNotNull);
        expect(tint.onBackground, isNotNull);
        expect(tint.label, isNotEmpty);
      }
    });

    test('SavedReadingPosition json round-trips', () {
      final saved = SavedReadingPosition(
        id: 'p1',
        label: 'سورة الكهف',
        position: const ReadingPosition(
          pageNumber: 293,
          surahNumber: 18,
          verseNumber: 1,
          juzNumber: 15,
          hizbNumber: 30,
          hizbQuarter: 1,
        ),
        createdAt: DateTime(2026, 2, 3),
      );

      final restored = SavedReadingPosition.fromJson(saved.toJson());

      expect(restored.id, 'p1');
      expect(restored.label, 'سورة الكهف');
      expect(restored.position.pageNumber, 293);
      expect(restored.position.surahNumber, 18);
      expect(restored.createdAt, DateTime(2026, 2, 3));
    });
  });

  group('hijri engine', () {
    test('gregorian -> hijri -> gregorian round-trips', () {
      for (final date in [
        DateTime(2026),
        DateTime(2026, 6, 15),
        DateTime(2026, 12, 31),
        DateTime(2020, 2, 29),
      ]) {
        final hijri = gregorianToHijri(date);
        final back = hijriToGregorian(hijri.year, hijri.month, hijri.day);
        expect(
          DateTime(back.year, back.month, back.day),
          DateTime(date.year, date.month, date.day),
          reason: 'failed for $date',
        );
      }
    });

    test('month lengths are 29 or 30 and month names resolve', () {
      for (var month = 1; month <= 12; month++) {
        final length = hijriMonthLength(1447, month);
        expect(length, anyOf(29, 30));
      }
      final date = gregorianToHijri(DateTime(2026, 9, 12));
      expect(date.monthName, isNotEmpty);
      expect(hijriWeekdayName(1), isNotEmpty);
    });
  });

  group('ArabicTextProcessor', () {
    test('normalize strips diacritics and unifies alef forms', () {
      expect(ArabicTextProcessor.normalize('ٱلرَّحْمَٰنِ'), 'الرحمان');
      expect(ArabicTextProcessor.normalize('إِنَّ'), 'ان');
      expect(ArabicTextProcessor.normalize('مُوسَى'), 'موسي');
    });

    test('tokenize splits on whitespace and punctuation', () {
      final tokens = ArabicTextProcessor.tokenize('بسم الله، الرحمن');
      expect(tokens, ['بسم', 'الله', 'الرحمن']);
      expect(ArabicTextProcessor.tokenize(''), isEmpty);
    });
  });

  group('Reciter catalogue', () {
    test('ids are unique and non-empty', () {
      final ids = Reciter.all.map((r) => r.id).toList();
      expect(ids.toSet(), hasLength(ids.length));
      expect(ids.every((id) => id.isNotEmpty), isTrue);
      expect(Reciter.all.length, greaterThanOrEqualTo(40));
    });

    test('byId resolves and falls back correctly', () {
      expect(Reciter.byId('Alafasy_128kbps')?.arabicName, 'مشاري العفاسي');
      expect(Reciter.byId('does-not-exist'), isNull);
      expect(Reciter.byId(null), isNull);
      expect(Reciter.defaultReciter.id, 'Alafasy_128kbps');
    });

    test('displayName appends the style when present', () {
      const withoutStyle = Reciter(
        id: 'x',
        arabicName: 'قارئ',
        englishName: 'Reciter',
      );
      const withStyle = Reciter(
        id: 'y',
        arabicName: 'قارئ',
        englishName: 'Reciter',
        style: 'مرتل',
      );

      expect(withoutStyle.displayName, 'قارئ');
      expect(withStyle.displayName, 'قارئ (مرتل)');
    });
  });

  group('Recitation URLs', () {
    test('urlFor zero-pads surah and ayah', () {
      final url = RecitationService.urlFor(Reciter.all.first, 1, 1);
      expect(url, endsWith('/001001.mp3'));
      expect(url, contains(Reciter.all.first.id));

      final url2 = RecitationService.urlFor(Reciter.all.first, 114, 6);
      expect(url2, endsWith('/114006.mp3'));
    });

    test('relativeCachePath mirrors the CDN layout', () {
      expect(
        RecitationService.relativeCachePath(Reciter.all.first, 2, 255),
        '${Reciter.all.first.id}/2/255.mp3',
      );
    });
  });

  group('TafsirService.parseEditions', () {
    test('parses editions and skips empty texts', () {
      final explanation = TafsirService.parseEditions(2, 255, {
        'data': [
          {
            'edition': {'identifier': 'quran-simple', 'language': 'ar'},
            'text': 'النص',
          },
          {
            'edition': {'identifier': 'ar.muyassar', 'language': 'ar'},
            'text': '  ',
          },
          {
            'edition': {'identifier': 'en.sahih', 'language': 'en'},
            'text': 'Translation',
          },
        ],
      });

      expect(explanation.surah, 2);
      expect(explanation.ayah, 255);
      expect(explanation.entries, hasLength(2));
      expect(explanation.entries.first.title, 'النص القرآني');
      expect(explanation.entries.first.isArabic, isTrue);
      expect(explanation.entries.last.isArabic, isFalse);
    });

    test('handles malformed payloads gracefully', () {
      final explanation = TafsirService.parseEditions(1, 1, {'data': 'oops'});
      expect(explanation.entries, isEmpty);
    });
  });

  group('utils', () {
    test('getArabicNumber converts digits', () {
      expect(getArabicNumber(0), '٠');
      expect(getArabicNumber(1448), '١٤٤٨');
    });
  });

  group('TechCastleLink', () {
    test('decodes the masked payload to the channel link', () {
      expect(TechCastleLink.url, 'https://t.me/TechCsl');
    });

    test('stays stable across repeated reads (cached)', () {
      expect(TechCastleLink.url, TechCastleLink.url);
    });
  });

  group('AdhanService favorites', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('starts empty', () async {
      expect(await AdhanService().favoriteIds(), isEmpty);
    });

    test('toggle adds then removes an id', () async {
      final service = AdhanService();
      expect(await service.toggleFavorite('adhan_1'), isTrue);
      expect(await service.favoriteIds(), {'adhan_1'});
      expect(await service.toggleFavorite('adhan_1'), isFalse);
      expect(await service.favoriteIds(), isEmpty);
    });

    test('persists multiple favorites', () async {
      final service = AdhanService();
      await service.toggleFavorite('a');
      await service.toggleFavorite('b');
      await service.toggleFavorite('c');
      expect(await service.favoriteIds(), {'a', 'b', 'c'});
    });
  });

  group('AdhanService silence', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('is disabled by default', () async {
      expect(await AdhanService().silenceDuringAdhan(), isFalse);
    });

    test('round-trips the silence preference', () async {
      final service = AdhanService();
      await service.setSilenceDuringAdhan(value: true);
      expect(await service.silenceDuringAdhan(), isTrue);
      await service.setSilenceDuringAdhan(value: false);
      expect(await service.silenceDuringAdhan(), isFalse);
    });
  });
}
