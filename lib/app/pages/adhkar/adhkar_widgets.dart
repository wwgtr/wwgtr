import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import 'package:my_quran/app/models.dart';
import 'package:my_quran/app/models/study.dart';
import 'package:my_quran/app/services/adhkar_progress_service.dart';
import 'package:my_quran/app/services/image_export_service.dart';
import 'package:my_quran/app/services/notification_service.dart';
import 'package:my_quran/app/utils.dart';

class AdhkarRichText extends StatelessWidget {
  const AdhkarRichText({
    required this.text,
    this.fontSize = 18,
    this.textAlign = TextAlign.start,
    this.maxLines,
    this.overflow = TextOverflow.clip,
    super.key,
  });

  final String text;
  final double fontSize;
  final TextAlign textAlign;
  final int? maxLines;
  final TextOverflow overflow;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = theme.textTheme.bodyLarge?.copyWith(
      fontSize: fontSize,
      height: 1.9,
      fontWeight: FontWeight.w500,
    );
    final verse = base?.copyWith(
      fontFamily: FontFamily.rustam.name,
      fontSize: fontSize + 1.5,
      height: 2.1,
      fontWeight: FontWeight.w600,
    );

    final spans = <TextSpan>[];
    var index = 0;
    while (index < text.length) {
      final start = text.indexOf('\uFD3F', index);
      if (start < 0) {
        spans.add(TextSpan(text: text.substring(index), style: base));
        break;
      }
      if (start > index) {
        spans.add(TextSpan(text: text.substring(index, start), style: base));
      }
      final end = text.indexOf('\uFD3E', start + 1);
      if (end < 0) {
        spans.add(TextSpan(text: text.substring(start + 1), style: verse));
        break;
      }
      spans.add(TextSpan(text: text.substring(start + 1, end), style: verse));
      index = end + 1;
    }

    return Text.rich(
      TextSpan(style: base, children: spans),
      textAlign: textAlign,
      textDirection: TextDirection.rtl,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}

class DhikrCounterRing extends StatelessWidget {
  const DhikrCounterRing({
    required this.count,
    required this.total,
    this.size = 52,
    super.key,
  });

  final int count;
  final int total;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final done = count >= total;
    final value = total <= 0 ? 0.0 : (count / total).clamp(0.0, 1.0);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: value,
              strokeWidth: 3,
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
              color: done
                  ? theme.colorScheme.primary
                  : theme.colorScheme.tertiary,
            ),
          ),
          Icon(
            done ? Icons.check_rounded : null,
            size: size * 0.42,
            color: theme.colorScheme.primary,
          ),
          if (!done)
            Text(
              getArabicNumber(count.clamp(0, 999)),
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
        ],
      ),
    );
  }
}

class DhikrCard extends StatefulWidget {
  const DhikrCard({
    required this.item,
    required this.count,
    required this.fontSize,
    required this.favorite,
    required this.onTap,
    required this.onUndo,
    required this.onToggleFavorite,
    required this.onShare,
    this.highlighted = false,
    this.cardKey,
    super.key,
  });

  final AdhkarItem item;
  final int count;
  final double fontSize;
  final bool favorite;
  final bool highlighted;
  final VoidCallback onTap;
  final VoidCallback onUndo;
  final VoidCallback onToggleFavorite;
  final VoidCallback onShare;
  final GlobalKey? cardKey;

  @override
  State<DhikrCard> createState() => _DhikrCardState();
}

class _DhikrCardState extends State<DhikrCard> {
  bool _showSource = false;

  bool get _done => widget.count >= widget.item.effectiveRepeat;

