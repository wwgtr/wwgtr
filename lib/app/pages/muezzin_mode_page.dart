import 'dart:async';

import 'package:flutter/material.dart';

import 'package:my_quran/app/models/adhan.dart';
import 'package:my_quran/app/services/adhan_player_service.dart';
import 'package:my_quran/app/services/adhan_scheduler.dart';
import 'package:my_quran/app/services/adhan_service.dart';
import 'package:my_quran/app/services/hijri_calendar_service.dart';
import 'package:my_quran/app/services/prayer_times_service.dart';
import 'package:my_quran/app/services/system_service.dart';
import 'package:my_quran/app/utils.dart';
import 'package:my_quran/app/widgets/liquid_glass/liquid_glass.dart';

/// A focused screen for the muezzin at the mosque or husseiniya: it shows the
/// day's prayer times and a live countdown, and lets him raise the adhan in one
/// tap from his favorite recordings (offline when saved).
class MuezzinModePage extends StatefulWidget {
  const MuezzinModePage({super.key});

  @override
  State<MuezzinModePage> createState() => _MuezzinModePageState();
}

class _MuezzinModePageState extends State<MuezzinModePage> {
  final PrayerTimesService _prayerService = PrayerTimesService();
  final AdhanService _adhanService = AdhanService();
  final AdhanPlayerService _player = AdhanPlayerService();
  final HijriCalendarService _hijriService = HijriCalendarService();

  Timer? _ticker;
  DateTime _now = DateTime.now();

  PrayerTimesResult? _times;
  ResolvedHijri? _today;
  AdhanReciter? _selected;
  List<AdhanReciter> _favorites = const [];
  String? _playingId;
  bool _autoAdhan = false;
  bool _silence = false;
  bool _dndGranted = false;

  @override
  void initState() {
    super.initState();
    _player.nowPlaying.addListener(_onPlaying);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
    unawaited(_load());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _player.nowPlaying.removeListener(_onPlaying);
    super.dispose();
  }

  void _onPlaying() {
    if (mounted) setState(() => _playingId = _player.nowPlaying.value?.id);
  }

  Future<void> _load() async {
    final now = DateTime.now();
    final cityIndex = await _prayerService.loadCityIndex();
    final methodIndex = await _prayerService.loadMethodIndex();
    final custom = await _prayerService.loadCustomLocation();
    final city = custom ?? prayerCities[cityIndex];
    final method = prayerMethods[methodIndex];

    final times = _prayerService.calculate(
      date: now,
      city: city,
      method: method,
    );
    final today = await _hijriService.resolve(now);
    final selected = await _adhanService.selectedReciter();
    final favorites = await _adhanService.favoriteReciters();
    final autoAdhan = await _adhanService.enabled();
    final silence = await _adhanService.silenceDuringAdhan();
    final dndGranted = await const SystemService().isDndAccessGranted();

    if (!mounted) return;
    setState(() {
      _times = times;
      _today = today;
      _selected = selected;
      _favorites = favorites;
      _autoAdhan = autoAdhan;
      _silence = silence;
      _dndGranted = dndGranted;
    });
  }

  Future<void> _play(AdhanReciter reciter) async {
    if (_player.nowPlaying.value?.id == reciter.id) {
      await _player.stop();
    } else {
      await _player.play(reciter, silence: true);
    }
  }

  Future<void> _toggleAutoAdhan(bool value) async {
    await _adhanService.setEnabled(value: value);
    if (mounted) setState(() => _autoAdhan = value);
    await AdhanScheduler().reschedule();
  }

  Future<void> _toggleSilence(bool value) async {
    await _adhanService.setSilenceDuringAdhan(value: value);
    if (!mounted) return;
    setState(() => _silence = value);
    if (value && !_dndGranted) {
      await _grantDnd();
    }
  }

  Future<void> _grantDnd() async {
    await const SystemService().openDndAccessSettings();
    final granted = await const SystemService().isDndAccessGranted();
    if (mounted) setState(() => _dndGranted = granted);
  }

