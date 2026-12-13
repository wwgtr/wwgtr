import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import 'package:my_quran/app/models/duaa.dart' show normalizeArabic;
import 'package:my_quran/app/models/mafatih.dart';
import 'package:my_quran/app/services/mafatih_service.dart';
import 'package:my_quran/app/utils.dart';

/// Browses the bundled full text of Mafatih al-Jinan (offline, copyable).
///
/// When [embedded] is false (the default), this wraps itself in its own
/// [Scaffold] and [AppBar] so it works as a standalone pushed page. Pass
/// `embedded: true` when hosting it inside another page's own Scaffold
/// (e.g. as a tab in [TabBarView]), to avoid a duplicate app bar.
class MafatihBrowser extends StatefulWidget {
  const MafatihBrowser({this.embedded = false, super.key});

  final bool embedded;

  @override
  State<MafatihBrowser> createState() => _MafatihBrowserState();
}

class _MafatihBrowserState extends State<MafatihBrowser> {
  final TextEditingController _searchController = TextEditingController();
  final MafatihService _service = MafatihService.instance;

  MafatihBook? _book;
  Map<String, String> _haystack = const {};
  Map<String, MafatihIndexTarget> _indexTargets = const {};
  String _query = '';
  Object? _error;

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
    try {
      final book = await _service.book();
      final indexTargets = await _service.indexTargets();
      if (!mounted) return;
      setState(() {
        _book = book;
        _indexTargets = indexTargets;
        _haystack = {
          for (final part in book.parts)
            for (final section in part.sections)
              section.id: MafatihService.haystack(section),
        };
      });
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  List<({MafatihPart part, MafatihSection section})> get _results {
    final book = _book;
    if (book == null) return const [];
    final query = normalizeArabic(_query.trim());
    if (query.isEmpty) return const [];
    return [
      for (final part in book.parts)
        for (final section in part.sections)
          if ((_haystack[section.id] ?? '').contains(query))
            (part: part, section: section),
    ];
  }

  void _openSection(MafatihPart part, MafatihSection section) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => MafatihSectionPage(
          partTitle: part.title,
          section: section,
          isIndexSection: part.group == MafatihService.indexGroup,
          indexTargets: _indexTargets,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final body = _buildBody(context);
    if (widget.embedded) return body;

    return Scaffold(
      appBar: AppBar(title: const Text('مفاتيح الجنان')),
      body: body,
    );
  }

  Widget _buildBody(BuildContext context) {
    final theme = Theme.of(context);

    if (_error != null) {
      return _ErrorView(
        onRetry: () {
          setState(() => _error = null);
          unawaited(_load());
        },
      );
    }
    final book = _book;
    if (book == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _query = value),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              isDense: true,
              hintText: 'ابحث في مفاتيح الجنان',
              prefixIcon: const Icon(Icons.search, size: 20),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'مسح',
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                    ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
        Expanded(
          child: _query.trim().isEmpty
              ? _buildTree(book)
              : _buildResults(theme),
        ),
      ],
    );
  }

  Widget _buildTree(MafatihBook book) {
    final children = <Widget>[];
    String? currentGroup;
    for (var i = 0; i < book.parts.length; i++) {
      final part = book.parts[i];
      if (part.group.isNotEmpty && part.group != currentGroup) {
        currentGroup = part.group;
        children.add(_GroupHeader(title: part.group));
      }
      children.add(
        _PartTile(
          part: part,
          initiallyExpanded: i == 0,
          onOpenSection: (section) => _openSection(part, section),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
      children: children,
    );
  }

  Widget _buildResults(ThemeData theme) {
    final results = _results;
    if (results.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.search_off,
              size: 48,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 8),
            Text('لا توجد نتائج مطابقة', style: theme.textTheme.bodyMedium),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
      itemCount: results.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
            child: Text(
              '${getArabicNumber(results.length)} نتيجة',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          );
        }
        final result = results[index - 1];
        return _ResultTile(
          result: result,
          onTap: () => _openSection(result.part, result.section),
        );
      },
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 16, 8, 6),
      child: Row(
        children: [
          Icon(
            Icons.library_books_outlined,
            size: 18,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Divider(
              color: theme.colorScheme.primary.withValues(alpha: 0.3),
            ),
          ),
        ],
      ),
    );
  }
}

