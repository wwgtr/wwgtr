import 'dart:async';

import 'package:flutter/material.dart';

import 'package:my_quran/app/models/adhan.dart';
import 'package:my_quran/app/pages/muezzin_mode_page.dart';
import 'package:my_quran/app/services/adhan_player_service.dart';
import 'package:my_quran/app/services/adhan_scheduler.dart';
import 'package:my_quran/app/services/adhan_service.dart';
import 'package:my_quran/app/services/notification_service.dart';
import 'package:my_quran/app/services/prayer_times_service.dart';
import 'package:my_quran/app/services/system_service.dart';
import 'package:my_quran/app/widgets/adhan_card.dart';

/// Self-contained adhan settings backed by [AdhanService]. Shared by the
/// Islamic hub and the app settings screen.
class AdhanSettingsPanel extends StatefulWidget {
  const AdhanSettingsPanel({super.key});

  @override
  State<AdhanSettingsPanel> createState() => _AdhanSettingsPanelState();
}

class _AdhanSettingsPanelState extends State<AdhanSettingsPanel> {
  final AdhanService _adhanService = AdhanService();
  final NotificationService _notificationService = NotificationService();

  List<AdhanReciter> _reciters = const [];
  String? _reciterId;
  bool _enabled = false;
  Set<String> _prayers = mainPrayerKeys.toSet();
  bool _notifySound = false;
  final Set<String> _downloaded = {};
  final Map<String, double> _progress = {};
  Set<String> _favorites = {};
  String? _nowPlayingId;
  bool _silence = false;
  bool _dndGranted = false;

  @override
  void initState() {
    super.initState();
    AdhanPlayerService().nowPlaying.addListener(_onNowPlaying);
    unawaited(_load());
  }

  @override
  void dispose() {
    AdhanPlayerService().nowPlaying.removeListener(_onNowPlaying);
    super.dispose();
  }

  void _onNowPlaying() {
    if (!mounted) return;
    setState(() => _nowPlayingId = AdhanPlayerService().nowPlaying.value?.id);
  }

  Future<void> _load() async {
    try {
      final reciters = await _adhanService.reciters();
      final id = await _adhanService.selectedReciterId();
      final on = await _adhanService.enabled();
      final prayers = await _adhanService.enabledPrayers();
      final notifySound = await _adhanService.notificationSoundEnabled();
      final favorites = await _adhanService.favoriteIds();
      final silence = await _adhanService.silenceDuringAdhan();
      final dndGranted = await const SystemService().isDndAccessGranted();

      final downloaded = <String>{};
      for (final reciter in reciters) {
        if (await _adhanService.localFile(reciter) != null) {
          downloaded.add(reciter.id);
        }
      }

      if (!mounted) return;
      setState(() {
        _reciters = reciters;
        _reciterId = id ?? (reciters.isEmpty ? null : reciters.first.id);
        _enabled = on;
        _prayers = prayers;
        _notifySound = notifySound;
        _favorites = favorites;
        _silence = silence;
        _dndGranted = dndGranted;
        _downloaded
          ..clear()
          ..addAll(downloaded);
      });
    } catch (_) {
      // Platform (e.g. web) unavailable: keep the default settings.
    }
  }

  Future<void> _toggleEnabled(bool value) async {
    await _adhanService.setEnabled(value: value);
    if (mounted) setState(() => _enabled = value);
    if (value) {
      await _notificationService.requestPermissions();
      await AdhanScheduler().reschedule();
    } else {
      await AdhanPlayerService().stop();
    }
  }

  Future<void> _selectReciter(AdhanReciter reciter) async {
    await _adhanService.setSelectedReciterId(reciter.id);
    if (mounted) setState(() => _reciterId = reciter.id);
    await AdhanScheduler().reschedule();
  }

  Future<void> _togglePrayer(String key, {required bool value}) async {
    final next = Set<String>.from(_prayers);
    if (value) {
      next.add(key);
    } else {
      next.remove(key);
    }
    await _adhanService.setEnabledPrayers(next);
    if (mounted) setState(() => _prayers = next);
    await AdhanScheduler().reschedule();
  }

