import 'dart:async';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import 'package:my_quran/app/models.dart';
import 'package:my_quran/app/models/share_card.dart';
import 'package:my_quran/app/services/card_pdf_service.dart';
import 'package:my_quran/app/services/image_export_service.dart';
import 'package:my_quran/app/services/settings_service.dart';
import 'package:my_quran/app/services/user_font_service.dart';
import 'package:my_quran/app/utils.dart';
import 'package:my_quran/app/pages/fonts_page.dart';
import 'package:my_quran/quran/quran.dart';

/// Output kinds offered by the export sheet.
enum _ExportKind {
  png,
  jpeg,
  webp,
  bmp,
  tiff,
  pdf;

  String get label => switch (this) {
    _ExportKind.png => 'PNG',
    _ExportKind.jpeg => 'JPEG',
    _ExportKind.webp => 'WebP',
    _ExportKind.bmp => 'BMP',
    _ExportKind.tiff => 'TIFF',
    _ExportKind.pdf => 'PDF',
  };

  ExportImageFormat get imageFormat => switch (this) {
    _ExportKind.png => ExportImageFormat.png,
    _ExportKind.jpeg => ExportImageFormat.jpeg,
    _ExportKind.webp => ExportImageFormat.webp,
    _ExportKind.bmp => ExportImageFormat.bmp,
    _ExportKind.tiff => ExportImageFormat.tiff,
    _ExportKind.pdf => ExportImageFormat.png,
  };

  bool get isPdf => this == _ExportKind.pdf;
}

/// Opens the image-card designer and exports the rendered verse.
Future<void> showVerseShareSheet(
  BuildContext context, {
  required int surah,
  required int verseNumber,
  required FontFamily fontFamily,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _VerseShareSheet(
      surah: surah,
      verseNumber: verseNumber,
      fontFamily: fontFamily,
    ),
  );
}

class _VerseShareSheet extends StatefulWidget {
  const _VerseShareSheet({
    required this.surah,
    required this.verseNumber,
    required this.fontFamily,
  });

  final int surah;
  final int verseNumber;
  final FontFamily fontFamily;

  @override
  State<_VerseShareSheet> createState() => _VerseShareSheetState();
}

class _VerseShareSheetState extends State<_VerseShareSheet> {
  final GlobalKey _repaintKey = GlobalKey();
  final ImageExportService _exporter = const ImageExportService();
  final CardPdfService _pdf = const CardPdfService();
  final SettingsService _settings = SettingsService();
  final UserFontService _userFonts = UserFontService();
  final TextEditingController _subtitleController = TextEditingController();

  late final String _verseText = Quran.instance.getVerse(
    widget.surah,
    widget.verseNumber,
  );

  ShareCardTemplate _template = shareCardTemplates.first;
  ShareCardSize _size = ShareCardSize.square;
  ShareCardResolution _resolution = ShareCardResolution.standard;
  _ExportKind _kind = _ExportKind.png;
  ShareCardLayers _layers = const ShareCardLayers();
  String _fontId = 'quran';
  List<UserFont> _userFontList = const [];
  String? _backgroundPath;
  Uint8List? _backgroundBytes;
  bool _busy = false;

  String get _baseName => 'ayah_${widget.surah}_${widget.verseNumber}';

  String get _bodyFontFamily => switch (_fontId) {
    'quran' => widget.fontFamily.name,
    'default' => '',
    _ => _fontId,
  };

  @override
  void initState() {
    super.initState();
    unawaited(_loadPrefs());
  }

  @override
  void dispose() {
    _subtitleController.dispose();
    super.dispose();
  }

  Future<void> _loadPrefs() async {
    final prefs = await _settings.loadExportPreferences();
    final fonts = await _userFonts.loadInstalled();
    if (!mounted) return;
    setState(() {
      _template = shareCardTemplateById(prefs.templateId);
      _size = prefs.size;
      _resolution = prefs.resolution;
      _kind = _ExportKind
          .values[prefs.formatIndex.clamp(0, _ExportKind.values.length - 1)];
      _layers = prefs.layers;
      _fontId = prefs.fontId;
      if (_fontId.startsWith('user_') &&
          !fonts.any((f) => f.family == _fontId)) {
        _fontId = 'quran';
      }
      _userFontList = fonts;
      _backgroundPath = prefs.backgroundPath;
      _subtitleController.text = prefs.subtitle;
    });
    if (_fontId.startsWith('user_')) {
      await _userFonts.ensureRegistered(_fontId);
      if (mounted) setState(() {});
    }
    await _loadBackground();
  }

  Future<void> _loadBackground() async {
    final path = _backgroundPath;
    if (path == null || kIsWeb) return;
    try {
      final bytes = await File(path).readAsBytes();
      if (mounted) setState(() => _backgroundBytes = bytes);
    } catch (_) {}
  }

