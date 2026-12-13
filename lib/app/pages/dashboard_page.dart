import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:my_quran/app/font_size_controller.dart';
import 'package:my_quran/app/models/ahkam.dart';
import 'package:my_quran/app/data/rain_content.dart';
import 'package:my_quran/app/models.dart';
import 'package:my_quran/app/pages/adhkar/adhkar_context.dart';
import 'package:my_quran/app/pages/adhkar/adhkar_home_page.dart';
import 'package:my_quran/app/pages/home_page.dart';
import 'package:my_quran/app/pages/islamic_hub_page.dart';
import 'package:my_quran/app/pages/journey_page.dart';
import 'package:my_quran/app/pages/mafatih_page.dart';
import 'package:my_quran/app/services/ahkam_service.dart';
import 'package:my_quran/app/services/dashboard_preferences_service.dart';
import 'package:my_quran/app/services/global_events_service.dart';
import 'package:my_quran/app/services/hijri_calendar_service.dart';
import 'package:my_quran/app/services/hijri_occasion_service.dart';
import 'package:my_quran/app/services/home_widget_sync_service.dart';
import 'package:my_quran/app/services/khatma_service.dart';
import 'package:my_quran/app/services/location_service.dart';
import 'package:my_quran/app/services/notification_service.dart';
import 'package:my_quran/app/services/prayer_times_service.dart';
import 'package:my_quran/app/services/reading_position_service.dart';
import 'package:my_quran/app/services/reading_stats_service.dart';
import 'package:my_quran/app/services/recitation_player_service.dart';
import 'package:my_quran/app/services/recitation_service.dart';
import 'package:my_quran/app/services/weather_service.dart';
import 'package:my_quran/app/settings_controller.dart';
import 'package:my_quran/app/utils.dart';
import 'package:my_quran/app/widgets/adhkar_today_card.dart';
import 'package:my_quran/app/widgets/hekma_share_card.dart';
import 'package:my_quran/app/widgets/overlay.dart';
import 'package:my_quran/app/widgets/search_sheet.dart';
import 'package:my_quran/app/widgets/settings/settings_screen.dart';
import 'package:my_quran/app/widgets/tech_castle_dialog.dart';
import 'package:my_quran/app/widgets/whats_new_dialog.dart';
import 'package:my_quran/quran/quran.dart';

/// Landing dashboard shown on launch: Hijri date, the daily occasion, today's
/// prayer times and a live countdown to the next prayer.
class DashboardPage extends StatefulWidget {
  const DashboardPage({
    required this.settingsController,
    this.lastPosition,
    super.key,
  });

  final SettingsController settingsController;
  final ReadingPosition? lastPosition;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final HijriCalendarService _hijriService = HijriCalendarService();
  final PrayerTimesService _prayerService = PrayerTimesService();
  final FontSizeController _fontSizeController = FontSizeController();
  final WeatherService _weatherService = const WeatherService();
  final GlobalEventsService _eventsService = GlobalEventsService();
  final DashboardPreferencesService _dashboardPrefs =
      DashboardPreferencesService.instance;
  final LocationService _locationService = const LocationService();
  final HomeWidgetSyncService _widgetSync = HomeWidgetSyncService();

  static const String _locationPromptedKey = 'location_prompted_v1';

  Timer? _clock;
  DateTime _now = DateTime.now();
  String? _lastSyncedWidgetKey;

  ResolvedHijri? _today;
  PrayerTimesResult? _times;
  PrayerCity _city = prayerCities.first;
  WeatherResult? _weather;
  List<GlobalEvent> _globalEvents = const [];
  ReadingPosition? _lastPosition;
  Hekma? _hekma;
  bool _weatherLoading = true;
  bool _weatherFailed = false;
  bool _exitDialogOpen = false;

  @override
  void initState() {
    super.initState();
    _lastPosition = widget.lastPosition;
    _dashboardPrefs.addListener(_onDashboardPrefsChanged);
    unawaited(_dashboardPrefs.ensureInitialized());
    unawaited(_loadLastPosition());
    unawaited(_bootstrap());
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final now = DateTime.now();
      final dayChanged =
          now.year != _now.year ||
          now.month != _now.month ||
          now.day != _now.day;
      setState(() => _now = now);
      if (dayChanged) unawaited(_reload());
      _syncWidgetIfNeeded(now);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await WhatsNewDialog.showIfNeeded(context);
      if (!mounted) return;
      await TechCastleDialog.showIfNeeded(context);
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    _dashboardPrefs.removeListener(_onDashboardPrefsChanged);
    super.dispose();
  }

  void _onDashboardPrefsChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadLastPosition() async {
    final position = await ReadingPositionService.loadPosition();
    if (!mounted || position == null) return;
    setState(() => _lastPosition = position);
  }

  Future<void> _bootstrap() async {
    await _maybeUseDeviceLocation();
    if (!mounted) return;
    await _reload();
  }