class _PartTile extends StatelessWidget {
  const _PartTile({
    required this.part,
    required this.initiallyExpanded,
    required this.onOpenSection,
  });

  final MafatihPart part;
  final bool initiallyExpanded;
  final ValueChanged<MafatihSection> onOpenSection;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.primaryContainer,
          child: Icon(
            Icons.auto_stories_outlined,
            size: 20,
            color: theme.colorScheme.onPrimaryContainer,
          ),
        ),
        title: Text(
          part.title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${getArabicNumber(part.sections.length)} فصلاً',
          style: theme.textTheme.bodySmall,
        ),
        children: [
          for (final section in part.sections)
            ListTile(
              dense: true,
              contentPadding: const EdgeInsetsDirectional.fromSTEB(
                24,
                0,
                16,
                0,
              ),
              leading: Icon(
                Icons.chevron_left,
                size: 18,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              title: Text(
                section.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: section.items.isEmpty
                  ? null
                  : Text(
                      '${getArabicNumber(section.items.length)} عنصراً',
                      style: theme.textTheme.bodySmall,
                    ),
              onTap: () => onOpenSection(section),
            ),
        ],
      ),
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({required this.result, required this.onTap});

  final ({MafatihPart part, MafatihSection section}) result;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final preview = result.section.intro.isNotEmpty
        ? result.section.intro
        : result.section.items.isNotEmpty
        ? result.section.items.first.text
        : '';

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.tertiaryContainer,
          child: Icon(
            Icons.search,
            size: 18,
            color: theme.colorScheme.onTertiaryContainer,
          ),
        ),
        title: Text(
          result.section.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              result.part.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
            if (preview.isNotEmpty)
              Text(
                preview,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
          ],
        ),
      ),
    );
  }
}

/// Full reading view for a single section, with copy and share actions.
class MafatihSectionPage extends StatefulWidget {
  const MafatihSectionPage({
    required this.partTitle,
    required this.section,
    this.isIndexSection = false,
    this.indexTargets = const {},
    this.highlightItemId,
    super.key,
  });

  final String partTitle;
  final MafatihSection section;

  /// Whether [section] is (part of) the printed book's own "فهرس"/table of
  /// contents, which is rendered as a tappable list instead of normal
  /// running text.
  final bool isIndexSection;

  /// Resolved navigation targets for [isIndexSection], keyed by the index
  /// entry's item id. Ignored otherwise.
  final Map<String, MafatihIndexTarget> indexTargets;

  /// When arriving here from a resolved index entry, the id of the item to
  /// scroll to and highlight.
  final String? highlightItemId;

  @override
  State<MafatihSectionPage> createState() => _MafatihSectionPageState();
}

class _MafatihSectionPageState extends State<MafatihSectionPage> {
  double _fontSize = 19;
  final Map<String, GlobalKey> _itemKeys = {};

  /// For [MafatihSectionPage.isIndexSection]: whether the index is shown
  /// sorted alphabetically by title instead of in the printed book's own
  /// page order (the default).
  bool _indexAlphabetical = false;

  MafatihSection get _section => widget.section;

