import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'package:my_quran/app/models.dart';
import 'package:my_quran/app/models/share_card.dart';
import 'package:my_quran/app/services/hijri_calendar_service.dart';
import 'package:my_quran/app/services/image_export_service.dart';
import 'package:my_quran/app/services/prayer_times_service.dart';
import 'package:my_quran/app/services/settings_service.dart';
import 'package:my_quran/app/services/user_font_service.dart';
import 'package:my_quran/app/utils.dart';
import 'package:my_quran/app/pages/fonts_page.dart';

/// All the data rendered inside a daily card.
class DayCardData {
  const DayCardData({
    required this.today,
    required this.gregorian,
    required this.cityName,
    required this.methodLabel,
    required this.times,
    this.wisdom,
    this.wisdomSource,
  });

  final ResolvedHijri today;
  final DateTime gregorian;
  final String cityName;
  final String methodLabel;
  final Map<String, DateTime> times;
  final String? wisdom;
  final String? wisdomSource;
}

/// A static, exportable card summarising the hijri date, prayer times and a
/// wisdom.
class DayShareCard extends StatelessWidget {
  const DayShareCard({
    required this.data,
    required this.template,
    required this.size,
    this.showPrayers = true,
    this.showWisdom = true,
    this.showWatermark = true,
    this.transparent = false,
    this.bodyFontFamily,
    super.key,
  });

  final DayCardData data;
  final ShareCardTemplate template;
  final ShareCardSize size;
  final bool showPrayers;
  final bool showWisdom;
  final bool showWatermark;
  final bool transparent;

  /// Optional font family for the non-Quranic text, or `null` for the app font.
  final String? bodyFontFamily;