  /// Uses the device location on launch so prayer times and weather follow the
  /// user. The permission dialog is only shown once unless the user enables a
  /// custom location later; a stored fallback city is kept when unavailable.
  Future<void> _maybeUseDeviceLocation() async {
    final prefs = await SharedPreferences.getInstance();
    final permission = await Geolocator.checkPermission();
    final granted =
        permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
    final alreadyPrompted = prefs.getBool(_locationPromptedKey) ?? false;
    final saved = await _prayerService.loadCustomLocation();
    if (!granted && (saved != null || alreadyPrompted)) return;

    if (!granted) {
      await prefs.setBool(_locationPromptedKey, true);
    }
    final location = await _locationService.resolve();
    if (location == null) return;
    await _prayerService.saveCustomLocation(
      location.latitude,
      location.longitude,
      name: location.name,
    );
  }

  Future<void> _reload() async {
    if (mounted) {
      setState(() {
        _weatherLoading = true;
        _weatherFailed = false;
      });
    }
    await Future.wait([_loadHijri(), _loadPrayerTimes()]);
    await _loadHekma();
    await _loadWeather();
    await _loadGlobalEvents();
    unawaited(NotificationService().scheduleHijriEvents(now: _now));
  }

  Future<void> _loadHekma() async {
    try {
      final book = await AhkamService().load();
      final hekma = book.hekmaOfDay(_now);
      if (mounted) setState(() => _hekma = hekma);
    } catch (_) {}
  }

  Future<void> _loadWeather() async {
    final result = await _weatherService.current(
      latitude: _city.latitude,
      longitude: _city.longitude,
    );
    if (!mounted) return;
    setState(() {
      _weather = result;
      _weatherLoading = false;
      _weatherFailed = result == null;
    });
    if (result != null && result.isRaining) {
      final content = rainContentFor(_now);
      await NotificationService().showWeatherAlert(
        title: 'تنبيه المطر — ${_city.name}',
        body: '﴿${content.text}﴾\n${content.reference}',
      );
    }
  }

  Future<void> _loadGlobalEvents() async {
    final events = await _eventsService.eventsFor(_now);
    if (!mounted) return;
    setState(() => _globalEvents = events);
    if (events.isNotEmpty) {
      final first = events.first;
      await NotificationService().showGlobalEventAlert(
        title: 'حدث في مثل هذا اليوم',
        body: '${getArabicNumber(first.year)}: ${first.text}',
      );
    }
  }

  Future<void> _loadHijri() async {
    try {
      final today = await _hijriService.resolve(_now);
      if (mounted) setState(() => _today = today);
    } catch (_) {}
  }

  Future<void> _loadPrayerTimes() async {
    final cityIndex = await _prayerService.loadCityIndex();
    final methodIndex = await _prayerService.loadMethodIndex();
    final custom = await _prayerService.loadCustomLocation();
    if (!mounted) return;
    final city = custom ?? prayerCities[cityIndex];
    final method = prayerMethods[methodIndex];
    setState(() {
      _city = city;
      _times = _prayerService.calculate(date: _now, city: city, method: method);
    });
    _syncWidgetIfNeeded(_now);
  }

  /// Pushes the next prayer's name and time to the home-screen widget, but
  /// only when it actually changed -- the 1-second clock tick would
  /// otherwise write to disk every second for no reason.
  void _syncWidgetIfNeeded(DateTime now) {
    final next = _times?.nextPrayer(now);
    if (next == null) return;
    final syncKey = '${next.key}@${next.value.millisecondsSinceEpoch}';
    if (syncKey == _lastSyncedWidgetKey) return;
    _lastSyncedWidgetKey = syncKey;
    unawaited(
      _widgetSync.update(
        label: prayerLabels[next.key] ?? next.key,
        time: _formatTime(next.value),
      ),
    );
  }