  @override
  Widget build(BuildContext context) {
    final times = _times;
    final next = times?.nextPrayer(_now);
    final selectedPlaying = _selected != null && _playingId == _selected!.id;

    return Scaffold(
      appBar: GlassAppBar(title: const Text('وضع المؤذن')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_playingId != null) ...[
            _NowPlayingBanner(
              name: _player.nowPlaying.value?.name ?? '',
              onStop: _player.stop,
            ),
            const SizedBox(height: 16),
          ],
          _ClockCard(now: _now, today: _today, cityName: times?.city.name),
          const SizedBox(height: 16),
          if (next != null) ...[
            _NextPrayerCard(now: _now, nextKey: next.key, nextTime: next.value),
            const SizedBox(height: 16),
          ],
          if (times != null) ...[
            _PrayerTimesCard(times: times, nextKey: next?.key),
            const SizedBox(height: 16),
          ],
          FilledButton.icon(
            onPressed: _selected == null ? null : () => _play(_selected!),
            icon: Icon(
              selectedPlaying ? Icons.stop_circle_outlined : Icons.volume_up,
            ),
            label: Text(
              selectedPlaying
                  ? 'إيقاف الأذان'
                  : _selected == null
                  ? 'لا يوجد مؤذن محدد'
                  : 'رفع الأذان الآن',
            ),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              textStyle: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (_selected != null)
            Center(
              child: Text(
                'المؤذن المحدد: ${_selected!.name}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          const SizedBox(height: 16),
          _ControlsCard(
            autoAdhan: _autoAdhan,
            silence: _silence,
            dndGranted: _dndGranted,
            onAutoAdhan: _toggleAutoAdhan,
            onSilence: _toggleSilence,
            onGrant: _grantDnd,
          ),
          const SizedBox(height: 16),
          _FavoritesCard(
            favorites: _favorites,
            playingId: _playingId,
            onPlay: _play,
          ),
        ],
      ),
    );
  }
}

/// A prominent banner shown while the adhan is being raised from any source.
class _NowPlayingBanner extends StatelessWidget {
  const _NowPlayingBanner({required this.name, required this.onStop});

  final String name;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return GlassCard(
      margin: EdgeInsets.zero,
      color: cs.tertiaryContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Row(
          children: [
            Icon(Icons.campaign_outlined, color: cs.onTertiaryContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'الأذان الآن',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: cs.onTertiaryContainer,
                    ),
                  ),
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: cs.onTertiaryContainer,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'إيقاف',
              onPressed: onStop,
              icon: Icon(Icons.stop_circle, color: cs.onTertiaryContainer),
            ),
          ],
        ),
      ),
    );
  }
}

/// Switches that let the muezzin control automatic playback and silencing.
class _ControlsCard extends StatelessWidget {
  const _ControlsCard({
    required this.autoAdhan,
    required this.silence,
    required this.dndGranted,
    required this.onAutoAdhan,
    required this.onSilence,
    required this.onGrant,
  });