  @override
  void initState() {
    super.initState();
    final targetId = widget.highlightItemId;
    if (targetId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final key = _itemKeys[targetId];
        final itemContext = key?.currentContext;
        if (itemContext != null) {
          Scrollable.ensureVisible(
            itemContext,
            duration: const Duration(milliseconds: 300),
            alignment: 0.1,
          );
        }
      });
    }
  }

  String get _plainText {
    final buffer = StringBuffer()
      ..writeln(_section.title)
      ..writeln();
    if (_section.intro.isNotEmpty) {
      buffer
        ..writeln(_section.intro)
        ..writeln();
    }
    for (final item in _section.items) {
      if (item.title.isNotEmpty) buffer.writeln('${item.title}\n');
      if (item.text.isNotEmpty) {
        buffer
          ..writeln(item.text)
          ..writeln();
      }
      for (final narration in item.narrations) {
        buffer
          ..writeln(narration)
          ..writeln();
      }
      if (item.footnotes.isNotEmpty) {
        buffer.writeln('الهوامش:');
        for (final footnote in item.footnotes) {
          buffer.writeln('(${footnote.number}) ${footnote.text}');
        }
        buffer.writeln();
      }
      for (final notice in item.notices) {
        buffer
          ..writeln(notice)
          ..writeln();
      }
    }
    return buffer.toString().trim();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _plainText));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('تم نسخ النص')));
  }

  Future<void> _share() async {
    await SharePlus.instance.share(ShareParams(text: _plainText));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final section = _section;

    return Scaffold(
      appBar: AppBar(
        title: Text(section.title, overflow: TextOverflow.ellipsis),
        actions: [
          if (widget.isIndexSection)
            IconButton(
              tooltip: _indexAlphabetical
                  ? 'ترتيب كما بالكتاب (حسب الصفحة)'
                  : 'ترتيب أبجدي',
              onPressed: () =>
                  setState(() => _indexAlphabetical = !_indexAlphabetical),
              icon: Icon(
                _indexAlphabetical
                    ? Icons.menu_book_outlined
                    : Icons.sort_by_alpha,
              ),
            ),
          IconButton(
            tooltip: 'تصغير الخط',
            onPressed: _fontSize <= 15
                ? null
                : () => setState(() => _fontSize -= 2),
            icon: const Icon(Icons.text_decrease),
          ),
          IconButton(
            tooltip: 'تكبير الخط',
            onPressed: _fontSize >= 30
                ? null
                : () => setState(() => _fontSize += 2),
            icon: const Icon(Icons.text_increase),
          ),
          IconButton(
            tooltip: 'نسخ النص',
            onPressed: _copy,
            icon: const Icon(Icons.copy_all_outlined),
          ),
          IconButton(
            tooltip: 'مشاركة',
            onPressed: _share,
            icon: const Icon(Icons.share_outlined),
          ),
        ],
      ),
      body: widget.isIndexSection
          ? _buildIndexList(theme)
          : _buildBody(theme, section),
    );
  }

  Widget _buildBody(ThemeData theme, MafatihSection section) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Text(
          widget.partTitle,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          section.title,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        if (section.intro.isNotEmpty)
          _BodyView(
            text: section.intro,
            fontSize: _fontSize,
            quranic: _isSurahTitle(section.title),
          ),
        for (final item in section.items)
          _buildGenericItem(theme, section, item),
      ],
    );
  }

  Widget _buildGenericItem(
    ThemeData theme,
    MafatihSection section,
    MafatihItem item,
  ) {
    final highlighted = item.id == widget.highlightItemId;
    return Container(
      key: _itemKeys.putIfAbsent(item.id, GlobalKey.new),
      padding: highlighted ? const EdgeInsets.all(8) : EdgeInsets.zero,
      margin: const EdgeInsets.only(top: 18),
      decoration: highlighted
          ? BoxDecoration(
              color: theme.colorScheme.primaryContainer.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(12),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (item.title.isNotEmpty || item.type.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 4,
                    height: 20,
                    margin: const EdgeInsetsDirectional.only(top: 2, end: 10),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (item.title.isNotEmpty)
                          Text(
                            item.title,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.secondary,
                            ),
                          ),
                        if (item.type.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          _TypeBadge(label: item.type),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          if (item.text.isNotEmpty)
            _BodyView(
              text: item.text,
              fontSize: _fontSize,
              quranic:
                  _isSurahTitle(item.title) || _isSurahTitle(section.title),
            ),
          for (final narration in item.narrations) ...[
            const SizedBox(height: 8),
            _QuoteBlock(text: narration, fontSize: _fontSize - 1),
          ],
          if (item.notices.isNotEmpty) ...[
            const SizedBox(height: 10),
            _NoticesBlock(notices: item.notices),
          ],
          if (item.footnotes.isNotEmpty) ...[
            const SizedBox(height: 10),
            _FootnotesBlock(footnotes: item.footnotes),
          ],
        ],
      ),
    );
  }

  /// Renders the printed book's "فهرس" (table of contents) as a tappable
  /// list: entries with a resolved [MafatihSectionPage.indexTargets] jump
  /// straight to what they refer to; the rest stay inert, exactly as
  /// before, rather than risk a guessed link to the wrong place.
  ///
  /// Defaults to the printed book's own page order; [_indexAlphabetical]
  /// switches to an A-to-Z sort by title instead, for readers who want to
  /// scan for a subject rather than browse page by page.
  Widget _buildIndexList(ThemeData theme) {
    final items = _indexAlphabetical
        ? _sortedByTitle(_section.items)
        : _section.items;
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
      itemCount: items.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final item = items[i];
        final target = widget.indexTargets[item.id];
        return ListTile(
          enabled: target != null,
          title: Text(
            item.title.isNotEmpty ? item.title : item.text,
            style: TextStyle(
              color: target == null ? theme.colorScheme.onSurfaceVariant : null,
            ),
          ),
          subtitle: item.title.isEmpty || item.text.isEmpty
              ? null
              : Text(
                  item.text,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
          trailing: target == null
              ? null
              : const Icon(Icons.chevron_left, size: 20),
          onTap: target == null
              ? null
              : () => _openIndexTarget(context, target),
        );
      },
    );
  }

  void _openIndexTarget(BuildContext context, MafatihIndexTarget target) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => MafatihSectionPage(
          partTitle: target.partTitle,
          section: target.section,
          highlightItemId: target.itemId,
        ),
      ),
    );
  }

  static final RegExp _indexParens = RegExp('[()]');

  static List<MafatihItem> _sortedByTitle(List<MafatihItem> items) {
    final sorted = [...items];
    sorted.sort((a, b) {
      final keyA = normalizeArabic(
        (a.title.isNotEmpty ? a.title : a.text).replaceAll(_indexParens, ''),
      ).trim();
      final keyB = normalizeArabic(
        (b.title.isNotEmpty ? b.title : b.text).replaceAll(_indexParens, ''),
      ).trim();
      return keyA.compareTo(keyB);
    });
    return sorted;
  }
}