  static const double _pad = 26;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size.width,
      height: size.height,
      decoration: transparent
          ? null
          : BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: template.colors,
              ),
            ),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: size.width,
            child: Padding(
              padding: const EdgeInsets.all(_pad),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _hijriBlock(),
                  const SizedBox(height: 16),
                  _header(),
                  if (data.today.events.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _eventsBlock(),
                  ],
                  if (showPrayers) ...[
                    const SizedBox(height: 18),
                    _divider(),
                    const SizedBox(height: 12),
                    _prayersBlock(),
                  ],
                  if (showWisdom && (data.wisdom?.isNotEmpty ?? false)) ...[
                    const SizedBox(height: 18),
                    _divider(),
                    const SizedBox(height: 14),
                    _wisdomBlock(),
                  ],
                  if (showWatermark) ...[
                    const SizedBox(height: 20),
                    _watermark(),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'قُرآني',
          style: TextStyle(
            fontFamily: bodyFontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: template.accentColor,
          ),
        ),
        Text(
          '${getArabicNumber(data.gregorian.day)}/'
          '${getArabicNumber(data.gregorian.month)}/'
          '${getArabicNumber(data.gregorian.year)} م',
          style: TextStyle(
            fontFamily: FontFamily.arabicNumbersFontFamily.name,
            fontSize: 12,
            color: template.textColor.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }

  Widget _hijriBlock() {
    return Column(
      children: [
        Text(
          data.today.weekdayName,
          style: TextStyle(
            fontFamily: bodyFontFamily,
            fontSize: 13,
            letterSpacing: 1,
            color: template.accentColor,
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          width: size.width - _pad * 2,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${getArabicNumber(data.today.day)} ',
                    style: TextStyle(fontFamily: FontFamily.rustam.name),
                  ),
                  TextSpan(text: data.today.monthName),
                ],
              ),
              maxLines: 1,
              softWrap: false,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                fontSize: 34,
                height: 1.15,
                fontWeight: FontWeight.w600,
                color: template.textColor,
              ),
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '${getArabicNumber(data.today.year)} هـ',
          style: TextStyle(
            fontFamily: bodyFontFamily,
            fontSize: 16,
            color: template.textColor.withValues(alpha: 0.8),
          ),
        ),
      ],
    );
  }

  Widget _eventsBlock() {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 6,
      children: [
        for (final event in data.today.events.take(3))
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: template.accentColor.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Text(
              event,
              style: TextStyle(
                fontFamily: bodyFontFamily,
                fontSize: 12,
                color: template.accentColor,
              ),
            ),
          ),
      ],
    );
  }

  Widget _divider() =>
      Container(height: 1, color: template.accentColor.withValues(alpha: 0.25));

  Widget _prayersBlock() {
    const keys = ['fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha'];
    final itemWidth = (size.width - (_pad * 2)) / 3;

    return Column(
      children: [
        Text(
          'مواقيت الصلاة — ${data.cityName}',
          style: TextStyle(
            fontFamily: bodyFontFamily,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: template.textColor.withValues(alpha: 0.85),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          runSpacing: 12,
          children: [
            for (final key in keys)
              if (data.times[key] != null)
                SizedBox(
                  width: itemWidth,
                  child: Column(
                    children: [
                      Text(
                        prayerLabels[key] ?? key,
                        style: TextStyle(
                          fontFamily: bodyFontFamily,
                          fontSize: 12,
                          color: template.accentColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _timeLabel(data.times[key]!),
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                          fontFamily: FontFamily.arabicNumbersFontFamily.name,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: template.textColor,
                        ),
                      ),
                    ],
                  ),
                ),
          ],
        ),
      ],
    );
  }

  Widget _wisdomBlock() {
    return Column(
      children: [
        Text(
          'حكمة اليوم',
          style: TextStyle(
            fontFamily: bodyFontFamily,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: template.accentColor,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '«${data.wisdom}»',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: bodyFontFamily ?? FontFamily.rustam.name,
            fontSize: 17,
            height: 1.7,
            color: template.textColor,
          ),
        ),
        if (data.wisdomSource?.isNotEmpty ?? false) ...[
          const SizedBox(height: 6),
          Text(
            data.wisdomSource!,
            style: TextStyle(
              fontFamily: bodyFontFamily,
              fontSize: 11,
              color: template.textColor.withValues(alpha: 0.65),
            ),
          ),
        ],
      ],
    );
  }

  Widget _watermark() {
    return Text(
      'قُرآني • تطبيق القرآن الكريم',
      style: TextStyle(
        fontFamily: bodyFontFamily,
        fontSize: 10,
        letterSpacing: 0.5,
        color: template.textColor.withValues(alpha: 0.5),
      ),
    );
  }
}

String _timeLabel(DateTime time) {
  final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
  final period = time.hour < 12 ? 'ص' : 'م';
  final minute = time.minute < 10
      ? '٠${getArabicNumber(time.minute)}'
      : getArabicNumber(time.minute);
  return '${getArabicNumber(hour)}:$minute $period';
}

class _DayLabel extends StatelessWidget {
  const _DayLabel(this.text);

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

/// Opens the daily card designer and lets the user share or save it.
Future<void> showDayShareSheet(
  BuildContext context, {
  required DayCardData data,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _DayShareSheet(data: data),
  );
}

class _DayShareSheet extends StatefulWidget {
  const _DayShareSheet({required this.data});

  final DayCardData data;

  @override
  State<_DayShareSheet> createState() => _DayShareSheetState();
}

class _DayShareSheetState extends State<_DayShareSheet> {
  final GlobalKey _repaintKey = GlobalKey();
  final ImageExportService _exporter = const ImageExportService();
  final UserFontService _userFonts = UserFontService();
  final SettingsService _settings = SettingsService();

  ShareCardTemplate _template = shareCardTemplates.first;
  ShareCardSize _size = ShareCardSize.square;
  ShareCardResolution _resolution = ShareCardResolution.standard;
  ExportImageFormat _format = ExportImageFormat.png;
  String _fontId = 'default';
  List<UserFont> _userFontList = const [];
  bool _showPrayers = true;
  bool _showWisdom = true;
  bool _showWatermark = true;
  bool _transparent = false;
  bool _busy = false;

