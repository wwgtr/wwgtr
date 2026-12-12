import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:my_quran/app/models/study.dart';
import 'package:my_quran/app/services/adhkar_favorites_service.dart';
import 'package:my_quran/app/services/adhkar_progress_service.dart';
import 'package:my_quran/app/utils.dart';
import 'package:my_quran/app/pages/adhkar/adhkar_focus_page.dart';
import 'package:my_quran/app/pages/adhkar/adhkar_widgets.dart';
import 'package:my_quran/app/widgets/liquid_glass/liquid_glass.dart';

class AdhkarCategoryPage extends StatefulWidget {
  const AdhkarCategoryPage({
    required this.category,
    this.initialIndex,
    super.key,
  });

  final AdhkarCategory category;
  final int? initialIndex;

  @override
  State<AdhkarCategoryPage> createState() => _AdhkarCategoryPageState();
}

class _AdhkarCategoryPageState extends State<AdhkarCategoryPage> {
  final AdhkarProgressService _progress = AdhkarProgressService.instance;
  final AdhkarFavoritesService _favoritesService =
      AdhkarFavoritesService.instance;
  final Map<String, GlobalKey> _cardKeys = <String, GlobalKey>{};
  final ScrollController _scrollController = ScrollController();

  Set<String> _favorites = const <String>{};
  bool _hideCompleted = false;
  bool _ready = false;

  AdhkarCategory get _category => widget.category;