  Future<void> _openQuran([ReadingPosition? position]) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HomePage(
          settingsController: widget.settingsController,
          initialPosition: position ?? _lastPosition,
        ),
      ),
    );
    await _loadLastPosition();
  }

  void _openMafatih() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const MafatihBrowser()));
  }

  void _openAdhkar() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const AdhkarHomePage()));
  }

  void _openHub([int tab = 0]) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => IslamicHubPage(initialTab: tab)),
    );
  }

  void _openSettings([SettingSection? section]) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsScreen(
          fontController: _fontSizeController,
          settingsController: widget.settingsController,
          initialSection: section,
        ),
      ),
    );
  }

  void _openSearch() {
    showOverlay<void>(
      context,
      widget: QuranSearchBottomSheet(
        verseFontFamily: widget.settingsController.fontFamily,
        onNavigateToPage: (page, {surah, verse}) {
          Navigator.of(context).pop();
          _openQuran(_positionFor(page, surah: surah, verse: verse));
        },
      ),
      desktopConfig: const DesktopOverlayConfig(
        constraints: BoxConstraints(maxWidth: 600),
      ),
      mobileConfig: const MobileOverlayConfig(
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
      ),
    );
  }

  ReadingPosition _positionFor(int page, {int? surah, int? verse}) {
    final pageData = Quran.instance.getPageData(page).first;
    final surahNumber = surah ?? pageData['surah']!;
    final verseNumber = verse ?? pageData['start']!;
    return ReadingPosition(
      pageNumber: page,
      surahNumber: surahNumber,
      verseNumber: verseNumber,
      juzNumber: Quran.instance.getJuzNumber(surahNumber, verseNumber),
      hizbNumber: Quran.instance.getHizbNumber(surahNumber, verseNumber),
      hizbQuarter: Quran.instance.getHizbQuarter(surahNumber, verseNumber),
    );
  }

  Future<void> _openCustomize() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxHeight: 720),
      builder: (_) => const _DashboardCustomizeSheet(),
    );
  }

  void _openJourney() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const JourneyPage()));
  }

  Future<bool> _confirmExit() async {
    if (_exitDialogOpen) return false;
    _exitDialogOpen = true;
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('الخروج من التطبيق'),
        content: const Text(
          'هل تريد إغلاق تطبيق قرآني؟ سيبقى موضع قراءتك محفوظًا.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('خروج'),
          ),
        ],
      ),
    );
    _exitDialogOpen = false;
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final next = _times?.nextPrayer(_now);
    final moment = resolveAdhkarMoment(
      _now,
      times: _times,
      isRamadan: _today?.month == 9,
      isFriday: _now.weekday == DateTime.friday,
    );
    final prefs = _dashboardPrefs.value;
    final gap = prefs.compact ? 10.0 : 16.0;
    final order = [...prefs.visibleOrder];
    if (prefs.smartOrder &&
        moment != AdhkarMoment.any &&
        order.contains(DashboardSection.adhkar)) {
      order.remove(DashboardSection.adhkar);
      order.insert(0, DashboardSection.adhkar);
    }

    final cards = <Widget>[];
    for (final section in order) {
      final card = _cardFor(section, moment, next);
      if (card != null) {
        if (cards.isNotEmpty) cards.add(SizedBox(height: gap));
        cards.add(card);
      }
    }

    final loading = _times == null && _today == null;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldExit = await _confirmExit();
        if (!shouldExit || !mounted) return;
        await SystemNavigator.pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('قرآني'),
          actions: [
            IconButton(
              tooltip: 'البحث في القرآن',
              icon: const Icon(Icons.search),
              onPressed: _openSearch,
            ),
            IconButton(
              tooltip: 'تخصيص الرئيسية',
              icon: const Icon(Icons.tune),
              onPressed: _openCustomize,
            ),
            IconButton(
              tooltip: 'الإعدادات',
              icon: const Icon(Icons.settings_outlined),
              onPressed: _openSettings,
            ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: _reload,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              prefs.compact ? 12 : 16,
              8,
              prefs.compact ? 12 : 16,
              32,
            ),
            children: [
              if (loading)
                const _DashboardSkeleton()
              else ...[
                _Reveal(
                  index: 0,
                  child: _NextPrayerHero(
                    now: _now,
                    next: next,
                    cityName: _city.name,
                    today: _today,
                    hekma: _hekma,
                    weather: _weather,
                    weatherLoading: _weatherLoading,
                    weatherFailed: _weatherFailed,
                    compact: prefs.compact,
                    onRetryWeather: _reload,
                    onOpenPrayerSettings: () =>
                        _openSettings(SettingSection.adhan),
                  ),
                ),
                for (var index = 0; index < cards.length; index++) ...[
                  SizedBox(height: gap),
                  _Reveal(index: index + 1, child: cards[index]),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget? _cardFor(
    DashboardSection section,
    AdhkarMoment moment,
    MapEntry<String, DateTime>? next,
  ) {
    return switch (section) {
      DashboardSection.continueReading =>
        _lastPosition == null
            ? null
            : _ContinueReadingCard(
                position: _lastPosition!,
                compact: _dashboardPrefs.value.compact,
                onTap: () => _openQuran(_lastPosition),
              ),
      DashboardSection.adhkar => AdhkarTodayCard(moment: moment),
      DashboardSection.prayerTimes =>
        _times == null
            ? null
            : _PrayerTimesCard(
                times: _times!,
                nextKey: next?.key,
                now: _now,
                onTap: () => _openSettings(SettingSection.adhan),
              ),
      DashboardSection.khatma => _KhatmaCard(
        onOpenJourney: _openJourney,
        onStart: () => _openHub(6),
      ),
      DashboardSection.listen => _ListenCard(onOpenFull: () => _openHub(8)),
      DashboardSection.occasions =>
        _today == null
            ? null
            : _OccasionCard(
                now: _now,
                hijriYear: _today!.year,
                onTap: () => _openHub(3),
              ),
      DashboardSection.journey => _JourneyBanner(onTap: _openJourney),
      DashboardSection.quickActions => _QuickActionsSection(
        onQuran: _openQuran,
        onMafatih: _openMafatih,
        onAdhkar: _openAdhkar,
        onHub: _openHub,
      ),
      DashboardSection.events =>
        _globalEvents.isEmpty ? null : _GlobalEventsCard(events: _globalEvents),
    };
  }
}

class _NextPrayerHero extends StatelessWidget {
  const _NextPrayerHero({
    required this.now,
    required this.next,
    required this.cityName,
    required this.today,
    required this.hekma,
    required this.weather,
    required this.weatherLoading,
    required this.weatherFailed,
    required this.compact,
    required this.onRetryWeather,
    required this.onOpenPrayerSettings,
  });

  final DateTime now;
  final MapEntry<String, DateTime>? next;
  final String cityName;
  final ResolvedHijri? today;
  final Hekma? hekma;
  final WeatherResult? weather;
  final bool weatherLoading;
  final bool weatherFailed;
  final bool compact;
  final VoidCallback onRetryWeather;
  final VoidCallback onOpenPrayerSettings;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final label = next == null ? '—' : prayerLabels[next!.key] ?? next!.key;
    final hijri = today == null
        ? 'جارٍ تحديد التاريخ الهجري'
        : '${_ar(today!.day)} ${today!.monthName} ${_ar(today!.year)} هـ';
    final weekday = today?.weekdayName ?? _weekday(now);
    final gregorian = '${_ar(now.day)}/${_ar(now.month)}/${_ar(now.year)} م';
    final fg = cs.onPrimaryContainer;
    final rain = weather?.isRaining ?? false;
    final rainContent = rain ? rainContentFor(now) : null;

    final events = today?.events ?? const <String>[];

    return Container(
      padding: EdgeInsets.all(compact ? 16 : 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: LinearGradient(
          colors: [cs.primaryContainer, cs.tertiaryContainer],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.access_time_filled, color: fg, size: 18),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  'الصلاة القادمة',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: fg,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Spacer(),
              _WeatherChip(
                weather: weather,
                loading: weatherLoading,
                failed: weatherFailed,
                foreground: fg,
                onRetry: onRetryWeather,
              ),
              IconButton(
                tooltip: 'إعدادات الأذان',
                onPressed: onOpenPrayerSettings,
                icon: Icon(Icons.tune, size: 18, color: fg),
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 32,
                  height: 32,
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 12 : 16),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 14 : 18,
              vertical: compact ? 12 : 16,
            ),
            decoration: BoxDecoration(
              color: cs.surface.withValues(alpha: 0.28),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: fg,
                          fontSize: compact ? 26 : 32,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        next == null ? 'جارٍ حساب المواقيت' : 'الوقت المتبقي',
                        style: TextStyle(
                          color: fg.withValues(alpha: 0.75),
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                if (next != null)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _countdown(now, next!.value),
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                          color: fg,
                          fontSize: compact ? 20 : 25,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'الأذان ${_formatTime(next!.value)}',
                        style: TextStyle(
                          color: fg.withValues(alpha: 0.8),
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          SizedBox(height: compact ? 12 : 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: fg.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                _HeroMetaRow(
                  icon: Icons.calendar_month_outlined,
                  label: 'هجري',
                  value: hijri,
                  foreground: fg,
                ),
                _HeroMetaRowDivider(foreground: fg),
                _HeroMetaRow(
                  icon: Icons.event_outlined,
                  label: 'ميلادي',
                  value: '$weekday • $gregorian',
                  foreground: fg,
                ),
                _HeroMetaRowDivider(foreground: fg),
                _HeroMetaRow(
                  icon: Icons.location_on_outlined,
                  label: 'الموقع',
                  value: cityName,
                  foreground: fg,
                ),
              ],
            ),
          ),
          if (hekma != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(12, 8, 4, 10),
              decoration: BoxDecoration(
                color: fg.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.auto_awesome, size: 15, color: fg),
                      const SizedBox(width: 6),
                      Text(
                        'حكمة اليوم',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: fg,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: 'نسخ الحكمة',
                        onPressed: () {
                          unawaited(
                            Clipboard.setData(ClipboardData(text: hekma!.text)),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('تم نسخ الحكمة')),
                          );
                        },
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(
                          width: 30,
                          height: 30,
                        ),
                        icon: Icon(Icons.copy_rounded, size: 16, color: fg),
                      ),
                      IconButton(
                        tooltip: 'تصدير الحكمة',
                        onPressed: () => unawaited(
                          showHekmaShareSheet(context, hekma: hekma!),
                        ),
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(
                          width: 30,
                          height: 30,
                        ),
                        icon: Icon(
                          Icons.ios_share_rounded,
                          size: 16,
                          color: fg,
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Text(
                      '«${hekma!.text}»',
                      maxLines: compact ? 3 : 4,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: compact ? 12.5 : 13.5,
                        height: 1.7,
                        fontWeight: FontWeight.w500,
                        color: fg,
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Text(
                      'نور الأبرار المبين • حكمة '
                      '${getArabicNumber(hekma!.number)}',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: fg.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (events.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: fg.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final event in events.take(2))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.star_rounded, size: 14, color: fg),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              event,
                              style: TextStyle(
                                fontSize: 12.5,
                                height: 1.4,
                                color: fg,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
          if (rainContent != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: cs.surface.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  Text(
                    '«${rainContent.text}»',
                    textAlign: TextAlign.center,
                    maxLines: compact ? 2 : 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: FontFamily.rustam.name,
                      fontSize: compact ? 14 : 16,
                      height: 1.7,
                      color: cs.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    rainContent.reference,
                    style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _countdown(DateTime now, DateTime target) {
    var diff = target.difference(now);
    if (diff.isNegative) diff = Duration.zero;
    final h = diff.inHours;
    final m = diff.inMinutes.remainder(60);
    final s = diff.inSeconds.remainder(60);
    return '${_two(h)} : ${_two(m)} : ${_two(s)}';
  }
}

class _HeroMetaRow extends StatelessWidget {
  const _HeroMetaRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.foreground,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 15, color: foreground.withValues(alpha: 0.75)),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: foreground.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroMetaRowDivider extends StatelessWidget {
  const _HeroMetaRowDivider({required this.foreground});

  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      margin: const EdgeInsets.symmetric(vertical: 2),
      color: foreground.withValues(alpha: 0.12),
    );
  }
}

class _WeatherChip extends StatelessWidget {
  const _WeatherChip({
    required this.weather,
    required this.loading,
    required this.failed,
    required this.foreground,
    required this.onRetry,
  });

  final WeatherResult? weather;
  final bool loading;
  final bool failed;
  final Color foreground;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 12,
            height: 12,
            child: CircularProgressIndicator(strokeWidth: 2, color: foreground),
          ),
          const SizedBox(width: 6),
          Text('الطقس', style: TextStyle(fontSize: 12, color: foreground)),
        ],
      );
    }
    if (failed || weather == null) {
      return InkWell(
        onTap: onRetry,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_outlined, size: 16, color: foreground),
              const SizedBox(width: 4),
              Text(
                'تعذر الطقس',
                style: TextStyle(fontSize: 12, color: foreground),
              ),
              const SizedBox(width: 2),
              Icon(Icons.refresh, size: 14, color: foreground),
            ],
          ),
        ),
      );
    }
    final current = weather!;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          current.isRaining
              ? Icons.water_drop_outlined
              : Icons.wb_sunny_outlined,
          size: 16,
          color: foreground,
        ),
        const SizedBox(width: 4),
        Text(
          '${_ar(current.temperature.round())}° ${current.description}',
          style: TextStyle(fontSize: 12, color: foreground),
        ),
      ],
    );
  }
}