  Future<void> _toggleNotificationSound(bool value) async {
    await _adhanService.setNotificationSoundEnabled(value: value);
    if (mounted) setState(() => _notifySound = value);
    await AdhanScheduler().reschedule();
  }

  Future<void> _toggleSilence(bool value) async {
    await _adhanService.setSilenceDuringAdhan(value: value);
    if (!mounted) return;
    setState(() => _silence = value);
    if (value) {
      if (!_dndGranted) await _grantDnd();
      // The next prayer reschedule (app resume, or the toggle above) arms
      // the background silence; nothing to do here beyond that.
    } else {
      // Take effect immediately rather than waiting for the next reschedule
      // -- the user just asked for their phone to stop being silenced.
      await const SystemService().cancelAdhanDnd();
    }
  }

  Future<void> _grantDnd() async {
    await const SystemService().openDndAccessSettings();
    final granted = await const SystemService().isDndAccessGranted();
    if (mounted) setState(() => _dndGranted = granted);
  }

  Future<void> _preview(AdhanReciter reciter) async {
    final player = AdhanPlayerService();
    if (player.nowPlaying.value?.id == reciter.id) {
      await player.stop();
    } else {
      await player.play(reciter);
    }
  }

  Future<void> _download(AdhanReciter reciter) async {
    if (_progress.containsKey(reciter.id)) return;
    setState(() => _progress[reciter.id] = 0);
    final file = await _adhanService.download(
      reciter,
      onProgress: (progress) {
        if (mounted) setState(() => _progress[reciter.id] = progress);
      },
    );
    if (!mounted) return;
    setState(() {
      _progress.remove(reciter.id);
      if (file != null) _downloaded.add(reciter.id);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(file != null ? 'تم تنزيل الأذان' : 'تعذّر تنزيل الأذان'),
      ),
    );
  }

  Future<void> _delete(AdhanReciter reciter) async {
    await _adhanService.deleteReciter(reciter);
    if (mounted) setState(() => _downloaded.remove(reciter.id));
  }

  Future<void> _toggleFavorite(AdhanReciter reciter) async {
    final added = await _adhanService.toggleFavorite(reciter.id);
    if (!mounted) return;
    setState(() {
      if (added) {
        _favorites = {..._favorites, reciter.id};
      } else {
        _favorites = {..._favorites}..remove(reciter.id);
      }
    });
  }

  void _openMuezzinMode() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const MuezzinModePage()));
  }

  @override
  Widget build(BuildContext context) {
    if (_reciters.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdhanCard(
          reciters: _reciters,
          selectedId: _reciterId,
          enabled: _enabled,
          enabledPrayers: _prayers,
          notificationSound: _notifySound,
          downloadedIds: _downloaded,
          downloadProgress: _progress,
          nowPlayingId: _nowPlayingId,
          favoriteIds: _favorites,
          onEnabledChanged: _toggleEnabled,
          onReciterSelected: _selectReciter,
          onPrayerToggled: _togglePrayer,
          onNotificationSoundChanged: _toggleNotificationSound,
          onPreview: _preview,
          onDownload: _download,
          onDelete: _delete,
          onToggleFavorite: _toggleFavorite,
          onOpenMuezzinMode: _openMuezzinMode,
        ),
        const SizedBox(height: 12),
        _silenceTile(context),
      ],
    );
  }

  Widget _silenceTile(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          SwitchListTile(
            value: _silence,
            onChanged: _toggleSilence,
            secondary: const Icon(Icons.do_not_disturb_on_outlined),
            title: const Text('كتم الإشعارات والاتصال أثناء الأذان'),
            subtitle: const Text(
              'يُسكت رنين المكالمات والتنبيهات طوال مدة الأذان ثم يعيدها.',
            ),
          ),
          if (_silence && !_dndGranted)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'لم يُمنح التطبيق صلاحية «عدم الإزعاج» بعد، ولن يتمكن من '
                    'كتم الاتصالات دونها.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.tonalIcon(
                    onPressed: _grantDnd,
                    icon: const Icon(Icons.settings_outlined),
                    label: const Text('منح الصلاحية من إعدادات النظام'),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