final RegExp _ayahMarker = RegExp(r'\((\d+)\)');

bool _isSurahTitle(String? title) => (title ?? '').contains('سورة');

bool _isBasmala(String paragraph) {
  final t = paragraph.trim();
  return t.length <= 40 && t.contains('الرَّحْمنِ') && t.contains('الرَّحِيمِ');
}

class _ParsedAyahs {
  const _ParsedAyahs(this.leading, this.ayahs);

  final String leading;
  final List<(int, String)> ayahs;
}

/// Splits a paragraph that is a (continuation of a) Quranic surah body into
/// its numbered ayahs, expecting the first one to be [expectedStart] --
/// a long surah is typically split across several paragraphs in the source
/// text, each picking the numbering up where the last one left off, rather
/// than restarting at (1) every time.
///
/// Each "(N)" marker in the source text *closes* the ayah whose words come
/// right before it (e.g. "يَّس (1) وَالقُرآنِ الحَكِيمِ (2)" means ayah 1 is
/// "يَّس" and ayah 2 is "وَالقُرآنِ الحَكِيمِ") -- so ayah N's text is
/// everything between the previous marker and marker N itself, not the text
/// that follows marker N.
///
/// Returns null when the numbering is not clean (e.g. it contains footnotes,
/// or a short unrelated numbered list that happens to follow the surah and
/// restarts at (1)), so that only well-formed, in-sequence passages become
/// ayah cards.
_ParsedAyahs? _parseAyahs(String paragraph, {required int expectedStart}) {
  final matches = _ayahMarker.allMatches(paragraph).toList(growable: false);
  if (matches.length < 3) return null;
  final ayahs = <(int, String)>[];
  var start = 0;
  for (final match in matches) {
    final number = int.parse(match.group(1)!);
    if (number != expectedStart + ayahs.length) return null;
    ayahs.add((number, paragraph.substring(start, match.start).trim()));
    start = match.end;
  }
  if (ayahs.length < 3) return null;
  final trailing = paragraph.substring(start).trim();
  if (trailing.isNotEmpty) {
    final last = ayahs.removeLast();
    ayahs.add((last.$1, '${last.$2} $trailing'.trim()));
  }
  return _ParsedAyahs('', ayahs);
}

