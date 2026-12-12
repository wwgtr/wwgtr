import 'package:flutter/material.dart';
import 'package:my_quran/app/models/reciter.dart';
import 'package:my_quran/app/services/recitation_player_service.dart';
import 'package:my_quran/app/services/recitation_service.dart';
import 'package:my_quran/app/utils.dart';
import 'package:my_quran/quran/quran.dart';
import 'package:my_quran/app/widgets/liquid_glass/liquid_glass.dart';

/// Listening section: choose a reciter, stream a whole surah and download
/// surahs on demand for offline listening.
class IslamicListenTab extends StatefulWidget {
  const IslamicListenTab({super.key});

  @override
  State<IslamicListenTab> createState() => _IslamicListenTabState();
}

class _IslamicListenTabState extends State<IslamicListenTab> {
  final RecitationPlayerService _player = RecitationPlayerService.instance;
  final RecitationService _service = RecitationService();
  final TextEditingController _searchController = TextEditingController();

  Set<int> _downloaded = const {};
  String _query = '';

  @override
  void initState() {
    super.initState();
    _player.addListener(_onChanged);
    _searchController.addListener(
      () => setState(() => _query = _searchController.text.trim()),
    );
    _player.init().then((_) => _refreshDownloaded());
  }

  @override
  void dispose() {
    _player.removeListener(_onChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _refreshDownloaded() async {
    final reciter = _player.reciter;
    final downloaded = await _service.downloadedSurahs(reciter);
    if (mounted && reciter.id == _player.reciter.id) {
      setState(() => _downloaded = downloaded);
    }
  }

  Future<void> _pickReciter() async {
    final selected = await showModalBottomSheet<Reciter>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxHeight: 680),
      builder: (_) => _ReciterSearchSheet(current: _player.reciter),
    );
    if (selected != null) {
      await _player.setReciter(selected);
      await _refreshDownloaded();
    }
  }