class _PrayerTimesCard extends StatelessWidget {
  const _PrayerTimesCard({
    required this.times,
    required this.nextKey,
    required this.now,
    required this.onTap,
  });

  final PrayerTimesResult times;
  final String? nextKey;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(Icons.mosque_outlined, size: 17, color: cs.primary),
                  const SizedBox(width: 7),
                  Text(
                    'مواقيت الصلاة',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'عرض الكل',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  Icon(Icons.chevron_left, size: 18, color: cs.outline),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final key in mainPrayerKeys)
                    Expanded(
                      child: _PrayerCell(
                        label: prayerLabels[key] ?? key,
                        time: times.times[key],
                        highlighted: key == nextKey,
                        now: now,
                        theme: theme,
                      ),
                    ),
                ],
              ),
            ],
          ),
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
    required this.now,
    required this.theme,
  });

  final String label;
  final DateTime? time;
  final bool highlighted;
  final DateTime now;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final cs = theme.colorScheme;
    final past = time != null && time!.isBefore(now);
    final foreground = highlighted
        ? cs.onPrimaryContainer
        : past
        ? cs.outline
        : cs.onSurface;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 2),
      decoration: BoxDecoration(
        color: highlighted ? cs.primaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        border: highlighted
            ? Border.all(color: cs.primary.withValues(alpha: 0.35))
            : null,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelMedium?.copyWith(
              color: highlighted ? cs.onPrimaryContainer : cs.onSurfaceVariant,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            time == null ? '—' : _formatTime(time!),
            textAlign: TextAlign.center,
            textDirection: TextDirection.ltr,
            style: theme.textTheme.bodySmall?.copyWith(
              color: foreground,
              fontWeight: highlighted ? FontWeight.bold : FontWeight.w500,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 3),
          SizedBox(
            height: 14,
            child: highlighted && time != null
                ? Text(
                    _remainingShort(now, time!),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: cs.onPrimaryContainer.withValues(alpha: 0.8),
                    ),
                  )
                : null,
          ),
        ],
      ),
    );
  }
}

