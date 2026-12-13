import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'package:my_quran/app/models/khatma.dart';
import 'package:my_quran/app/pages/islamic_hub_page.dart';
import 'package:my_quran/app/services/khatma_service.dart';
import 'package:my_quran/app/services/memorization_service.dart';
import 'package:my_quran/app/services/notification_service.dart';
import 'package:my_quran/app/services/reading_stats_service.dart';
import 'package:my_quran/app/utils.dart';
import 'package:my_quran/app/widgets/journey_share_card.dart';
import 'package:my_quran/quran/quran.dart';

/// "رحلتي": a comprehensive, animated view of the reader's progress, habits
/// and achievements, built entirely from local data.
class JourneyPage extends StatefulWidget {
  const JourneyPage({super.key});

  @override
  State<JourneyPage> createState() => _JourneyPageState();
}

class _JourneyPageState extends State<JourneyPage> {
  final ReadingStatsService _stats = ReadingStatsService.instance;
  final KhatmaService _khatma = KhatmaService.instance;
  final MemorizationService _memo = MemorizationService.instance;

  @override
  void initState() {
    super.initState();
    _stats.addListener(_onChanged);
    _khatma.addListener(_onChanged);
    _memo.addListener(_onChanged);
    unawaited(_stats.init());
    unawaited(_khatma.init());
    unawaited(_memo.init());
  }

  @override
  void dispose() {
    _stats.removeListener(_onChanged);
    _khatma.removeListener(_onChanged);
    _memo.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final stats = _stats.stats;
    final status = _khatma.status(_stats);

    return Scaffold(
      appBar: AppBar(
        title: const Text('رحلتي'),
        actions: [
          IconButton(
            tooltip: 'تذكير الورد اليومي',
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => showWirdReminderSheet(context),
          ),
          IconButton(
            tooltip: 'تصدير الملخص',
            icon: const Icon(Icons.ios_share_outlined),
            onPressed: () => showJourneyShareSheet(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
        children: [
          _HeroCard(stats: stats),
          const SizedBox(height: 16),
          _BentoGrid(stats: stats),
          const SizedBox(height: 24),
          const _SectionTitle('وِرد القراءة الأخير'),
          const SizedBox(height: 10),
          _TrendCard(stats: _stats),
          const SizedBox(height: 24),
          const _SectionTitle('سجل المداومة'),
          const SizedBox(height: 10),
          _HeatmapCard(stats: _stats),
          const SizedBox(height: 24),
          const _SectionTitle('تغطية المصحف'),
          const SizedBox(height: 10),
          _CoverageCard(stats: _stats),
          const SizedBox(height: 24),
          const _SectionTitle('الختمة والحفظ'),
          const SizedBox(height: 10),
          _KhatmaCard(status: status),
          const SizedBox(height: 12),
          _MemorizationCard(service: _memo),
          const SizedBox(height: 24),
          const _SectionTitle('الإنجازات'),
          const SizedBox(height: 10),
          _AchievementsCard(stats: stats),
          const SizedBox(height: 24),
          const _SectionTitle('خلاصة'),
          const SizedBox(height: 10),
          _InsightsCard(stats: stats),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () => showJourneyShareSheet(context),
            icon: const Icon(Icons.ios_share_outlined),
            label: const Text('تصدير ملخص رحلتي'),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}

/// Big coverage ring plus today's goal and streak.
class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.stats});

  final ReadingStats stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final goal = math.max(1, stats.bestDayPages.clamp(0, 100));

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: LinearGradient(
          colors: [cs.primaryContainer, cs.tertiaryContainer],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 420;
          final ring = _CoverageRing(
            progress: stats.coverage,
            color: cs.primary,
            track: cs.onPrimaryContainer.withValues(alpha: 0.15),
            textColor: cs.onPrimaryContainer,
            percent: stats.coveragePercent,
          );
          final details = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _HeroStat(
                icon: Icons.today_outlined,
                label: 'صفحات اليوم',
                value: _n(stats.todayPages),
                color: cs.onPrimaryContainer,
              ),
              const SizedBox(height: 10),
              _HeroStat(
                icon: Icons.local_fire_department_outlined,
                label: 'أيام متتالية',
                value:
                    '${_n(stats.streakDays)} / ${_n(stats.longestStreakDays)}',
                color: cs.onPrimaryContainer,
              ),
              const SizedBox(height: 10),
              _HeroStat(
                icon: Icons.timer_outlined,
                label: 'دقائق اليوم',
                value: _n(stats.todayMinutes),
                color: cs.onPrimaryContainer,
              ),
              const SizedBox(height: 10),
              _GoalBar(value: stats.todayPages, goal: goal),
            ],
          );

          if (compact) {
            return Column(
              children: [ring, const SizedBox(height: 18), details],
            );
          }
          return Row(
            children: [
              ring,
              const SizedBox(width: 20),
              Expanded(child: details),
            ],
          );
        },
      ),
    );
  }
}

