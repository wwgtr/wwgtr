import 'dart:async';

import 'package:flutter/material.dart';

import 'package:my_quran/app/models/share_card.dart';
import 'package:my_quran/app/services/user_font_service.dart';
import 'package:my_quran/app/utils.dart';
import 'package:my_quran/app/widgets/liquid_glass/liquid_glass.dart';

/// Where the chosen font will be used.
enum FontPickerMode {
  /// The interface font chosen in the appearance settings.
  app,

  /// The body font used in exported share images.
  export,
}

/// A dedicated, organised font manager/selector.
///
/// Opening this page keeps font management out of the settings list and the
/// export sheets. Fonts are registered lazily — only the cards that are
/// actually visible load their bytes — so importing a hundred fonts no longer
/// slows the app down.
Future<String?> openFontsPage(
  BuildContext context, {
  required FontPickerMode mode,
  required String selectedId,
  String? quranFamily,
  String? appFamily,
}) {
  return Navigator.of(context).push<String>(
    MaterialPageRoute<String>(
      builder: (_) => FontsPage(
        mode: mode,
        selectedId: selectedId,
        quranFamily: quranFamily,
        appFamily: appFamily,
      ),
    ),
  );
}

/// The label shown for a selected export font id.
String exportFontLabel(
  String id,
  List<UserFont> fonts, {
  String quranLabel = 'خط القرآن',
  String defaultLabel = 'خط التطبيق',
}) {
  switch (id) {
    case 'quran':
      return quranLabel;
    case 'default':
      return defaultLabel;
    default:
      for (final font in fonts) {
        if (font.family == id) return font.label;
      }
      return defaultLabel;
  }
}

class FontsPage extends StatefulWidget {
  const FontsPage({
    required this.mode,
    required this.selectedId,
    this.quranFamily,
    this.appFamily,
    super.key,
  });

  final FontPickerMode mode;
  final String selectedId;

  /// Preview family used for the "Quran font" option in export mode.
  final String? quranFamily;

  /// Preview family used for the "app font" option in export mode.
  final String? appFamily;

  @override
  State<FontsPage> createState() => _FontsPageState();
}

class _FontsPageState extends State<FontsPage> {
  static const String _sample = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ ١٢٣';

  final UserFontService _service = UserFontService();
  final TextEditingController _search = TextEditingController();

  late String _selectedId = widget.selectedId;
  List<UserFont> _fonts = const [];
  bool _loading = true;
  bool _busy = false;
  String _query = '';

  bool get _isApp => widget.mode == FontPickerMode.app;

  List<_BuiltinFont> get _builtins => _isApp
      ? const [
          _BuiltinFont(id: 'system', label: 'الافتراضي (خط النظام)'),
          _BuiltinFont(id: 'amiri', label: 'أميري', family: 'Amiri'),
          _BuiltinFont(id: 'almarai', label: 'المراعي', family: 'Almarai'),
        ]
      : [
          _BuiltinFont(
            id: 'quran',
            label: 'خط القرآن (الرواية)',
            family: widget.quranFamily,
          ),
          _BuiltinFont(
            id: 'default',
            label: 'خط التطبيق',
            family: widget.appFamily,
          ),
        ];

  String get _fallbackId => _isApp ? 'system' : 'default';

