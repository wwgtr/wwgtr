import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:my_quran/app/models/study.dart';
import 'package:my_quran/app/services/adhkar_favorites_service.dart';
import 'package:my_quran/app/services/adhkar_progress_service.dart';
import 'package:my_quran/app/utils.dart';
import 'package:my_quran/app/pages/adhkar/adhkar_widgets.dart';
import 'package:my_quran/app/widgets/liquid_glass/liquid_glass.dart';

class AdhkarFocusPage extends StatefulWidget {
  const AdhkarFocusPage({
    required this.category,
    this.initialIndex = 0,
    super.key,
  });

  final AdhkarCategory category;
  final int initialIndex;

  @override
  State<AdhkarFocusPage> createState() => _AdhkarFocusPageState();
}

class _AdhkarFocusPageState extends State<AdhkarFocusPage> {
  final AdhkarProgressService _progress = AdhkarProgressService.instance;
  final AdhkarFavoritesService _favoritesService =
      AdhkarFavoritesService.instance;

  late final PageController _controller;
  late int _index;
  Set<String> _favorites = const <String>{};
  bool _advancing = false;

  List<AdhkarItem> get _items => widget.category.items;

  @override
  void initState() {
    super.initState();
    final lastIndex = _items.isEmpty ? 0 : _items.length - 1;
    _index = _items.isEmpty ? 0 : widget.initialIndex.clamp(0, lastIndex);
    _controller = PageController(initialPage: _index);
    unawaited(_loadFavorites());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadFavorites() async {
    final favorites = await _favoritesService.load();
    if (mounted) setState(() => _favorites = favorites);
  }

  AdhkarItem? get _current => _items.isEmpty ? null : _items[_index];

  Future<void> _increment() async {
    final item = _current;
    if (item == null || _progress.isComplete(item)) return;
    unawaited(HapticFeedback.selectionClick());
    final done = await _progress.increment(item);
    if (!mounted) return;
    if (!done) return;
    unawaited(HapticFeedback.mediumImpact());
    if (_index >= _items.length - 1) {
      final allDone = _items.every(_progress.isComplete);
      if (allDone) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('أتممت أذكار هذه المجموعة، تقبل الله.')),
        );
      }
      return;
    }
    if (_advancing) return;
    _advancing = true;
    await Future<void>.delayed(const Duration(milliseconds: 550));
    if (!mounted) return;
    _advancing = false;
    await _controller.nextPage(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _toggleFavorite() async {
    final item = _current;
    if (item == null) return;
    final favorites = await _favoritesService.toggle(item.id);
    if (!mounted) return;
    setState(() => _favorites = favorites);
  }

  void _goTo(int index) {
    if (index < 0 || index >= _items.length) return;
    _controller.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (_items.isEmpty) {
      return Scaffold(
        appBar: GlassAppBar(title: Text(widget.category.title)),
        body: const Center(child: Text('لا توجد أذكار في هذه المجموعة.')),
      );
    }
    return AnimatedBuilder(
      animation: _progress,
      builder: (context, _) {
        final item = _current!;
        final count = _progress.countFor(item);
        final done = count >= item.effectiveRepeat;
        return Scaffold(
          appBar: GlassAppBar(
            title: Text(
              '${getArabicNumber(_index + 1)} / ${getArabicNumber(_items.length)}',
              style: theme.textTheme.titleSmall,
            ),
            centerTitle: true,
            actions: [
              IconButton(
                tooltip: 'مفضلة',
                onPressed: _toggleFavorite,
                icon: Icon(
                  _favorites.contains(item.id)
                      ? Icons.bookmark
                      : Icons.bookmark_border,
                ),
              ),
              IconButton(
                tooltip: 'مشاركة',
                onPressed: () => showAdhkarShareSheet(
                  context,
                  item: item,
                  categoryTitle: widget.category.title,
                ),
                icon: const Icon(Icons.share_outlined),
              ),
            ],
          ),
          body: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  theme.colorScheme.primaryContainer.withValues(alpha: 0.22),
                  theme.colorScheme.surface,
                ],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      minHeight: 5,
                      value: (_index + 1) / _items.length,
                    ),
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _controller,
                      itemCount: _items.length,
                      onPageChanged: (value) => setState(() => _index = value),
                      itemBuilder: (context, index) {
                        final pageItem = _items[index];
                        return _FocusContent(
                          item: pageItem,
                          count: _progress.countFor(pageItem),
                          onTap: index == _index
                              ? _increment
                              : () => _goTo(index),
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      children: [
                        FilledButton(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(220, 58),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                            backgroundColor: done
                                ? theme.colorScheme.secondaryContainer
                                : null,
                            foregroundColor: done
                                ? theme.colorScheme.onSecondaryContainer
                                : null,
                          ),
                          onPressed: done ? null : _increment,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                done
                                    ? Icons.check_circle
                                    : Icons.touch_app_outlined,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                done
                                    ? 'تم'
                                    : 'اضغط للتسبيح  ${getArabicNumber(count)} / ${getArabicNumber(item.effectiveRepeat)}',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            IconButton.filledTonal(
                              tooltip: 'السابق',
                              onPressed: _index == 0
                                  ? null
                                  : () => _goTo(_index - 1),
                              icon: const Icon(Icons.arrow_forward),
                            ),
                            Expanded(
                              child: Center(
                                child: Text(
                                  widget.category.title,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                            IconButton.filledTonal(
                              tooltip: 'التالي',
                              onPressed: _index >= _items.length - 1
                                  ? null
                                  : () => _goTo(_index + 1),
                              icon: const Icon(Icons.arrow_back),
                            ),
                          ],
                        ),
                      ],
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

class _FocusContent extends StatelessWidget {
  const _FocusContent({
    required this.item,
    required this.count,
    required this.onTap,
  });

  final AdhkarItem item;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasSource =
        item.sourceLine.isNotEmpty ||
        (item.virtue != null && item.virtue!.isNotEmpty);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: Column(
          children: [
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: theme.colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(30),
              ),
              child: Text(
                'التكرار ${getArabicNumber(item.effectiveRepeat)}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSecondaryContainer,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 28),
            AdhkarRichText(
              text: item.text,
              fontSize: 26,
              textAlign: TextAlign.center,
            ),
            if (hasSource) ...[
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (item.sourceLine.isNotEmpty)
                      Text(
                        item.sourceLine,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    if (item.virtue != null && item.virtue!.isNotEmpty) ...[
                      if (item.sourceLine.isNotEmpty) const SizedBox(height: 8),
                      Text(
                        item.virtue!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          height: 1.6,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            Text(
              count == 0 ? 'اضغط على النص أو الزر للتسبيح' : 'واصل الذكر',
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
