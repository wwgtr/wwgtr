import 'package:collection/collection.dart';
import 'package:flutter/material.dart';

import 'package:my_quran/app/models/adhan.dart';
import 'package:my_quran/app/services/prayer_times_service.dart';
import 'package:my_quran/app/widgets/liquid_glass/liquid_glass.dart';

/// A settings card for the adhan: enable, choose the reciter, pick the prayers
/// and opt into the adhan notification sound.
class AdhanCard extends StatelessWidget {
  const AdhanCard({
    required this.reciters,
    required this.selectedId,
    required this.enabled,
    required this.enabledPrayers,
    required this.notificationSound,
    required this.downloadedIds,
    required this.downloadProgress,
    required this.nowPlayingId,
    required this.favoriteIds,
    required this.onEnabledChanged,
    required this.onReciterSelected,
    required this.onPrayerToggled,
    required this.onNotificationSoundChanged,
    required this.onPreview,
    required this.onDownload,
    required this.onDelete,
    required this.onToggleFavorite,
    required this.onOpenMuezzinMode,
    super.key,
  });

  final List<AdhanReciter> reciters;
  final String? selectedId;
  final bool enabled;
  final Set<String> enabledPrayers;
  final bool notificationSound;
  final Set<String> downloadedIds;
  final Map<String, double> downloadProgress;
  final String? nowPlayingId;
  final Set<String> favoriteIds;
  final ValueChanged<bool> onEnabledChanged;
  final ValueChanged<AdhanReciter> onReciterSelected;
  final void Function(String key, {required bool value}) onPrayerToggled;
  final ValueChanged<bool> onNotificationSoundChanged;
  final ValueChanged<AdhanReciter> onPreview;
  final ValueChanged<AdhanReciter> onDownload;
  final ValueChanged<AdhanReciter> onDelete;
  final ValueChanged<AdhanReciter> onToggleFavorite;
  final VoidCallback onOpenMuezzinMode;

  AdhanReciter? get _selected {
    if (reciters.isEmpty) return null;
    return reciters.firstWhere(
      (r) => r.id == selectedId,
      orElse: () => reciters.first,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selected = _selected;
    final playing = nowPlayingId == null
        ? null
        : reciters.where((r) => r.id == nowPlayingId).firstOrNull;

    return GlassCard(
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          SwitchListTile(
            secondary: const Icon(Icons.campaign_outlined),
            title: const Text('الأذان عند دخول الوقت'),
            subtitle: const Text(
              'يُشغَّل الأذان داخل التطبيق عند حلول وقت الصلاة',
            ),
            value: enabled,
            onChanged: reciters.isEmpty ? null : onEnabledChanged,
          ),
          if (enabled && selected != null) ...[
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.record_voice_over_outlined),
              title: Text(selected.name),
              subtitle: Text(
                downloadedIds.contains(selected.id)
                    ? 'محفوظ للاستماع دون اتصال'
                    : 'اضغط لاختيار المؤذن أو تنزيله',
              ),
              trailing: const Icon(Icons.keyboard_arrow_left),
              onTap: () => _openReciters(context),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'الصلوات التي يُرفع فيها الأذان',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final key in mainPrayerKeys)
                        FilterChip(
                          label: Text(prayerLabels[key] ?? key),
                          selected: enabledPrayers.contains(key),
                          onSelected: (v) => onPrayerToggled(key, value: v),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            SwitchListTile(
              secondary: const Icon(Icons.notifications_active_outlined),
              title: const Text('استخدام الأذان لصوت الإشعار'),
              subtitle: const Text(
                'يعمل والتطبيق مغلق (نغمة الأذان الافتراضية المضمّنة)',
              ),
              value: notificationSound,
              onChanged: onNotificationSoundChanged,
            ),
            if (playing != null)
              ListTile(
                leading: Icon(
                  Icons.graphic_eq,
                  color: theme.colorScheme.primary,
                ),
                title: Text('يُشغَّل الآن: ${playing.name}'),
                trailing: IconButton(
                  tooltip: 'إيقاف',
                  icon: const Icon(Icons.stop_circle_outlined),
                  onPressed: () => onPreview(playing),
                ),
              ),
          ],
          if (reciters.isNotEmpty) ...[
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.mosque_outlined),
              title: const Text('وضع المؤذن'),
              subtitle: const Text(
                'أوقات الصلاة وقائمة سريعة لرفع الأذان في المسجد أو الحسينية',
              ),
              trailing: const Icon(Icons.keyboard_arrow_left),
              onTap: onOpenMuezzinMode,
            ),
          ],
        ],
      ),
    );
  }

  void _openReciters(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _ReciterSheet(
        reciters: reciters,
        selectedId: selectedId,
        downloadedIds: downloadedIds,
        downloadProgress: downloadProgress,
        nowPlayingId: nowPlayingId,
        favoriteIds: favoriteIds,
        onSelect: onReciterSelected,
        onPreview: onPreview,
        onDownload: onDownload,
        onDelete: onDelete,
        onToggleFavorite: onToggleFavorite,
      ),
    );
  }
}

