import 'package:flutter/material.dart';
import 'package:my_quran/app/models/reciter.dart';
import 'package:my_quran/app/services/recitation_player_service.dart';
import 'package:my_quran/app/services/recitation_service.dart';
import 'package:my_quran/app/utils.dart';
import 'package:my_quran/quran/quran.dart';

/// Opens the reciter picker / recitation settings bottom sheet.
Future<void> showReciterSheet(
  BuildContext context, {
  required RecitationPlayerService service,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    constraints: const BoxConstraints(maxHeight: 640),
    builder: (_) => _ReciterSheet(service: service),
  );
}

class _ReciterSheet extends StatefulWidget {
  const _ReciterSheet({required this.service});

  final RecitationPlayerService service;

  @override
  State<_ReciterSheet> createState() => _ReciterSheetState();
}

class _ReciterSheetState extends State<_ReciterSheet> {
  final RecitationService _recitationService = RecitationService();

  double _downloadProgress = 0;
  bool _downloading = false;
  int _downloadedCount = 0;

  @override
  void initState() {
    super.initState();
    widget.service.addListener(_onChanged);
    _refreshDownloaded();
  }

  @override
  void dispose() {
    widget.service.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _refreshDownloaded() async {
    final surah = widget.service.surah;
    final total = Quran.instance.getVerseCount(surah);
    final count = await _recitationService.downloadedCount(
      widget.service.reciter,
      surah,
      total,
    );
    if (mounted) setState(() => _downloadedCount = count);
  }

  Future<void> _downloadSurah() async {
    final surah = widget.service.surah;
    final total = Quran.instance.getVerseCount(surah);
    setState(() {
      _downloading = true;
      _downloadProgress = 0;
    });
    await _recitationService.downloadSurah(
      widget.service.reciter,
      surah,
      totalAyahs: total,
      onProgress: (done, all) {
        if (mounted) setState(() => _downloadProgress = done / all);
      },
    );
    await _refreshDownloaded();
    if (mounted) setState(() => _downloading = false);
  }

  Future<void> _deleteSurah() async {
    await _recitationService.deleteSurah(
      widget.service.reciter,
      widget.service.surah,
    );
    await _refreshDownloaded();
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.service;
    final theme = Theme.of(context);
    final surahNumber = service.surah;
    final total = Quran.instance.getVerseCount(surahNumber);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              Icon(
                Icons.record_voice_over_outlined,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'القارئ والتلاوة',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                'حفص عن عاصم',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Flexible(
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: Reciter.all.length,
            itemBuilder: (context, index) {
              final reciter = Reciter.all[index];
              final selected = reciter.id == service.reciter.id;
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
                onTap: () {
                  service.setReciter(reciter);
                  _refreshDownloaded();
                },
              );
            },
          ),
        ),
        const Divider(height: 1),
        _buildControls(context, service),
        _buildOfflineSection(context, surahNumber, total),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildControls(BuildContext context, RecitationPlayerService service) {
    final theme = Theme.of(context);
    const repeatOptions = <int>[0, 1, 2, 4, 6, 9];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.repeat, size: 18),
              const SizedBox(width: 8),
              Text('تكرار الآية', style: theme.textTheme.bodyMedium),
              const Spacer(),
              Wrap(
                spacing: 6,
                children: [
                  for (final option in repeatOptions)
                    ChoiceChip(
                      label: Text(option == 0 ? 'بدون' : '×${option + 1}'),
                      selected: service.repeatCount == option,
                      onSelected: (_) => service.setRepeatCount(option),
                    ),
                  ChoiceChip(
                    label: const Text('∞'),
                    selected:
                        service.repeatCount ==
                        RecitationPlayerService.infiniteRepeat,
                    onSelected: (_) => service.setRepeatCount(
                      RecitationPlayerService.infiniteRepeat,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.speed, size: 18),
              const SizedBox(width: 8),
              Text('السرعة', style: theme.textTheme.bodyMedium),
              const Spacer(),
              for (final speed in const [0.75, 1.0, 1.25, 1.5])
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: ChoiceChip(
                    label: Text('${speed}x'),
                    selected: (service.speed - speed).abs() < 0.01,
                    onSelected: (_) => service.setSpeed(speed),
                  ),
                ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            value: service.autoScroll,
            title: const Text('التمرير التلقائي مع التلاوة'),
            onChanged: (value) => service.setAutoScroll(value: value),
          ),
        ],
      ),
    );
  }

  Widget _buildOfflineSection(BuildContext context, int surah, int total) {
    final theme = Theme.of(context);
    final reciterName = widget.service.reciter.arabicName;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.download_for_offline_outlined, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'تحميل سورة ${Quran.instance.getSurahNameArabic(surah)} '
                  '($reciterName) للاستماع دون اتصال',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_downloading)
            LinearProgressIndicator(value: _downloadProgress)
          else
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${getArabicNumber(_downloadedCount)} / '
                    '${getArabicNumber(total)} آية محمّلة',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: _downloadSurah,
                  icon: const Icon(Icons.download, size: 18),
                  label: const Text('تحميل السورة'),
                ),
                if (_downloadedCount > 0)
                  IconButton(
                    tooltip: 'حذف الملفات المحمّلة',
                    onPressed: _deleteSurah,
                    icon: const Icon(Icons.delete_outline),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
