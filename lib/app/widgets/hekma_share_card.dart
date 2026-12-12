import 'dart:async';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import 'package:my_quran/app/models.dart';
import 'package:my_quran/app/models/ahkam.dart';
import 'package:my_quran/app/models/share_card.dart';
import 'package:my_quran/app/pages/fonts_page.dart';
import 'package:my_quran/app/services/card_pdf_service.dart';
import 'package:my_quran/app/services/hekma_notes_service.dart';
import 'package:my_quran/app/services/image_export_service.dart';
import 'package:my_quran/app/services/settings_service.dart';
import 'package:my_quran/app/services/user_font_service.dart';
import 'package:my_quran/app/utils.dart';
import 'package:my_quran/app/widgets/verse_share_card.dart';

/// Output kinds offered by the wisdom export sheet.
enum _HekmaExportKind {
  png,
  jpeg,
  webp,
  bmp,
  tiff,
  pdf;

  String get label => switch (this) {
    _HekmaExportKind.png => 'PNG',
    _HekmaExportKind.jpeg => 'JPEG',
    _HekmaExportKind.webp => 'WebP',
    _HekmaExportKind.bmp => 'BMP',
    _HekmaExportKind.tiff => 'TIFF',
    _HekmaExportKind.pdf => 'PDF',
  };

  ExportImageFormat get imageFormat => switch (this) {
    _HekmaExportKind.png => ExportImageFormat.png,
    _HekmaExportKind.jpeg => ExportImageFormat.jpeg,
    _HekmaExportKind.webp => ExportImageFormat.webp,
    _HekmaExportKind.bmp => ExportImageFormat.bmp,
    _HekmaExportKind.tiff => ExportImageFormat.tiff,
    _HekmaExportKind.pdf => ExportImageFormat.png,
  };

  bool get isPdf => this == _HekmaExportKind.pdf;
}

/// Opens the wisdom card designer with every image/PDF export option.
Future<void> showHekmaShareSheet(
  BuildContext context, {
  required Hekma hekma,
  String? explanation,
  ValueChanged<String>? onExplanationSaved,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _HekmaShareSheet(
      hekma: hekma,
      explanation: explanation,
      onExplanationSaved: onExplanationSaved,
    ),
  );
}

class _HekmaShareSheet extends StatefulWidget {
  const _HekmaShareSheet({
    required this.hekma,
    this.explanation,
    this.onExplanationSaved,
  });

  final Hekma hekma;
  final String? explanation;
  final ValueChanged<String>? onExplanationSaved;

  @override
  State<_HekmaShareSheet> createState() => _HekmaShareSheetState();
}

class _HekmaShareSheetState extends State<_HekmaShareSheet> {
  final GlobalKey _repaintKey = GlobalKey();
  final ImageExportService _exporter = const ImageExportService();
  final CardPdfService _pdf = const CardPdfService();
  final SettingsService _settings = SettingsService();
  final UserFontService _userFonts = UserFontService();
  final HekmaNotesService _notes = HekmaNotesService.instance;
  final TextEditingController _explanationController = TextEditingController();

  ShareCardTemplate _template = shareCardTemplates.first;
  ShareCardSize _size = ShareCardSize.square;
  ShareCardResolution _resolution = ShareCardResolution.standard;
  _HekmaExportKind _kind = _HekmaExportKind.png;
  ShareCardLayers _layers = const ShareCardLayers();
  String _fontId = 'quran';
  List<UserFont> _userFontList = const [];
  String? _backgroundPath;
  Uint8List? _backgroundBytes;
  bool _busy = false;

  String get _baseName => 'hekma_${widget.hekma.number}';

  String get _bodyFontFamily => switch (_fontId) {
    'quran' => FontFamily.rustam.name,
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
    _explanationController.dispose();
    super.dispose();
  }

