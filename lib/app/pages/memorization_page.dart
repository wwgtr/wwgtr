import 'dart:async';

import 'package:flutter/material.dart';
import 'package:my_quran/app/models/memorization.dart';
import 'package:my_quran/app/services/memorization_service.dart';
import 'package:my_quran/app/services/recitation_player_service.dart';
import 'package:my_quran/app/utils.dart';
import 'package:my_quran/app/widgets/reciter_picker_sheet.dart';
import 'package:my_quran/quran/quran.dart';
import 'package:my_quran/app/widgets/liquid_glass/liquid_glass.dart';

enum _MemMode {
  hideWords('إخفاء الكلمات'),
  test('اختبار الحفظ'),
  listen('استماع');

  const _MemMode(this.label);
  final String label;
}

/// A focused memorization (hifz) workspace for a chosen verse range.
class MemorizationPage extends StatefulWidget {
  const MemorizationPage({
    this.initialSurah = 1,
    this.initialVerse = 1,
    super.key,
  });

  final int initialSurah;
  final int initialVerse;

  @override
  State<MemorizationPage> createState() => _MemorizationPageState();
}

class _MemorizationPageState extends State<MemorizationPage> {
  final MemorizationService _service = MemorizationService.instance;
  final RecitationPlayerService _recitation = RecitationPlayerService.instance;

  late int _surah = widget.initialSurah.clamp(1, Quran.totalSurahCount);
  late int _start = widget.initialVerse.clamp(1, _verseCount);
  late int _end = (_start + 2).clamp(_start, _verseCount);
  late int _current = _start;

  _MemMode _mode = _MemMode.hideWords;
  int _revealedWords = 0;

  int get _verseCount => Quran.instance.getVerseCount(_surah);

  List<String> get _words => Quran.instance
      .getVerse(_surah, _current)
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .toList();

  @override
  void initState() {
    super.initState();
    _resetReveal();
    _service.addListener(_onChanged);
    _recitation.currentVerse.addListener(_onRecitationVerse);
    unawaited(_service.init());
    unawaited(_recitation.init());
  }

