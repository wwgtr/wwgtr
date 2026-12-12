import 'dart:async';

import 'package:flutter/material.dart';

import 'package:my_quran/app/models/duaa.dart';
import 'package:my_quran/app/pages/duaa_detail_page.dart';
import 'package:my_quran/app/services/duaa_favorites_service.dart';
import 'package:my_quran/app/utils.dart';
import 'package:my_quran/app/widgets/liquid_glass/liquid_glass.dart';

/// Browses the bundled duas and ziyarat with search, filters and favourites.
class IslamicDuaaTab extends StatefulWidget {
  const IslamicDuaaTab({required this.book, this.initialCategory, super.key});

  final DuaaBook? book;
  final DuaaCategory? initialCategory;

  @override
  State<IslamicDuaaTab> createState() => _IslamicDuaaTabState();
}

class _IslamicDuaaTabState extends State<IslamicDuaaTab> {
  final TextEditingController _searchController = TextEditingController();
  final DuaaFavoritesService _favoritesService = DuaaFavoritesService();

  DuaaCategory? _category;
  String? _imam;
  bool _favoritesOnly = false;
  String _query = '';
  Set<String> _favorites = const {};
  Map<String, String> _haystack = const {};

  @override
  void initState() {
    super.initState();
    _category = widget.initialCategory;
    _buildHaystack();
    unawaited(_loadFavorites());
  }

  @override
  void didUpdateWidget(IslamicDuaaTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.book != widget.book) _buildHaystack();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _buildHaystack() {
    final book = widget.book;
    if (book == null) return;
    _haystack = {
      for (final entry in book.items)
        entry.id: normalizeArabic(
          '${entry.title} ${entry.text} ${entry.source ?? ''}',
        ),
    };
  }

  Future<void> _loadFavorites() async {
    final favorites = await _favoritesService.load();
    if (mounted) setState(() => _favorites = favorites);
  }

  List<DuaaEntry> get _filtered {
    final book = widget.book;
    if (book == null) return const [];
    final query = normalizeArabic(_query.trim());
    return book.items
        .where((entry) {
          if (_category != null && entry.category != _category) return false;
          if (_imam != null && entry.imam != _imam) return false;
          if (_favoritesOnly && !_favorites.contains(entry.id)) return false;
          if (query.isNotEmpty) {
            final haystack =
                _haystack[entry.id] ?? normalizeArabic(entry.title);
            if (!haystack.contains(query)) return false;
          }
          return true;
        })
        .toList(growable: false);
  }

  Future<void> _open(DuaaEntry entry) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => DuaaDetailPage(
          entry: entry,
          favorite: _favorites.contains(entry.id),
        ),
      ),
    );
    await _loadFavorites();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final book = widget.book;

    if (book == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final items = _filtered;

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
              hintText: 'ابحث في الأدعية والزيارات والمناجاة',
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
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            children: [
              FilterChip(
                label: const Text('الكل'),
                selected: _category == null && !_favoritesOnly,
                onSelected: (_) => setState(() {
                  _category = null;
                  _imam = null;
                  _favoritesOnly = false;
                }),
              ),
              const SizedBox(width: 8),
              for (final category in DuaaCategory.values) ...[
                FilterChip(
                  label: Text(category.label),
                  selected: _category == category,
                  onSelected: (_) => setState(() {
                    _category = category;
                    _imam = null;
                    _favoritesOnly = false;
                  }),
                ),
                const SizedBox(width: 8),
              ],
              FilterChip(
                avatar: Icon(
                  _favoritesOnly ? Icons.favorite : Icons.favorite_border,
                  size: 16,
                ),
                label: const Text('المفضلة'),
                selected: _favoritesOnly,
                onSelected: (selected) => setState(() {
                  _favoritesOnly = selected;
                  if (selected) {
                    _category = null;
                    _imam = null;
                  }
                }),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
          child: Row(
            children: [
              Text(
                '${getArabicNumber(items.length)} نتيجة',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              if (book.imams.isNotEmpty)
                DropdownButtonHideUnderline(
                  child: DropdownButton<String?>(
                    value: _imam,
                    isDense: true,
                    borderRadius: BorderRadius.circular(14),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    icon: const Icon(Icons.filter_alt_outlined, size: 16),
                    items: [
                      const DropdownMenuItem<String?>(
                        child: Text('كل المعصومين'),
                      ),
                      for (final imam in book.imams)
                        DropdownMenuItem<String?>(
                          value: imam,
                          child: Text(imam),
                        ),
                    ],
                    onChanged: (value) => setState(() => _imam = value),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? _emptyState(theme)
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final entry = items[index];
                    return _DuaaTile(
                      entry: entry,
                      favorite: _favorites.contains(entry.id),
                      onTap: () => _open(entry),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _emptyState(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _favoritesOnly ? Icons.favorite_border : Icons.search_off,
            size: 48,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 8),
          Text(
            _favoritesOnly
                ? 'لا توجد عناصر في المفضلة'
                : 'لا توجد نتائج مطابقة',
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _DuaaTile extends StatelessWidget {
  const _DuaaTile({
    required this.entry,
    required this.favorite,
    required this.onTap,
  });

  final DuaaEntry entry;
  final bool favorite;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final icon = switch (entry.category) {
      DuaaCategory.dua => Icons.volunteer_activism_outlined,
      DuaaCategory.sahifa => Icons.auto_stories_outlined,
      DuaaCategory.munajat => Icons.favorite_outline,
      DuaaCategory.wasaya => Icons.history_edu_outlined,
      DuaaCategory.ziyarat => Icons.mosque_outlined,
    };

    return GlassCard(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.primaryContainer,
          child: Icon(
            icon,
            size: 20,
            color: theme.colorScheme.onPrimaryContainer,
          ),
        ),
        title: Text(entry.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          entry.preview,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (favorite)
              Icon(Icons.favorite, size: 16, color: theme.colorScheme.error),
            if (entry.hasAudio) ...[
              const SizedBox(width: 6),
              Icon(
                Icons.headphones_outlined,
                size: 18,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
