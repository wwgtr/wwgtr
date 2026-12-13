import 'package:flutter/gestures.dart' show TapGestureRecognizer;
import 'package:flutter/material.dart';
import 'package:my_quran/app/models/offline_tafsir.dart';
import 'package:my_quran/app/models/sarf.dart';
import 'package:my_quran/app/models/study.dart';
import 'package:my_quran/app/models/verse_explanation.dart';
import 'package:my_quran/app/services/asbab_service.dart';
import 'package:my_quran/app/services/irab_service.dart';
import 'package:my_quran/app/services/lexicon_service.dart';
import 'package:my_quran/app/services/offline_tafsir_service.dart';
import 'package:my_quran/app/services/quran_reference_resolver.dart';
import 'package:my_quran/app/services/sarf_service.dart';
import 'package:my_quran/app/services/settings_service.dart';
import 'package:my_quran/app/services/tafsir_excerpt_service.dart';
import 'package:my_quran/app/services/tafsir_service.dart';
import 'package:my_quran/app/utils.dart';
import 'package:my_quran/quran/quran.dart';

/// A selectable tafsir / i'rab source in the verse sheet.
class _TafsirSource {
  const _TafsirSource({
    required this.id,
    required this.label,
    required this.kind,
  });

  final String id;
  final String label;
  final _SourceKind kind;
}

enum _SourceKind {
  online,
  offlineBook,
  irab,
  meaning,
  sarf,
  lexicon,
  asbab,
  balagha,
  fawaid,
}

/// Distinct accent for each tafsir source so the reader can tell them apart.
const Map<String, Color> _sourceAccents = {
  'online': Color(0xFF0F766E),
  'mizan': Color(0xFF1D4ED8),
  'amthal': Color(0xFF7C3AED),
  'majma': Color(0xFF047857),
  'noor': Color(0xFFB45309),
  'akhar': Color(0xFFBE185D),
  'irab': Color(0xFFB91C1C),
  'meaning': Color(0xFF0E7490),
  'sarf': Color(0xFF6D28D9),
  'lexicon': Color(0xFF9333EA),
  'asbab': Color(0xFFC2410C),
  'balagha': Color(0xFF7C3AED),
  'fawaid': Color(0xFF15803D),
};

Color _accentFor(String id) => _sourceAccents[id] ?? const Color(0xFF0F766E);

/// Lightens a saturated accent so it stays legible on dark backgrounds.
Color _adapt(Color color, ThemeData theme) {
  if (theme.brightness != Brightness.dark) return color;
  final hsl = HSLColor.fromColor(color);
  return hsl.withLightness((hsl.lightness + 0.30).clamp(0.0, 1.0)).toColor();
}

/// Grammatical roles used to colour the i'rab breakdown.
enum _IrabRole {
  verb('فعل', Color(0xFF1D4ED8), Icons.bolt_outlined),
  subject('فاعل', Color(0xFF047857), Icons.person_outline),
  object('مفعول', Color(0xFFB45309), Icons.arrow_forward_outlined),
  subject2('مبتدأ', Color(0xFF7C3AED), Icons.play_arrow_outlined),
  predicate('خبر', Color(0xFF0F766E), Icons.done_all_outlined),
  genitive('جر', Color(0xFFBE185D), Icons.arrow_back_outlined),
  circumstantial('حال', Color(0xFF0E7490), Icons.sync_alt_outlined),
  adjective('صفة', Color(0xFF4D7C0F), Icons.star_border_outlined),
  adverb('ظرف', Color(0xFF9333EA), Icons.place_outlined),
  particle('حرف', Color(0xFF64748B), Icons.short_text_outlined),
  other('بيان', Color(0xFF475569), Icons.notes_outlined);

  const _IrabRole(this.label, this.color, this.icon);

  final String label;
  final Color color;
  final IconData icon;
}

