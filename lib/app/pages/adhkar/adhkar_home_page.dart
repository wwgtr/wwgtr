import 'dart:async';

import 'package:flutter/material.dart';

import 'package:my_quran/app/models/duaa.dart' show normalizeArabic;
import 'package:my_quran/app/models/study.dart';
import 'package:my_quran/app/services/adhkar_favorites_service.dart';
import 'package:my_quran/app/services/adhkar_progress_service.dart';
import 'package:my_quran/app/services/adhkar_service.dart';
import 'package:my_quran/app/utils.dart';
import 'package:my_quran/app/pages/adhkar/adhkar_category_page.dart';
import 'package:my_quran/app/pages/adhkar/adhkar_context.dart';
import 'package:my_quran/app/pages/adhkar/adhkar_tasbeeh_page.dart';
import 'package:my_quran/app/pages/adhkar/adhkar_widgets.dart';
import 'package:my_quran/app/widgets/liquid_glass/liquid_glass.dart';

/// The list of adhkar categories (used inside the Islamic hub).
class IslamicAdhkarTab extends StatelessWidget {
  const IslamicAdhkarTab({super.key});

  @override
  Widget build(BuildContext context) => const AdhkarHomePage(embedded: true);
}

enum _AdhkarFilter { all, favorites, incomplete }

class AdhkarHomePage extends StatefulWidget {
  const AdhkarHomePage({this.embedded = false, super.key});

  final bool embedded;

  @override
  State<AdhkarHomePage> createState() => _AdhkarHomePageState();
}

class _AdhkarHomePageState extends State<AdhkarHomePage> {
  final TextEditingController _searchController = TextEditingController();
  final AdhkarProgressService _progress = AdhkarProgressService.instance;
  final AdhkarFavoritesService _favoritesService =
      AdhkarFavoritesService.instance;