  Future<void> _persist() {
    return _settings.saveExportPreferences(
      ExportPreferences(
        templateId: _template.id,
        size: _size,
        resolution: _resolution,
        formatIndex: _kind.index,
        layers: _layers,
        fontId: _fontId,
        backgroundPath: _backgroundPath,
        subtitle: _subtitleController.text,
      ),
    );
  }

  void _update(VoidCallback change) {
    setState(change);
    unawaited(_persist());
  }

  Future<void> _pickBackground() async {
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: 'صور',
          extensions: ['png', 'jpg', 'jpeg', 'webp', 'heic'],
          mimeTypes: ['image/*'],
        ),
      ],
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (kIsWeb) {
      _update(() {
        _backgroundBytes = bytes;
        _backgroundPath = null;
      });
      return;
    }
    final dot = file.name.lastIndexOf('.');
    final ext = dot < 0 ? '.jpg' : file.name.substring(dot).toLowerCase();
    final dir = await getApplicationSupportDirectory();
    final path = '${dir.path}/export_background$ext';
    await File(path).writeAsBytes(bytes, flush: true);
    _update(() {
      _backgroundBytes = bytes;
      _backgroundPath = path;
    });
  }

  void _clearBackground() {
    _update(() {
      _backgroundBytes = null;
      _backgroundPath = null;
    });
  }

  Future<Uint8List?> _renderBytes() async {
    // Capture the rendered card for every format, including PDF. Embedding the
    // live widget guarantees the exact fonts and Quranic marks are preserved,
    // avoiding missing-glyph squares in text-based PDFs.
    final image = await _exporter.capture(
      _repaintKey,
      pixelRatio: _size.pixelRatioFor(_resolution),
    );
    if (image == null) return null;
    if (_kind.isPdf) return _pdf.buildImageCard(image, _size);
    return _exporter.encode(image, format: _kind.imageFormat);
  }

  String get _shareText =>
      'سورة ${Quran.instance.getSurahNameArabic(widget.surah)} - الآية '
      '${getArabicNumber(widget.verseNumber)}';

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
      final ok = await _exporter.saveToGallery(
        bytes,
        name: '$_baseName.${_kind.imageFormat.extension}',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok ? 'تم حفظ الصورة في المعرض' : 'تعذّر حفظ الصورة'),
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
              'مشاركة الآية',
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
                      child: VerseShareCard(
                        surah: widget.surah,
                        verseNumber: widget.verseNumber,
                        verseText: _verseText,
                        bodyFontFamily: _bodyFontFamily,
                        template: _template,
                        size: _size,
                        layers: _layers,
                        subtitle: _subtitleController.text,
                        backgroundBytes: _backgroundBytes,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            const _SectionLabel('السمة'),
            _TemplatePicker(
              selected: _template,
              onSelected: (t) => _update(() {
                _template = t;
                if (t.frame != ShareCardFrame.none) {
                  _layers = _layers.copyWith(frame: true);
                }
                if (t.ornament) _layers = _layers.copyWith(ornament: true);
              }),
            ),
            const SizedBox(height: 12),

            const _SectionLabel('المقاس'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in ShareCardSize.values)
                  ChoiceChip(
                    label: Text(
                      '${s.label} • ${s.dimensionsLabelFor(_resolution)}',
                    ),
                    selected: _size == s,
                    onSelected: (_) => _update(() => _size = s),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            const _SectionLabel('الدقة'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final r in ShareCardResolution.values)
                  ChoiceChip(
                    label: Text('${r.label} • ${_size.dimensionsLabelFor(r)}'),
                    selected: _resolution == r,
                    onSelected: (_) => _update(() => _resolution = r),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            const _SectionLabel('الصيغة'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final k in _ExportKind.values)
                  ChoiceChip(
                    label: Text(k.label),
                    selected: _kind == k,
                    onSelected: (_) => _update(() => _kind = k),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            const _SectionLabel('الخط'),
            FontSelectionTile(
              mode: FontPickerMode.export,
              selectedId: _fontId,
              selectedLabel: exportFontLabel(_fontId, _userFontList),
              previewFamily: _bodyFontFamily.isEmpty ? null : _bodyFontFamily,
              quranFamily: widget.fontFamily.name,
              onSelected: (id) => _update(() => _fontId = id),
            ),
            const SizedBox(height: 12),

            const _SectionLabel('العناصر'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final entry
                    in <
                      ({
                        String label,
                        ShareCardLayers Function() toggle,
                        bool value,
                      })
                    >[
                      (
                        label: 'اسم السورة',
                        value: _layers.surahName,
                        toggle: () =>
                            _layers.copyWith(surahName: !_layers.surahName),
                      ),
                      (
                        label: 'رقم الآية',
                        value: _layers.ayahNumber,
                        toggle: () =>
                            _layers.copyWith(ayahNumber: !_layers.ayahNumber),
                      ),
                      (
                        label: 'التوقيع',
                        value: _layers.watermark,
                        toggle: () =>
                            _layers.copyWith(watermark: !_layers.watermark),
                      ),
                      (
                        label: 'الإطار',
                        value: _layers.frame,
                        toggle: () => _layers.copyWith(frame: !_layers.frame),
                      ),
                      (
                        label: 'زخرفة',
                        value: _layers.ornament,
                        toggle: () =>
                            _layers.copyWith(ornament: !_layers.ornament),
                      ),
                      (
                        label: 'نص إضافي',
                        value: _layers.subtitle,
                        toggle: () =>
                            _layers.copyWith(subtitle: !_layers.subtitle),
                      ),
                    ])
                  FilterChip(
                    label: Text(entry.label),
                    selected: entry.value,
                    onSelected: (_) => _update(() {
                      _layers = entry.toggle();
                    }),
                  ),
              ],
            ),
            if (_layers.subtitle) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _subtitleController,
                maxLines: 2,
                minLines: 1,
                textDirection: TextDirection.rtl,
                decoration: const InputDecoration(
                  labelText: 'نص إضافي (ترجمة أو دعاء أو إهداء)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (_) {
                  setState(() {});
                  unawaited(_persist());
                },
              ),
            ],
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickBackground,
                    icon: const Icon(Icons.image_outlined),
                    label: const Text('خلفية من الصور'),
                  ),
                ),
                if (_backgroundBytes != null) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'إزالة الخلفية',
                    onPressed: _clearBackground,
                    icon: const Icon(Icons.close),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                if (!_kind.isPdf)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : _save,
                      icon: const Icon(Icons.download_outlined),
                      label: const Text('حفظ في المعرض'),
                    ),
                  ),
                if (!_kind.isPdf) const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _busy ? null : _share,
                    icon: _busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.ios_share),
                    label: Text(_kind.isPdf ? 'مشاركة PDF' : 'مشاركة'),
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

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.bold,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _TemplatePicker extends StatelessWidget {
  const _TemplatePicker({required this.selected, required this.onSelected});

  final ShareCardTemplate selected;
  final ValueChanged<ShareCardTemplate> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: shareCardTemplates.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final t = shareCardTemplates[i];
          return ChoiceChip(
            selected: t.id == selected.id,
            onSelected: (_) => onSelected(t),
            avatar: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: t.colors),
              ),
            ),
            label: Text(t.title),
          );
        },
      ),
    );
  }
}