_IrabRole _roleFor(String explanation) {
  bool has(List<String> words) => words.any(explanation.contains);
  if (has(const ['مبتدأ'])) return _IrabRole.subject2;
  if (has(const ['خبر'])) return _IrabRole.predicate;
  if (has(const ['فاعل', 'نائب الفاعل'])) return _IrabRole.subject;
  if (has(const ['مفعول'])) return _IrabRole.object;
  if (has(const ['حال'])) return _IrabRole.circumstantial;
  if (has(const ['صفة', 'نعت'])) return _IrabRole.adjective;
  if (has(const ['ظرف'])) return _IrabRole.adverb;
  if (has(const ['مجرور', 'حرف جر', 'جار'])) return _IrabRole.genitive;
  if (has(const ['فعل'])) return _IrabRole.verb;
  if (has(const ['حرف'])) return _IrabRole.particle;
  return _IrabRole.other;
}

/// Shows the tafsir, translation and i'rab of a verse in a bottom sheet.
///
/// The Shia tafsir books and the Karbasi i'rab are bundled with the app and
/// work fully offline; the general tafsir/translation is fetched from the
/// network and cached on disk.
Future<void> showVerseTafsirSheet(
  BuildContext context, {
  required int surah,
  required int ayah,
  String? initialSourceId,
  TafsirService? service,
  void Function(int surah, int ayah)? onJumpToAyah,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    constraints: const BoxConstraints(maxHeight: 720),
    builder: (_) => _VerseTafsirSheet(
      surah: surah,
      ayah: ayah,
      initialSourceId: initialSourceId,
      service: service,
      onJumpToAyah: onJumpToAyah,
    ),
  );
}

class _VerseTafsirSheet extends StatefulWidget {
  const _VerseTafsirSheet({
    required this.surah,
    required this.ayah,
    this.initialSourceId,
    this.service,
    this.onJumpToAyah,
  });

  final int surah;
  final int ayah;
  final String? initialSourceId;
  final TafsirService? service;
  final void Function(int surah, int ayah)? onJumpToAyah;

  @override
  State<_VerseTafsirSheet> createState() => _VerseTafsirSheetState();
}

class _VerseTafsirSheetState extends State<_VerseTafsirSheet> {
  late final TafsirService _onlineService = widget.service ?? TafsirService();

  List<_TafsirSource> _sources = const [];
  _TafsirSource? _selected;
  Future<Object?>? _future;

  @override
  void initState() {
    super.initState();
    _loadSources();
  }

  Future<void> _loadSources() async {
    final books = await OfflineTafsirService.instance.books();
    if (!mounted) return;

    final sources = <_TafsirSource>[
      const _TafsirSource(
        id: 'online',
        label: 'الميسّر والجلالين',
        kind: _SourceKind.online,
      ),
      for (final book in books)
        _TafsirSource(
          id: book.id,
          label: book.title,
          kind: _SourceKind.offlineBook,
        ),
      const _TafsirSource(id: 'irab', label: 'الإعراب', kind: _SourceKind.irab),
      const _TafsirSource(
        id: 'meaning',
        label: 'معنى الكلمة',
        kind: _SourceKind.meaning,
      ),
      const _TafsirSource(id: 'sarf', label: 'الصرف', kind: _SourceKind.sarf),
      const _TafsirSource(
        id: 'lexicon',
        label: 'معجم الكلمات',
        kind: _SourceKind.lexicon,
      ),
      const _TafsirSource(
        id: 'asbab',
        label: 'أسباب النزول',
        kind: _SourceKind.asbab,
      ),
      const _TafsirSource(
        id: 'balagha',
        label: 'بلاغة',
        kind: _SourceKind.balagha,
      ),
      const _TafsirSource(
        id: 'fawaid',
        label: 'فوائد',
        kind: _SourceKind.fawaid,
      ),
    ];

    _TafsirSource selected = sources.first;
    final wanted =
        widget.initialSourceId ??
        await SettingsService().loadTafsirDefaultSource();
    selected = sources.firstWhere(
      (source) => source.id == wanted,
      orElse: () => selected,
    );

    setState(() {
      _sources = sources;
      _selected = selected;
      _future = _resolve(selected);
    });
  }