  Future<void> _copy() async {
    final buffer = StringBuffer(widget.item.text.trim());
    if (widget.item.sourceLine.isNotEmpty) {
      buffer
        ..write('\n\n')
        ..write(widget.item.sourceLine);
    }
    await Clipboard.setData(ClipboardData(text: buffer.toString()));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('تم نسخ الذكر')));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final item = widget.item;
    final hasSource =
        item.sourceLine.isNotEmpty ||
        (item.virtue != null && item.virtue!.isNotEmpty);
    final highlight = widget.highlighted && !_done;

    final card = AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      decoration: BoxDecoration(
        color: _done
            ? theme.colorScheme.primaryContainer.withValues(alpha: 0.35)
            : theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _done
              ? theme.colorScheme.primary.withValues(alpha: 0.45)
              : highlight
              ? theme.colorScheme.tertiary.withValues(alpha: 0.55)
              : theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
          width: highlight ? 1.6 : 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: widget.onTap,
          onLongPress: widget.onShare,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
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
                    const Spacer(),
                    IconButton(
                      tooltip: widget.favorite
                          ? 'إزالة من المفضلة'
                          : 'إضافة إلى المفضلة',
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        widget.favorite
                            ? Icons.bookmark
                            : Icons.bookmark_border,
                        color: widget.favorite
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                      onPressed: widget.onToggleFavorite,
                    ),
                    PopupMenuButton<String>(
                      tooltip: 'المزيد',
                      icon: const Icon(Icons.more_vert),
                      onSelected: (value) {
                        switch (value) {
                          case 'copy':
                            unawaited(_copy());
                          case 'share':
                            widget.onShare();
                          case 'undo':
                            widget.onUndo();
                          case 'source':
                            setState(() => _showSource = true);
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                          value: 'copy',
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(Icons.copy_all_outlined),
                            title: Text('نسخ النص'),
                          ),
                        ),
                        PopupMenuItem(
                          value: 'share',
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(Icons.share_outlined),
                            title: Text('مشاركة'),
                          ),
                        ),
                        PopupMenuItem(
                          value: 'source',
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(Icons.menu_book_outlined),
                            title: Text('المصدر والفضل'),
                          ),
                        ),
                        PopupMenuItem(
                          value: 'undo',
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(Icons.undo_rounded),
                            title: Text('تراجع خطوة'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 250),
                  opacity: _done ? 0.72 : 1,
                  child: AdhkarRichText(
                    text: item.text,
                    fontSize: widget.fontSize,
                  ),
                ),
                if (hasSource) ...[
                  const SizedBox(height: 4),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                      ),
                      onPressed: () =>
                          setState(() => _showSource = !_showSource),
                      icon: Icon(
                        _showSource ? Icons.expand_less : Icons.expand_more,
                        size: 18,
                      ),
                      label: Text(
                        _showSource ? 'إخفاء المصدر' : 'المصدر والفضل',
                      ),
                    ),
                  ),
                  AnimatedCrossFade(
                    duration: const Duration(milliseconds: 200),
                    crossFadeState: _showSource
                        ? CrossFadeState.showSecond
                        : CrossFadeState.showFirst,
                    firstChild: const SizedBox.shrink(),
                    secondChild: Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest
                            .withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(14),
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
                          if (item.virtue != null &&
                              item.virtue!.isNotEmpty) ...[
                            if (item.sourceLine.isNotEmpty)
                              const SizedBox(height: 6),
                            Text(
                              item.virtue!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                height: 1.6,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          minHeight: 6,
                          value: (widget.count / item.effectiveRepeat).clamp(
                            0.0,
                            1.0,
                          ),
                          backgroundColor:
                              theme.colorScheme.surfaceContainerHighest,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '${getArabicNumber(widget.count.clamp(0, 9999))} / ${getArabicNumber(item.effectiveRepeat)}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: _done
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 10),
                    if (_done)
                      Icon(
                        Icons.check_circle,
                        color: theme.colorScheme.primary,
                        size: 24,
                      )
                    else
                      DhikrCounterRing(
                        count: widget.count,
                        total: item.effectiveRepeat,
                        size: 40,
                      ),
                  ],
                ),
                if (widget.count > 0) ...[
                  const SizedBox(height: 2),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton.icon(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, 32),
                      ),
                      onPressed: widget.onUndo,
                      icon: const Icon(Icons.undo_rounded, size: 16),
                      label: const Text('تراجع'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    return KeyedSubtree(key: widget.cardKey, child: card);
  }
}

Future<void> showAdhkarShareSheet(
  BuildContext context, {
  required AdhkarItem item,
  required String categoryTitle,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => AdhkarShareSheet(item: item, categoryTitle: categoryTitle),
  );
}

class AdhkarShareSheet extends StatefulWidget {
  const AdhkarShareSheet({
    required this.item,
    required this.categoryTitle,
    super.key,
  });

  final AdhkarItem item;
  final String categoryTitle;

  @override
  State<AdhkarShareSheet> createState() => _AdhkarShareSheetState();
}

class _AdhkarShareSheetState extends State<AdhkarShareSheet> {
  final GlobalKey _boundaryKey = GlobalKey();
  bool _busy = false;

  String get _shareText {
    final buffer = StringBuffer(widget.item.text.trim());
    if (widget.item.sourceLine.isNotEmpty) {
      buffer
        ..write('\n\n')
        ..write(widget.item.sourceLine);
    }
    buffer
      ..write('\n\n')
      ..write('— من تطبيق «قرآني»');
    return buffer.toString();
  }