  Future<void> _loadPrefs() async {
    final prefs = await _settings.loadExportPreferences();
    final fonts = await _userFonts.loadInstalled();
    await _notes.ensureInitialized();
    final stored = _notes.textFor(widget.hekma.number);
    if (!mounted) return;
    setState(() {
      _template = shareCardTemplateById(prefs.templateId);
      _size = prefs.size;
      _resolution = prefs.resolution;
      _kind =
          _HekmaExportKind.values[prefs.formatIndex.clamp(
            0,
            _HekmaExportKind.values.length - 1,
          )];
      _layers = prefs.layers;
      _fontId = prefs.fontId;
      if (_fontId.startsWith('user_') &&
          !fonts.any((f) => f.family == _fontId)) {
        _fontId = 'quran';
      }
      _userFontList = fonts;
      _backgroundPath = prefs.backgroundPath;
      _explanationController.text =
          widget.explanation?.trim().isNotEmpty == true
          ? widget.explanation!.trim()
          : stored ?? '';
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

  Future<void> _saveExplanation({bool notify = true}) async {
    final text = _explanationController.text.trim();
    await _notes.save(widget.hekma.number, text);
    widget.onExplanationSaved?.call(text);
    if (notify && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('تم حفظ شرح الحكمة')));
    }
  }

  Future<Uint8List?> _renderBytes() async {
    final image = await _exporter.capture(
      _repaintKey,
      pixelRatio: _size.pixelRatioFor(_resolution),
    );
    if (image == null) return null;
    if (_kind.isPdf) return _pdf.buildImageCard(image, _size);
    return _exporter.encode(image, format: _kind.imageFormat);
  }

  String get _shareText {
    final explanation = _explanationController.text.trim();
    return 'حكمة ${getArabicNumber(widget.hekma.number)}\n'
        '${widget.hekma.text}'
        '${explanation.isEmpty ? '' : '\n\n$explanation'}';
  }

  Future<void> _share() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _saveExplanation(notify: false);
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
    if (_busy || _kind.isPdf) return;
    setState(() => _busy = true);
    try {
      await _saveExplanation(notify: false);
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
              'تصدير الحكمة',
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
                      child: HekmaShareCard(
                        hekma: widget.hekma,
                        explanation: _explanationController.text,
                        bodyFontFamily: _bodyFontFamily,
                        template: _template,
                        size: _size,
                        layers: _layers,
                        backgroundBytes: _backgroundBytes,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const _SheetLabel('السمة'),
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
            const _SheetLabel('المقاس'),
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
            const _SheetLabel('الدقة'),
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
            const _SheetLabel('الصيغة'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final k in _HekmaExportKind.values)
                  ChoiceChip(
                    label: Text(k.label),
                    selected: _kind == k,
                    onSelected: (_) => _update(() => _kind = k),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            const _SheetLabel('الخط'),
            FontSelectionTile(
              mode: FontPickerMode.export,
              selectedId: _fontId,
              selectedLabel: exportFontLabel(_fontId, _userFontList),
              previewFamily: _bodyFontFamily.isEmpty ? null : _bodyFontFamily,
              quranFamily: FontFamily.rustam.name,
              onSelected: (id) => _update(() => _fontId = id),
            ),
            const SizedBox(height: 12),
            const _SheetLabel('العناصر'),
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
                        label: 'العنوان',
                        value: _layers.surahName,
                        toggle: () =>
                            _layers.copyWith(surahName: !_layers.surahName),
                      ),
                      (
                        label: 'رقم الحكمة',
                        value: _layers.ayahNumber,
                        toggle: () =>
                            _layers.copyWith(ayahNumber: !_layers.ayahNumber),
                      ),
                      (
                        label: 'الشرح',
                        value: _layers.subtitle,
                        toggle: () =>
                            _layers.copyWith(subtitle: !_layers.subtitle),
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
            const SizedBox(height: 12),
            const _SheetLabel('شرح الحكمة'),
            TextField(
              controller: _explanationController,
              minLines: 2,
              maxLines: 5,
              textDirection: TextDirection.rtl,
              decoration: InputDecoration(
                hintText: 'أضف شرحًا أو تأملًا شخصيًا يظهر على البطاقة',
                border: const OutlineInputBorder(),
                isDense: true,
                suffixIcon: IconButton(
                  tooltip: 'حفظ الشرح',
                  onPressed: () => unawaited(_saveExplanation()),
                  icon: const Icon(Icons.save_outlined),
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),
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

class _SheetLabel extends StatelessWidget {
  const _SheetLabel(this.text);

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

/// A static, exportable wisdom card.
class HekmaShareCard extends StatelessWidget {
  const HekmaShareCard({
    required this.hekma,
    required this.explanation,
    required this.bodyFontFamily,
    required this.template,
    required this.size,
    required this.layers,
    this.backgroundBytes,
    super.key,
  });

  final Hekma hekma;
  final String explanation;
  final String bodyFontFamily;
  final ShareCardTemplate template;
  final ShareCardSize size;
  final ShareCardLayers layers;
  final Uint8List? backgroundBytes;

  @override
  Widget build(BuildContext context) {
    final theme = resolveCardTheme(template, Theme.of(context).colorScheme);
    final hasExplanation = layers.subtitle && explanation.trim().isNotEmpty;

    return ExportCardChrome(
      size: size,
      theme: theme,
      layers: layers,
      backgroundBytes: backgroundBytes,
      child: Column(
        children: [
          if (layers.surahName)
            Text(
              'حكمة الإمام علي (ع)',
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
                    hekma.text,
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: bodyFontFamily.isEmpty
                          ? null
                          : bodyFontFamily,
                      fontSize: 27,
                      height: 1.85,
                      color: theme.textColor,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (hasExplanation) ...[
            const SizedBox(height: 12),
            Flexible(
              flex: 4,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: theme.textColor.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: theme.accentColor.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Text(
                    explanation.trim(),
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    maxLines: 6,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: bodyFontFamily.isEmpty
                          ? null
                          : bodyFontFamily,
                      fontSize: 13.5,
                      height: 1.6,
                      color: theme.textColor.withValues(alpha: 0.88),
                    ),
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
                  'الحكمة ${getArabicNumber(hekma.number)}',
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
