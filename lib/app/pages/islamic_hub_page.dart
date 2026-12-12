import 'dart:async';

import 'package:flutter/material.dart';

import 'package:my_quran/app/models/ahkam.dart';
import 'package:my_quran/app/models/duaa.dart';
import 'package:my_quran/app/models/hijri.dart';
import 'package:my_quran/app/models/mawlid.dart';
import 'package:my_quran/app/pages/islamic_duaa_tab.dart';
import 'package:my_quran/app/pages/islamic_hub_tabs.dart';
import 'package:my_quran/app/pages/adhkar_page.dart';
import 'package:my_quran/app/pages/listen_page.dart';
import 'package:my_quran/app/pages/islamic_tools_tab.dart';
import 'package:my_quran/app/pages/mafatih_page.dart';
import 'package:my_quran/app/services/ahkam_service.dart';
import 'package:my_quran/app/services/duaa_service.dart';
import 'package:my_quran/app/services/hijri_calendar_service.dart';
import 'package:my_quran/app/services/location_service.dart';
import 'package:my_quran/app/services/mawlid_service.dart';
import 'package:my_quran/app/services/notification_service.dart';
import 'package:my_quran/app/services/prayer_times_service.dart';
import 'package:my_quran/app/services/system_service.dart';
import 'package:my_quran/app/widgets/liquid_glass/liquid_glass.dart';

/// A hub that gathers the Jaafari hijri calendar, prayer times and the
/// wisdoms of Imam Ali (peace be upon him) in one elegant place.
class IslamicHubPage extends StatefulWidget {
  const IslamicHubPage({this.initialTab = 0, super.key});

  /// Index of the tab to open first (0..6).
  final int initialTab;

  @override
  State<IslamicHubPage> createState() => _IslamicHubPageState();
}