  List<AdhkarCategory> _categories = const <AdhkarCategory>[];
  Set<String> _favorites = const <String>{};
  Map<String, String> _haystack = const <String, String>{};
  _AdhkarFilter _filter = _AdhkarFilter.all;
  String _query = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final categories = await AdhkarService.instance.categories();
    await _progress.ensureInitialized();
    await _progress.syncToday(categories);
    final favorites = await _favoritesService.load();
    if (!mounted) return;
    setState(() {
      _categories = categories;
      _favorites = favorites;
      _haystack = {
        for (final category in categories)
          for (final item in category.items)
            item.id: normalizeArabic(
              '${item.text} ${item.sourceLine} ${item.virtue ?? ''} '
              '${item.tags.join(' ')} ${category.title}',
            ),
      };
      _loading = false;
    });
  }

  Future<void> _toggleFavorite(AdhkarItem item) async {
    final favorites = await _favoritesService.toggle(item.id);
    if (mounted) setState(() => _favorites = favorites);
  }

  Future<void> _openCategory(AdhkarCategory category, {int? index}) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) =>
            AdhkarCategoryPage(category: category, initialIndex: index),
      ),
    );
    if (!mounted) return;
    final favorites = await _favoritesService.load();
    await _progress.syncToday(_categories);
    if (mounted) setState(() => _favorites = favorites);
  }

  Future<void> _openTasbeeh() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(builder: (_) => const AdhkarTasbeehPage()),
    );
  }

  Future<void> _openReminders() async {
    final result = await showAdhkarRemindersSheet(context);
    if (result == null || !mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('تم حفظ تذكيرات الأذكار')));
  }

  Future<void> _showFontSheet() async {
    var value = _progress.fontSize;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Row(
            children: [
              const Icon(Icons.format_size),
              Expanded(
                child: Slider(
                  value: value,
                  min: 14,
                  max: 36,
                  divisions: 22,
                  label: getArabicNumber(value.round()),
                  onChanged: (next) {
                    value = next;
                    setSheetState(() {});
                    unawaited(_progress.setFontSize(next));
                  },
                ),
              ),
              Text(getArabicNumber(value.round())),
            ],
          ),
        ),
      ),
    );
  }

  List<_SearchHit> get _results {
    final query = normalizeArabic(_query.trim());
    if (query.isEmpty) return const <_SearchHit>[];
    final hits = <_SearchHit>[];
    for (final category in _categories) {
      if (normalizeArabic(category.title).contains(query)) {
        hits.add(_SearchHit(category: category, item: null));
      }
      for (final item in category.items) {
        final haystack = _haystack[item.id] ?? '';
        if (haystack.contains(query)) {
          hits.add(_SearchHit(category: category, item: item));
        }
      }
    }
    return hits;
  }

  List<_SearchHit> get _favoriteHits {
    final hits = <_SearchHit>[];
    for (final category in _categories) {
      for (final item in category.items) {
        if (_favorites.contains(item.id)) {
          hits.add(_SearchHit(category: category, item: item));
        }
      }
    }
    return hits;
  }

  List<AdhkarCategory> get _visibleCategories {
    return _categories
        .where((category) {
          if (_filter == _AdhkarFilter.incomplete) {
            return !_progress.isCategoryComplete(category);
          }
          return true;
        })
        .toList(growable: false);
  }

  int get _totalItems =>
      _categories.fold(0, (sum, category) => sum + category.items.length);

  int get _doneItems => _categories.fold(
    0,
    (sum, category) => sum + _progress.doneForCategory(category),
  );

  AdhkarMoment get _moment => resolveAdhkarMoment(
    DateTime.now(),
    isFriday: DateTime.now().weekday == DateTime.friday,
  );

  AdhkarCategory? get _momentCategory {
    final id = _moment.categoryId;
    for (final category in _categories) {
      if (category.id == id) return category;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final body = SizedBox.expand(
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : AnimatedBuilder(
              animation: _progress,
              builder: (context, _) => _buildContent(context),
            ),
    );

    if (widget.embedded) return body;

    return Scaffold(
      appBar: GlassAppBar(
        title: const Text('الأذكار'),
        actions: [
          IconButton(
            tooltip: 'المسبحة',
            onPressed: _openTasbeeh,
            icon: const Icon(Icons.radio_button_checked),
          ),
          IconButton(
            tooltip: 'تذكيرات الأذكار',
            onPressed: _openReminders,
            icon: const Icon(Icons.notifications_active_outlined),
          ),
          IconButton(
            tooltip: 'حجم الخط',
            onPressed: _showFontSheet,
            icon: const Icon(Icons.format_size),
          ),
        ],
      ),
      body: body,
    );
  }

  Widget _buildContent(BuildContext context) {
    final theme = Theme.of(context);
    final searching = _query.trim().isNotEmpty;
    final results = searching ? _results : const <_SearchHit>[];
    final favorites = _filter == _AdhkarFilter.favorites
        ? _favoriteHits
        : const <_SearchHit>[];
    final categories = _visibleCategories;
    final momentCategory = _momentCategory;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'ابحث في الأذكار',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'مسح',
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                          icon: const Icon(Icons.close, size: 18),
                        ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            if (widget.embedded) ...[
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: 'المسبحة',
                onPressed: _openTasbeeh,
                icon: const Icon(Icons.radio_button_checked),
              ),
              IconButton.filledTonal(
                tooltip: 'حجم الخط',
                onPressed: _showFontSheet,
                icon: const Icon(Icons.format_size),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        if (!searching) ...[
          _StreakCard(
            progress: _progress,
            categories: _categories,
            total: _totalItems,
            done: _doneItems,
          ),
          const SizedBox(height: 12),
          if (momentCategory != null && _filter == _AdhkarFilter.all)
            _MomentBanner(
              moment: _moment,
              category: momentCategory,
              progress: _progress,
              onTap: () => _openCategory(momentCategory),
            ),
          if (momentCategory != null && _filter == _AdhkarFilter.all)
            const SizedBox(height: 12),
        ],
        Row(
          children: [
            Expanded(
              child: SegmentedButton<_AdhkarFilter>(
                segments: const [
                  ButtonSegment(value: _AdhkarFilter.all, label: Text('الكل')),
                  ButtonSegment(
                    value: _AdhkarFilter.favorites,
                    label: Text('المفضلة'),
                  ),
                  ButtonSegment(
                    value: _AdhkarFilter.incomplete,
                    label: Text('غير مكتمل'),
                  ),
                ],
                selected: {_filter},
                showSelectedIcon: false,
                onSelectionChanged: (value) =>
                    setState(() => _filter = value.first),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (searching)
          ..._buildHits(results, emptyMessage: 'لا توجد نتائج مطابقة')
        else if (_filter == _AdhkarFilter.favorites)
          ..._buildHits(favorites, emptyMessage: 'لا توجد أذكار في المفضلة')
        else if (categories.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: Text(
                'أتممت جميع الأذكار غير المكتملة.',
                style: theme.textTheme.bodyMedium,
              ),
            ),
          )
        else ...[
          Text(
            'المجموعات',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          for (final category in categories) ...[
            _CategoryCard(
              category: category,
              progress: _progress,
              highlighted:
                  momentCategory != null && category.id == momentCategory.id,
              onTap: () => _openCategory(category),
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 8),
          Text(
            'أدوات',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _ToolCard(
                  icon: Icons.radio_button_checked,
                  title: 'المسبحة',
                  subtitle: 'تسبيح وعدّاد دائري',
                  onTap: _openTasbeeh,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ToolCard(
                  icon: Icons.notifications_active_outlined,
                  title: 'التذكيرات',
                  subtitle: 'صباحًا ومساءً',
                  onTap: _openReminders,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  List<Widget> _buildHits(
    List<_SearchHit> hits, {
    required String emptyMessage,
  }) {
    if (hits.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 40),
          child: Center(child: Text(emptyMessage)),
        ),
      ];
    }
    return [
      ...hits
          .take(80)
          .map(
            (hit) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GlassCard(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  leading: Icon(
                    hit.item == null
                        ? adhkarCategoryIcon(hit.category.icon)
                        : _favorites.contains(hit.item!.id)
                        ? Icons.bookmark
                        : Icons.article_outlined,
                  ),
                  title: Text(hit.category.title),
                  subtitle: hit.item == null
                      ? Text(
                          '${getArabicNumber(hit.category.items.length)} ذكرًا',
                        )
                      : AdhkarRichText(
                          text: hit.item!.text,
                          fontSize: 13,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                  trailing: hit.item == null
                      ? const Icon(Icons.chevron_left)
                      : IconButton(
                          tooltip: _favorites.contains(hit.item!.id)
                              ? 'إزالة من المفضلة'
                              : 'إضافة إلى المفضلة',
                          icon: Icon(
                            _favorites.contains(hit.item!.id)
                                ? Icons.bookmark
                                : Icons.bookmark_border,
                          ),
                          onPressed: () => _toggleFavorite(hit.item!),
                        ),
                  onTap: () {
                    final item = hit.item;
                    if (item == null) {
                      _openCategory(hit.category);
                    } else {
                      final index = hit.category.items.indexOf(item);
                      _openCategory(hit.category, index: index);
                    }
                  },
                ),
              ),
            ),
          ),
    ];
  }
}

class _SearchHit {
  const _SearchHit({required this.category, required this.item});

  final AdhkarCategory category;
  final AdhkarItem? item;
}

class _StreakCard extends StatelessWidget {
  const _StreakCard({
    required this.progress,
    required this.categories,
    required this.total,
    required this.done,
  });

  final AdhkarProgressService progress;
  final List<AdhkarCategory> categories;
  final int total;
  final int done;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final core = categories
        .where(
          (category) =>
              AdhkarProgressService.dailyCoreCategories.contains(category.id),
        )
        .toList(growable: false);
    final coreTotal = core.fold<int>(
      0,
      (sum, category) => sum + category.items.length,
    );
    final coreDone = core.fold<int>(
      0,
      (sum, category) => sum + progress.doneForCategory(category),
    );
    final ratio = coreTotal == 0 ? 0.0 : coreDone / coreTotal;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            theme.colorScheme.primaryContainer.withValues(alpha: 0.75),
            theme.colorScheme.tertiaryContainer.withValues(alpha: 0.45),
          ],
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 64,
            height: 64,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 64,
                  height: 64,
                  child: CircularProgressIndicator(
                    value: ratio,
                    strokeWidth: 6,
                    backgroundColor: theme.colorScheme.surface.withValues(
                      alpha: 0.35,
                    ),
                  ),
                ),
                Text(
                  getArabicNumber((ratio * 100).round()),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  progress.streak > 0
                      ? 'سلسلة الإنجاز: ${getArabicNumber(progress.streak)} يوم'
                      : 'ابدأ سلسلة الإنجاز',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'أذكار اليوم: ${getArabicNumber(done)} '
                  'من ${getArabicNumber(total)}',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 2),
                Text(
                  coreDone >= coreTotal && coreTotal > 0
                      ? 'أتممت ورد الصباح والمساء اليوم.'
                      : 'أكمل الصباح والمساء لتسجيل يوم جديد.',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MomentBanner extends StatelessWidget {
  const _MomentBanner({
    required this.moment,
    required this.category,
    required this.progress,
    required this.onTap,
  });

  final AdhkarMoment moment;
  final AdhkarCategory category;
  final AdhkarProgressService progress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final done = progress.doneForCategory(category);
    final complete = category.items.isNotEmpty && done == category.items.length;
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(moment.icon, color: theme.colorScheme.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      moment.label,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      complete
                          ? 'أتممت هذا الورد، تقبل الله.'
                          : '${moment.hint} • ${getArabicNumber(done)}/${getArabicNumber(category.items.length)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.tonal(
                onPressed: onTap,
                child: Text(complete ? 'مراجعة' : 'ابدأ'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.category,
    required this.progress,
    required this.highlighted,
    required this.onTap,
  });

  final AdhkarCategory category;
  final AdhkarProgressService progress;
  final bool highlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final done = progress.doneForCategory(category);
    final complete = category.items.isNotEmpty && done == category.items.length;
    return GlassCard(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: highlighted
              ? theme.colorScheme.primary.withValues(alpha: 0.55)
              : Colors.transparent,
          width: highlighted ? 1.4 : 0,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: complete
                    ? theme.colorScheme.primary
                    : theme.colorScheme.primaryContainer,
                child: Icon(
                  complete ? Icons.check : adhkarCategoryIcon(category.icon),
                  color: complete
                      ? theme.colorScheme.onPrimary
                      : theme.colorScheme.onPrimaryContainer,
                ),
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
                            category.title,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        if (highlighted) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'الآن',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onPrimary,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      category.description ??
                          '${getArabicNumber(category.items.length)} ذكرًا',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: progress.categoryProgress(category),
                        minHeight: 5,
                        backgroundColor:
                            theme.colorScheme.surfaceContainerHighest,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                children: [
                  Text(
                    '${getArabicNumber(done)}/${getArabicNumber(category.items.length)}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: complete
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Icon(Icons.chevron_left, size: 20),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToolCard extends StatelessWidget {
  const _ToolCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GlassCard(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(icon, color: theme.colorScheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