class _ContinueReadingCard extends StatelessWidget {
  const _ContinueReadingCard({
    required this.position,
    required this.compact,
    required this.onTap,
  });

  final ReadingPosition position;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final surah = Quran.instance.getSurahNameArabic(position.surahNumber);
    final progress = (position.pageNumber / Quran.totalPagesCount).clamp(
      0.0,
      1.0,
    );

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(compact ? 14 : 18),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: compact ? 42 : 48,
                    height: compact ? 42 : 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [cs.primary, cs.tertiary],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(Icons.play_arrow_rounded, color: cs.onPrimary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'أكمل القراءة',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'سورة $surah • الآية ${_ar(position.verseNumber)}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'الجزء ${_ar(position.juzNumber)} • صفحة '
                          '${_ar(position.pageNumber)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_left, color: cs.outline),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: cs.surfaceContainerHighest,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KhatmaCard extends StatefulWidget {
  const _KhatmaCard({required this.onOpenJourney, required this.onStart});

  final VoidCallback onOpenJourney;
  final VoidCallback onStart;

  @override
  State<_KhatmaCard> createState() => _KhatmaCardState();
}

class _KhatmaCardState extends State<_KhatmaCard> {
  final KhatmaService _khatma = KhatmaService.instance;
  final ReadingStatsService _stats = ReadingStatsService.instance;

