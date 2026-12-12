part of 'settings_screen.dart';

class AppearanceSettings extends StatelessWidget {
  const AppearanceSettings({
    required this.fontController,
    required this.settingsController,
    super.key,
  });

  final SettingsController settingsController;
  final FontSizeController fontController;

  @override
  Widget build(BuildContext context) {
    final isWarsh = settingsController.fontFamily == FontFamily.warsh;
    final showFontWeight = settingsController.fontFamily != FontFamily.rustam;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsGroup(
          title: 'السمة',
          children: [
            _ThemeExpansionRow(settingsController: settingsController),
            _ToggleRow(
              icon: Icons.contrast,
              title: 'خلفية سوداء للوضع الداكن',
              subtitle: 'خلفية سوداء تماماً لشاشات AMOLED',
              value: settingsController.useTrueBlackBgColor,
              onChanged: (v) => settingsController.useTrueBlackBgColor = v,
            ),
          ],
        ),

        SettingsGroup(
          title: 'خلفية صفحة المصحف',
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  for (final tint in ReaderTint.values)
                    ChoiceChip(
                      avatar: tint.background == null
                          ? null
                          : CircleAvatar(backgroundColor: tint.background),
                      label: Text(tint.label),
                      selected: settingsController.readerTint == tint,
                      onSelected: (_) => settingsController.readerTint = tint,
                    ),
                ],
              ),
            ),
          ],
        ),

        SettingsGroup(
          title: 'الخط',
          children: [
            _StepperRow(
              label: 'حجم الخط',
              icon: Icons.format_size,
              value: fontController.fontSize.round().toString(),
              onDecrease: fontController.isAtMinFont
                  ? null
                  : fontController.decreaseFontSize,
              onIncrease: fontController.isAtMaxFont
                  ? null
                  : fontController.increaseFontSize,
            ),
            _StepperRow(
              label: 'ارتفاع الأسطر',
              icon: Icons.height,
              value: fontController.isDefaultLineHeight
                  ? 'تلقائي'
                  : fontController.lineHeight!.toStringAsFixed(1),
              onDecrease: fontController.isAtMinLineHeight
                  ? null
                  : fontController.decreaseLineHeight,
              onIncrease: fontController.isAtMaxLineHeight
                  ? null
                  : fontController.increaseLineHeight,
              onReset: fontController.resetLineHeight,
              isDefault: fontController.isDefaultLineHeight,
            ),
            if (showFontWeight)
              _SegmentedRow(
                label: 'سماكة الخط',
                icon: Icons.format_bold,
                child: SegmentedButton<FontWeight>(
                  segments: const [
                    ButtonSegment(value: FontWeight.w500, label: Text('عادي')),
                    ButtonSegment(value: FontWeight.w600, label: Text('عريض')),
                  ],
                  style: _segmentStyle(context.colorScheme),
                  selected: {settingsController.fontWeight},
                  onSelectionChanged: (newSet) {
                    settingsController.fontWeight = newSet.first;
                  },
                ),
              ),
            if (!isWarsh)
              _SegmentedRow(
                label: 'نوع الخط',
                icon: Icons.type_specimen,
                child: SegmentedButton<FontFamily>(
                  segments: [
                    ButtonSegment(
                      value: FontFamily.hafs,
                      label: Text(
                        'الرسم العثماني',
                        style: TextStyle(fontFamily: FontFamily.hafs.name),
                      ),
                    ),
                    ButtonSegment(
                      value: FontFamily.rustam,
                      label: Text(
                        'خط المدينة',
                        style: TextStyle(fontFamily: FontFamily.rustam.name),
                      ),
                    ),
                  ],
                  style: _segmentStyle(context.colorScheme),
                  selected: {settingsController.fontFamily},
                  onSelectionChanged: (newSet) async {
                    settingsController.fontFamily = newSet.first;
                    await Future<void>.delayed(
                      const Duration(milliseconds: 300),
                    );
                    if (!context.mounted) return;
                    await Quran.instance.useDatasourceForFont(newSet.first);
                  },
                ),
              ),
          ],
        ),

        SettingsGroup(
          title: 'أحكام التجويد',
          children: [
            _ToggleRow(
              icon: Icons.palette_outlined,
              title: 'تلوين أحكام التجويد',
              subtitle:
                  'تلوين المد والغنة والقلقلة والإدغام والإخفاء والإقلاب '
                  'والإظهار في صفحة المصحف',
              value: settingsController.tajweedColors,
              onChanged: (v) => settingsController.tajweedColors = v,
            ),
            if (settingsController.tajweedColors)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const TajweedLegend(),
                    const SizedBox(height: 10),
                    Text(
                      'التلوين إرشادي لمساعدة القارئ ولا يغني عن التلقّي '
                      'والمشافهة.',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.3,
                        color: context.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(8, 0, 8, 8),
                child: TextButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => TajweedGuidePage(
                        settingsController: settingsController,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.menu_book_outlined),
                  label: const Text('دليل أحكام التجويد كاملًا'),
                ),
              ),
            ),
          ],
        ),

        SettingsGroup(
          title: 'خط التطبيق',
          children: [_AppFontTile(settingsController: settingsController)],
        ),

        SettingsGroup(
          title: 'العرض',
          children: [
            _SegmentedRow(
              label: 'محاذاة النص',
              icon: Icons.format_align_center,
              child: SegmentedButton<TextAlignOption>(
                segments: const [
                  ButtonSegment(
                    value: TextAlignOption.justify,
                    label: Text('متساوي'),
                  ),
                  ButtonSegment(
                    value: TextAlignOption.center,
                    label: Text('وسط'),
                  ),
                  ButtonSegment(
                    value: TextAlignOption.start,
                    label: Text('يمين'),
                  ),
                ],
                style: _segmentStyle(context.colorScheme),
                selected: {settingsController.textAlign},
                onSelectionChanged: (v) =>
                    settingsController.textAlign = v.first,
              ),
            ),
          ],
        ),

        SettingsGroup(
          title: 'الرواية',
          children: [
            _SegmentedRow(
              label: 'اختيار الرواية',
              icon: Icons.record_voice_over_outlined,
              child: SegmentedButton<bool>(
                segments: [
                  const ButtonSegment(value: false, label: Text('حفص عن عاصم')),
                  ButtonSegment(
                    value: true,
                    label: Text(
                      'ورش عن نافع',
                      style: TextStyle(fontFamily: FontFamily.warsh.name),
                    ),
                  ),
                ],
                style: _segmentStyle(context.colorScheme),
                selected: {isWarsh},
                onSelectionChanged: (newSet) async {
                  settingsController.fontFamily = newSet.first
                      ? FontFamily.warsh
                      : FontFamily.hafs;

                  await Future<void>.delayed(const Duration(milliseconds: 300));
                  if (!context.mounted) return;
                  final newFont = settingsController.fontFamily;
                  await Quran.instance.useDatasourceForFont(newFont);
                  unawaited(SearchService.init(newFont.name));
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ───────────────────────── theme picker ─────────────────────────

String _themeLabel(AppTheme theme) => switch (theme) {
  AppTheme.myQuran => 'قرآني',
  AppTheme.sepia => 'سيبيا',
  AppTheme.dynamic => 'ألوان جهازك',
};

/// Themed row that expands inline to reveal [ThemeTilesPicker].
/// Kept as its own widget (instead of `ExpansionTile` styled ad-hoc)
/// so it visually matches every other row in the group — same leading
/// icon chip, same title/subtitle typography — while still expanding.
class _ThemeExpansionRow extends StatelessWidget {
  const _ThemeExpansionRow({required this.settingsController});

  final SettingsController settingsController;

  @override
  Widget build(BuildContext context) {
    return Theme(
      // Kill the default ExpansionTile top/bottom border lines so it
      // blends seamlessly into the surrounding SettingsGroup card.
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        key: const ValueKey('appearance-theme-tile'),
        tilePadding: const EdgeInsets.symmetric(horizontal: 14),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        leading: const _SettingsIcon(Icons.palette_outlined),
        title: const Text(
          'السمة',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(_themeLabel(settingsController.appTheme)),
        children: [
          ThemeTilesPicker(
            selected: settingsController.appTheme,
            onChanged: (theme) => settingsController.appTheme = theme,
            supportsDynamic: settingsController.supportsDynamicColor,
            deviceLightScheme: settingsController.deviceLightScheme,
          ),
        ],
      ),
    );
  }
}

class ThemeTilesPicker extends StatelessWidget {
  const ThemeTilesPicker({
    required this.selected,
    required this.onChanged,
    required this.supportsDynamic,
    super.key,
    this.deviceLightScheme,
  });

  final AppTheme selected;
  final ValueChanged<AppTheme> onChanged;
  final bool supportsDynamic;
  final ColorScheme? deviceLightScheme;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _ThemeTile(
          title: 'قرآني',
          description: 'المظهر الافتراضي الخاص بتطبيق "قرآني"',
          previewColors: (
            bg: const Color(0xFFFAFDFC),
            accent: const Color(0xFF0F766E),
          ),
          isSelected: selected == AppTheme.myQuran,
          onTap: () => onChanged(AppTheme.myQuran),
        ),
        _ThemeTile(
          title: 'سيبيا',
          description: 'ألوان مشابهة للورق، مريحة للعين',
          previewColors: (
            bg: const Color(0xFFF2E7DA),
            accent: const Color(0xFF7A5A3A),
          ),
          isSelected: selected == AppTheme.sepia,
          onTap: () => onChanged(AppTheme.sepia),
        ),
        if (supportsDynamic)
          _ThemeTile(
            title: 'ألوان جهازك',
            description: 'يستخدم ألوان جهازك الشخصية مع التبديل التلقائي',
            previewColors: (
              bg:
                  deviceLightScheme?.primaryContainer ??
                  const Color(0xFFE8DEF8),
              accent: deviceLightScheme?.primary ?? const Color(0xFF6750A4),
            ),
            isSelected: selected == AppTheme.dynamic,
            onTap: () => onChanged(AppTheme.dynamic),
          ),
      ],
    );
  }
}

// ───────────────────────── app font picker ─────────────────────────

/// Opens the dedicated fonts page and applies the chosen interface font.
///
/// Only the selected family is registered, and the page itself registers fonts
/// lazily, so a large library no longer weighs the app down.
class _AppFontTile extends StatefulWidget {
  const _AppFontTile({required this.settingsController});

  final SettingsController settingsController;

  @override
  State<_AppFontTile> createState() => _AppFontTileState();
}

class _AppFontTileState extends State<_AppFontTile> {
  final UserFontService _service = UserFontService();
  List<UserFont> _fonts = const [];

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final fonts = await _service.loadInstalled();
    if (mounted) setState(() => _fonts = fonts);
  }

  String get _selectedId {
    final controller = widget.settingsController;
    if (controller.appFont == AppFont.user) {
      return controller.appUserFontFamily ?? 'system';
    }
    return switch (controller.appFont) {
      AppFont.system => 'system',
      AppFont.amiri => 'amiri',
      AppFont.almarai => 'almarai',
      AppFont.user => 'system',
    };
  }

  String get _selectedLabel {
    final controller = widget.settingsController;
    if (controller.appFont == AppFont.user) {
      final family = controller.appUserFontFamily;
      for (final font in _fonts) {
        if (font.family == family) return font.label;
      }
      return AppFont.user.label;
    }
    return controller.appFont.label;
  }

  Future<void> _apply(String id) async {
    final controller = widget.settingsController;
    switch (id) {
      case 'system':
        controller.appFont = AppFont.system;
      case 'amiri':
        controller.appFont = AppFont.amiri;
      case 'almarai':
        controller.appFont = AppFont.almarai;
      default:
        await _service.ensureRegistered(id);
        controller.appUserFontFamily = id;
        controller.appFont = AppFont.user;
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return FontSelectionTile(
      mode: FontPickerMode.app,
      selectedId: _selectedId,
      selectedLabel: _selectedLabel,
      previewFamily: widget.settingsController.appFontFamily,
      onSelected: (id) => unawaited(_apply(id)),
    );
  }
}

class _ThemeTile extends StatelessWidget {
  const _ThemeTile({
    required this.title,
    required this.description,
    required this.previewColors,
    required this.isSelected,
    required this.onTap,
  });

  final String title;
  final String description;
  final ({Color bg, Color accent}) previewColors;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: isSelected
            ? scheme.primaryContainer.applyOpacity(0.3)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected
                    ? scheme.primary
                    : scheme.outlineVariant.applyOpacity(0.5),
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: previewColors.bg,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: scheme.outlineVariant,
                      width: 0.5,
                    ),
                  ),
                  child: Center(
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: previewColors.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        description,
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.3,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isSelected)
                  Icon(Icons.check_circle, color: scheme.primary, size: 22),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