  Future<Object?> _resolve(_TafsirSource source) {
    switch (source.kind) {
      case _SourceKind.online:
        return _onlineService.load(widget.surah, widget.ayah);
      case _SourceKind.offlineBook:
        return OfflineTafsirService.instance
            .load(source.id, widget.surah)
            .then(
              (content) =>
                  content?.forAyah(widget.ayah) ?? const <TafsirEntry>[],
            );
      case _SourceKind.irab:
        return IrabService.instance
            .load(widget.surah)
            .then((content) => content?.forAyah(widget.ayah));
      case _SourceKind.meaning:
      case _SourceKind.sarf:
        return SarfService.instance
            .load(widget.surah)
            .then((content) => content?.forAyah(widget.ayah));
      case _SourceKind.lexicon:
        return SarfService.instance.load(widget.surah).then((content) {
          final ayah = content?.forAyah(widget.ayah);
          if (ayah == null) return const <LexiconWord>[];
          return LexiconService.instance.forVerse(ayah);
        });
      case _SourceKind.asbab:
        return AsbabService.instance.load(widget.surah, widget.ayah);
      case _SourceKind.balagha:
        return TafsirExcerptService.instance.balagha(widget.surah, widget.ayah);
      case _SourceKind.fawaid:
        return TafsirExcerptService.instance.fawaid(widget.surah, widget.ayah);
    }
  }

  void _select(_TafsirSource source) {
    if (source.id == _selected?.id) return;
    setState(() {
      _selected = source;
      _future = _resolve(source);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surahName = Quran.instance.getSurahNameArabic(widget.surah);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              Icon(Icons.menu_book_outlined, color: theme.colorScheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'علوم الآية — $surahName: '
                  '${getArabicNumber(widget.ayah)}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_sources.isNotEmpty) ...[
          const SizedBox(height: 10),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _sources.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final source = _sources[index];
                final accent = _adapt(_accentFor(source.id), theme);
                final selected = source.id == _selected?.id;
                return ChoiceChip(
                  avatar: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  label: Text(source.label),
                  selected: selected,
                  selectedColor: accent.withValues(alpha: 0.20),
                  side: BorderSide(
                    color: accent.withValues(alpha: selected ? 0.8 : 0.3),
                  ),
                  onSelected: (_) => _select(source),
                );
              },
            ),
          ),
        ],
        const SizedBox(height: 4),
        Flexible(
          child: _future == null
              ? const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()),
                )
              : FutureBuilder<Object?>(
                  future: _future,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Padding(
                        padding: EdgeInsets.all(40),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    if (snapshot.hasError) {
                      return _ErrorView(
                        message: 'تعذّر تحميل المصدر. حاول مرة أخرى.',
                        onRetry: () => setState(() {
                          _future = _resolve(_selected!);
                        }),
                      );
                    }
                    return _buildContent(context, snapshot.data);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildContent(BuildContext context, Object? data) {
    final selected = _selected;
    if (selected == null) return const SizedBox.shrink();

    switch (selected.kind) {
      case _SourceKind.online:
        final explanation = data as VerseExplanation?;
        if (explanation == null || explanation.entries.isEmpty) {
          return const _EmptyView(message: 'لا توجد بيانات لهذه الآية.');
        }
        return _EntriesView(
          entries: explanation.entries,
          accent: _accentFor(selected.id),
        );
      case _SourceKind.offlineBook:
        final entries = (data as List<TafsirEntry>?) ?? const <TafsirEntry>[];
        if (entries.isEmpty) {
          return const _EmptyView(
            message:
                'لا يوجد تفسير لهذه الآية في هذا الكتاب. '
                'جرّب مصدراً آخر.',
          );
        }
        return _OfflineEntriesView(
          entries: entries,
          accent: _accentFor(selected.id),
          onJumpToAyah: widget.onJumpToAyah == null
              ? null
              : (surah, ayah) {
                  Navigator.of(context).pop();
                  widget.onJumpToAyah!(surah, ayah);
                },
        );
      case _SourceKind.irab:
        final irab = data as IrabAyah?;
        if (irab == null || irab.words.isEmpty) {
          return const _EmptyView(message: 'لا يوجد إعراب لهذه الآية.');
        }
        return _IrabView(irab: irab);
      case _SourceKind.meaning:
      case _SourceKind.sarf:
        final sarf = data as SarfAyah?;
        if (sarf == null || sarf.words.isEmpty) {
          return const _EmptyView(message: 'لا يتوفر تحليل صرفي لهذه الآية.');
        }
        return _SarfView(
          ayah: sarf,
          detailed: selected.kind == _SourceKind.sarf,
        );
      case _SourceKind.lexicon:
        final words = (data as List<LexiconWord>?) ?? const <LexiconWord>[];
        if (words.every((w) => w.root == null)) {
          return const _EmptyView(message: 'لا توجد جذور لهذه الآية.');
        }
        return _LexiconView(
          words: words,
          onJumpToAyah: widget.onJumpToAyah == null
              ? null
              : (surah, ayah) {
                  Navigator.of(context).pop();
                  widget.onJumpToAyah!(surah, ayah);
                },
        );
      case _SourceKind.asbab:
        final asbab = data as AsbabEntry?;
        if (asbab == null || asbab.occasions.isEmpty) {
          return const _EmptyView(
            message: 'لا توجد أسباب نزول ثابتة لهذه الآية.',
          );
        }
        return _AsbabView(asbab: asbab);
      case _SourceKind.balagha:
      case _SourceKind.fawaid:
        final excerpts =
            (data as List<TafsirExcerpt>?) ?? const <TafsirExcerpt>[];
        if (excerpts.isEmpty) {
          return _EmptyView(
            message: selected.kind == _SourceKind.balagha
                ? 'لا توجد لفتات بلاغية لهذه الآية في الكتب المضمّنة.'
                : 'لا توجد فوائد لهذه الآية في الكتب المضمّنة.',
          );
        }
        return _ExcerptsView(
          excerpts: excerpts,
          accent: _accentFor(selected.id),
        );
    }
  }
}

class _EntriesView extends StatelessWidget {
  const _EntriesView({required this.entries, required this.accent});

  final List<VerseExplanationEntry> entries;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView.separated(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: entries.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final entry = entries[index];
        return _SourceCard(
          icon: entry.isArabic ? Icons.auto_stories_outlined : Icons.translate,
          title: entry.title,
          body: entry.text,
          rtl: entry.isArabic,
          theme: theme,
          accent: accent,
        );
      },
    );
  }
}

