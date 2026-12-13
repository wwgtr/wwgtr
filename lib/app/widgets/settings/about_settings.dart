part of 'settings_screen.dart';

Future<void> _openTelegramChannel(BuildContext context) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  const links = [TelegramChannelLink.appUri, TelegramChannelLink.webUrl];
  for (final link in links) {
    try {
      final opened = await launchUrl(
        Uri.parse(link),
        mode: LaunchMode.externalApplication,
      );
      if (opened) return;
    } catch (_) {
      // Try the next link.
    }
  }
  const message = 'تعذّر فتح رابط قناة التحديثات';
  messenger?.showSnackBar(const SnackBar(content: Text(message)));
}

class AboutSettings extends StatefulWidget {
  const AboutSettings({super.key});

  @override
  State<AboutSettings> createState() => _AboutSettingsState();
}

class _AboutSettingsState extends State<AboutSettings> {
  String _version = '';

  @override
  void initState() {
    super.initState();
    unawaited(_loadVersion());
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (!mounted) return;
      setState(() => _version = '${info.version} (${info.buildNumber})');
    } catch (_) {
      if (mounted) setState(() => _version = '');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsGroup(
          title: 'قرآني',
          children: [
            _SettingsTile(
              icon: Icons.info_outline,
              title: 'الإصدار',
              subtitle: _version.isEmpty ? '...' : _version,
            ),
            _ActionRow(
              icon: Icons.new_releases_outlined,
              title: 'ما الجديد في هذا الإصدار',
              onTap: () => showDialog(
                context: context,
                builder: (_) => const WhatsNewDialog(),
              ),
            ),
            _ActionRow(
              icon: Icons.send_rounded,
              title: 'قناة التحديثات على تليجرام',
              subtitle: '@${TelegramChannelLink.username}',
              onTap: () => _openTelegramChannel(context),
            ),
          ],
        ),
        SettingsGroup(
          title: 'المصادر والتراخيص',
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Text(
                'نص القرآن برواية حفص وورش، والتفاسير الخمسة وإعراب الكرباسي '
                'ومفاتيح الجنان للشيخ عباس القمي، وبعض البيانات عبر خدمات '
                'أخرى. جميع الحقوق لأصحابها.',
                style: theme.textTheme.bodySmall?.copyWith(height: 1.6),
              ),
            ),
          ],
        ),
        const SettingsGroup(
          title: 'إهداء',
          children: [
            _DedicationCard(
              names: [
                'ياسين مطر',
                'كامل مطر',
                'مهند حسن',
                'حسين ناصر',
                'الأستاذ نعيم عامر',
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class _DedicationCard extends StatelessWidget {
  const _DedicationCard({required this.names});

  final List<String> names;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [
              scheme.primaryContainer.withValues(alpha: 0.65),
              scheme.tertiaryContainer.withValues(alpha: 0.45),
            ],
          ),
          border: Border.all(color: scheme.primary.withValues(alpha: 0.15)),
        ),
        child: Column(
          children: [
            Icon(Icons.favorite_rounded, color: scheme.primary, size: 26),
            const SizedBox(height: 10),
            Text(
              'إلى أرواح',
              style: theme.textTheme.labelLarge?.copyWith(
                color: scheme.onPrimaryContainer,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 12),
            for (final name in names)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Text(
                  name,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: FontFamily.rustam.name,
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                    height: 1.4,
                  ),
                ),
              ),
            const SizedBox(height: 12),
            Container(
              width: 60,
              height: 2,
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'اللهم اغفر لهم وارحمهم، واجعل هذا العمل صدقةً جاريةً '
              'في ميزان حسناتهم',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                height: 1.7,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