class _ReciterSheet extends StatefulWidget {
  const _ReciterSheet({
    required this.reciters,
    required this.selectedId,
    required this.downloadedIds,
    required this.downloadProgress,
    required this.nowPlayingId,
    required this.favoriteIds,
    required this.onSelect,
    required this.onPreview,
    required this.onDownload,
    required this.onDelete,
    required this.onToggleFavorite,
  });

  final List<AdhanReciter> reciters;
  final String? selectedId;
  final Set<String> downloadedIds;
  final Map<String, double> downloadProgress;
  final String? nowPlayingId;
  final Set<String> favoriteIds;
  final ValueChanged<AdhanReciter> onSelect;
  final ValueChanged<AdhanReciter> onPreview;
  final ValueChanged<AdhanReciter> onDownload;
  final ValueChanged<AdhanReciter> onDelete;
  final ValueChanged<AdhanReciter> onToggleFavorite;

  @override
  State<_ReciterSheet> createState() => _ReciterSheetState();
}

class _ReciterSheetState extends State<_ReciterSheet> {
  bool _favoritesOnly = false;
  late final Set<String> _favorites = {...widget.favoriteIds};

  void _toggleFavorite(AdhanReciter reciter) {
    setState(() {
      if (!_favorites.add(reciter.id)) _favorites.remove(reciter.id);
    });
    widget.onToggleFavorite(reciter);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final favorites = widget.reciters
        .where((r) => _favorites.contains(r.id))
        .toList(growable: false);
    final list = _favoritesOnly
        ? favorites
        : [
            ...favorites,
            ...widget.reciters.where((r) => !_favorites.contains(r.id)),
          ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'اختر المؤذن',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                '${widget.reciters.length} مؤذناً',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              ChoiceChip(
                label: const Text('الكل'),
                selected: !_favoritesOnly,
                onSelected: (_) => setState(() => _favoritesOnly = false),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: Text('المفضلة (${favorites.length})'),
                selected: _favoritesOnly,
                onSelected: (_) => setState(() => _favoritesOnly = true),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Flexible(
          child: list.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    'لا يوجد مؤذنون في المفضلة بعد.\n'
                    'اضغط النجمة بجانب أي مؤذن لإضافته.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                )
              : ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.only(bottom: 16),
                  children: [
                    for (final reciter in list) _tile(context, reciter),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _tile(BuildContext context, AdhanReciter reciter) {
    final theme = Theme.of(context);
    final isSelected = reciter.id == widget.selectedId;
    final isDownloaded = widget.downloadedIds.contains(reciter.id);
    final progress = widget.downloadProgress[reciter.id];
    final isPlaying = reciter.id == widget.nowPlayingId;
    final isFavorite = _favorites.contains(reciter.id);

    return ListTile(
      selected: isSelected,
      leading: Icon(
        isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
        color: isSelected ? theme.colorScheme.primary : null,
      ),
      title: Text(reciter.name),
      subtitle: Text(
        progress != null
            ? 'جارٍ التنزيل… ${(progress * 100).round()}%'
            : isDownloaded
            ? 'محفوظ دون اتصال'
            : 'اضغط للاختيار',
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: isFavorite ? 'إزالة من المفضلة' : 'إضافة إلى المفضلة',
            icon: Icon(
              isFavorite ? Icons.star : Icons.star_border,
              color: isFavorite ? theme.colorScheme.primary : null,
            ),
            onPressed: () => _toggleFavorite(reciter),
          ),
          if (progress != null)
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            IconButton(
              tooltip: isDownloaded
                  ? 'حذف التنزيل'
                  : 'تنزيل للاستماع دون اتصال',
              icon: Icon(
                isDownloaded ? Icons.delete_outline : Icons.download_outlined,
              ),
              onPressed: () => isDownloaded
                  ? widget.onDelete(reciter)
                  : widget.onDownload(reciter),
            ),
          IconButton(
            tooltip: isPlaying ? 'إيقاف' : 'تجربة',
            icon: Icon(
              isPlaying ? Icons.stop_circle : Icons.play_circle_outline,
            ),
            onPressed: () => widget.onPreview(reciter),
          ),
        ],
      ),
      onTap: () => widget.onSelect(reciter),
    );
  }
}