  @override
  void initState() {
    super.initState();
    _khatma.addListener(_onChanged);
    _stats.addListener(_onChanged);
    unawaited(_khatma.init());
    unawaited(_stats.init());
  }

  @override
  void dispose() {
    _khatma.removeListener(_onChanged);
    _stats.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final status = _khatma.status(_stats);

    if (status == null) {
      return Card(
        margin: EdgeInsets.zero,
        child: ListTile(
          onTap: widget.onStart,
          leading: Icon(Icons.flag_outlined, color: cs.primary),
          title: const Text('ختمة القرآن'),
          subtitle: const Text('ابدأ خطة ٣٠ أو ٦٠ يومًا وتابع تقدمك'),
          trailing: FilledButton.tonal(
            onPressed: widget.onStart,
            child: const Text('ابدأ'),
          ),
        ),
      );
    }

    final progress = status.progress.clamp(0.0, 1.0);
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: widget.onOpenJourney,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.flag_rounded, color: cs.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'ختمتك • ${_ar((progress * 100).round())}٪',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: status.onTrack
                          ? cs.primaryContainer
                          : cs.errorContainer,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      status.onTrack ? 'في الموعد' : 'متأخر',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: status.onTrack
                            ? cs.onPrimaryContainer
                            : cs.onErrorContainer,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 7,
                  backgroundColor: cs.surfaceContainerHighest,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'صفحات اليوم ${_ar(status.startPageToday)}–'
                '${_ar(status.endPageToday)} • '
                'المتبقي ${_ar(status.daysRemaining)} يوم',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: cs.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ListenCard extends StatefulWidget {
  const _ListenCard({required this.onOpenFull});

  final VoidCallback onOpenFull;

  @override
  State<_ListenCard> createState() => _ListenCardState();
}

class _ListenCardState extends State<_ListenCard> {
  final RecitationPlayerService _player = RecitationPlayerService.instance;
  final RecitationService _service = RecitationService();

  ({int surah, int ayah})? _history;
  bool _loading = true;
  Timer? _sleepTimer;
  DateTime? _sleepUntil;

  @override
  void initState() {
    super.initState();
    _player.addListener(_onChanged);
    unawaited(_load());
  }

  @override
  void dispose() {
    _player.removeListener(_onChanged);
    _sleepTimer?.cancel();
    super.dispose();
  }

  void _onChanged() {
    if (_player.isActive) {
      _history = (surah: _player.surah, ayah: _player.ayah);
    }
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    await _player.init();
    final history = await _service.loadLastListen();
    if (!mounted) return;
    setState(() {
      _history = history;
      _loading = false;
    });
  }

  void _toggle() {
    if (_player.isActive) {
      unawaited(_player.togglePlay());
      return;
    }
    final history = _history;
    if (history == null) {
      widget.onOpenFull();
      return;
    }
    unawaited(_player.playFrom(history.surah, history.ayah));
  }

  Future<void> _pickSleepTimer() async {
    final minutes = await showModalBottomSheet<int>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text(
                'مؤقت النوم',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            for (final value in const [15, 30, 60])
              ListTile(
                leading: const Icon(Icons.timer_outlined),
                title: Text('${_ar(value)} دقيقة'),
                onTap: () => Navigator.pop(context, value),
              ),
            if (_sleepTimer != null)
              ListTile(
                leading: const Icon(Icons.timer_off_outlined),
                title: const Text('إلغاء المؤقت'),
                onTap: () => Navigator.pop(context, 0),
              ),
          ],
        ),
      ),
    );
    if (minutes == null || !mounted) return;

    _sleepTimer?.cancel();
    if (minutes == 0) {
      setState(() {
        _sleepTimer = null;
        _sleepUntil = null;
      });
      return;
    }
    setState(() {
      _sleepUntil = DateTime.now().add(Duration(minutes: minutes));
      _sleepTimer = Timer(Duration(minutes: minutes), () {
        unawaited(_player.pause());
        if (!mounted) return;
        setState(() {
          _sleepTimer = null;
          _sleepUntil = null;
        });
      });
    });
  }