  Future<void> _openDownloadSheet(int surah) async {
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _DownloadSurahSheet(
        reciter: _player.reciter,
        surah: surah,
        service: _service,
        onChanged: _refreshDownloaded,
      ),
    );
    await _refreshDownloaded();
  }

  void _toggleSurah(int surah) {
    final activeSurah = _player.surah;
    if (_player.isActive && activeSurah == surah) {
      _player.togglePlay();
    } else {
      _player.playSurah(surah);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reciter = _player.reciter;
    final surahs = <int>[
      for (var surah = 1; surah <= Quran.totalSurahCount; surah++)
        if (_matches(surah)) surah,
    ];

    return Column(
      children: [
        _buildReciterCard(theme, reciter),
        if (_player.isActive) _buildPlayerCard(theme),
        _buildSearchField(theme),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.only(bottom: 12),
            itemCount: surahs.length,
            itemBuilder: (context, index) =>
                _buildSurahTile(theme, surahs[index]),
          ),
        ),
      ],
    );
  }

  bool _matches(int surah) {
    if (_query.isEmpty) return true;
    final name = Quran.instance.getSurahNameArabic(surah);
    return name.contains(_query) || surah == int.tryParse(_query);
  }

  Widget _buildReciterCard(ThemeData theme, Reciter reciter) {
    return GlassCard(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 6),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.primaryContainer,
          child: Icon(
            Icons.record_voice_over_outlined,
            color: theme.colorScheme.onPrimaryContainer,
          ),
        ),
        title: const Text('القارئ'),
        subtitle: Text(
          reciter.style == null
              ? reciter.arabicName
              : '${reciter.arabicName} (${reciter.style})',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: TextButton.icon(
          onPressed: _pickReciter,
          icon: const Icon(Icons.swap_horiz, size: 18),
          label: const Text('تغيير'),
        ),
      ),
    );
  }

  Widget _buildPlayerCard(ThemeData theme) {
    final surah = _player.surah;
    return GlassCard(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'سورة ${Quran.instance.getSurahNameArabic(surah)}'
                    ' — الآية ${getArabicNumber(_player.ayah)}',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (_player.isLoading)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.4),
                  ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: 'السابق',
                  onPressed: _player.previous,
                  icon: const Icon(Icons.skip_previous),
                ),
                FilledButton(
                  onPressed: _player.togglePlay,
                  style: FilledButton.styleFrom(
                    shape: const CircleBorder(),
                    padding: const EdgeInsets.all(12),
                  ),
                  child: Icon(
                    _player.isPlaying ? Icons.pause : Icons.play_arrow,
                  ),
                ),
                IconButton(
                  tooltip: 'التالي',
                  onPressed: _player.next,
                  icon: const Icon(Icons.skip_next),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'إيقاف',
                  onPressed: _player.stop,
                  icon: const Icon(Icons.stop_circle_outlined),
                ),
              ],
            ),
            if (_player.error != null)
              Text(
                _player.error!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
                textAlign: TextAlign.center,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchField(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      child: TextField(
        controller: _searchController,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          isDense: true,
          prefixIcon: const Icon(Icons.search),
          hintText: 'ابحث عن سورة',
          suffixIcon: _query.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: _searchController.clear,
                ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  Widget _buildSurahTile(ThemeData theme, int surah) {
    final total = Quran.instance.getVerseCount(surah);
    final isCurrent = _player.isActive && _player.surah == surah;
    final isDownloaded = _downloaded.contains(surah);

    return ListTile(
      selected: isCurrent,
      leading: IconButton(
        tooltip: isCurrent && _player.isPlaying ? 'إيقاف مؤقت' : 'تشغيل',
        onPressed: () => _toggleSurah(surah),
        icon: Icon(
          isCurrent && _player.isPlaying
              ? Icons.pause_circle_filled
              : Icons.play_circle_outline,
          size: 30,
          color: isCurrent ? theme.colorScheme.primary : null,
        ),
      ),
      title: Text('سورة ${Quran.instance.getSurahNameArabic(surah)}'),
      subtitle: Text(
        '${getArabicNumber(total)} آية'
        '${isDownloaded ? ' • محمّلة' : ''}',
      ),
      trailing: IconButton(
        tooltip: 'التحميل للاستماع دون اتصال',
        onPressed: () => _openDownloadSheet(surah),
        icon: Icon(
          isDownloaded ? Icons.download_done_outlined : Icons.download_outlined,
          color: isDownloaded ? theme.colorScheme.primary : null,
        ),
      ),
    );
  }
}

class _ReciterSearchSheet extends StatefulWidget {
  const _ReciterSearchSheet({required this.current});

  final Reciter current;

  @override
  State<_ReciterSearchSheet> createState() => _ReciterSearchSheetState();
}

class _ReciterSearchSheetState extends State<_ReciterSearchSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reciters = Reciter.all.where(_matches).toList(growable: false);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Icon(
                Icons.record_voice_over_outlined,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'اختيار القارئ',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                '${getArabicNumber(Reciter.all.length)} قارئ',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: TextField(
            autofocus: true,
            onChanged: (value) => setState(() => _query = value.trim()),
            decoration: const InputDecoration(
              isDense: true,
              prefixIcon: Icon(Icons.search),
              hintText: 'ابحث باسم القارئ',
              border: OutlineInputBorder(),
            ),
          ),
        ),
        Flexible(
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: reciters.length,
            itemBuilder: (context, index) {
              final reciter = reciters[index];
              final selected = reciter.id == widget.current.id;
              return ListTile(
                dense: true,
                selected: selected,
                leading: Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: selected ? theme.colorScheme.primary : null,
                ),
                title: Text(reciter.arabicName),
                subtitle: Text(reciter.englishName),
                trailing: reciter.style == null
                    ? null
                    : Text(
                        reciter.style!,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                onTap: () => Navigator.of(context).pop(reciter),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  bool _matches(Reciter reciter) {
    if (_query.isEmpty) return true;
    final query = _query.toLowerCase();
    return reciter.arabicName.contains(_query) ||
        reciter.englishName.toLowerCase().contains(query);
  }
}

class _DownloadSurahSheet extends StatefulWidget {
  const _DownloadSurahSheet({
    required this.reciter,
    required this.surah,
    required this.service,
    required this.onChanged,
  });

  final Reciter reciter;
  final int surah;
  final RecitationService service;
  final Future<void> Function() onChanged;

  @override
  State<_DownloadSurahSheet> createState() => _DownloadSurahSheetState();
}

class _DownloadSurahSheetState extends State<_DownloadSurahSheet> {
  bool _downloading = false;
  double _progress = 0;
  int _downloadedCount = 0;

  int get _total => Quran.instance.getVerseCount(widget.surah);

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final count = await widget.service.downloadedCount(
      widget.reciter,
      widget.surah,
      _total,
    );
    if (mounted) setState(() => _downloadedCount = count);
  }

  Future<void> _download() async {
    setState(() {
      _downloading = true;
      _progress = 0;
    });
    await widget.service.downloadSurah(
      widget.reciter,
      widget.surah,
      totalAyahs: _total,
      onProgress: (done, all) {
        if (mounted) setState(() => _progress = done / all);
      },
    );
    await _refresh();
    await widget.onChanged();
    if (mounted) setState(() => _downloading = false);
  }

  Future<void> _delete() async {
    await widget.service.deleteSurah(widget.reciter, widget.surah);
    await _refresh();
    await widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = Quran.instance.getSurahNameArabic(widget.surah);
    final complete = _downloadedCount >= _total;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.download_for_offline_outlined),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'تحميل سورة $name',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'القارئ: ${widget.reciter.displayName}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          if (_downloading) ...[
            LinearProgressIndicator(value: _progress),
            const SizedBox(height: 8),
            Text(
              'جارٍ التحميل... '
              '${getArabicNumber((_progress * _total).round())} / '
              '${getArabicNumber(_total)}',
              style: theme.textTheme.bodySmall,
            ),
          ] else ...[
            Text(
              complete
                  ? 'السورة محمّلة بالكامل للاستماع دون اتصال.'
                  : '${getArabicNumber(_downloadedCount)} / '
                        '${getArabicNumber(_total)} آية محمّلة.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: complete ? null : _download,
                    icon: const Icon(Icons.download, size: 18),
                    label: Text(complete ? 'مكتملة' : 'تحميل السورة'),
                  ),
                ),
                if (_downloadedCount > 0) ...[
                  const SizedBox(width: 10),
                  OutlinedButton.icon(
                    onPressed: _delete,
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('حذف'),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}