  Future<void> _shareImage() async {
    setState(() => _busy = true);
    final bytes = await const ImageExportService().capture(_boundaryKey);
    if (!mounted) return;
    setState(() => _busy = false);
    if (bytes == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('تعذر إنشاء الصورة')));
      return;
    }
    await const ImageExportService().share(
      bytes,
      fileName: 'dhikr.png',
      format: ExportImageFormat.png,
      text: _shareText,
    );
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _shareText));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('تم نسخ الذكر')));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'مشاركة الذكر',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'إغلاق',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            Flexible(
              child: SingleChildScrollView(
                child: RepaintBoundary(
                  key: _boundaryKey,
                  child: Container(
                    width: 360,
                    padding: const EdgeInsets.fromLTRB(24, 22, 24, 20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: [
                          theme.colorScheme.primaryContainer,
                          theme.colorScheme.surfaceContainerLow,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Directionality(
                      textDirection: TextDirection.rtl,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.auto_awesome,
                                size: 18,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                widget.categoryTitle,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                'قرآني',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          AdhkarRichText(text: widget.item.text),
                          if (widget.item.sourceLine.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            Text(
                              widget.item.sourceLine,
                              textAlign: TextAlign.start,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              Expanded(
                                child: Divider(
                                  color: theme.colorScheme.outlineVariant,
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                child: Text(
                                  '﷽',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Divider(
                                  color: theme.colorScheme.outlineVariant,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _busy ? null : _shareImage,
                    icon: _busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.image_outlined),
                    label: const Text('مشاركة صورة'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        SharePlus.instance.share(ShareParams(text: _shareText)),
                    icon: const Icon(Icons.share_outlined),
                    label: const Text('نص'),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: 'نسخ',
                  onPressed: _copy,
                  icon: const Icon(Icons.copy_all_outlined),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Future<AdhkarReminderSettings?> showAdhkarRemindersSheet(BuildContext context) {
  return showModalBottomSheet<AdhkarReminderSettings>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const AdhkarRemindersSheet(),
  );
}

class AdhkarRemindersSheet extends StatefulWidget {
  const AdhkarRemindersSheet({super.key});

  @override
  State<AdhkarRemindersSheet> createState() => _AdhkarRemindersSheetState();
}

class _AdhkarRemindersSheetState extends State<AdhkarRemindersSheet> {
  AdhkarReminderSettings? _settings;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final settings = await NotificationService().adhkarReminderSettings();
    if (mounted) setState(() => _settings = settings);
  }

  Future<void> _pickTime({required bool morning}) async {
    final settings = _settings;
    if (settings == null) return;
    final initial = TimeOfDay(
      hour: morning ? settings.morningHour : settings.eveningHour,
      minute: morning ? settings.morningMinute : settings.eveningMinute,
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null) return;
    setState(() {
      _settings = morning
          ? settings.copyWith(
              morningHour: picked.hour,
              morningMinute: picked.minute,
            )
          : settings.copyWith(
              eveningHour: picked.hour,
              eveningMinute: picked.minute,
            );
    });
  }

  Future<void> _save() async {
    final settings = _settings;
    if (settings == null) return;
    setState(() => _saving = true);
    if (settings.morningEnabled || settings.eveningEnabled) {
      await NotificationService().requestPermissions();
    }
    await NotificationService().saveAdhkarReminderSettings(settings);
    if (!mounted) return;
    setState(() => _saving = false);
    Navigator.pop(context, settings);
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
                height: 220,
                child: Center(child: CircularProgressIndicator()),
              )
            : SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'تذكير الأذكار',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'تذكير محلي يعمل دون إنترنت. تظهر بطاقة أذكار بعد '
                      'الصلاة تلقائيًا في الرئيسية.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: const Icon(Icons.wb_twilight),
                      value: settings.morningEnabled,
                      onChanged: (value) => setState(
                        () => _settings = settings.copyWith(
                          morningEnabled: value,
                        ),
                      ),
                      title: const Text('تذكير أذكار الصباح'),
                      subtitle: Text(
                        _format(settings.morningHour, settings.morningMinute),
                      ),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const SizedBox(width: 24),
                      title: const Text('وقت التذكير'),
                      trailing: TextButton(
                        onPressed: settings.morningEnabled
                            ? () => _pickTime(morning: true)
                            : null,
                        child: const Text('تغيير'),
                      ),
                    ),
                    const Divider(),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: const Icon(Icons.nightlight_outlined),
                      value: settings.eveningEnabled,
                      onChanged: (value) => setState(
                        () => _settings = settings.copyWith(
                          eveningEnabled: value,
                        ),
                      ),
                      title: const Text('تذكير أذكار المساء'),
                      subtitle: Text(
                        _format(settings.eveningHour, settings.eveningMinute),
                      ),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const SizedBox(width: 24),
                      title: const Text('وقت التذكير'),
                      trailing: TextButton(
                        onPressed: settings.eveningEnabled
                            ? () => _pickTime(morning: false)
                            : null,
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
                      label: const Text('حفظ التذكيرات'),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

Future<bool> confirmAdhkarReset(
  BuildContext context, {
  required String title,
  String? message,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message ?? 'سيتم تصفير العدّاد لهذا اليوم.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('تصفير'),
        ),
      ],
    ),
  );
  return result ?? false;
}

class AdhkarProgressHeader extends StatelessWidget {
  const AdhkarProgressHeader({
    required this.category,
    required this.progress,
    required this.onReset,
    super.key,
  });

  final AdhkarCategory category;
  final AdhkarProgressService progress;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final done = progress.doneForCategory(category);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          DhikrCounterRing(count: done, total: category.items.length, size: 46),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${getArabicNumber(done)} من '
                  '${getArabicNumber(category.items.length)}',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  done == category.items.length
                      ? 'أتممت أذكار هذه المجموعة، تقبل الله.'
                      : 'أكمل أذكار اليوم',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'تصفير المجموعة',
            onPressed: onReset,
            icon: const Icon(Icons.restart_alt),
          ),
        ],
      ),
    );
  }
}