  @override
  void initState() {
    super.initState();
    unawaited(_reload());
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final fonts = await _service.loadInstalled();
    if (!mounted) return;
    final sorted = [...fonts]
      ..sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));
    setState(() {
      _fonts = sorted;
      _loading = false;
      if (_selectedId != _fallbackId &&
          !_builtins.any((b) => b.id == _selectedId) &&
          !sorted.any((f) => f.family == _selectedId)) {
        _selectedId = _fallbackId;
      }
    });
  }

  Future<void> _importFiles() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final added = await _service.importFonts();
      if (added.isEmpty) return;
      await _reload();
      if (added.length == 1) {
        setState(() => _selectedId = added.first.family);
      }
      _snack('تمت إضافة ${added.length} خط');
    } on UserFontException catch (error) {
      _snack(error.message);
    } catch (_) {
      _snack('تعذّر استيراد الخطوط، حاول مجددًا');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importArchive() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final added = await _service.importArchive();
      if (added.isEmpty) return;
      await _reload();
      if (added.length == 1) {
        setState(() => _selectedId = added.first.family);
      }
      _snack('تمت إضافة ${added.length} خط من الملف المضغوط');
    } on UserFontException catch (error) {
      _snack(error.message);
    } catch (_) {
      _snack('تعذّر استيراد الخطوط من الملف المضغوط');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(UserFont font) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إزالة الخط'),
        content: Text(
          'ستُزال «${font.label}» من قائمة الخطوط. '
          'لا يؤثر ذلك على خطّ القرآن.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('إزالة'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _service.forget(font);
    await _reload();
    if (_selectedId == font.family) {
      setState(() => _selectedId = _fallbackId);
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  List<_RowItem> _buildItems() {
    final query = _query.trim().toLowerCase();
    final userFonts = query.isEmpty
        ? _fonts
        : [
            for (final font in _fonts)
              if (font.label.toLowerCase().contains(query) ||
                  font.family.toLowerCase().contains(query))
                font,
          ];

    final items = <_RowItem>[
      const _RowItem.header('المدمجة'),
      for (final builtin in _builtins)
        if (query.isEmpty || builtin.label.toLowerCase().contains(query))
          _RowItem.builtin(builtin),
      if (userFonts.isNotEmpty) const _RowItem.header('خطوطي'),
      if (userFonts.isNotEmpty)
        for (final font in userFonts) _RowItem.user(font),
    ];
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final items = _buildItems();

    return Scaffold(
      appBar: GlassAppBar(
        title: const Text('الخطوط'),
        actions: [
          IconButton(
            tooltip: 'إضافة خطوط من ملفات',
            onPressed: _busy ? null : _importFiles,
            icon: _busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.add),
          ),
          IconButton(
            tooltip: 'إضافة من ملف مضغوط (ZIP)',
            onPressed: _busy ? null : _importArchive,
            icon: const Icon(Icons.folder_zip_outlined),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            _IntroCard(mode: widget.mode, count: _fonts.length),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: TextField(
                controller: _search,
                onChanged: (value) => setState(() => _query = value),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'ابحث عن خط بالاسم',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'مسح',
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () {
                            _search.clear();
                            setState(() => _query = '');
                          },
                        ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            if (_loading)
              const Expanded(child: Center(child: CircularProgressIndicator()))
            else if (items.isEmpty)
              Expanded(child: _EmptyState(onImport: _importFiles))
            else
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    switch (item.kind) {
                      case _RowKind.header:
                        return _SectionHeader(
                          title: item.header ?? '',
                          trailing: item.header == 'خطوطي'
                              ? '${_fonts.length}'
                              : null,
                        );
                      case _RowKind.builtin:
                        final builtin = item.builtin!;
                        return _FontCard(
                          label: builtin.label,
                          family: builtin.family,
                          selected: _selectedId == builtin.id,
                          onTap: () => setState(() => _selectedId = builtin.id),
                        );
                      case _RowKind.user:
                        final font = item.font!;
                        return _FontCard(
                          label: font.label,
                          family: font.family,
                          subtitle: 'خط مستورد',
                          selected: _selectedId == font.family,
                          onTap: () =>
                              setState(() => _selectedId = font.family),
                          onDelete: () => _delete(font),
                        );
                    }
                  },
                ),
              ),
            _ConfirmBar(
              enabled: !_loading,
              mode: widget.mode,
              onConfirm: () => Navigator.of(context).pop(_selectedId),
              onImportFiles: _busy ? null : _importFiles,
              onImportArchive: _busy ? null : _importArchive,
            ),
          ],
        ),
      ),
      backgroundColor: scheme.surface,
    );
  }
}

class _IntroCard extends StatelessWidget {
  const _IntroCard({required this.mode, required this.count});

