part of 'settings_screen.dart';

/// Lets the reader pick which tafsir/i'rab source opens by default when
/// tapping "تفسير" on a verse.
class SourcesSettings extends StatefulWidget {
  const SourcesSettings({super.key});

  @override
  State<SourcesSettings> createState() => _SourcesSettingsState();
}

class _SourcesSettingsState extends State<SourcesSettings> {
  final SettingsService _settings = SettingsService();

  String _selected = 'online';
  List<({String id, String label})> _sources = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final books = await OfflineTafsirService.instance.books();
    final current = await _settings.loadTafsirDefaultSource();
    if (!mounted) return;
    setState(() {
      _sources = [
        (id: 'online', label: 'الميسّر والجلالين (عبر الإنترنت)'),
        for (final book in books) (id: book.id, label: book.title),
        (id: 'irab', label: 'الإعراب (إعراب الكرباسي)'),
      ];
      _selected = _sources.any((s) => s.id == current) ? current : 'online';
      _loading = false;
    });
  }

  Future<void> _select(String id) async {
    setState(() => _selected = id);
    await _settings.setTafsirDefaultSource(id);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsGroup(
          title: 'مصدر التفسير الافتراضي',
          children: [
            for (final source in _sources)
              _SettingsTile(
                icon: source.id == 'irab'
                    ? Icons.rule
                    : source.id == 'online'
                    ? Icons.cloud_outlined
                    : Icons.menu_book_outlined,
                title: source.label,
                onTap: () => _select(source.id),
                trailing: _selected == source.id
                    ? Icon(Icons.check_circle, color: theme.colorScheme.primary)
                    : null,
              ),
          ],
        ),
        SettingsGroup(
          title: 'ما يتضمّنه التطبيق دون اتصال',
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Text(
                'خمسة تفاسير شيعية كاملة (الميزان، الأمثل، مجمع البيان، النور، '
                'ونقول وروايات) وإعراب الكرباسي لكل آية، إلى جانب نص مفاتيح '
                'الجنان كاملاً.',
                style: theme.textTheme.bodySmall?.copyWith(height: 1.6),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