/// Paints the decorative border styles.
class _FramePainter extends CustomPainter {
  _FramePainter(this.style, this.color);

  final ShareCardFrame style;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    const inset = 11.0;
    final rect = Rect.fromLTRB(
      inset,
      inset,
      size.width - inset,
      size.height - inset,
    );

    switch (style) {
      case ShareCardFrame.none:
        break;
      case ShareCardFrame.thin:
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(10)),
          paint,
        );
      case ShareCardFrame.double:
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(10)),
          paint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect.deflate(5), const Radius.circular(8)),
          paint..strokeWidth = 0.8,
        );
      case ShareCardFrame.corners:
        const len = 26.0;
        final p = paint..strokeWidth = 2;
        final r = rect;
        canvas
          ..drawLine(r.topLeft, r.topLeft + const Offset(len, 0), p)
          ..drawLine(r.topLeft, r.topLeft + const Offset(0, len), p)
          ..drawLine(r.topRight, r.topRight + const Offset(-len, 0), p)
          ..drawLine(r.topRight, r.topRight + const Offset(0, len), p)
          ..drawLine(r.bottomLeft, r.bottomLeft + const Offset(len, 0), p)
          ..drawLine(r.bottomLeft, r.bottomLeft + const Offset(0, -len), p)
          ..drawLine(r.bottomRight, r.bottomRight + const Offset(-len, 0), p)
          ..drawLine(r.bottomRight, r.bottomRight + const Offset(0, -len), p);
      case ShareCardFrame.mihrab:
        final path = Path()
          ..moveTo(rect.left, rect.bottom)
          ..lineTo(rect.left, rect.top + 70)
          ..quadraticBezierTo(
            rect.center.dx,
            rect.top - 30,
            rect.right,
            rect.top + 70,
          )
          ..lineTo(rect.right, rect.bottom);
        canvas.drawPath(path, paint..strokeWidth = 1.6);
    }
  }

  @override
  bool shouldRepaint(covariant _FramePainter oldDelegate) =>
      oldDelegate.style != style || oldDelegate.color != color;
}