class _OfflineEntriesView extends StatelessWidget {
  const _OfflineEntriesView({
    required this.entries,
    required this.accent,
    this.onJumpToAyah,
  });

  final List<TafsirEntry> entries;
  final Color accent;
  final void Function(int surah, int ayah)? onJumpToAyah;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView.separated(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: entries.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final entry = entries[index];
        final title = entry.isRange
            ? 'الآيات ${getArabicNumber(entry.start)} - '
                  '${getArabicNumber(entry.end)}'
            : 'الآية ${getArabicNumber(entry.start)}';
        return _SourceCard(
          icon: Icons.auto_stories_outlined,
          title: title,
          body: entry.text,
          rtl: true,
          theme: theme,
          accent: accent,
          onJumpToAyah: onJumpToAyah,
        );
      },
    );
  }
}

class _IrabView extends StatelessWidget {
  const _IrabView({required this.irab});

  final IrabAyah irab;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        if (irab.text.isNotEmpty)
          Card(
            margin: EdgeInsets.zero,
            color: theme.colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                irab.text,
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                style: theme.textTheme.titleLarge?.copyWith(
                  height: 1.9,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
            ),
          ),
        const SizedBox(height: 12),
        for (final word in irab.words) _IrabWordCard(word: word),
      ],
    );
  }
}

class _IrabWordCard extends StatelessWidget {
  const _IrabWordCard({required this.word});

  final IrabWord word;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final role = _roleFor(word.irab);
    final color = _adapt(role.color, theme);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: color.withValues(alpha: 0.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(role.icon, size: 18, color: color),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    word.word,
                    textDirection: TextDirection.rtl,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    role.label,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: color,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            SelectableText(
              word.irab,
              textDirection: TextDirection.rtl,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.8),
            ),
          ],
        ),
      ),
    );
  }
}

class _SarfView extends StatelessWidget {
  const _SarfView({required this.ayah, required this.detailed});

  final SarfAyah ayah;
  final bool detailed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Card(
          margin: EdgeInsets.zero,
          color: theme.colorScheme.surfaceContainerHighest,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Text(
              ayah.text,
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: theme.textTheme.titleLarge?.copyWith(
                height: 1.9,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (final word in ayah.words)
          _SarfWordCard(word: word, detailed: detailed),
      ],
    );
  }
}

