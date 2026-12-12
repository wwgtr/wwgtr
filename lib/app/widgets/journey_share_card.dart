import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:my_quran/app/models.dart';
import 'package:my_quran/app/models/share_card.dart';
import 'package:my_quran/app/services/card_pdf_service.dart';
import 'package:my_quran/app/services/image_export_service.dart';
import 'package:my_quran/app/services/reading_stats_service.dart';
import 'package:my_quran/app/services/settings_service.dart';
import 'package:my_quran/app/services/user_font_service.dart';
import 'package:my_quran/app/utils.dart';
import 'package:my_quran/app/pages/fonts_page.dart';
import 'package:my_quran/app/widgets/verse_share_card.dart';
import 'package:my_quran/quran/quran.dart';

/// Output kinds offered by the journey export sheet.
enum _JourneyExportKind {
  png,
  jpeg,
  webp,
  bmp,
  tiff,
  pdf;

  String get label => switch (this) {
    _JourneyExportKind.png => 'PNG',
    _JourneyExportKind.jpeg => 'JPEG',
    _JourneyExportKind.webp => 'WebP',
    _JourneyExportKind.bmp => 'BMP',
    _JourneyExportKind.tiff => 'TIFF',
    _JourneyExportKind.pdf => 'PDF',
  };

  bool get isPdf => this == _JourneyExportKind.pdf;

  ExportImageFormat get imageFormat => switch (this) {
    _JourneyExportKind.png => ExportImageFormat.png,
    _JourneyExportKind.jpeg => ExportImageFormat.jpeg,
    _JourneyExportKind.webp => ExportImageFormat.webp,
    _JourneyExportKind.bmp => ExportImageFormat.bmp,
    _JourneyExportKind.tiff => ExportImageFormat.tiff,
    _JourneyExportKind.pdf => ExportImageFormat.png,
  };
}

/// Opens the stats summary designer and allows exporting it in several sizes
/// and formats.
Future<void> showJourneyShareSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => const _JourneyShareSheet(),
  );
}

class _JourneyShareSheet extends StatefulWidget {
  const _JourneyShareSheet();

  @override
  State<_JourneyShareSheet> createState() => _JourneyShareSheetState();
}

class _JourneyShareSheetState extends State<_JourneyShareSheet> {
  final GlobalKey _repaintKey = GlobalKey();
  final ImageExportService _exporter = const ImageExportService();
  final CardPdfService _pdf = const CardPdfService();
  final UserFontService _userFonts = UserFontService();
  final SettingsService _settings = SettingsService();

