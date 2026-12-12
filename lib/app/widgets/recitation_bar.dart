import 'dart:async';

import 'package:flutter/material.dart';
import 'package:my_quran/app/services/recitation_player_service.dart';
import 'package:my_quran/app/utils.dart';
import 'package:my_quran/quran/quran.dart';

/// Compact bottom player shown while a recitation session is active.
class RecitationBar extends StatefulWidget {
  const RecitationBar({
    required this.service,
    required this.onOpenReciterSheet,
    required this.onGoToVerse,
    super.key,
  });

  final RecitationPlayerService service;
  final VoidCallback onOpenReciterSheet;
  final VoidCallback onGoToVerse;

  @override
  State<RecitationBar> createState() => _RecitationBarState();
}

class _RecitationBarState extends State<RecitationBar> {
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration>? _durationSub;

  @override
  void initState() {
    super.initState();
    widget.service.addListener(_onChanged);
    _positionSub = widget.service.onPositionChanged.listen((value) {
      if (mounted) setState(() => _position = value);
    });
    _durationSub = widget.service.onDurationChanged.listen((value) {
      if (mounted) setState(() => _duration = value);
    });
  }

  @override
  void dispose() {
    widget.service.removeListener(_onChanged);
    _positionSub?.cancel();
    _durationSub?.cancel();
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.service;
    final theme = Theme.of(context);
    final surahNumber = service.surah;
    final ayah = service.ayah;

    final progress = _duration.inMilliseconds > 0
        ? (_position.inMilliseconds / _duration.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;

    return Material(
      color: theme.colorScheme.surfaceContainerHigh,
      elevation: 8,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 3,
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'السورة',
                  onPressed: widget.onGoToVerse,
                  icon: const Icon(Icons.my_location_outlined),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'سورة ${Quran.instance.getSurahNameArabic(surahNumber)}'
                        ' — الآية ${getArabicNumber(ayah)}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        service.reciter.displayName,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'السابق',
                  onPressed: service.previous,
                  icon: const Icon(Icons.skip_previous),
                ),
                if (service.isLoading)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    ),
                  )
                else
                  Semantics(
                    button: true,
                    label: service.isPlaying ? 'إيقاف مؤقت' : 'تشغيل',
                    child: FilledButton(
                      onPressed: service.togglePlay,
                      style: FilledButton.styleFrom(
                        shape: const CircleBorder(),
                        padding: const EdgeInsets.all(10),
                      ),
                      child: Icon(
                        service.isPlaying ? Icons.pause : Icons.play_arrow,
                      ),
                    ),
                  ),
                IconButton(
                  tooltip: 'التالي',
                  onPressed: service.next,
                  icon: const Icon(Icons.skip_next),
                ),
                IconButton(
                  tooltip: 'القارئ والإعدادات',
                  onPressed: widget.onOpenReciterSheet,
                  icon: const Icon(Icons.record_voice_over_outlined),
                ),
                IconButton(
                  tooltip: 'إيقاف',
                  onPressed: service.stop,
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          if (service.error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                service.error!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
