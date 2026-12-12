import 'dart:async';

import 'package:flutter/material.dart';

import 'package:my_quran/app/models/study.dart';
import 'package:my_quran/app/pages/adhkar/adhkar_category_page.dart';
import 'package:my_quran/app/pages/adhkar/adhkar_context.dart';
import 'package:my_quran/app/services/adhkar_progress_service.dart';
import 'package:my_quran/app/services/adhkar_service.dart';
import 'package:my_quran/app/utils.dart';

class AdhkarTodayCard extends StatefulWidget {
  const AdhkarTodayCard({required this.moment, super.key});

  final AdhkarMoment moment;

  @override
  State<AdhkarTodayCard> createState() => _AdhkarTodayCardState();
}

class _AdhkarTodayCardState extends State<AdhkarTodayCard> {
  final AdhkarProgressService _progress = AdhkarProgressService.instance;
  AdhkarCategory? _category;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final categories = await AdhkarService.instance.categories();
    await _progress.ensureInitialized();
    await _progress.syncToday(categories);
    if (!mounted) return;
    AdhkarCategory? selected;
    for (final category in categories) {
      if (category.id == widget.moment.categoryId) {
        selected = category;
        break;
      }
    }
    setState(() {
      _category = selected;
      _loading = false;
    });
  }

  Future<void> _open(AdhkarCategory category) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => AdhkarCategoryPage(category: category),
      ),
    );
    if (!mounted) return;
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final category = _category;
    if (_loading || category == null) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: _progress,
      builder: (context, _) {
        final done = _progress.doneForCategory(category);
        final total = category.items.length;
        final complete = total > 0 && done == total;
        return Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: () => _open(category),
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [
                    theme.colorScheme.tertiaryContainer.withValues(alpha: 0.8),
                    theme.colorScheme.primaryContainer.withValues(alpha: 0.5),
                  ],
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface.withValues(
                          alpha: 0.55,
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        complete ? Icons.check : widget.moment.icon,
                        color: complete
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onTertiaryContainer,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                widget.moment.label,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (_progress.streak > 0) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.surface.withValues(
                                      alpha: 0.55,
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '${getArabicNumber(_progress.streak)} يوم',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            complete
                                ? 'أتممت هذا الورد اليوم، تقبل الله.'
                                : '${widget.moment.hint} • '
                                      '${getArabicNumber(done)} من '
                                      '${getArabicNumber(total)}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: total == 0 ? 0 : done / total,
                              minHeight: 5,
                              backgroundColor: theme.colorScheme.surface
                                  .withValues(alpha: 0.45),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.chevron_left,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