  final FontPickerMode mode;
  final int count;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final isApp = mode == FontPickerMode.app;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.primaryContainer.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(Icons.text_fields, color: scheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isApp ? 'خط واجهة التطبيق' : 'خط تصدير الصور',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isApp
                      ? 'يُطبَّق على واجهات التطبيق فقط، ولا يؤثّر على خطّ '
                            'القرآن الكريم.'
                      : 'يُستخدم في الصور المُصدَّرة فقط، دون التأثير على '
                            'خطّ القرآن.',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.35,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                if (count > 0) ...[
                  const SizedBox(height: 4),
                  Text(
                    '$count خط مستورد',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: scheme.primary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfirmBar extends StatelessWidget {
  const _ConfirmBar({
    required this.enabled,
    required this.mode,
    required this.onConfirm,
    this.onImportFiles,
    this.onImportArchive,
  });

  final bool enabled;
  final FontPickerMode mode;
  final VoidCallback onConfirm;
  final VoidCallback? onImportFiles;
  final VoidCallback? onImportArchive;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(
          top: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.4)),
        ),
      ),
      child: Row(
        children: [
          IconButton.filledTonal(
            tooltip: 'إضافة خطوط من ملفات',
            onPressed: onImportFiles,
            icon: const Icon(Icons.upload_file),
          ),
          const SizedBox(width: 8),
          IconButton.filledTonal(
            tooltip: 'إضافة من ملف مضغوط',
            onPressed: onImportArchive,
            icon: const Icon(Icons.folder_zip_outlined),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton(
              onPressed: enabled ? onConfirm : null,
              child: Text(
                mode == FontPickerMode.app ? 'تعيين الخط' : 'اختيار هذا الخط',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
      child: Row(
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: scheme.primary,
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                trailing!,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: scheme.onPrimaryContainer,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FontCard extends StatelessWidget {
  const _FontCard({
    required this.label,
    required this.family,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.onDelete,
  });

  final String label;
  final String? family;
  final bool selected;
  final VoidCallback onTap;
  final String? subtitle;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected
            ? scheme.primaryContainer.withValues(alpha: 0.45)
            : scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected
                    ? scheme.primary
                    : scheme.outlineVariant.withValues(alpha: 0.5),
                width: selected ? 1.6 : 1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color: selected ? scheme.primary : scheme.onSurfaceVariant,
                  size: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(width: 8),
                            Text(
                              subtitle!,
                              style: TextStyle(
                                fontSize: 11,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 6),
                      _LazyFontSample(
                        family: family,
                        text: _FontsPageState._sample,
                      ),
                    ],
                  ),
                ),
                if (onDelete != null)
                  IconButton(
                    tooltip: 'إزالة الخط',
                    visualDensity: VisualDensity.compact,
                    onPressed: onDelete,
                    icon: Icon(
                      Icons.delete_outline,
                      size: 20,
                      color: scheme.error,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A compact row that shows the currently selected font and opens the fonts
/// page when tapped. Used by the appearance settings, export settings and the
/// share cards.
class FontSelectionTile extends StatelessWidget {
  const FontSelectionTile({
    required this.mode,
    required this.selectedId,
    required this.selectedLabel,
    required this.onSelected,
    this.previewFamily,
    this.quranFamily,
    this.appFamily,
    this.sample = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ ١٢٣',
    super.key,
  });

  final FontPickerMode mode;
  final String selectedId;
  final String selectedLabel;
  final ValueChanged<String> onSelected;
  final String? previewFamily;
  final String? quranFamily;
  final String? appFamily;
  final String sample;

  Future<void> _open(BuildContext context) async {
    final choice = await openFontsPage(
      context,
      mode: mode,
      selectedId: selectedId,
      quranFamily: quranFamily,
      appFamily: appFamily,
    );
    if (choice != null) onSelected(choice);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => unawaited(_open(context)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.text_format,
                  size: 20,
                  color: scheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      selectedLabel,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    _LazyFontSample(
                      family: previewFamily,
                      text: sample,
                      fontSize: 19,
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_left, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

/// Renders [text] with [family] once that family has been registered.
///
/// Registration happens when the widget is first built, which means a lazily
/// built list only loads the fonts that are actually on screen.
class _LazyFontSample extends StatefulWidget {
  const _LazyFontSample({
    required this.family,
    required this.text,
    this.fontSize = 20,
  });

  final String? family;
  final String text;
  final double fontSize;

  @override
  State<_LazyFontSample> createState() => _LazyFontSampleState();
}

class _LazyFontSampleState extends State<_LazyFontSample> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    unawaited(_ensure());
  }

  @override
  void didUpdateWidget(covariant _LazyFontSample oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.family != widget.family) {
      _ready = false;
      unawaited(_ensure());
    }
  }

  Future<void> _ensure() async {
    final family = widget.family;
    if (family == null || family.isEmpty || !family.startsWith('user_')) {
      // Bundled families are always available.
      if (mounted) setState(() => _ready = true);
      return;
    }
    final service = UserFontService();
    final ok =
        service.isRegistered(family) || await service.ensureRegistered(family);
    if (mounted) setState(() => _ready = ok);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final family = widget.family;
    final showFamily = _ready && family != null && family.isNotEmpty;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 120),
      opacity: showFamily || family == null || family.isEmpty ? 1 : 0.35,
      child: Text(
        widget.text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textDirection: TextDirection.rtl,
        style: TextStyle(
          fontFamily: showFamily ? family : null,
          fontSize: widget.fontSize,
          height: 1.7,
          color: scheme.onSurface,
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onImport});

  final Future<void> Function() onImport;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.font_download_outlined, size: 52, color: scheme.primary),
            const SizedBox(height: 12),
            const Text(
              'لا توجد خطوط مستوردة بعد',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'أضف خطوط TTF أو OTF أو TTC من جهازك، أو ملف ZIP يحتوي '
              'على مجموعة خطوط.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () => unawaited(onImport()),
              icon: const Icon(Icons.upload_file),
              label: const Text('إضافة خطوط'),
            ),
          ],
        ),
      ),
    );
  }
}

class _BuiltinFont {
  const _BuiltinFont({required this.id, required this.label, this.family});

  final String id;
  final String label;
  final String? family;
}

enum _RowKind { header, builtin, user }

class _RowItem {
  const _RowItem.header(this.header)
    : kind = _RowKind.header,
      builtin = null,
      font = null;

  const _RowItem.builtin(_BuiltinFont this.builtin)
    : kind = _RowKind.builtin,
      header = null,
      font = null;

  const _RowItem.user(UserFont this.font)
    : kind = _RowKind.user,
      header = null,
      builtin = null;

  final _RowKind kind;
  final String? header;
  final _BuiltinFont? builtin;
  final UserFont? font;
}
