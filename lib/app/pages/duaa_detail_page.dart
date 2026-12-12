import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import 'package:my_quran/app/models.dart';
import 'package:my_quran/app/models/duaa.dart';
import 'package:my_quran/app/services/duaa_favorites_service.dart';
import 'package:my_quran/app/utils.dart';
import 'package:my_quran/app/widgets/audio_play_button.dart';
import 'package:my_quran/app/widgets/liquid_glass/liquid_glass.dart';

/// Displays the full text of a dua or ziyarah with reading tools.
class DuaaDetailPage extends StatefulWidget {
  const DuaaDetailPage({
    required this.entry,
    required this.favorite,
    super.key,
  });

  final DuaaEntry entry;
  final bool favorite;

  @override
  State<DuaaDetailPage> createState() => _DuaaDetailPageState();
}

class _DuaaDetailPageState extends State<DuaaDetailPage> {
  final DuaaFavoritesService _favorites = DuaaFavoritesService();

  late bool _isFavorite = widget.favorite;
  double _fontSize = 21;

  DuaaEntry get _entry => widget.entry;

  Future<void> _toggleFavorite() async {
    final updated = await _favorites.toggle(_entry.id);
    if (!mounted) return;
    setState(() => _isFavorite = updated.contains(_entry.id));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isFavorite ? 'تمت الإضافة إلى المفضلة' : 'أُزيلت من المفضلة',
        ),
      ),
    );
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _entry.text));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('تم نسخ النص')));
  }

  Future<void> _share() async {
    final buffer = StringBuffer()
      ..writeln(_entry.title)
      ..writeln()
      ..writeln(_entry.text);
    if (_entry.hasSource) buffer.writeln('\nالمصدر: ${_entry.source}');
    await SharePlus.instance.share(ShareParams(text: buffer.toString()));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: GlassAppBar(
        title: Text(_entry.title, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: _isFavorite ? 'إزالة من المفضلة' : 'إضافة إلى المفضلة',
            onPressed: _toggleFavorite,
            icon: Icon(
              _isFavorite ? Icons.favorite : Icons.favorite_border,
              color: _isFavorite ? theme.colorScheme.error : null,
            ),
          ),
          IconButton(
            tooltip: 'نسخ',
            onPressed: _copy,
            icon: const Icon(Icons.copy_all_outlined),
          ),
          IconButton(
            tooltip: 'مشاركة',
            onPressed: _share,
            icon: const Icon(Icons.ios_share),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              Chip(
                visualDensity: VisualDensity.compact,
                avatar: Icon(switch (_entry.category) {
                  DuaaCategory.dua => Icons.volunteer_activism_outlined,
                  DuaaCategory.sahifa => Icons.auto_stories_outlined,
                  DuaaCategory.munajat => Icons.favorite_outline,
                  DuaaCategory.wasaya => Icons.history_edu_outlined,
                  DuaaCategory.ziyarat => Icons.mosque_outlined,
                }, size: 16),
                label: Text(_entry.category.label),
              ),
              if (_entry.hasImam)
                Chip(
                  visualDensity: VisualDensity.compact,
                  avatar: const Icon(Icons.person_outline, size: 16),
                  label: Text(_entry.imam!),
                ),
              if (_entry.hasSource)
                Chip(
                  visualDensity: VisualDensity.compact,
                  avatar: const Icon(Icons.menu_book_outlined, size: 16),
                  label: Text(_entry.source!),
                ),
            ],
          ),
          if (_entry.hasBenefits) ...[
            const SizedBox(height: 12),
            GlassCard(
              color: theme.colorScheme.secondaryContainer,
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.lightbulb_outline,
                      size: 18,
                      color: theme.colorScheme.onSecondaryContainer,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _entry.benefits!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSecondaryContainer,
                          height: 1.6,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (_entry.hasAudio) ...[
            const SizedBox(height: 12),
            AudioPlayButton(url: _entry.audioUrl!, title: _entry.title),
          ],
          const SizedBox(height: 16),
          SelectableText(
            _entry.text,
            textAlign: TextAlign.justify,
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontFamily: FontFamily.rustam.name,
              fontSize: _fontSize,
              height: 2,
            ),
          ),
          const SizedBox(height: 24),
          const Divider(),
          Row(
            children: [
              Icon(
                Icons.format_size,
                size: 20,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Text('حجم الخط', style: theme.textTheme.bodyMedium),
              const Spacer(),
              IconButton.filledTonal(
                tooltip: 'تصغير',
                onPressed: _fontSize <= 16
                    ? null
                    : () => setState(() => _fontSize -= 2),
                icon: const Icon(Icons.remove),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(getArabicNumber(_fontSize.round())),
              ),
              IconButton.filledTonal(
                tooltip: 'تكبير',
                onPressed: _fontSize >= 40
                    ? null
                    : () => setState(() => _fontSize += 2),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