  String get _baseName =>
      'myquran_day_${widget.data.today.year}_'
      '${widget.data.today.month}_${widget.data.today.day}';

  String? get _bodyFontFamily => switch (_fontId) {
    'quran' => FontFamily.defaultFontFamily.name,
    'default' => null,
    _ => _fontId,
  };

  @override
  void initState() {
    super.initState();
    unawaited(_loadDefaults());
  }

  Future<void> _loadDefaults() async {
    final prefs = await _settings.loadExportPreferences();
    final fonts = await _userFonts.loadInstalled();
    if (!mounted) return;
    setState(() {
      _template = shareCardTemplateById(prefs.templateId);
      _size = prefs.size;
      _resolution = prefs.resolution;
      _format = ExportImageFormat.fromIndex(prefs.formatIndex);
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

  Future<Uint8List?> _render() {
    return _exporter.capture(
      _repaintKey,
      pixelRatio: _size.pixelRatioFor(_resolution),
      format: _format,
    );
  }

  Future<void> _share() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final bytes = await _render();
      if (bytes == null) return;
      await _exporter.share(
        bytes,
        fileName: '$_baseName.${_format.extension}',
        format: _format,
        text:
            '${widget.data.today.formatted} — قُرآني\n'
            'مواقيت الصلاة في ${widget.data.cityName}',
      );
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
      final bytes = await _render();
      if (bytes == null) return;
      final ok = await _exporter.saveToGallery(
        bytes,
        name: '$_baseName.${_format.extension}',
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
      const SnackBar(content: Text('تعذّر إنشاء الصورة، حاول مجددًا')),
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
              'بطاقة اليوم',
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
                    child: DayShareCard(
                      data: widget.data,
                      template: _template,
                      size: _size,
                      showPrayers: _showPrayers,
                      showWisdom: _showWisdom,
                      showWatermark: _showWatermark,
                      transparent: _transparent,
                      bodyFontFamily: _bodyFontFamily,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: shareCardTemplates.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final t = shareCardTemplates[i];
                  return ChoiceChip(
                    selected: t.title == _template.title,
                    onSelected: (_) => setState(() => _template = t),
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
            ),
            const SizedBox(height: 12),
            const _DayLabel('المقاس'),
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
                    onSelected: (_) => setState(() => _size = s),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            const _DayLabel('الدقة'),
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
            const SizedBox(height: 12),
            const _DayLabel('الصيغة'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final f in ExportImageFormat.values)
                  ChoiceChip(
                    label: Text(f.label),
                    selected: _format == f,
                    onSelected: (_) => setState(() => _format = f),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            const _DayLabel('الخط'),
            FontSelectionTile(
              mode: FontPickerMode.export,
              selectedId: _fontId,
              selectedLabel: exportFontLabel(_fontId, _userFontList),
              previewFamily: _bodyFontFamily,
              quranFamily: FontFamily.defaultFontFamily.name,
              onSelected: (id) => setState(() => _fontId = id),
            ),
            const SizedBox(height: 4),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: const Text('إظهار مواقيت الصلاة'),
              value: _showPrayers,
              onChanged: (v) => setState(() => _showPrayers = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: const Text('إظهار حكمة اليوم'),
              value: _showWisdom,
              onChanged: (v) => setState(() => _showWisdom = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: const Text('إظهار التوقيع'),
              value: _showWatermark,
              onChanged: (v) => setState(() => _showWatermark = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: const Text('خلفية شفافة (PNG فقط)'),
              subtitle: const Text('تُحوَّل إلى خلفية بيضاء عند اختيار JPEG'),
              value: _transparent,
              onChanged: (v) => setState(() => _transparent = v),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : _save,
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
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.ios_share),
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
