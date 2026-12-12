import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_quran/app/models/share_card.dart';
import 'package:my_quran/app/services/image_export_service.dart';

void main() {
  group('ExportImageFormat', () {
    test('exposes every image format with metadata', () {
      expect(ExportImageFormat.values.length, 5);
      expect(ExportImageFormat.png.quality, isFalse);
      expect(ExportImageFormat.jpeg.quality, isTrue);
      expect(ExportImageFormat.webp.quality, isTrue);
      expect(ExportImageFormat.bmp.extension, 'bmp');
      expect(ExportImageFormat.tiff.mimeType, 'image/tiff');
    });

    test('fromIndex clamps out-of-range values to png', () {
      expect(ExportImageFormat.fromIndex(0), ExportImageFormat.png);
      expect(ExportImageFormat.fromIndex(3), ExportImageFormat.bmp);
      expect(ExportImageFormat.fromIndex(4), ExportImageFormat.tiff);
      expect(ExportImageFormat.fromIndex(99), ExportImageFormat.png);
      expect(ExportImageFormat.fromIndex(null), ExportImageFormat.png);
    });
  });

  group('ShareCardSize', () {
    test('derives exact pixel ratios from the logical base width', () {
      expect(ShareCardSize.square.pixelRatio, 3);
      expect(ShareCardSize.portrait.pixelRatio, closeTo(3, 1e-9));
      expect(ShareCardSize.story.pixelRatio, closeTo(3, 1e-9));
      expect(ShareCardSize.wide.width, ShareCardSize.baseWidth);
      expect(
        ShareCardSize.wide.pixelRatio,
        closeTo(1200 / ShareCardSize.baseWidth, 1e-9),
      );
    });

    test('keeps the target aspect ratio in logical units', () {
      expect(ShareCardSize.portrait.height, closeTo(450, 1e-9));
      expect(ShareCardSize.story.height, closeTo(640, 1e-9));
      expect(ShareCardSize.wide.height, closeTo(202.5, 1e-9));
    });

    test('formats dimensions with arabic digits', () {
      expect(ShareCardSize.square.dimensionsLabel, '١٠٨٠×١٠٨٠');
    });

    test('scales the ratio and dimensions with the resolution', () {
      expect(ShareCardSize.square.pixelRatioFor(ShareCardResolution.high), 6);
      expect(ShareCardSize.square.pixelRatioFor(ShareCardResolution.ultra), 9);
      expect(
        ShareCardSize.square.dimensionsLabelFor(ShareCardResolution.high),
        '٢١٦٠×٢١٦٠',
      );
      expect(
        ShareCardSize.story.dimensionsLabelFor(ShareCardResolution.ultra),
        '٣٢٤٠×٥٧٦٠',
      );
    });
  });

  group('ShareCardLayers', () {
    test('json round-trips every toggle', () {
      const layers = ShareCardLayers(
        surahName: false,
        ayahNumber: false,
        frame: true,
        ornament: true,
        watermark: false,
        subtitle: false,
      );
      final restored = ShareCardLayers.fromJson(layers.toJson());
      expect(restored.surahName, isFalse);
      expect(restored.ayahNumber, isFalse);
      expect(restored.frame, isTrue);
      expect(restored.ornament, isTrue);
      expect(restored.watermark, isFalse);
      expect(restored.subtitle, isFalse);
    });

    test('falls back to defaults for missing or malformed data', () {
      final restored = ShareCardLayers.fromJson(null);
      expect(restored.surahName, isTrue);
      expect(restored.frame, isFalse);
    });
  });

  group('ExportPreferences', () {
    test('json round-trips the export defaults', () {
      const prefs = ExportPreferences(
        templateId: 'gold',
        size: ShareCardSize.story,
        resolution: ShareCardResolution.ultra,
        formatIndex: 2,
        fontId: 'user_ab12',
        backgroundPath: '/tmp/bg.jpg',
        subtitle: 'نص',
        layers: ShareCardLayers(watermark: false),
      );
      final restored = ExportPreferences.fromJson(prefs.toJson());
      expect(restored.templateId, 'gold');
      expect(restored.size, ShareCardSize.story);
      expect(restored.resolution, ShareCardResolution.ultra);
      expect(restored.formatIndex, 2);
      expect(restored.fontId, 'user_ab12');
      expect(restored.backgroundPath, '/tmp/bg.jpg');
      expect(restored.subtitle, 'نص');
      expect(restored.layers.watermark, isFalse);
    });

    test('uses safe defaults for empty json', () {
      final restored = ExportPreferences.fromJson(const {});
      expect(restored.templateId, 'quranic');
      expect(restored.size, ShareCardSize.square);
      expect(restored.resolution, ShareCardResolution.standard);
      expect(restored.fontId, 'quran');
    });
  });

  group('templates', () {
    test('ids are unique and lookup falls back to the first', () {
      final ids = shareCardTemplates.map((t) => t.id).toList();
      expect(ids.toSet().length, ids.length);
      expect(shareCardTemplateById('gold').id, 'gold');
      expect(shareCardTemplateById('missing').id, shareCardTemplates.first.id);
    });

    test('offers a rich set of themes', () {
      expect(shareCardTemplates.length, greaterThanOrEqualTo(20));
      for (final id in ['royal', 'rose', 'forest', 'midnight', 'marble']) {
        expect(shareCardTemplateById(id).id, id, reason: id);
      }
    });

    test('the app template follows the provided colour scheme', () {
      final template = shareCardTemplateById('app');
      final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF123456));
      final resolved = resolveCardTheme(template, scheme);
      expect(resolved.colors.first, scheme.primary);
    });
  });

  group('UserFont', () {
    test('json round-trips and rejects malformed entries', () {
      const font = UserFont(family: 'user_x', label: 'خط', path: '/a.ttf');
      expect(UserFont.fromJson(font.toJson())?.family, 'user_x');
      expect(UserFont.fromJson(const {'family': 1}), isNull);
    });
  });
}