  @override
  void dispose() {
    _service.removeListener(_onChanged);
    _recitation.currentVerse.removeListener(_onRecitationVerse);
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  void _onRecitationVerse() {
    final value = _recitation.currentVerse.value;
    if (value == null || value.surah != _surah || !mounted) return;
    if (value.verse < _start || value.verse > _end) return;
    if (value.verse == _current) return;
    setState(() {
      _current = value.verse;
      _resetReveal();
    });
  }

  void _resetReveal() {
    _revealedWords = switch (_mode) {
      _MemMode.hideWords => 0,
      _MemMode.test => 0,
      _MemMode.listen => _words.length,
    };
  }

  void _setMode(_MemMode mode) {
    setState(() {
      _mode = mode;
      _resetReveal();
    });
    if (mode == _MemMode.listen) {
      unawaited(_recitation.playFrom(_surah, _current));
    }
  }

  void _go(int delta) {
    final next = _current + delta;
    if (next < _start || next > _end) return;
    setState(() {
      _current = next;
      _resetReveal();
    });
    if (_recitation.isActive) {
      unawaited(_recitation.playFrom(_surah, _current));
    }
  }

  void _togglePlay() {
    if (_recitation.isActive) {
      unawaited(_recitation.stop());
    } else {
      unawaited(_recitation.playFrom(_surah, _current));
    }
    setState(() {});
  }

  Future<void> _saveRange() async {
    await _service.addRange(surah: _surah, start: _start, end: _end);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'تم حفظ النطاق: ${Quran.instance.getSurahNameArabic(_surah)} '
          '(${getArabicNumber(_start)}-${getArabicNumber(_end)})',
        ),
      ),
    );
  }

  Future<void> _editRange() async {
    final result = await showDialog<_RangeSelection>(
      context: context,
      builder: (_) => _RangeDialog(surah: _surah, start: _start, end: _end),
    );
    if (result == null) return;
    setState(() {
      _surah = result.surah;
      _start = result.start;
      _end = result.end;
      _current = result.start;
      _resetReveal();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final words = _words;
    final memorized = _service.isRangeCovered(_surah, _start, _end);

    return Scaffold(
      appBar: GlassAppBar(
        title: const Text('وضع الحفظ'),
        actions: [
          IconButton(
            tooltip: 'القارئ والإعدادات',
            onPressed: () => showReciterSheet(context, service: _recitation),
            icon: const Icon(Icons.record_voice_over_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          GlassCard(
            child: ListTile(
              onTap: _editRange,
              leading: const Icon(Icons.tune),
              title: Text('سورة ${Quran.instance.getSurahNameArabic(_surah)}'),
              subtitle: Text(
                'الآيات ${getArabicNumber(_start)} - ${getArabicNumber(_end)} '
                '(${getArabicNumber(_end - _start + 1)} آية)',
              ),
              trailing: const Icon(Icons.edit_outlined),
            ),
          ),
          const SizedBox(height: 12),
          SegmentedButton<_MemMode>(
            segments: [
              for (final mode in _MemMode.values)
                ButtonSegment(value: mode, label: Text(mode.label)),
            ],
            selected: {_mode},
            onSelectionChanged: (selection) => _setMode(selection.first),
          ),
          const SizedBox(height: 16),
          GlassCard(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  Row(
                    children: [
                      Text(
                        'الآية ${getArabicNumber(_current)}',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const Spacer(),
                      if (memorized)
                        const Chip(
                          avatar: Icon(Icons.check_circle, size: 16),
                          label: Text('محفوظة'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  RichText(
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    text: TextSpan(
                      style: theme.textTheme.headlineSmall?.copyWith(
                        height: 2,
                        fontWeight: FontWeight.w500,
                      ),
                      children: [
                        for (var i = 0; i < words.length; i++) ...[
                          TextSpan(
                            text: i < _revealedWords ? words[i] : '▭',
                            style: i < _revealedWords
                                ? null
                                : TextStyle(color: theme.colorScheme.outline),
                          ),
                          const TextSpan(text: ' '),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _current > _start ? () => _go(-1) : null,
                  icon: const Icon(Icons.skip_previous),
                  label: const Text('السابق'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _recitation.isActive
                      ? _togglePlay
                      : () => unawaited(_recitation.playFrom(_surah, _current)),
                  icon: Icon(
                    _recitation.isActive && _recitation.isPlaying
                        ? Icons.pause
                        : Icons.play_arrow,
                  ),
                  label: const Text('تلاوة'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _current < _end ? () => _go(1) : null,
                  icon: const Icon(Icons.skip_next),
                  label: const Text('التالي'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _revealedWords > 0
                      ? () => setState(() => _revealedWords--)
                      : null,
                  icon: const Icon(Icons.visibility_off_outlined),
                  label: const Text('إخفاء كلمة'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: _revealedWords < words.length
                      ? () => setState(() => _revealedWords++)
                      : null,
                  icon: const Icon(Icons.visibility_outlined),
                  label: const Text('إظهار كلمة'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _saveRange,
            icon: const Icon(Icons.bookmark_add_outlined),
            label: const Text('حفظ النطاق في المحفوظات'),
          ),
          if (_service.ranges.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(
              'النطاقات المحفوظة',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            for (final range in _service.ranges.reversed)
              _SavedRangeTile(
                range: range,
                onTap: () => setState(() {
                  _surah = range.surah;
                  _start = range.start;
                  _end = range.end;
                  _current = range.start;
                  _resetReveal();
                }),
                onDelete: () => _service.removeRange(range.id),
              ),
          ],
        ],
      ),
    );
  }
}

class _SavedRangeTile extends StatelessWidget {
  const _SavedRangeTile({
    required this.range,
    required this.onTap,
    required this.onDelete,
  });

  final MemorizedRange range;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: onTap,
        leading: const Icon(Icons.menu_book_outlined),
        title: Text(Quran.instance.getSurahNameArabic(range.surah)),
        subtitle: Text(
          '${getArabicNumber(range.start)} - ${getArabicNumber(range.end)} '
          '(${getArabicNumber(range.verseCount)} آية)',
        ),
        trailing: IconButton(
          tooltip: 'حذف',
          onPressed: onDelete,
          icon: const Icon(Icons.delete_outline),
        ),
      ),
    );
  }
}

class _RangeSelection {
  const _RangeSelection({
    required this.surah,
    required this.start,
    required this.end,
  });

  final int surah;
  final int start;
  final int end;
}

class _RangeDialog extends StatefulWidget {
  const _RangeDialog({
    required this.surah,
    required this.start,
    required this.end,
  });

  final int surah;
  final int start;
  final int end;

  @override
  State<_RangeDialog> createState() => _RangeDialogState();
}

class _RangeDialogState extends State<_RangeDialog> {
  late int _surah = widget.surah;
  late int _start = widget.start;
  late int _end = widget.end;

  int get _verseCount => Quran.instance.getVerseCount(_surah);

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        title: const Text('تحديد النطاق'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<int>(
              key: const ValueKey('surah'),
              initialValue: _surah,
              decoration: const InputDecoration(labelText: 'السورة'),
              items: [
                for (var s = 1; s <= Quran.totalSurahCount; s++)
                  DropdownMenuItem(
                    value: s,
                    child: Text(
                      '${getArabicNumber(s)}. '
                      '${Quran.instance.getSurahNameArabic(s)}',
                    ),
                  ),
              ],
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  _surah = value;
                  _start = 1;
                  _end = 1;
                });
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    key: ValueKey('start-$_surah'),
                    initialValue: _start,
                    decoration: const InputDecoration(labelText: 'من'),
                    items: [
                      for (var v = 1; v <= _verseCount; v++)
                        DropdownMenuItem(
                          value: v,
                          child: Text(getArabicNumber(v)),
                        ),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() {
                        _start = value;
                        if (_end < _start) _end = _start;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    key: ValueKey('end-$_surah-$_start'),
                    initialValue: _end.clamp(_start, _verseCount),
                    decoration: const InputDecoration(labelText: 'إلى'),
                    items: [
                      for (var v = _start; v <= _verseCount; v++)
                        DropdownMenuItem(
                          value: v,
                          child: Text(getArabicNumber(v)),
                        ),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() => _end = value);
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              context,
              _RangeSelection(surah: _surah, start: _start, end: _end),
            ),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }
}