class _SarfWordCard extends StatelessWidget {
  const _SarfWordCard({required this.word, required this.detailed});

  final SarfWord word;
  final bool detailed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _adapt(_sourceAccents['sarf']!, theme);
    final roots = word.root;
    final lemma = word.lemma;
    final types = {...word.types}.where((t) => t.isNotEmpty).toList();

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: color.withValues(alpha: 0.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  word.text,
                  textDirection: TextDirection.rtl,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                for (final type in types) _SarfChip(label: type, color: color),
              ],
            ),
            if (roots != null || lemma != null) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (roots != null)
                    _SarfChip(label: 'الجذر: $roots', color: color),
                  if (lemma != null)
                    _SarfChip(label: 'الصيغة: $lemma', color: color),
                ],
              ),
            ],
            if (detailed)
              for (final segment in word.segments)
                _SarfSegmentBlock(segment: segment, color: color),
          ],
        ),
      ),
    );
  }
}

class _SarfSegmentBlock extends StatelessWidget {
  const _SarfSegmentBlock({required this.segment, required this.color});

  final SarfSegment segment;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  segment.form,
                  textDirection: TextDirection.rtl,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 8),
                _SarfChip(label: segment.type, color: color),
              ],
            ),
            if (segment.features.isNotEmpty) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final feature in segment.features)
                    Text(
                      '• $feature',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SarfChip extends StatelessWidget {
  const _SarfChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _LexiconView extends StatelessWidget {
  const _LexiconView({required this.words, this.onJumpToAyah});

  final List<LexiconWord> words;
  final void Function(int surah, int ayah)? onJumpToAyah;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _adapt(_sourceAccents['lexicon']!, theme);
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        for (final word in words)
          if (word.root != null)
            _LexiconWordCard(
              word: word,
              color: color,
              onJumpToAyah: onJumpToAyah,
            ),
      ],
    );
  }
}

class _LexiconWordCard extends StatefulWidget {
  const _LexiconWordCard({
    required this.word,
    required this.color,
    this.onJumpToAyah,
  });

  final LexiconWord word;
  final Color color;
  final void Function(int surah, int ayah)? onJumpToAyah;

  @override
  State<_LexiconWordCard> createState() => _LexiconWordCardState();
}

class _LexiconWordCardState extends State<_LexiconWordCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = widget.color;
    final entry = widget.word.entry;
    final ayat = entry?.ayat ?? const <String>[];
    final shown = _expanded ? ayat : ayat.take(8).toList(growable: false);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: color.withValues(alpha: 0.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  widget.word.word,
                  textDirection: TextDirection.rtl,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                _SarfChip(label: 'الجذر: ${widget.word.root}', color: color),
                if (entry != null)
                  _SarfChip(
                    label: 'ورد ${getArabicNumber(entry.count)} مرة',
                    color: color,
                  ),
              ],
            ),
            if (entry != null && entry.lemmas.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final lemma in entry.lemmas.take(6))
                    _SarfChip(label: lemma, color: color),
                ],
              ),
            ],
            if (ayat.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [for (final ref in shown) _buildOccurrence(ref)],
              ),
              if (ayat.length > 8)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    onPressed: () => setState(() => _expanded = !_expanded),
                    child: Text(
                      _expanded ? 'عرض أقل' : 'عرض كل المواضع (${ayat.length})',
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildOccurrence(String ref) {
    final parts = ref.split(':');
    if (parts.length != 2) return const SizedBox.shrink();
    final surah = int.tryParse(parts[0]);
    final ayah = int.tryParse(parts[1]);
    if (surah == null || ayah == null) return const SizedBox.shrink();
    final label =
        '${Quran.instance.getSurahNameArabic(surah)} ${getArabicNumber(ayah)}';
    final onTap = widget.onJumpToAyah;
    return ActionChip(
      label: Text(label),
      onPressed: onTap == null ? null : () => onTap(surah, ayah),
    );
  }
}

class _AsbabView extends StatelessWidget {
  const _AsbabView({required this.asbab});

  final AsbabEntry asbab;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _adapt(_sourceAccents['asbab']!, theme);
    return ListView.separated(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: asbab.occasions.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) => _SourceCard(
        icon: Icons.history_edu_outlined,
        title: 'سبب النزول ${getArabicNumber(index + 1)}',
        body: asbab.occasions[index],
        rtl: true,
        theme: theme,
        accent: color,
      ),
    );
  }
}