  Future<void> _handleMenu(String value) async {
    switch (value) {
      case 'sleep':
        await _pickSleepTimer();
      case 'stop':
        await _player.stop();
        if (mounted) {
          setState(() {
            _sleepTimer?.cancel();
            _sleepTimer = null;
            _sleepUntil = null;
          });
        }
      case 'open':
        widget.onOpenFull();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final active = _player.isActive;
    final surah = active ? _player.surah : _history?.surah;
    final ayah = active ? _player.ayah : _history?.ayah;

    if (_loading) {
      return const Card(
        margin: EdgeInsets.zero,
        child: ListTile(
          leading: Icon(Icons.headphones_outlined),
          title: Text('الاستماع للقرآن'),
          subtitle: Text('جارٍ التحميل...'),
        ),
      );
    }

    if (surah == null || ayah == null) {
      return Card(
        margin: EdgeInsets.zero,
        child: ListTile(
          onTap: widget.onOpenFull,
          leading: Icon(Icons.headphones_outlined, color: cs.primary),
          title: const Text('الاستماع للقرآن'),
          subtitle: const Text('اختر سورة وقارئًا وابدأ التلاوة'),
          trailing: const Icon(Icons.chevron_left),
        ),
      );
    }

    final surahName = Quran.instance.getSurahNameArabic(surah);
    final reciter = _player.reciter.displayName;
    final subtitle = active
        ? 'سورة $surahName • الآية ${_ar(ayah)} • $reciter'
        : 'آخر استماع: سورة $surahName • الآية ${_ar(ayah)}';

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: cs.primaryContainer,
              child: Icon(
                _player.isPlaying ? Icons.graphic_eq : Icons.headphones,
                color: cs.onPrimaryContainer,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    active ? 'يُتلى الآن' : 'استئناف التلاوة',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  if (_sleepUntil != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      'مؤقت النوم حتى ${_formatTime(_sleepUntil!)}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: cs.primary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            IconButton(
              tooltip: active && _player.isPlaying ? 'إيقاف مؤقت' : 'تشغيل',
              icon: Icon(
                _player.isLoading
                    ? Icons.hourglass_top
                    : active && _player.isPlaying
                    ? Icons.pause_circle_filled
                    : Icons.play_circle_fill,
                size: 36,
                color: cs.primary,
              ),
              onPressed: _player.isLoading ? null : _toggle,
            ),
            PopupMenuButton<String>(
              tooltip: 'خيارات الاستماع',
              onSelected: _handleMenu,
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'open', child: Text('فتح القسم')),
                if (active) ...[
                  const PopupMenuItem(
                    value: 'sleep',
                    child: Text('مؤقت النوم'),
                  ),
                  const PopupMenuItem(value: 'stop', child: Text('إيقاف')),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _OccasionCard extends StatelessWidget {
  const _OccasionCard({
    required this.now,
    required this.hijriYear,
    required this.onTap,
  });

  final DateTime now;
  final int hijriYear;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final occasion = const HijriOccasionService().next(
      now: now,
      hijriYear: hijriYear,
    );
    if (occasion == null) return const SizedBox.shrink();

    final remaining = occasion.isToday
        ? 'هو اليوم'
        : 'بعد ${_ar(occasion.daysRemaining)} يومًا';

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: cs.tertiaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.event_available_outlined,
                  color: cs.onTertiaryContainer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      occasion.name,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$remaining • ${_ar(occasion.hijriDay)} '
                      '${occasion.monthName}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_left, color: cs.outline),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActionsSection extends StatelessWidget {
  const _QuickActionsSection({
    required this.onQuran,
    required this.onMafatih,
    required this.onAdhkar,
    required this.onHub,
  });

  final VoidCallback onQuran;
  final VoidCallback onMafatih;
  final VoidCallback onAdhkar;
  final VoidCallback onHub;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'الوصول السريع',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        _QuickActions(
          onQuran: onQuran,
          onMafatih: onMafatih,
          onAdhkar: onAdhkar,
          onHub: onHub,
        ),
      ],
    );
  }
}

class _DashboardSkeleton extends StatelessWidget {
  const _DashboardSkeleton();

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceContainerHighest;
    Widget box(double height, {double radius = 18}) => Container(
      height: height,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(radius),
      ),
    );

    return Column(
      children: [
        box(210, radius: 24),
        const SizedBox(height: 16),
        box(86),
        const SizedBox(height: 16),
        box(72),
        const SizedBox(height: 16),
        box(110),
      ],
    );
  }
}

class _Reveal extends StatefulWidget {
  const _Reveal({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<_Reveal> createState() => _RevealState();
}

class _RevealState extends State<_Reveal> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    final delay = Duration(milliseconds: (widget.index * 35).clamp(0, 280));
    _timer = Timer(delay, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) return widget.child;
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.04),
          end: Offset.zero,
        ).animate(curved),
        child: widget.child,
      ),
    );
  }
}

class _DashboardCustomizeSheet extends StatelessWidget {
  const _DashboardCustomizeSheet();