/// Small corner flourishes.
class _OrnamentPainter extends CustomPainter {
  _OrnamentPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    const pad = 20.0;
    const r = 9.0;
    final centers = [
      const Offset(pad, pad),
      Offset(size.width - pad, pad),
      Offset(pad, size.height - pad),
      Offset(size.width - pad, size.height - pad),
    ];
    for (final c in centers) {
      canvas.drawCircle(c, r, paint);
      canvas.drawCircle(c, r / 2.4, paint..strokeWidth = 0.9);
    }
  }

  @override
  bool shouldRepaint(covariant _OrnamentPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Shared chrome (background, frame, ornament) for export cards.
class ExportCardChrome extends StatelessWidget {
  const ExportCardChrome({
    required this.size,
    required this.theme,
    required this.layers,
    required this.child,
    this.backgroundBytes,
    super.key,
  });

  final ShareCardSize size;
  final ResolvedCardTheme theme;
  final ShareCardLayers layers;
  final Widget child;
  final Uint8List? backgroundBytes;

  @override
  Widget build(BuildContext context) {
    final solid = theme.colors.length == 1;
    return Container(
      width: size.width,
      height: size.height,
      decoration: BoxDecoration(
        color: backgroundBytes != null || !solid ? null : theme.colors.first,
        gradient: backgroundBytes != null || solid
            ? null
            : LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: theme.colors,
              ),
        image: backgroundBytes == null
            ? null
            : DecorationImage(
                image: MemoryImage(backgroundBytes!),
                fit: BoxFit.cover,
              ),
      ),
      child: Stack(
        children: [
          if (backgroundBytes != null)
            Positioned.fill(
              child: ColoredBox(
                color: Colors.black.withValues(
                  alpha: theme.isDark ? 0.5 : 0.28,
                ),
              ),
            ),
          Padding(padding: const EdgeInsets.all(26), child: child),
          if (layers.frame && theme.frame != ShareCardFrame.none)
            Positioned.fill(
              child: CustomPaint(
                painter: _FramePainter(theme.frame, theme.accentColor),
              ),
            ),
          if (layers.ornament)
            Positioned.fill(
              child: CustomPaint(painter: _OrnamentPainter(theme.accentColor)),
            ),
        ],
      ),
    );
  }
}

/// A static, exportable verse card.
class VerseShareCard extends StatelessWidget {
  const VerseShareCard({
    required this.surah,
    required this.verseNumber,
    required this.verseText,
    required this.bodyFontFamily,
    required this.template,
    required this.size,
    required this.layers,
    this.subtitle,
    this.backgroundBytes,
    super.key,
  });

  final int surah;
  final int verseNumber;
  final String verseText;
  final String bodyFontFamily;
  final ShareCardTemplate template;
  final ShareCardSize size;
  final ShareCardLayers layers;
  final String? subtitle;
  final Uint8List? backgroundBytes;

  @override
  Widget build(BuildContext context) {
    final theme = resolveCardTheme(template, Theme.of(context).colorScheme);
    final surahName = Quran.instance.getSurahNameArabic(surah);
    final hasSubtitle =
        layers.subtitle && (subtitle?.trim().isNotEmpty ?? false);

    return ExportCardChrome(
      size: size,
      theme: theme,
      layers: layers,
      backgroundBytes: backgroundBytes,
      child: Column(
        children: [
          if (layers.surahName)
            Text(
              'سورة $surahName',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: FontFamily.rustam.name,
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: theme.accentColor,
              ),
            ),
          const Spacer(),
          Flexible(
            flex: 8,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: size.width - 56),
                  child: Text(
                    verseText,
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: bodyFontFamily.isEmpty
                          ? null
                          : bodyFontFamily,
                      fontSize: 30,
                      height: 1.9,
                      color: theme.textColor,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (hasSubtitle) ...[
            const SizedBox(height: 10),
            Flexible(
              flex: 3,
              child: Center(
                child: Text(
                  subtitle!,
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: bodyFontFamily.isEmpty ? null : bodyFontFamily,
                    fontSize: 14,
                    height: 1.6,
                    color: theme.textColor.withValues(alpha: 0.85),
                  ),
                ),
              ),
            ),
          ],
          const Spacer(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (layers.ayahNumber)
                Text(
                  'الآية ${getArabicNumber(verseNumber)}',
                  style: TextStyle(
                    fontFamily: FontFamily.arabicNumbersFontFamily.name,
                    fontSize: 14,
                    color: theme.accentColor,
                  ),
                ),
              if (layers.watermark)
                Text(
                  'قُرآني',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: theme.accentColor,
                  ),
                )
              else
                const SizedBox.shrink(),
            ],
          ),
        ],
      ),
    );
  }
}