class _ExcerptsView extends StatelessWidget {
  const _ExcerptsView({required this.excerpts, required this.accent});

  final List<TafsirExcerpt> excerpts;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView.separated(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: excerpts.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final excerpt = excerpts[index];
        return _SourceCard(
          icon: Icons.auto_awesome_outlined,
          title: 'من ${excerpt.bookTitle}',
          body: excerpt.text,
          rtl: true,
          theme: theme,
          accent: accent,
        );
      },
    );
  }
}

class _SourceCard extends StatelessWidget {
  const _SourceCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.rtl,
    required this.theme,
    required this.accent,
    this.onJumpToAyah,
  });

  final IconData icon;
  final String title;
  final String body;
  final bool rtl;
  final ThemeData theme;
  final Color accent;

  /// When set, a quoted Qur'an fragment inside [body] (written between «»,
  /// as the bundled tafsir books quote one verse while discussing another)
  /// is made tappable whenever it unambiguously names a single verse.
  final void Function(int surah, int ayah)? onJumpToAyah;

  @override
  Widget build(BuildContext context) {
    final color = _adapt(accent, theme);
    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: color.withValues(alpha: 0.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 17, color: color),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _LinkedBody(
              text: body,
              rtl: rtl,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.8),
              accent: color,
              onJumpToAyah: onJumpToAyah,
            ),
          ],
        ),
      ),
    );
  }
}

/// Renders [text] as selectable text, turning any «quoted» Qur'an fragment
/// that [QuranReferenceResolver] can resolve to exactly one verse into a
/// tappable link via [onJumpToAyah]. Unresolved or ambiguous quotes (and all
/// text when [onJumpToAyah] is null) render exactly as plain text.
class _LinkedBody extends StatefulWidget {
  const _LinkedBody({
    required this.text,
    required this.rtl,
    required this.style,
    required this.accent,
    this.onJumpToAyah,
  });

  final String text;
  final bool rtl;
  final TextStyle? style;
  final Color accent;
  final void Function(int surah, int ayah)? onJumpToAyah;

  @override
  State<_LinkedBody> createState() => _LinkedBodyState();
}

class _LinkedBodyState extends State<_LinkedBody> {
  static final RegExp _quote = RegExp('«([^»]{4,300})»');

  final List<TapGestureRecognizer> _recognizers = [];

  @override
  void dispose() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final onJumpToAyah = widget.onJumpToAyah;
    if (onJumpToAyah == null) {
      return SelectableText(
        widget.text,
        textDirection: widget.rtl ? TextDirection.rtl : TextDirection.ltr,
        style: widget.style,
      );
    }
    return SelectableText.rich(
      TextSpan(children: _buildSpans(onJumpToAyah)),
      textDirection: widget.rtl ? TextDirection.rtl : TextDirection.ltr,
      style: widget.style,
    );
  }

  List<InlineSpan> _buildSpans(void Function(int surah, int ayah) onJump) {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();

    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final match in _quote.allMatches(widget.text)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: widget.text.substring(cursor, match.start)));
      }
      final target = QuranReferenceResolver.instance.resolve(match.group(1)!);
      if (target == null) {
        spans.add(TextSpan(text: match.group(0)));
      } else {
        final recognizer = TapGestureRecognizer()
          ..onTap = () => onJump(target.surah, target.ayah);
        _recognizers.add(recognizer);
        spans.add(
          TextSpan(
            text: match.group(0),
            recognizer: recognizer,
            style: TextStyle(
              color: widget.accent,
              fontWeight: FontWeight.bold,
              decoration: TextDecoration.underline,
              decorationColor: widget.accent,
            ),
          ),
        );
      }
      cursor = match.end;
    }
    if (cursor < widget.text.length) {
      spans.add(TextSpan(text: widget.text.substring(cursor)));
    }
    return spans;
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Text(message, textAlign: TextAlign.center),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.wifi_off_outlined, color: theme.colorScheme.error),
          const SizedBox(height: 10),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('إعادة المحاولة'),
          ),
        ],
      ),
    );
  }
}
