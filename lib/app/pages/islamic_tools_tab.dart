import 'package:flutter/material.dart';
import 'package:my_quran/app/models/khatma.dart';
import 'package:my_quran/app/pages/journey_page.dart';
import 'package:my_quran/app/pages/memorization_page.dart';
import 'package:my_quran/app/services/khatma_service.dart';
import 'package:my_quran/app/services/reading_stats_service.dart';
import 'package:my_quran/app/utils.dart';
import 'package:my_quran/app/widgets/liquid_glass/liquid_glass.dart';

/// Reading statistics, khatma planning and memorization tools.
class IslamicToolsTab extends StatefulWidget {
  const IslamicToolsTab({super.key});

  @override
  State<IslamicToolsTab> createState() => _IslamicToolsTabState();
}

class _IslamicToolsTabState extends State<IslamicToolsTab> {
  final ReadingStatsService _stats = ReadingStatsService.instance;
  final KhatmaService _khatma = KhatmaService.instance;
  int _selectedDays = 30;

  @override
  void initState() {
    super.initState();
    _stats.addListener(_onChanged);
    _khatma.addListener(_onChanged);
    _stats.init();
    _khatma.init();
  }

  @override
  void dispose() {
    _stats.removeListener(_onChanged);
    _khatma.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final status = _khatma.status(_stats);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        _JourneyEntryCard(
          onTap: () => Navigator.of(
            context,
          ).push(MaterialPageRoute<void>(builder: (_) => const JourneyPage())),
        ),
        const SizedBox(height: 12),
        _StatsCard(stats: _stats.stats),
        const SizedBox(height: 12),
        if (status == null)
          _StartKhatmaCard(
            selectedDays: _selectedDays,
            onDaysChanged: (days) => setState(() => _selectedDays = days),
            onStart: () => _khatma.startPlan(totalDays: _selectedDays),
          )
        else
          _KhatmaStatusCard(
            status: status,
            onOpenToday: () => Navigator.of(context).pop(status.startPageToday),
            onCancel: _confirmCancel,
          ),
        const SizedBox(height: 12),
        _MemorizationCard(
          onOpen: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const MemorizationPage()),
          ),
        ),
      ],
    );
  }

  Future<void> _confirmCancel() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('إلغاء الختمة'),
          content: const Text('هل تريد إلغاء خطة الختمة الحالية؟'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('تراجع'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('إلغاء الخطة'),
            ),
          ],
        ),
      ),
    );
    if (confirmed ?? false) await _khatma.cancelPlan();
  }
}

class _JourneyEntryCard extends StatelessWidget {
  const _JourneyEntryCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return GlassCard(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: cs.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.insights_rounded,
                  color: cs.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'رحلتي',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'إحصاءات شاملة، خريطة مداومة، تغطية المصحف والتصدير',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_left, color: cs.outline),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatsCard extends StatelessWidget {
  const _StatsCard({required this.stats});

  final ReadingStats stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxLast7 = stats.last7Days.fold(0, (a, b) => a > b ? a : b);

    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.insights_outlined, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  'إحصاءات القراءة',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                _StatTile(
                  label: 'اليوم',
                  value: getArabicNumber(stats.todayPages),
                  icon: Icons.today_outlined,
                ),
                _StatTile(
                  label: 'المواصلة',
                  value: '${getArabicNumber(stats.streakDays)} يوم',
                  icon: Icons.local_fire_department_outlined,
                ),
                _StatTile(
                  label: 'إجمالي الصفحات',
                  value: getArabicNumber(stats.totalUniquePages),
                  icon: Icons.auto_stories_outlined,
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 48,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < stats.last7Days.length; i++) ...[
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Container(
                            height: maxLast7 == 0
                                ? 4
                                : 4 + (36 * (stats.last7Days[i] / maxLast7)),
                            decoration: BoxDecoration(
                              color: i == stats.last7Days.length - 1
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (i < stats.last7Days.length - 1)
                      const SizedBox(width: 6),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'آخر ٧ أيام',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(height: 6),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _StartKhatmaCard extends StatelessWidget {
  const _StartKhatmaCard({
    required this.selectedDays,
    required this.onDaysChanged,
    required this.onStart,
  });

  final int selectedDays;
  final ValueChanged<int> onDaysChanged;
  final VoidCallback onStart;

  static const _options = [30, 60, 90, 180, 365];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pagesPerDay = (604 / selectedDays).ceil();
    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.flag_outlined, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  'خطة ختمة القرآن',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'اختر المدة وستُحسب لك الصفحات المطلوبة يومياً.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                for (final days in _options)
                  ChoiceChip(
                    label: Text('${getArabicNumber(days)} يوم'),
                    selected: selectedDays == days,
                    onSelected: (_) => onDaysChanged(days),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'حوالي ${getArabicNumber(pagesPerDay)} صفحة يومياً',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onStart,
                icon: const Icon(Icons.play_arrow),
                label: const Text('بدء الختمة'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KhatmaStatusCard extends StatelessWidget {
  const _KhatmaStatusCard({
    required this.status,
    required this.onOpenToday,
    required this.onCancel,
  });

  final KhatmaStatus status;
  final VoidCallback onOpenToday;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final percent = (status.progress * 100).round();

    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.flag_outlined, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'ختمة ${getArabicNumber(status.plan.totalDays)} يوم',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Chip(
                  avatar: Icon(
                    status.onTrack
                        ? Icons.check_circle_outline
                        : Icons.schedule_outlined,
                    size: 16,
                  ),
                  label: Text(status.onTrack ? 'على المسار' : 'متأخر قليلاً'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(value: status.progress.clamp(0, 1)),
            const SizedBox(height: 8),
            Text(
              '${getArabicNumber(percent)}٪ — '
              '${getArabicNumber(status.pagesRead)} من '
              '${getArabicNumber(KhatmaService.totalPages)} صفحة',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'مقدار اليوم '
                    '(اليوم ${getArabicNumber(status.elapsedDays)})',
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'الصفحات ${getArabicNumber(status.startPageToday)} — '
                    '${getArabicNumber(status.endPageToday)}',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  FilledButton.tonalIcon(
                    onPressed: onOpenToday,
                    icon: const Icon(Icons.menu_book_outlined),
                    label: const Text('فتح مقدار اليوم'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'متبقٍ ${getArabicNumber(status.daysRemaining)} يوم',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                TextButton(onPressed: onCancel, child: const Text('إلغاء')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MemorizationCard extends StatelessWidget {
  const _MemorizationCard({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GlassCard(
      child: ListTile(
        onTap: onOpen,
        leading: Icon(Icons.school_outlined, color: theme.colorScheme.primary),
        title: const Text('وضع الحفظ'),
        subtitle: const Text(
          'إخفاء الكلمات تدريجياً، اختبار الحفظ، والاستماع مع التكرار',
        ),
        trailing: const Icon(Icons.chevron_left),
      ),
    );
  }
}