  @override
  Widget build(BuildContext context) {
    final service = DashboardPreferencesService.instance;
    return AnimatedBuilder(
      animation: service,
      builder: (context, _) {
        final prefs = service.value;
        final order = prefs.normalizedOrder;
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 12, 4),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'تخصيص الرئيسية',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: service.reset,
                    child: const Text('استعادة الافتراضي'),
                  ),
                ],
              ),
            ),
            SwitchListTile(
              value: prefs.smartOrder,
              onChanged: service.setSmartOrder,
              secondary: const Icon(Icons.auto_awesome),
              title: const Text('ترتيب سياقي'),
              subtitle: const Text('أظهر أذكار الوقت الحالي في الأعلى'),
            ),
            SwitchListTile(
              value: prefs.compact,
              onChanged: service.setCompact,
              secondary: const Icon(Icons.compress),
              title: const Text('وضع مختصر'),
              subtitle: const Text('هوامش وخطوط أصغر لعرض أكثر'),
            ),
            const Divider(height: 1),
            Expanded(
              child: ReorderableListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 8),
                buildDefaultDragHandles: false,
                itemCount: order.length,
                onReorderItem: service.reorder,
                itemBuilder: (context, index) {
                  final section = order[index];
                  final visible = !prefs.hidden.contains(section);
                  return ListTile(
                    key: ValueKey(section),
                    leading: Icon(section.icon),
                    title: Text(section.label),
                    subtitle: visible ? null : const Text('مخفية'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Switch(
                          value: visible,
                          onChanged: (value) =>
                              service.toggleHidden(section, !value),
                        ),
                        ReorderableDragStartListener(
                          index: index,
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 4),
                            child: Icon(Icons.drag_handle),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _GlobalEventsCard extends StatelessWidget {
  const _GlobalEventsCard({required this.events});

  final List<GlobalEvent> events;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final shown = events.take(5).toList(growable: false);

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        leading: Icon(Icons.public, color: cs.primary),
        title: Text(
          'حدث في مثل هذا اليوم',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text('${_ar(events.length)} حدثًا'),
        childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final event in shown)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: cs.primaryContainer,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      getArabicNumber(event.year),
                      textDirection: TextDirection.ltr,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: cs.onPrimaryContainer,
                        fontWeight: FontWeight.bold,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(event.text, style: theme.textTheme.bodyMedium),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({
    required this.onQuran,
    required this.onMafatih,
    required this.onAdhkar,
    required this.onHub,
  });

  final VoidCallback onQuran;
  final VoidCallback onMafatih;
  final VoidCallback onAdhkar;
  final VoidCallback onHub;

  @override
  Widget build(BuildContext context) {
    final actions = [
      (icon: Icons.menu_book_rounded, label: 'القرآن الكريم', onTap: onQuran),
      (
        icon: Icons.auto_stories_rounded,
        label: 'مفاتيح الجنان',
        onTap: onMafatih,
      ),
      (icon: Icons.auto_awesome, label: 'الأذكار', onTap: onAdhkar),
      (icon: Icons.mosque_rounded, label: 'المناسبات والأوقات', onTap: onHub),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 520 ? 4 : 2;
        return GridView.count(
          crossAxisCount: columns,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.05,
          children: [
            for (final action in actions)
              _QuickActionTile(
                icon: action.icon,
                label: action.label,
                onTap: action.onTap,
              ),
          ],
        );
      },
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: cs.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: cs.onPrimaryContainer),
              ),
              const SizedBox(height: 10),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _JourneyBanner extends StatefulWidget {
  const _JourneyBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_JourneyBanner> createState() => _JourneyBannerState();
}

class _JourneyBannerState extends State<_JourneyBanner> {
  final ReadingStatsService _stats = ReadingStatsService.instance;

  @override
  void initState() {
    super.initState();
    _stats.addListener(_onChanged);
    unawaited(_stats.init());
  }

  @override
  void dispose() {
    _stats.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final stats = _stats.stats;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: widget.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [cs.primary, cs.tertiary],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(Icons.insights_rounded, color: cs.onPrimary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'رحلتي',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: cs.primaryContainer,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${_ar(stats.coveragePercent)}٪ من المصحف',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: cs.onPrimaryContainer,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'اليوم ${_ar(stats.todayPages)} صفحة • '
                      '${_ar(stats.totalUniquePages)} صفحة إجمالًا • '
                      'سلسلة ${_ar(stats.streakDays)} يوم',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_left, color: cs.outline),
            ],
          ),
        ),
      ),
    );
  }
}

String _ar(int value) => getArabicNumber(value);

String _two(int value) => value < 10 ? '٠${_ar(value)}' : _ar(value);

String _remainingShort(DateTime now, DateTime target) {
  final diff = target.difference(now);
  if (diff.isNegative || diff.inMinutes < 1) return 'الآن';
  if (diff.inHours >= 1) {
    return 'بعد ${_ar(diff.inHours)} س ${_ar(diff.inMinutes.remainder(60))} د';
  }
  return 'بعد ${_ar(diff.inMinutes)} د';
}

String _formatTime(DateTime time) {
  final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
  final period = time.hour < 12 ? 'ص' : 'م';
  return '${_ar(hour)}:${_two(time.minute)} $period';
}

String _weekday(DateTime date) {
  const names = [
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];
  return names[date.weekday - 1];
}