class _CoverageRing extends StatelessWidget {
  const _CoverageRing({
    required this.progress,
    required this.color,
    required this.track,
    required this.textColor,
    required this.percent,
  });

  final double progress;
  final Color color;
  final Color track;
  final Color textColor;
  final int percent;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: progress.clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return SizedBox(
          width: 148,
          height: 148,
          child: CustomPaint(
            painter: _RingPainter(
              progress: value,
              color: color,
              trackColor: track,
              strokeWidth: 13,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${_n((value * 100).round())}٪',
                    style: TextStyle(
                      color: textColor,
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'من المصحف',
                    style: TextStyle(
                      color: textColor.withValues(alpha: 0.85),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: TextStyle(color: color.withValues(alpha: 0.9), fontSize: 13),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

class _GoalBar extends StatelessWidget {
  const _GoalBar({required this.value, required this.goal});

  final int value;
  final int goal;

  @override
  Widget build(BuildContext context) {
    final progress = (value / goal).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: progress),
            duration: const Duration(milliseconds: 800),
            builder: (context, v, _) => LinearProgressIndicator(
              value: v,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.25),
              valueColor: AlwaysStoppedAnimation<Color>(
                Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'الهدف اليومي ${_n(goal)} صفحة',
          style: TextStyle(
            fontSize: 11,
            color: Theme.of(
              context,
            ).colorScheme.onPrimaryContainer.withValues(alpha: 0.85),
          ),
        ),
      ],
    );
  }
}

class _BentoGrid extends StatelessWidget {
  const _BentoGrid({required this.stats});

  final ReadingStats stats;

  @override
  Widget build(BuildContext context) {
    final items = <_BentoData>[
      _BentoData('صفحات اليوم', stats.todayPages, Icons.menu_book_rounded),
      _BentoData('دقائق اليوم', stats.todayMinutes, Icons.timer_outlined),
      _BentoData('آيات اليوم', stats.todayVerses, Icons.format_quote_rounded),
      _BentoData('أيام متتالية', stats.streakDays, Icons.local_fire_department),
      _BentoData(
        'الأيام النشطة',
        stats.activeDays,
        Icons.event_available_outlined,
      ),
      _BentoData('أفضل يوم', stats.bestDayPages, Icons.emoji_events_outlined),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 560 ? 3 : 2;
        return GridView.count(
          crossAxisCount: columns,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.7,
          children: [for (final item in items) _BentoTile(data: item)],
        );
      },
    );
  }
}

class _BentoData {
  const _BentoData(this.label, this.value, this.icon);

  final String label;
  final int value;
  final IconData icon;
}

class _BentoTile extends StatelessWidget {
  const _BentoTile({required this.data});

  final _BentoData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: cs.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    data.icon,
                    size: 18,
                    color: cs.onPrimaryContainer,
                  ),
                ),
                const Spacer(),
                Icon(Icons.chevron_left, size: 16, color: cs.outline),
              ],
            ),
            const SizedBox(height: 6),
            _CountUp(
              value: data.value,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              data.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: cs.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Animated numeric counter that never changes layout while ticking.
class _CountUp extends StatelessWidget {
  const _CountUp({required this.value, this.style});

  final int value;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.toDouble()),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text(_n(v.round()), style: style),
    );
  }
}

class _TrendCard extends StatefulWidget {
  const _TrendCard({required this.stats});

  final ReadingStatsService stats;

  @override
  State<_TrendCard> createState() => _TrendCardState();
}