  ShareCardSize _size = ShareCardSize.square;
  ShareCardResolution _resolution = ShareCardResolution.standard;
  _JourneyExportKind _kind = _JourneyExportKind.png;
  ShareCardTemplate _template = shareCardTemplateById('emerald');
  final ShareCardLayers _layers = const ShareCardLayers(
    surahName: false,
    ayahNumber: false,
  );
  String _fontId = 'default';
  List<UserFont> _userFontList = const [];
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(ReadingStatsService.instance.init());
    unawaited(_loadDefaults());
  }

  String? get _bodyFontFamily => switch (_fontId) {
    'quran' => FontFamily.defaultFontFamily.name,
    'default' => null,
    _ => _fontId,
  };

  Future<void> _loadDefaults() async {
    final prefs = await _settings.loadExportPreferences();
    final fonts = await _userFonts.loadInstalled();
    if (!mounted) return;
    setState(() {
      _template = shareCardTemplateById(prefs.templateId);
      _size = prefs.size;
      _resolution = prefs.resolution;
      _kind =
          _JourneyExportKind.values[prefs.formatIndex.clamp(
            0,
            _JourneyExportKind.values.length - 1,
          )];
      _userFontList = fonts;
      _fontId = prefs.fontId;
      if (_fontId.startsWith('user_') &&
          !fonts.any((f) => f.family == _fontId)) {
        _fontId = 'default';
      }
    });
    if (_fontId.startsWith('user_')) {
      await _userFonts.ensureRegistered(_fontId);
      if (mounted) setState(() {});
    }
  }

  String get _baseName => 'رحلتي-${DateTime.now().millisecondsSinceEpoch}';

  Future<Uint8List?> _renderBytes() async {
    final image = await _exporter.capture(
      _repaintKey,
      pixelRatio: _size.pixelRatioFor(_resolution),
      format: _kind.isPdf ? ExportImageFormat.png : _kind.imageFormat,
    );
    if (image == null) return null;
    if (_kind.isPdf) return _pdf.buildImageCard(image, _size);
    return image;
  }

  Future<void> _share() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final bytes = await _renderBytes();
      if (bytes == null) return;
      if (_kind.isPdf) {
        await _exporter.shareDocument(
          bytes,
          fileName: '$_baseName.pdf',
          mimeType: 'application/pdf',
          text: _shareText,
        );
      } else {
        await _exporter.share(
          bytes,
          fileName: '$_baseName.${_kind.imageFormat.extension}',
          format: _kind.imageFormat,
          text: _shareText,
        );
      }
    } catch (_) {
      _showError();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final bytes = await _renderBytes();
      if (bytes == null) return;
      final name = _kind.isPdf
          ? '$_baseName.pdf'
          : '$_baseName.${_kind.imageFormat.extension}';
      final ok = await _exporter.saveToGallery(bytes, name: name);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok ? 'تم حفظ الملخص في المعرض' : 'تعذّر حفظ الملف'),
        ),
      );
    } catch (_) {
      _showError();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showError() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تعذّر إنشاء الملف، حاول مجددًا')),
    );
  }

  String get _shareText {
    final stats = ReadingStatsService.instance.stats;
    return 'رحلتي مع القرآن: ${getArabicNumber(stats.coveragePercent)}٪ من '
        'المصحف، ${getArabicNumber(stats.totalUniquePages)} صفحة و'
        '${getArabicNumber(stats.streakDays)} يومًا متتاليًا.';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final stats = ReadingStatsService.instance.stats;
    final maxPreviewHeight = MediaQuery.sizeOf(context).height * 0.42;

    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          bottom: MediaQuery.viewInsetsOf(context).bottom + 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'تصدير ملخص رحلتي',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: maxPreviewHeight),
                child: FittedBox(
                  child: RepaintBoundary(
                    key: _repaintKey,
                    child: MediaQuery(
                      data: MediaQuery.of(
                        context,
                      ).copyWith(textScaler: TextScaler.noScaling),
                      child: JourneyShareCard(
                        stats: stats,
                        size: _size,
                        template: _template,
                        layers: _layers,
                        bodyFontFamily: _bodyFontFamily,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'السمة',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final template in shareCardTemplates)
                  ChoiceChip(
                    label: Text(template.title),
                    selected: _template.id == template.id,
                    onSelected: (_) => setState(() => _template = template),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'المقاس',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final size in ShareCardSize.values)
                  ChoiceChip(
                    label: Text(
                      '${size.label} • ${size.dimensionsLabelFor(_resolution)}',
                    ),
                    selected: _size == size,
                    onSelected: (_) => setState(() => _size = size),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'الدقة',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final r in ShareCardResolution.values)
                  ChoiceChip(
                    label: Text('${r.label} • ${_size.dimensionsLabelFor(r)}'),
                    selected: _resolution == r,
                    onSelected: (_) => setState(() => _resolution = r),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'الصيغة',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final kind in _JourneyExportKind.values)
                  ChoiceChip(
                    label: Text(kind.label),
                    selected: _kind == kind,
                    onSelected: (_) => setState(() => _kind = kind),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'الخط',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            FontSelectionTile(
              mode: FontPickerMode.export,
              selectedId: _fontId,
              selectedLabel: exportFontLabel(_fontId, _userFontList),
              previewFamily: _bodyFontFamily,
              quranFamily: FontFamily.defaultFontFamily.name,
              onSelected: (id) => setState(() => _fontId = id),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busy || _kind.isPdf ? null : _save,
                    icon: const Icon(Icons.download_outlined),
                    label: const Text('حفظ في المعرض'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _busy ? null : _share,
                    icon: _busy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.ios_share_outlined),
                    label: const Text('مشاركة'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A static, exportable summary card of the reader's statistics.
class JourneyShareCard extends StatelessWidget {
  const JourneyShareCard({
    required this.stats,
    required this.size,
    required this.template,
    required this.layers,
    this.bodyFontFamily,
    super.key,
  });

  final ReadingStats stats;
  final ShareCardSize size;
  final ShareCardTemplate template;
  final ShareCardLayers layers;

  /// Optional font family for the card text, or `null` for the app font.
  final String? bodyFontFamily;

  @override
  Widget build(BuildContext context) {
    final theme = resolveCardTheme(template, Theme.of(context).colorScheme);
    final items = <(String, String)>[
      ('صفحة', getArabicNumber(stats.totalUniquePages)),
      ('آية', getArabicNumber(stats.totalVerses)),
      ('دقيقة', getArabicNumber(stats.totalMinutes)),
      ('متتالية', getArabicNumber(stats.streakDays)),
      ('نشط', getArabicNumber(stats.activeDays)),
      ('أفضل يوم', getArabicNumber(stats.bestDayPages)),
    ];

    return ExportCardChrome(
      size: size,
      theme: theme,
      layers: layers,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'رحلتي مع القرآن',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: bodyFontFamily,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: theme.accentColor,
            ),
          ),
          const Spacer(),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${getArabicNumber(stats.coveragePercent)}٪',
                  style: TextStyle(
                    fontFamily: bodyFontFamily,
                    fontSize: 52,
                    fontWeight: FontWeight.w800,
                    color: theme.textColor,
                  ),
                ),
                Text(
                  'من المصحف',
                  style: TextStyle(
                    fontFamily: bodyFontFamily,
                    fontSize: 14,
                    color: theme.textColor.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          Row(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        items[i].$2,
                        style: TextStyle(
                          fontFamily: bodyFontFamily,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: theme.textColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        items[i].$1,
                        style: TextStyle(
                          fontFamily: bodyFontFamily,
                          fontSize: 10,
                          color: theme.textColor.withValues(alpha: 0.75),
                        ),
                      ),
                    ],
                  ),
                ),
                if (i != items.length - 1)
                  Container(
                    width: 1,
                    height: 26,
                    color: theme.textColor.withValues(alpha: 0.15),
                  ),
              ],
            ],
          ),
          const Spacer(),
          if (layers.watermark)
            Text(
              'قُرآني • ${Quran.totalPagesCount} صفحة • '
              '${getArabicNumber(stats.totalVerses)} آية',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: bodyFontFamily,
                fontSize: 10,
                color: theme.textColor.withValues(alpha: 0.6),
              ),
            ),
        ],
      ),
    );
  }
}