/// Renders a section/item body. Quranic surahs (items whose title mentions a
/// surah) are shown as numbered ayah cards, mirroring the narration entries in
/// the Quran tafsir, so the verses stay tidy and separated.
class _BodyView extends StatelessWidget {
  const _BodyView({
    required this.text,
    required this.fontSize,
    this.quranic = false,
  });

  final String text;
  final double fontSize;
  final bool quranic;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (!quranic) return _TextBlock(text: text, fontSize: fontSize);

    final paragraphs = text
        .split('\n\n')
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty);

    final children = <Widget>[];
    // Tracks where the next paragraph's ayah numbering should pick up, since
    // a long surah's body is split across several paragraphs that continue
    // the sequence rather than each restarting at (1).
    var nextAyah = 1;
    for (final paragraph in paragraphs) {
      if (_isBasmala(paragraph)) {
        children.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Text(
              paragraph,
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                fontSize: fontSize,
                height: 1.9,
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
        continue;
      }
      final parsed = _parseAyahs(paragraph, expectedStart: nextAyah);
      if (parsed == null) {
        children.add(_TextBlock(text: paragraph, fontSize: fontSize));
        continue;
      }
      if (parsed.leading.isNotEmpty) {
        children.add(_TextBlock(text: parsed.leading, fontSize: fontSize));
      }
      for (final ayah in parsed.ayahs) {
        children.add(
          _AyahCard(number: ayah.$1, text: ayah.$2, fontSize: fontSize),
        );
      }
      nextAyah = parsed.ayahs.last.$1 + 1;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }
}

class _AyahCard extends StatelessWidget {
  const _AyahCard({
    required this.number,
    required this.text,
    required this.fontSize,
  });

  final int number;
  final String text;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: primary.withValues(alpha: 0.25)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: primary.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Text(
                getArabicNumber(number),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SelectableText(
                text,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontSize: fontSize,
                  height: 1.95,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeBadge extends StatelessWidget {
  const _TypeBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: primary.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: primary,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _QuoteBlock extends StatelessWidget {
  const _QuoteBlock({required this.text, required this.fontSize});

  final String text;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(
          alpha: 0.35,
        ),
        borderRadius: BorderRadius.circular(10),
        border: BorderDirectional(
          start: BorderSide(color: theme.colorScheme.tertiary, width: 3),
        ),
      ),
      child: SelectableText(
        text,
        textDirection: TextDirection.rtl,
        style: TextStyle(
          fontSize: fontSize,
          height: 1.95,
          color: theme.colorScheme.onSurface,
        ),
      ),
    );
  }
}

class _FootnotesBlock extends StatelessWidget {
  const _FootnotesBlock({required this.footnotes});

  final List<MafatihFootnote> footnotes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(
          alpha: 0.25,
        ),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.notes,
                size: 16,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Text(
                'الهوامش',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          for (final footnote in footnotes)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: SelectableText(
                footnote.number.isEmpty
                    ? footnote.text
                    : '(${footnote.number}) ${footnote.text}',
                textDirection: TextDirection.rtl,
                style: theme.textTheme.bodySmall?.copyWith(
                  height: 1.7,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _NoticesBlock extends StatelessWidget {
  const _NoticesBlock({required this.notices});

  final List<String> notices;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.error;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final notice in notices)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, size: 16, color: color),
                  const SizedBox(width: 6),
                  Expanded(
                    child: SelectableText(
                      notice,
                      textDirection: TextDirection.rtl,
                      style: theme.textTheme.bodySmall?.copyWith(
                        height: 1.8,
                        color: theme.colorScheme.onSurface,
                      ),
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

class _TextBlock extends StatelessWidget {
  const _TextBlock({required this.text, required this.fontSize});

  final String text;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return SelectableText(
      text,
      textDirection: TextDirection.rtl,
      style: TextStyle(
        fontSize: fontSize,
        height: 1.95,
        color: Theme.of(context).colorScheme.onSurface,
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline, size: 48, color: theme.colorScheme.error),
          const SizedBox(height: 8),
          const Text('تعذّر تحميل مفاتيح الجنان'),
          const SizedBox(height: 12),
          FilledButton.tonal(
            onPressed: onRetry,
            child: const Text('إعادة المحاولة'),
          ),
        ],
      ),
    );
  }
}