class _TrendCardState extends State<_TrendCard> {
  int _range = 30;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final values = widget.stats.pagesForLastNDays(_range);
    final peak = values.fold<int>(0, math.max);
    final total = values.fold<int>(0, (a, b) => a + b);
    final average = _range == 0 ? 0 : (total / _range).round();

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'إجمالي ${_n(total)} صفحة • متوسط ${_n(average)} يوميًا',
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ),
                SegmentedButton<int>(
                  showSelectedIcon: false,
                  style: const ButtonStyle(
                    visualDensity: VisualDensity.compact,
                  ),
                  segments: const [
                    ButtonSegment(value: 7, label: Text('٧')),
                    ButtonSegment(value: 30, label: Text('٣٠')),
                    ButtonSegment(value: 90, label: Text('٩٠')),
                  ],
                  selected: {_range},
                  onSelectionChanged: (value) =>
                      setState(() => _range = value.first),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 170,
              child: CustomPaint(
                size: Size.infinite,
                painter: _TrendPainter(
                  values: values,
                  lineColor: cs.primary,
                  fillColors: [
                    cs.primary.withValues(alpha: 0.35),
                    cs.primary.withValues(alpha: 0.02),
                  ],
                  gridColor: cs.outlineVariant.withValues(alpha: 0.5),
                  goal: average.toDouble(),
                  goalColor: cs.tertiary,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                _Dot(color: cs.primary, label: 'الصفحات'),
                const SizedBox(width: 14),
                _Dot(color: cs.tertiary, label: 'المتوسط'),
                const Spacer(),
                Text(
                  'الذروة ${_n(peak)}',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _HeatmapCard extends StatefulWidget {
  const _HeatmapCard({required this.stats});

  final ReadingStatsService stats;

  @override
  State<_HeatmapCard> createState() => _HeatmapCardState();
}

class _HeatmapCardState extends State<_HeatmapCard> {
  bool _byMinutes = false;

  static const int _weeks = 17;

  int _valueFor(DateTime date) =>
      _byMinutes ? widget.stats.minutesOn(date) : widget.stats.pagesOn(date);

  int _level(int value) {
    if (value <= 0) return 0;
    if (_byMinutes) {
      if (value < 10) return 1;
      if (value < 25) return 2;
      if (value < 50) return 3;
      return 4;
    }
    if (value <= 2) return 1;
    if (value <= 5) return 2;
    if (value <= 9) return 3;
    return 4;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final today = DateTime.now();
    final todayStart = DateTime(today.year, today.month, today.day);

    // Saturday-first weekday index (Saturday = 0 .. Friday = 6).
    int dow(DateTime d) => (d.weekday + 1) % 7;
    final gridStart = todayStart.subtract(
      Duration(days: dow(todayStart) + 7 * (_weeks - 1)),
    );

    final columns = <List<DateTime?>>[];
    for (var w = 0; w < _weeks; w++) {
      final column = <DateTime?>[];
      for (var d = 0; d < 7; d++) {
        final date = gridStart.add(Duration(days: w * 7 + d));
        column.add(date.isAfter(todayStart) ? null : date);
      }
      columns.add(column);
    }

    final colors = [
      cs.surfaceContainerHighest,
      cs.primary.withValues(alpha: 0.25),
      cs.primary.withValues(alpha: 0.45),
      cs.primary.withValues(alpha: 0.7),
      cs.primary,
    ];

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'آخر ${_n(_weeks)} أسبوعًا',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ),
                SegmentedButton<bool>(
                  showSelectedIcon: false,
                  style: const ButtonStyle(
                    visualDensity: VisualDensity.compact,
                  ),
                  segments: const [
                    ButtonSegment(value: false, label: Text('صفحات')),
                    ButtonSegment(value: true, label: Text('دقائق')),
                  ],
                  selected: {_byMinutes},
                  onSelectionChanged: (value) =>
                      setState(() => _byMinutes = value.first),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final column in columns)
                    Padding(
                      padding: const EdgeInsets.only(left: 3),
                      child: Column(
                        children: [
                          for (final date in column)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 3),
                              child: _HeatCell(
                                color: date == null
                                    ? Colors.transparent
                                    : colors[_level(_valueFor(date))],
                                onTap: date == null
                                    ? null
                                    : () => _showDay(context, date),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  'أقل',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 6),
                for (final color in colors)
                  Container(
                    width: 12,
                    height: 12,
                    margin: const EdgeInsets.only(right: 4),
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                const SizedBox(width: 2),
                Text(
                  'أكثر',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showDay(BuildContext context, DateTime date) {
    final pages = widget.stats.pagesOn(date);
    final minutes = widget.stats.minutesOn(date);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${_arabicDate(date)} • ${_n(pages)} صفحة • ${_n(minutes)} دقيقة',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}

class _HeatCell extends StatelessWidget {
  const _HeatCell({required this.color, this.onTap});

  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 15,
        height: 15,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
    );
  }
}

class _CoverageCard extends StatelessWidget {
  const _CoverageCard({required this.stats});

  final ReadingStatsService stats;

  double _surahFraction(int surah, Map<int, int> coverage) {
    final read = coverage[surah] ?? 0;
    if (read == 0) return 0;
    try {
      final start = Quran.instance.getPageNumber(surah, 1);
      final end = Quran.instance.getPageNumber(
        surah,
        Quran.instance.getVerseCount(surah),
      );
      final total = (end - start + 1).clamp(1, 604);
      return (read / total).clamp(0.0, 1.0);
    } catch (_) {
      return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final coverage = stats.surahCoverage();
    final readSurahs = [
      for (var s = 1; s <= Quran.totalSurahCount; s++)
        if ((coverage[s] ?? 0) > 0) s,
    ].length;
    const totalSurahs = Quran.totalSurahCount;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'قرأت من ${_n(readSurahs)} سورة من أصل ${_n(totalSurahs)}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: cs.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = (constraints.maxWidth / 34).floor().clamp(
                  8,
                  19,
                );
                return GridView.count(
                  crossAxisCount: columns,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  crossAxisSpacing: 4,
                  mainAxisSpacing: 4,
                  children: [
                    for (var s = 1; s <= Quran.totalSurahCount; s++)
                      _SurahTile(
                        number: s,
                        fraction: _surahFraction(s, coverage),
                        onTap: () => _showSurah(context, s, coverage[s] ?? 0),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showSurah(BuildContext context, int surah, int pages) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${Quran.instance.getSurahNameArabic(surah)} • ${_n(pages)} صفحة',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}

class _SurahTile extends StatelessWidget {
  const _SurahTile({
    required this.number,
    required this.fraction,
    required this.onTap,
  });

  final int number;
  final double fraction;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: AspectRatio(
        aspectRatio: 1,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: cs.surfaceContainerHighest),
              Align(
                alignment: Alignment.bottomCenter,
                child: FractionallySizedBox(
                  heightFactor: fraction.clamp(0.0, 1.0),
                  widthFactor: 1,
                  child: ColoredBox(color: cs.primary),
                ),
              ),
              Center(
                child: Text(
                  _n(number),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: fraction > 0.5 ? cs.onPrimary : cs.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KhatmaCard extends StatelessWidget {
  const _KhatmaCard({required this.status});

  final KhatmaStatus? status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final current = status;
    if (current == null) {
      return Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.flag_outlined, color: cs.primary),
              const SizedBox(width: 12),
              const Expanded(child: Text('لا توجد ختمة نشطة حاليًا')),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const IslamicHubPage(initialTab: 6),
                  ),
                ),
                child: const Text('ابدأ ختمة'),
              ),
            ],
          ),
        ),
      );
    }

    final progress = current.progress.clamp(0.0, 1.0);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 58,
                  height: 58,
                  child: CustomPaint(
                    painter: _RingPainter(
                      progress: progress,
                      color: cs.primary,
                      trackColor: cs.surfaceContainerHighest,
                      strokeWidth: 6,
                    ),
                    child: Center(
                      child: Text(
                        '${_n((progress * 100).round())}٪',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_n(current.pagesRead)} من ${_n(604)} صفحة',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'المتوقع ${_n(current.expectedPages)} • المتبقي '
                        '${_n(current.daysRemaining)} يومًا',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                _StatusChip(onTrack: current.onTrack),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: cs.primaryContainer,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.menu_book_outlined,
                    size: 18,
                    color: cs.onPrimaryContainer,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'وِرد اليوم: الصفحات ${_n(current.startPageToday)}'
                      ' - ${_n(current.endPageToday)}',
                      style: TextStyle(
                        color: cs.onPrimaryContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.onTrack});

  final bool onTrack;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = onTrack ? cs.primary : cs.error;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        onTrack ? 'متقدّم' : 'متأخر',
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _MemorizationCard extends StatelessWidget {
  const _MemorizationCard({required this.service});

  final MemorizationService service;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final verses = service.verseCount;
    final ranges = service.ranges;
    final progress = (verses / Quran.totalVerseCount).clamp(0.0, 1.0);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.school_outlined, color: cs.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${_n(verses)} آية محفوظة في ${_n(ranges.length)} نطاق',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  '${_n((progress * 100).round())}٪',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: cs.surfaceContainerHighest,
              ),
            ),
            if (ranges.isNotEmpty) ...[
              const SizedBox(height: 14),
              for (final range in ranges.take(3))
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Icon(
                        Icons.bookmark_border,
                        size: 16,
                        color: cs.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${Quran.instance.getSurahNameArabic(range.surah)} '
                          '(${_n(range.start)} - ${_n(range.end)})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                      Text(
                        '${_n(range.repetitions)} تكرار',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AchievementsCard extends StatelessWidget {
  const _AchievementsCard({required this.stats});

  final ReadingStats stats;

  @override
  Widget build(BuildContext context) {
    final achievements = <_Achievement>[
      _Achievement(
        'البداية',
        Icons.flag_outlined,
        1,
        stats.totalUniquePages,
        1,
      ),
      _Achievement(
        'أسبوع مداومة',
        Icons.local_fire_department_outlined,
        7,
        stats.longestStreakDays,
        7,
      ),
      _Achievement(
        'شهر مداومة',
        Icons.whatshot_outlined,
        30,
        stats.longestStreakDays,
        30,
      ),
      _Achievement(
        'مئة صفحة',
        Icons.menu_book_rounded,
        100,
        stats.totalUniquePages,
        100,
      ),
      _Achievement(
        'ثلاثمئة صفحة',
        Icons.auto_stories_rounded,
        300,
        stats.totalUniquePages,
        300,
      ),
      _Achievement(
        'ختمة كاملة',
        Icons.workspace_premium_outlined,
        604,
        stats.totalUniquePages,
        604,
      ),
      _Achievement(
        'مئة يوم نشط',
        Icons.event_available_outlined,
        100,
        stats.activeDays,
        100,
      ),
      _Achievement(
        'ألف دقيقة',
        Icons.timer_outlined,
        1000,
        stats.totalMinutes,
        1000,
      ),
    ];

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            for (final achievement in achievements)
              _AchievementRow(achievement: achievement),
          ],
        ),
      ),
    );
  }
}

class _Achievement {
  const _Achievement(this.title, this.icon, this.target, this.value, this.max);

  final String title;
  final IconData icon;
  final int target;
  final int value;
  final int max;

  bool get earned => value >= max;

  double get progress => (value / max).clamp(0.0, 1.0);
}

class _AchievementRow extends StatelessWidget {
  const _AchievementRow({required this.achievement});

  final _Achievement achievement;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final earned = achievement.earned;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: earned ? cs.primaryContainer : cs.surfaceContainerHighest,
              shape: BoxShape.circle,
            ),
            child: Icon(
              achievement.icon,
              size: 20,
              color: earned ? cs.onPrimaryContainer : cs.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  achievement.title,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: achievement.progress,
                    minHeight: 6,
                    backgroundColor: cs.surfaceContainerHighest,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            earned
                ? 'مكتمل'
                : '${_n(achievement.value)}/${_n(achievement.max)}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: earned ? cs.primary : cs.onSurfaceVariant,
              fontWeight: earned ? FontWeight.bold : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _InsightsCard extends StatelessWidget {
  const _InsightsCard({required this.stats});

  final ReadingStats stats;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    final coverage = _n(stats.coveragePercent);
    final unique = _n(stats.totalUniquePages);
    final verses = _n(stats.totalVerses);
    final minutes = _n(stats.totalMinutes);
    final streak = _n(stats.streakDays);
    final longest = _n(stats.longestStreakDays);
    final best = _n(stats.bestDayPages);
    final lines = <String>[
      'غطّيت $coverage٪ من المصحف عبر $unique صفحة مميزة.',
      'قرأت $verses آية تقديريًا، و$minutes دقيقة فعّالة.',
      if (stats.streakDays > 0)
        'أنت على سلسلة $streak يومًا، وأطول سلسلة لك $longest يومًا.',
      if (stats.bestDayPages > 0) 'أفضل يوم لك سجّل $best صفحة.',
    ];

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final line in lines)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Icon(
                        Icons.auto_awesome,
                        size: 16,
                        color: cs.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(line, style: theme.textTheme.bodyMedium),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    this.strokeWidth = 12,
  });

  final double progress;
  final Color color;
  final Color trackColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final rect =
        Offset(strokeWidth / 2, strokeWidth / 2) &
        Size(size.width - strokeWidth, size.height - strokeWidth);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..color = trackColor;
    canvas.drawArc(rect, 0, math.pi * 2, false, track);

    final foreground = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * progress.clamp(0.0, 1.0),
      false,
      foreground,
    );
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.strokeWidth != strokeWidth;
}

class _TrendPainter extends CustomPainter {
  _TrendPainter({
    required this.values,
    required this.lineColor,
    required this.fillColors,
    required this.gridColor,
    required this.goal,
    required this.goalColor,
  });

  final List<int> values;
  final Color lineColor;
  final List<Color> fillColors;
  final Color gridColor;
  final double goal;
  final Color goalColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    const padding = 6.0;
    final chartHeight = size.height - padding * 2;
    final maxValue = math.max(
      values.fold<double>(1, (a, b) => math.max(a, b.toDouble())),
      math.max(goal, 1),
    );

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = padding + chartHeight * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    double xFor(int index) => values.length == 1
        ? size.width / 2
        : index * size.width / (values.length - 1);
    double yFor(double value) => padding + chartHeight * (1 - value / maxValue);

    final linePath = Path();
    for (var i = 0; i < values.length; i++) {
      final x = xFor(i);
      final y = yFor(values[i].toDouble());
      if (i == 0) {
        linePath.moveTo(x, y);
      } else {
        linePath.lineTo(x, y);
      }
    }

    final fillPath = Path.from(linePath)
      ..lineTo(size.width, size.height - padding)
      ..lineTo(0, size.height - padding)
      ..close();

    final fillPaint = Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        Offset(0, size.height),
        fillColors,
      );
    canvas.drawPath(fillPath, fillPaint);

    canvas.drawPath(
      linePath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = lineColor,
    );

    final goalY = yFor(goal);
    canvas.drawLine(
      Offset(0, goalY),
      Offset(size.width, goalY),
      Paint()
        ..color = goalColor.withValues(alpha: 0.7)
        ..strokeWidth = 1.2,
    );

    if (values.length <= 31) {
      final dotPaint = Paint()..color = lineColor;
      for (var i = 0; i < values.length; i++) {
        if (values[i] <= 0) continue;
        canvas.drawCircle(
          Offset(xFor(i), yFor(values[i].toDouble())),
          2.6,
          dotPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_TrendPainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.goal != goal ||
      oldDelegate.lineColor != lineColor;
}

String _n(int value) => getArabicNumber(value);

String _arabicDate(DateTime date) =>
    '${_n(date.year)}/${_n(date.month)}/${_n(date.day)}';

Future<void> showWirdReminderSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const _WirdReminderSheet(),
  );
}

class _WirdReminderSheet extends StatefulWidget {
  const _WirdReminderSheet();

  @override
  State<_WirdReminderSheet> createState() => _WirdReminderSheetState();
}

class _WirdReminderSheetState extends State<_WirdReminderSheet> {
  WirdReminderSettings? _settings;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final settings = await NotificationService().wirdReminderSettings();
    if (mounted) setState(() => _settings = settings);
  }

  Future<void> _pickTime() async {
    final settings = _settings;
    if (settings == null) return;
    final initial = TimeOfDay(hour: settings.hour, minute: settings.minute);
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null) return;
    setState(() {
      _settings = settings.copyWith(hour: picked.hour, minute: picked.minute);
    });
  }

  Future<void> _save() async {
    final settings = _settings;
    if (settings == null) return;
    setState(() => _saving = true);
    if (settings.enabled) await NotificationService().requestPermissions();
    await NotificationService().saveWirdReminderSettings(settings);
    if (!mounted) return;
    setState(() => _saving = false);
    Navigator.pop(context);
  }

  String _format(int hour, int minute) {
    final period = hour < 12 ? 'ص' : 'م';
    final h = hour % 12 == 0 ? 12 : hour % 12;
    final m = minute.toString().padLeft(2, '0');
    return '$h:$m $period';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = _settings;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: settings == null
            ? const SizedBox(
                height: 180,
                child: Center(child: CircularProgressIndicator()),
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'تذكير الورد اليومي',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'تذكير محلي يعمل دون إنترنت بوقت تقرأ فيه وِردك من '
                    'القرآن كل يوم.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: const Icon(Icons.menu_book_outlined),
                    value: settings.enabled,
                    onChanged: (value) => setState(
                      () => _settings = settings.copyWith(enabled: value),
                    ),
                    title: const Text('تفعيل التذكير'),
                    subtitle: Text(_format(settings.hour, settings.minute)),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const SizedBox(width: 24),
                    title: const Text('وقت التذكير'),
                    trailing: TextButton(
                      onPressed: settings.enabled ? _pickTime : null,
                      child: const Text('تغيير'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.check),
                    label: const Text('حفظ'),
                  ),
                ],
              ),
      ),
    );
  }
}
