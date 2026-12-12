import 'package:flutter/material.dart';

import 'package:my_quran/app/models.dart';
import 'package:my_quran/app/models/share_card.dart';

/// A scrollable list of export fonts with a live preview of each face.
///
/// The list always offers the Quran (riwayah) font and the app default, then
/// every font the user installed (any number), each rendered with [sample] so
/// its shape can be judged before picking. Importing more fonts is delegated to
/// [onImport] when provided.
class ExportFontPicker extends StatelessWidget {
  const ExportFontPicker({
    required this.fonts,
    required this.selectedId,
    required this.onSelected,
    this.onImport,
    this.onImportArchive,
    this.importing = false,
    this.sample = 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ ١٢٣',
    this.height = 240,
    super.key,
  });

  final List<UserFont> fonts;
  final String selectedId;
  final ValueChanged<String> onSelected;
  final Future<void> Function()? onImport;
  final Future<void> Function()? onImportArchive;
  final bool importing;
  final String sample;
  final double height;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final entries = <_FontEntry>[
      _FontEntry(
        id: 'quran',
        label: 'خط القرآن',
        family: FontFamily.defaultFontFamily.name,
      ),
      const _FontEntry(id: 'default', label: 'الافتراضي (خط التطبيق)'),
      for (final font in fonts)
        _FontEntry(id: font.family, label: font.label, family: font.family),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: height,
          decoration: BoxDecoration(
            border: Border.all(color: theme.colorScheme.outlineVariant),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Scrollbar(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 4),
              itemCount: entries.length,
              itemBuilder: (context, index) {
                final entry = entries[index];
                final selected = entry.id == selectedId;
                return ListTile(
                  dense: true,
                  selected: selected,
                  leading: Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: selected ? theme.colorScheme.primary : null,
                  ),
                  title: Text(entry.label),
                  subtitle: Text(
                    sample,
                    textDirection: TextDirection.rtl,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: entry.family,
                      fontSize: 20,
                      height: 1.7,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  onTap: () => onSelected(entry.id),
                );
              },
            ),
          ),
        ),
        if (onImport != null) ...[
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: importing ? null : onImport,
            icon: importing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.upload_file),
            label: Text(
              fonts.isEmpty
                  ? 'إضافة خطوط من ملفات'
                  : 'إضافة خطوط من ملفات (${fonts.length})',
            ),
          ),
          if (onImportArchive != null) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: importing ? null : onImportArchive,
              icon: const Icon(Icons.folder_zip_outlined),
              label: const Text('إضافة من ملف مضغوط (ZIP)'),
            ),
          ],
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'يمكنك اختيار أي عدد من خطوط TTF/OTF/TTC دفعة واحدة، أو ملف '
              'ZIP يحتوي على مجموعة خطوط؛ تُستخدم للتصدير فقط دون التأثير '
              'على خطّ القرآن.',
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],
      ],
    );
  }
}

class _FontEntry {
  const _FontEntry({required this.id, required this.label, this.family});

  final String id;
  final String label;
  final String? family;
}
