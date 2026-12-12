part of 'settings_screen.dart';

/// Defaults for the image/PDF export flow plus the entry point to the
/// dedicated fonts page.
class ExportSettings extends StatefulWidget {
  const ExportSettings({super.key});

  @override
  State<ExportSettings> createState() => _ExportSettingsState();
}

class _ExportSettingsState extends State<ExportSettings> {
  static const List<String> _formatLabels = [
    'PNG',
    'JPEG',
    'WebP',
    'BMP',
    'TIFF',
    'PDF',
  ];

  final SettingsService _service = SettingsService();
  final UserFontService _userFonts = UserFontService();

  ExportPreferences _prefs = const ExportPreferences();
  List<UserFont> _fonts = const [];
  String _quranFamily = FontFamily.defaultFontFamily.name;
  String? _appFamily;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final prefs = await _service.loadExportPreferences();
    final fonts = await _userFonts.loadInstalled();
    final quranFamily = await _service.loadFontFamily();
    final appFont = await _service.loadAppFont();
    final appUserFamily = await _service.loadAppFontUserFamily();
    if (!mounted) return;
    setState(() {
      _prefs = prefs;
      _fonts = fonts;
      _quranFamily = quranFamily.name;
      _appFamily = appFont == AppFont.user ? appUserFamily : appFont.family;
      _loaded = true;
      if (_prefs.fontId.startsWith('user_') &&
          !fonts.any((f) => f.family == _prefs.fontId)) {
        _prefs = _prefs.copyWith(fontId: 'quran');
      }
    });
  }

  Future<void> _save() => _service.saveExportPreferences(_prefs);

  void _update(ExportPreferences next) {
    setState(() => _prefs = next);
    unawaited(_save());
  }

  String? get _previewFamily => switch (_prefs.fontId) {
    'quran' => _quranFamily,
    'default' => _appFamily,
    _ => _prefs.fontId,
  };

  void _selectFont(String id) {
    _update(_prefs.copyWith(fontId: id));
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsGroup(
          title: 'الافتراضي',
          children: [
            _SegmentedRow(
              label: 'السمة الافتراضية',
              icon: Icons.palette_outlined,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final t in shareCardTemplates)
                    ChoiceChip(
                      label: Text(t.title),
                      selected: _prefs.templateId == t.id,
                      onSelected: (_) =>
                          _update(_prefs.copyWith(templateId: t.id)),
                      avatar: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(colors: t.colors),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            _SegmentedRow(
              label: 'المقاس الافتراضي',
              icon: Icons.aspect_ratio,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in ShareCardSize.values)
                    ChoiceChip(
                      label: Text(
                        '${s.label} • '
                        '${s.dimensionsLabelFor(_prefs.resolution)}',
                      ),
                      selected: _prefs.size == s,
                      onSelected: (_) => _update(_prefs.copyWith(size: s)),
                    ),
                ],
              ),
            ),
            _SegmentedRow(
              label: 'الدقة الافتراضية',
              icon: Icons.high_quality_outlined,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final r in ShareCardResolution.values)
                    ChoiceChip(
                      label: Text(
                        '${r.label} • '
                        '${_prefs.size.dimensionsLabelFor(r)}',
                      ),
                      selected: _prefs.resolution == r,
                      onSelected: (_) =>
                          _update(_prefs.copyWith(resolution: r)),
                    ),
                ],
              ),
            ),
            _SegmentedRow(
              label: 'الصيغة الافتراضية',
              icon: Icons.image_outlined,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < _formatLabels.length; i++)
                    ChoiceChip(
                      label: Text(_formatLabels[i]),
                      selected: _prefs.formatIndex == i,
                      onSelected: (_) =>
                          _update(_prefs.copyWith(formatIndex: i)),
                    ),
                ],
              ),
            ),
          ],
        ),

        SettingsGroup(
          title: 'خط التصدير',
          children: [
            FontSelectionTile(
              mode: FontPickerMode.export,
              selectedId: _prefs.fontId,
              selectedLabel: exportFontLabel(_prefs.fontId, _fonts),
              previewFamily: _previewFamily,
              quranFamily: _quranFamily,
              appFamily: _appFamily,
              onSelected: _selectFont,
            ),
          ],
        ),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Text(
            'تُدار خطوط المستخدم من صفحة الخطوط: يمكنك استيراد أي عدد من '
            'ملفات TTF/OTF/TTC أو ملف ZIP، ومعاينة كل خط قبل اختياره. '
            'لا تؤثّر هذه الخطوط على خطّ القرآن الكريم.',
            style: TextStyle(
              fontSize: 12.5,
              height: 1.4,
              color: context.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
