part of 'settings_screen.dart';

class TrackingSettings extends StatefulWidget {
  const TrackingSettings({super.key});

  @override
  State<TrackingSettings> createState() => _TrackingSettingsState();
}

class _TrackingSettingsState extends State<TrackingSettings> {
  final ReadingStatsService _stats = ReadingStatsService.instance;

  @override
  void initState() {
    super.initState();
    unawaited(
      _stats.init().then((_) {
        if (mounted) setState(() {});
      }),
    );
  }

  Future<void> _confirmReset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('إعادة تعيين إحصاءات القراءة'),
          content: const Text('سيتم حذف سجل الصفحات المقروءة والإحصاءات.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('إعادة تعيين'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true) return;
    await _stats.reset();
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('تمت إعادة تعيين الإحصاءات')));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _stats,
      builder: (context, _) {
        final stats = _stats.stats;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SettingsGroup(
              title: 'إحصاءات القراءة',
              children: [
                _StatRow(
                  icon: Icons.today_outlined,
                  title: 'صفحات اليوم',
                  value: stats.todayPages,
                ),
                _StatRow(
                  icon: Icons.local_fire_department_outlined,
                  title: 'أيام متتالية',
                  value: stats.streakDays,
                ),
                _StatRow(
                  icon: Icons.auto_stories_outlined,
                  title: 'إجمالي الصفحات المقروءة',
                  value: stats.totalUniquePages,
                ),
                _StatRow(
                  icon: Icons.emoji_events_outlined,
                  title: 'أفضل يوم',
                  value: stats.bestDayPages,
                ),
              ],
            ),
            SettingsGroup(
              title: 'المتابعة',
              children: [
                _ActionRow(
                  icon: Icons.insights_rounded,
                  title: 'رحلتي',
                  subtitle: 'إحصاءات شاملة وخريطة مداومة وتغطية المصحف',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const JourneyPage(),
                    ),
                  ),
                ),
                _ActionRow(
                  icon: Icons.school_outlined,
                  title: 'الحفظ والمراجعة',
                  subtitle: 'خطة حفظ الآيات ومراجعتها',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const MemorizationPage(),
                    ),
                  ),
                ),
                _ActionRow(
                  icon: Icons.checklist_rtl,
                  title: 'الختمة',
                  subtitle: 'متابعة وردك اليومي وختمتك',
                  onTap: () => openIslamicHubTab(context, 6),
                ),
              ],
            ),
            SettingsGroup(
              title: 'إعادة تعيين',
              children: [
                _ActionRow(
                  icon: Icons.restart_alt,
                  title: 'تصفير إحصاءات القراءة',
                  subtitle: 'حذف سجل الصفحات المقروءة',
                  onTap: _confirmReset,
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final int value;

  @override
  Widget build(BuildContext context) {
    return _SettingsTile(
      icon: icon,
      title: title,
      trailing: Text(
        getArabicNumber(value),
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          fontFamily: FontFamily.arabicNumbersFontFamily.name,
          color: context.colorScheme.primary,
        ),
      ),
    );
  }
}