  final bool autoAdhan;
  final bool silence;
  final bool dndGranted;
  final ValueChanged<bool> onAutoAdhan;
  final ValueChanged<bool> onSilence;
  final VoidCallback onGrant;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return GlassCard(
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          SwitchListTile(
            value: autoAdhan,
            onChanged: onAutoAdhan,
            secondary: const Icon(Icons.schedule),
            title: const Text('رفع الأذان تلقائياً'),
            subtitle: const Text(
              'يُرفع الأذان تلقائياً عند دخول وقت كل صلاة مُفعّلة.',
            ),
          ),
          const Divider(height: 1),
          SwitchListTile(
            value: silence,
            onChanged: onSilence,
            secondary: const Icon(Icons.do_not_disturb_on_outlined),
            title: const Text('كتم الإشعارات والاتصال أثناء الأذان'),
            subtitle: const Text(
              'يشمل ذلك إسكات رنين المكالمات والتنبيهات طوال مدة الأذان.',
            ),
          ),
          if (silence && !dndGranted) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'لم يُمنح التطبيق صلاحية «عدم الإزعاج» بعد، ولن يتمكن '
                    'من كتم الاتصالات دونها.',
                    style: theme.textTheme.bodySmall?.copyWith(color: cs.error),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.tonalIcon(
                    onPressed: onGrant,
                    icon: const Icon(Icons.settings_outlined),
                    label: const Text('منح الصلاحية من إعدادات النظام'),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ClockCard extends StatelessWidget {
  const _ClockCard({required this.now, required this.today, this.cityName});
  final DateTime now;
  final ResolvedHijri? today;
  final String? cityName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final hijriText = today == null
        ? 'جارٍ تحديد التاريخ الهجري'
        : '${_ar(today!.day)} ${today!.monthName} ${_ar(today!.year)} هـ';
    final gregorian = '${_ar(now.day)}/${_ar(now.month)}/${_ar(now.year)} م';

    return GlassCard(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'الساعة الآن',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${_two(now.hour)}:${_two(now.minute)}:${_two(now.second)}',
              textDirection: TextDirection.ltr,
              style: theme.textTheme.displaySmall?.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: 1.5,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              hijriText,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Expanded(
                  child: Text(
                    gregorian,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ),
                if (cityName != null) ...[
                  Icon(
                    Icons.location_on_outlined,
                    size: 16,
                    color: cs.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    cityName!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _NextPrayerCard extends StatelessWidget {
  const _NextPrayerCard({
    required this.now,
    required this.nextKey,
    required this.nextTime,
  });

  final DateTime now;
  final String nextKey;
  final DateTime nextTime;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return GlassCard(
      margin: EdgeInsets.zero,
      color: cs.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            Text(
              'الصلاة القادمة: ${prayerLabels[nextKey] ?? nextKey}',
              style: theme.textTheme.titleMedium?.copyWith(
                color: cs.onPrimaryContainer,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _countdown(now, nextTime),
              textDirection: TextDirection.ltr,
              style: TextStyle(
                color: cs.onPrimaryContainer,
                fontSize: 34,
                fontWeight: FontWeight.w700,
                letterSpacing: 2,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'عند ${_formatTime(nextTime)}',
              textDirection: TextDirection.ltr,
              style: TextStyle(
                color: cs.onPrimaryContainer.withValues(alpha: 0.9),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrayerTimesCard extends StatelessWidget {
  const _PrayerTimesCard({required this.times, required this.nextKey});

  final PrayerTimesResult times;
  final String? nextKey;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        child: Row(
          children: [
            for (final key in mainPrayerKeys)
              Expanded(
                child: _PrayerCell(
                  label: prayerLabels[key] ?? key,
                  time: times.times[key],
                  highlighted: key == nextKey,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PrayerCell extends StatelessWidget {
  const _PrayerCell({
    required this.label,
    required this.time,
    required this.highlighted,
  });

  final String label;
  final DateTime? time;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final color = highlighted ? cs.primary : cs.onSurface;

    return Column(
      children: [
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: color,
            fontWeight: highlighted ? FontWeight.bold : FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          time == null ? '—' : _formatTime(time!),
          textDirection: TextDirection.ltr,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: color,
            fontWeight: highlighted ? FontWeight.bold : FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _FavoritesCard extends StatelessWidget {
  const _FavoritesCard({
    required this.favorites,
    required this.playingId,
    required this.onPlay,
  });

  final List<AdhanReciter> favorites;
  final String? playingId;
  final ValueChanged<AdhanReciter> onPlay;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GlassCard(
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                const Icon(Icons.star_outline),
                const SizedBox(width: 8),
                Text(
                  'المفضلة',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          if (favorites.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(
                'أضف مؤذنيك المفضلين من قائمة الأذان '
                'ليظهروا هنا للوصول السريع.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            )
          else
            for (final reciter in favorites)
              ListTile(
                leading: const Icon(Icons.record_voice_over_outlined),
                title: Text(reciter.name),
                trailing: IconButton(
                  tooltip: reciter.id == playingId ? 'إيقاف' : 'رفع الأذان',
                  icon: Icon(
                    reciter.id == playingId
                        ? Icons.stop_circle
                        : Icons.play_circle_outline,
                  ),
                  onPressed: () => onPlay(reciter),
                ),
                onTap: () => onPlay(reciter),
              ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

String _ar(int value) => getArabicNumber(value);

String _two(int value) => value < 10 ? '٠${_ar(value)}' : _ar(value);

String _formatTime(DateTime time) {
  final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
  final period = time.hour < 12 ? 'ص' : 'م';
  return '${_ar(hour)}:${_two(time.minute)} $period';
}

String _countdown(DateTime now, DateTime target) {
  var diff = target.difference(now);
  if (diff.isNegative) diff = Duration.zero;
  final h = diff.inHours;
  final m = diff.inMinutes.remainder(60);
  final s = diff.inSeconds.remainder(60);
  return '${_two(h)} : ${_two(m)} : ${_two(s)}';
}