class _IslamicHubPageState extends State<IslamicHubPage>
    with SingleTickerProviderStateMixin {
  final HijriCalendarService _hijriService = HijriCalendarService();
  final AhkamService _ahkamService = AhkamService();
  final MawlidService _mawlidService = MawlidService();
  final PrayerTimesService _prayerService = PrayerTimesService();
  final NotificationService _notificationService = NotificationService();
  final LocationService _locationService = const LocationService();
  final SystemService _systemService = const SystemService();
  final DuaaService _duaaService = DuaaService();

  late final TabController _tabController;
  Timer? _clock;

  DateTime _now = DateTime.now();
  int _pending = 0;

  HijriCalendar? _calendar;
  AhkamBook? _book;
  List<MawlidEntry> _mawlid = const [];
  DuaaBook? _duaa;
  ResolvedHijri? _today;
  HijriPreference _hijriPreference = const HijriPreference(
    source: HijriSource.najaf,
    offsetDays: 0,
  );

  PrayerCity _city = prayerCities.first;
  PrayerMethod _method = prayerMethods.first;
  PrayerTimesResult? _times;

  bool _usingDeviceLocation = false;
  bool _locating = false;
  bool _prayersOn = false;
  bool _fridayOn = false;
  bool _hijriEventsOn = false;
  bool _persistentOn = false;
  bool _weatherOn = true;
  bool _globalEventsOn = true;
  String _contentType = NotificationService.contentTypeVerse;

  bool? _batteryIgnored;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 12,
      initialIndex: widget.initialTab.clamp(0, 8),
      vsync: this,
    );
    _times = _prayerService.calculate(date: _now, city: _city, method: _method);
    _clock = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!mounted) return;
      final now = DateTime.now();
      final dayChanged =
          HijriCalendar.formatIso(now) != HijriCalendar.formatIso(_now);
      setState(() => _now = now);
      if (dayChanged) unawaited(_loadHijri());
    });
    unawaited(_bootstrap());
  }

  @override
  void dispose() {
    _clock?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  /// Runs an async task while tracking it for the thin progress bar.
  void _track(Future<void> Function() task) {
    setState(() => _pending++);
    unawaited(
      task().whenComplete(() {
        if (mounted) setState(() => _pending--);
      }),
    );
  }

  Future<void> _bootstrap() async {
    await _notificationService.init();
    final prayersOn = await _notificationService.prayersEnabled();
    final fridayOn = await _notificationService.fridayEnabled();
    final hijriEventsOn = await _notificationService.hijriEventsEnabled();
    final persistentOn = await _notificationService.persistentEnabled();
    final weatherOn = await _notificationService.weatherEnabled();
    final globalEventsOn = await _notificationService.globalEventsEnabled();
    final contentType = await _notificationService.contentType();
    if (mounted) {
      setState(() {
        _prayersOn = prayersOn;
        _fridayOn = fridayOn;
        _hijriEventsOn = hijriEventsOn;
        _persistentOn = persistentOn;
        _weatherOn = weatherOn;
        _globalEventsOn = globalEventsOn;
        _contentType = contentType;
      });
    }

    _track(_loadSelection);
    _track(_loadHijri);
    _track(_loadCalendar);
    _track(_loadBook);
    _track(_loadMawlid);
    _track(_loadBackground);
    _track(_loadDuaa);
  }

  Future<void> _loadDuaa() async {
    try {
      final book = await _duaaService.load();
      if (mounted) setState(() => _duaa = book);
    } catch (_) {}
  }

  Future<void> _loadBackground() async {
    final ignored = await _systemService.isIgnoringBatteryOptimizations();
    if (mounted) setState(() => _batteryIgnored = ignored);
  }

  Future<void> _requestBatteryExemption() async {
    await _systemService.requestIgnoreBatteryOptimizations();
    await _loadBackground();
  }

  Future<void> _loadHijri() async {
    final preference = await _hijriService.loadPreference();
    final today = await _hijriService.resolve(_now, preference: preference);
    if (mounted) {
      setState(() {
        _hijriPreference = preference;
        _today = today;
      });
    }
  }

  Future<void> _onHijriPreferenceChanged(HijriPreference preference) async {
    await _hijriService.savePreference(preference);
    final today = await _hijriService.resolve(_now, preference: preference);
    if (mounted) {
      setState(() {
        _hijriPreference = preference;
        _today = today;
      });
    }
  }

  Future<void> _loadSelection() async {
    final cityIndex = await _prayerService.loadCityIndex();
    final methodIndex = await _prayerService.loadMethodIndex();
    final custom = await _prayerService.loadCustomLocation();
    if (!mounted) return;

    final city = custom ?? prayerCities[cityIndex];
    final method = prayerMethods[methodIndex];
    setState(() {
      _city = city;
      _method = method;
      _usingDeviceLocation = custom != null;
      _times = _prayerService.calculate(date: _now, city: city, method: method);
    });

    if (_prayersOn && _times != null) {
      await _notificationService.schedulePrayers(times: _times!, now: _now);
    }
    await _syncPersistent();
  }

  Future<void> _loadCalendar() async {
    try {
      final calendar = await _hijriService.load();
      if (mounted) setState(() => _calendar = calendar);
    } catch (_) {}
  }

  Future<void> _loadBook() async {
    try {
      final book = await _ahkamService.load();
      if (mounted) setState(() => _book = book);
    } catch (_) {}
  }

  Future<void> _loadMawlid() async {
    try {
      final mawlid = await _mawlidService.load();
      if (mounted) setState(() => _mawlid = mawlid);
    } catch (_) {}
  }

  void _recalculate() {
    setState(() {
      _times = _prayerService.calculate(
        date: _now,
        city: _city,
        method: _method,
      );
    });
  }

  Future<void> _selectCity(int index) async {
    if (index < 0 || index >= prayerCities.length) return;
    await _prayerService.clearCustomLocation();
    await _prayerService.saveCityIndex(index);
    if (!mounted) return;
    setState(() {
      _city = prayerCities[index];
      _usingDeviceLocation = false;
    });
    _recalculate();
    if (_prayersOn && _times != null) {
      await _notificationService.schedulePrayers(times: _times!, now: _now);
    }
    await _syncPersistent();
  }

  Future<void> _selectMethod(int index) async {
    if (index < 0 || index >= prayerMethods.length) return;
    _method = prayerMethods[index];
    await _prayerService.saveMethodIndex(index);
    _recalculate();
    if (_prayersOn && _times != null) {
      await _notificationService.schedulePrayers(times: _times!, now: _now);
    }
    await _syncPersistent();
  }

  Future<void> _useMyLocation() async {
    if (_locating) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _locating = true);

    final location = await _locationService.resolve();
    if (!mounted) return;
    setState(() => _locating = false);

    if (location == null) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'تعذّر تحديد الموقع، تأكد من تفعيل خدمة الموقع والسماح '
            'بالوصول إلى الموقع',
          ),
        ),
      );
      return;
    }

    await _prayerService.saveCustomLocation(
      location.latitude,
      location.longitude,
      name: location.name,
    );
    final custom = await _prayerService.loadCustomLocation();
    if (!mounted || custom == null) return;

    setState(() {
      _city = custom;
      _usingDeviceLocation = true;
      _times = _prayerService.calculate(
        date: _now,
        city: custom,
        method: _method,
      );
    });

    if (_prayersOn && _times != null) {
      await _notificationService.schedulePrayers(times: _times!, now: _now);
    }
    await _syncPersistent();

    messenger.showSnackBar(
      const SnackBar(content: Text('تم تحديد موقعك وحساب المواقيت محليًا')),
    );
  }

  Future<void> _togglePrayers(bool value) async {
    final messenger = ScaffoldMessenger.of(context);
    if (value) {
      final granted = await _notificationService.requestPermissions();
      if (!granted) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('يرجى السماح بالإشعارات لتفعيل التنبيهات'),
          ),
        );
        return;
      }
      await _notificationService.setPrayersEnabled(value: true);
      if (_times != null) {
        await _notificationService.schedulePrayers(times: _times!, now: _now);
      }
    } else {
      await _notificationService.setPrayersEnabled(value: false);
      await _notificationService.cancelPrayers();
    }
    if (mounted) setState(() => _prayersOn = value);
  }

  Future<void> _toggleFriday(bool value) async {
    final messenger = ScaffoldMessenger.of(context);
    if (value) {
      final granted = await _notificationService.requestPermissions();
      if (!granted) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('يرجى السماح بالإشعارات لتفعيل التذكير'),
          ),
        );
        return;
      }
      await _notificationService.setFridayEnabled(value: true);
      await _notificationService.scheduleFriday(now: _now);
    } else {
      await _notificationService.setFridayEnabled(value: false);
      await _notificationService.cancelFriday();
    }
    if (mounted) setState(() => _fridayOn = value);
  }

  Future<void> _toggleHijriEvents(bool value) async {
    final messenger = ScaffoldMessenger.of(context);
    if (value) {
      final granted = await _notificationService.requestPermissions();
      if (!granted) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('يرجى السماح بالإشعارات لتفعيل تنبيه المناسبات'),
          ),
        );
        return;
      }
      await _notificationService.setHijriEventsEnabled(value: true);
      await _notificationService.scheduleHijriEvents(now: _now);
    } else {
      await _notificationService.setHijriEventsEnabled(value: false);
      await _notificationService.cancelHijriEvents();
    }
    if (mounted) setState(() => _hijriEventsOn = value);
  }

  Future<void> _togglePersistent(bool value) async {
    await _notificationService.setPersistentEnabled(value: value);
    if (mounted) setState(() => _persistentOn = value);
    if (value) {
      await _notificationService.requestPermissions();
      await _syncPersistent();
    } else {
      await _notificationService.cancelPersistent();
    }
  }

  Future<void> _toggleWeather(bool value) async {
    if (value) {
      final granted = await _notificationService.requestPermissions();
      if (!granted && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('يرجى السماح بالإشعارات لتفعيل تنبيه المطر'),
          ),
        );
        return;
      }
    }
    await _notificationService.setWeatherEnabled(value: value);
    if (mounted) setState(() => _weatherOn = value);
  }

  Future<void> _toggleGlobalEvents(bool value) async {
    if (value) {
      final granted = await _notificationService.requestPermissions();
      if (!granted && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('يرجى السماح بالإشعارات لتفعيل الأحداث اليومية'),
          ),
        );
        return;
      }
    }
    await _notificationService.setGlobalEventsEnabled(value: value);
    if (mounted) setState(() => _globalEventsOn = value);
  }

  Future<void> _setContentType(String value) async {
    await _notificationService.setContentType(value);
    if (mounted) setState(() => _contentType = value);
    if (_prayersOn && _times != null) {
      await _notificationService.schedulePrayers(times: _times!, now: _now);
    }
    await _syncPersistent();
  }

  Future<void> _syncPersistent() async {
    final times = _times;
    if (times == null) return;
    if (_persistentOn) {
      await _notificationService.showPersistentPrayerTimes(times: times);
    }
  }

  Future<void> _refreshFromApi() async {
    final messenger = ScaffoldMessenger.of(context);
    final api = await _prayerService.fetchDocumented(
      date: _now,
      city: _city,
      method: _method,
    );
    if (!mounted) return;
    if (api != null) setState(() => _times = api);
    if (api != null) await _syncPersistent();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          api != null
              ? 'تم تحديث المواقيت من الخدمة'
              : 'خدمة المواقيت غير متاحة حاليًا، تم الإبقاء على الحساب المحلي',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: GlassAppBar(
        title: const Text('المناسبات والأوقات'),
        actions: [
          IconButton(
            tooltip: 'تحديث المواقيت من الخدمة',
            onPressed: _times == null ? null : _refreshFromApi,
            icon: const Icon(Icons.cloud_sync_outlined),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(_pending > 0 ? 3 : 0),
          child: _pending > 0
              ? const LinearProgressIndicator(minHeight: 3)
              : const SizedBox.shrink(),
        ),
      ),
      body: Column(
        children: [
          TabBar(
            controller: _tabController,
            isScrollable: true,
            tabAlignment: TabAlignment.center,
            tabs: const [
              Tab(text: 'اليوم'),
              Tab(text: 'التقويم'),
              Tab(text: 'الحِكَم'),
              Tab(text: 'المناسبات'),
              Tab(text: 'الأدعية'),
              Tab(text: 'الصحيفة'),
              Tab(text: 'المناجاة'),
              Tab(text: 'الوصايا'),
              Tab(text: 'مفاتيح الجنان'),
              Tab(text: 'متابعتي'),
              Tab(text: 'الأذكار'),
              Tab(text: 'الاستماع'),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                IslamicTodayTab(
                  calendar: _calendar,
                  today: _today,
                  book: _book,
                  now: _now,
                  times: _times,
                  city: _city,
                  method: _method,
                  usingDeviceLocation: _usingDeviceLocation,
                  locating: _locating,
                  prayersOn: _prayersOn,
                  fridayOn: _fridayOn,
                  hijriEventsOn: _hijriEventsOn,
                  weatherOn: _weatherOn,
                  globalEventsOn: _globalEventsOn,
                  persistentOn: _persistentOn,
                  contentType: _contentType,
                  batteryOptimizationsIgnored: _batteryIgnored,
                  onCitySelected: _selectCity,
                  onMethodSelected: _selectMethod,
                  onUseLocation: _useMyLocation,
                  onPrayersChanged: _togglePrayers,
                  onFridayChanged: _toggleFriday,
                  onHijriEventsChanged: _toggleHijriEvents,
                  onWeatherChanged: _toggleWeather,
                  onGlobalEventsChanged: _toggleGlobalEvents,
                  onPersistentChanged: _togglePersistent,
                  onContentTypeChanged: _setContentType,
                  onRefreshBatteryStatus: _loadBackground,
                  onRequestBatteryExemption: _requestBatteryExemption,
                  onOpenAppSettings: _systemService.openAppSettings,
                  onOpenAutoStart: _systemService.openAutoStartSettings,
                  onOpenNotificationSettings:
                      _systemService.openNotificationSettings,
                  onRefreshApi: _refreshFromApi,
                ),
                IslamicCalendarTab(
                  service: _hijriService,
                  now: _now,
                  preference: _hijriPreference,
                  onPreferenceChanged: _onHijriPreferenceChanged,
                ),
                IslamicAhkamTab(book: _book),
                IslamicMawlidTab(entries: _mawlid),
                IslamicDuaaTab(book: _duaa),
                IslamicDuaaTab(
                  book: _duaa,
                  initialCategory: DuaaCategory.sahifa,
                ),
                IslamicDuaaTab(
                  book: _duaa,
                  initialCategory: DuaaCategory.munajat,
                ),
                IslamicDuaaTab(
                  book: _duaa,
                  initialCategory: DuaaCategory.wasaya,
                ),
                const MafatihBrowser(),
                const IslamicToolsTab(),
                const IslamicAdhkarTab(),
                const IslamicListenTab(),
              ],
            ),
          ),
        ],
      ),
      backgroundColor: theme.colorScheme.surface,
    );
  }
}