  @override
  void initState() {
    super.initState();
    unawaited(_init());
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    await _progress.ensureInitialized();
    final favorites = await _favoritesService.load();
    if (!mounted) return;
    setState(() {
      _favorites = favorites;
      _ready = true;
    });
    final index = widget.initialIndex;
    if (index != null && index > 0 && index < _category.items.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToItem(index));
    }
  }

  GlobalKey _keyFor(AdhkarItem item) =>
      _cardKeys.putIfAbsent(item.id, GlobalKey.new);

  void _scrollToItem(int index, {bool animate = true}) {
    if (index < 0 || index >= _category.items.length) return;
    final context = _keyFor(_category.items[index]).currentContext;
    if (context == null) return;
    Scrollable.ensureVisible(
      context,
      duration: animate ? const Duration(milliseconds: 350) : Duration.zero,
      curve: Curves.easeOutCubic,
      alignment: 0.08,
    );
  }

  int? _nextIncompleteIndex({int from = 0}) {
    for (var i = from; i < _category.items.length; i++) {
      if (!_progress.isComplete(_category.items[i])) return i;
    }
    return null;
  }

  Future<void> _increment(AdhkarItem item) async {
    final index = _category.items.indexOf(item);
    final wasComplete = _progress.isComplete(item);
    if (wasComplete) return;
    unawaited(HapticFeedback.selectionClick());
    final done = await _progress.increment(item);
    if (!mounted) return;
    if (done) {
      unawaited(HapticFeedback.mediumImpact());
      final next = _nextIncompleteIndex(from: index + 1);
      if (next != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _scrollToItem(next);
        });
      }
    }
  }

  Future<void> _toggleFavorite(AdhkarItem item) async {
    final favorites = await _favoritesService.toggle(item.id);
    if (!mounted) return;
    setState(() => _favorites = favorites);
  }

  Future<void> _showFontSheet() async {
    var value = _progress.fontSize;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Icon(Icons.format_size),
                  const SizedBox(width: 8),
                  Text(
                    'حجم خط الأذكار',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const Spacer(),
                  Text(getArabicNumber(value.round())),
                ],
              ),
              Slider(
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
              AdhkarRichText(
                text:
                    'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، '
                    'سُبْحَانَ اللَّهِ الْعَظِيمِ.',
                fontSize: value,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _resetCategory() async {
    final confirmed = await confirmAdhkarReset(
      context,
      title: 'تصفير ${_category.title}؟',
      message: 'سيتم تصفير عدّاد جميع الأذكار في هذه المجموعة لليوم الحالي.',
    );
    if (!confirmed) return;
    await _progress.resetCategory(_category);
  }

  Future<void> _openFocus() async {
    if (_category.items.isEmpty) return;
    final index = _nextIncompleteIndex() ?? 0;
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) =>
            AdhkarFocusPage(category: _category, initialIndex: index),
      ),
    );
    if (!mounted) return;
    final favorites = await _favoritesService.load();
    if (mounted) setState(() => _favorites = favorites);
  }

  Future<void> _openReminders() async {
    final result = await showAdhkarRemindersSheet(context);
    if (result == null || !mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('تم حفظ تذكيرات الأذكار')));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (!_ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return AnimatedBuilder(
      animation: _progress,
      builder: (context, _) {
        final items = _hideCompleted
            ? _category.items
                  .where((item) => !_progress.isComplete(item))
                  .toList()
            : _category.items;
        final next = _nextIncompleteIndex();
        final highlightedId = next == null ? null : _category.items[next].id;

        return Scaffold(
          appBar: GlassAppBar(
            title: Text(_category.title),
            actions: [
              IconButton(
                tooltip: 'وضع التركيز',
                onPressed: _openFocus,
                icon: const Icon(Icons.fullscreen),
              ),
              IconButton(
                tooltip: 'حجم الخط',
                onPressed: _showFontSheet,
                icon: const Icon(Icons.format_size),
              ),
              PopupMenuButton<String>(
                tooltip: 'المزيد',
                onSelected: (value) {
                  switch (value) {
                    case 'reminders':
                      unawaited(_openReminders());
                    case 'hide':
                      setState(() => _hideCompleted = !_hideCompleted);
                    case 'reset':
                      unawaited(_resetCategory());
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'reminders',
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.notifications_active_outlined),
                      title: Text('تذكيرات الأذكار'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'hide',
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        _hideCompleted
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      title: Text(
                        _hideCompleted ? 'إظهار المكتمل' : 'إخفاء المكتمل',
                      ),
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'reset',
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.restart_alt),
                      title: Text('تصفير المجموعة'),
                    ),
                  ),
                ],
              ),
            ],
          ),
          floatingActionButton: _category.items.isEmpty
              ? null
              : FloatingActionButton.extended(
                  onPressed: _openFocus,
                  icon: const Icon(Icons.fullscreen),
                  label: const Text('تركيز'),
                ),
          body: Column(
            children: [
              AdhkarProgressHeader(
                category: _category,
                progress: _progress,
                onReset: _resetCategory,
              ),
              if (_category.description != null &&
                  _category.description!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      _category.description!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              if (_hideCompleted)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                  child: Row(
                    children: [
                      Icon(
                        Icons.visibility_off_outlined,
                        size: 16,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'المكتمل مخفي',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () => setState(() => _hideCompleted = false),
                        child: const Text('إظهار'),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: items.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.check_circle_outline,
                                size: 56,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'أتممت جميع أذكار هذه المجموعة',
                                style: theme.textTheme.titleMedium,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton(
                                onPressed: () =>
                                    setState(() => _hideCompleted = false),
                                child: const Text('إظهار المكتمل'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView(
                        controller: _scrollController,
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                        children: [
                          for (
                            var index = 0;
                            index < items.length;
                            index++
                          ) ...[
                            if (index > 0) const SizedBox(height: 12),
                            DhikrCard(
                              cardKey: _keyFor(items[index]),
                              item: items[index],
                              count: _progress.countFor(items[index]),
                              fontSize: _progress.fontSize,
                              favorite: _favorites.contains(items[index].id),
                              highlighted: items[index].id == highlightedId,
                              onTap: () => _increment(items[index]),
                              onUndo: () => _progress.decrement(items[index]),
                              onToggleFavorite: () =>
                                  _toggleFavorite(items[index]),
                              onShare: () => showAdhkarShareSheet(
                                context,
                                item: items[index],
                                categoryTitle: _category.title,
                              ),
                            ),
                          ],
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
