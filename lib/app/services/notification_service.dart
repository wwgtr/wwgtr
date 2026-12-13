import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:my_quran/app/data/prayer_content.dart';
import 'package:my_quran/app/services/adhan_service.dart';
import 'package:my_quran/app/services/ahkam_service.dart';
import 'package:my_quran/app/services/hijri_calendar_service.dart';
import 'package:my_quran/app/services/prayer_times_service.dart';
import 'package:my_quran/app/services/system_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Persisted schedule for the optional morning/evening adhkar reminders.
class AdhkarReminderSettings {
  const AdhkarReminderSettings({
    this.morningEnabled = false,
    this.morningHour = 6,
    this.morningMinute = 30,
    this.eveningEnabled = false,
    this.eveningHour = 18,
    this.eveningMinute = 30,
  });

  final bool morningEnabled;
  final int morningHour;
  final int morningMinute;
  final bool eveningEnabled;
  final int eveningHour;
  final int eveningMinute;

  AdhkarReminderSettings copyWith({
    bool? morningEnabled,
    int? morningHour,
    int? morningMinute,
    bool? eveningEnabled,
    int? eveningHour,
    int? eveningMinute,
  }) => AdhkarReminderSettings(
    morningEnabled: morningEnabled ?? this.morningEnabled,
    morningHour: morningHour ?? this.morningHour,
    morningMinute: morningMinute ?? this.morningMinute,
    eveningEnabled: eveningEnabled ?? this.eveningEnabled,
    eveningHour: eveningHour ?? this.eveningHour,
    eveningMinute: eveningMinute ?? this.eveningMinute,
  );
}

/// Persisted schedule for the optional daily Qur'an-wird reminder.
class WirdReminderSettings {
  const WirdReminderSettings({
    this.enabled = false,
    this.hour = 20,
    this.minute = 0,
  });

  final bool enabled;
  final int hour;
  final int minute;

  WirdReminderSettings copyWith({bool? enabled, int? hour, int? minute}) =>
      WirdReminderSettings(
        enabled: enabled ?? this.enabled,
        hour: hour ?? this.hour,
        minute: minute ?? this.minute,
      );
}

/// Schedules the pre-prayer alerts and the weekly Al-Kahf reminder.
class NotificationService {
  factory NotificationService() => _instance;
  NotificationService._internal();
  static final NotificationService _instance = NotificationService._internal();

  static const String prayersEnabledKey = 'notify_prayer_enabled';
  static const String fridayEnabledKey = 'notify_friday_enabled';
  static const String hijriEnabledKey = 'notify_hijri_enabled';
  static const String persistentEnabledKey = 'notify_persistent_enabled';
  static const String contentTypeKey = 'notify_content_type';
  static const String weatherEnabledKey = 'notify_weather_enabled';
  static const String globalEventsEnabledKey = 'notify_global_events_enabled';
  static const String adhkarMorningEnabledKey = 'notify_adhkar_morning_enabled';
  static const String adhkarMorningHourKey = 'notify_adhkar_morning_hour';
  static const String adhkarMorningMinuteKey = 'notify_adhkar_morning_minute';
  static const String adhkarEveningEnabledKey = 'notify_adhkar_evening_enabled';
  static const String adhkarEveningHourKey = 'notify_adhkar_evening_hour';
  static const String adhkarEveningMinuteKey = 'notify_adhkar_evening_minute';
  static const String wirdEnabledKey = 'notify_wird_enabled';
  static const String wirdHourKey = 'notify_wird_hour';
  static const String wirdMinuteKey = 'notify_wird_minute';

  static const String contentTypeVerse = 'verse';
  static const String contentTypeWisdom = 'wisdom';

  /// Friday reminder hour (local time).
  static const int fridayHour = 9;

  /// Hour of the daily hijri event reminder (local time).
  static const int hijriHour = 8;

  /// Number of upcoming days scheduled for hijri event reminders.
  static const int hijriScheduleDays = 30;

  static const int _prayerIdBase = 4100;
  static const int _fridayId = 4199;
  static const int _hijriIdBase = 4300;
  static const int _persistentId = 4400;
  static const int _weatherId = 4500;
  static const int _globalEventId = 4600;
  static const int _adhkarMorningId = 4700;
  static const int _adhkarEveningId = 4701;
  static const int _wirdId = 4800;

  static const String _channelId = 'prayer_times';
  static const String _channelName = 'مواقيت الصلاة';
  static const String _channelDescription =
      'تنبيه قبل كل صلاة بخمس دقائق وتذكير يوم الجمعة';

  /// Separate channel used when the user opts into the adhan sound.
  /// Android channels keep their sound forever, hence the dedicated id.
  static const String _adhanChannelId = 'prayer_times_adhan';
  static const String _adhanRawSound = 'adhan_default';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _available = true;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    try {
      tzdata.initializeTimeZones();
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      // Keep the default location when the platform timezone is unavailable.
    }

    try {
      const android = AndroidInitializationSettings('@mipmap/launcher_icon');
      await _plugin.initialize(
        settings: const InitializationSettings(android: android),
      );
    } catch (_) {
      _available = false;
    }
  }

  bool get isAvailable => _available;

  /// Requests the runtime permissions required for notifications/alarms.
  Future<bool> requestPermissions() async {
    await init();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return true;

    var granted = true;
    try {
      granted = await android.requestNotificationsPermission() ?? true;
      await android.requestExactAlarmsPermission();
    } catch (_) {
      granted = true;
    }
    return granted;
  }

  // ── Stored preferences ──

  Future<bool> prayersEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(prayersEnabledKey) ?? false;
  }

  Future<bool> fridayEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(fridayEnabledKey) ?? false;
  }

  Future<void> setPrayersEnabled({required bool value}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(prayersEnabledKey, value);
  }

  Future<void> setFridayEnabled({required bool value}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(fridayEnabledKey, value);
  }

  Future<bool> hijriEventsEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(hijriEnabledKey) ?? false;
  }

  Future<void> setHijriEventsEnabled({required bool value}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(hijriEnabledKey, value);
  }

  Future<bool> persistentEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(persistentEnabledKey) ?? false;
  }

  Future<void> setPersistentEnabled({required bool value}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(persistentEnabledKey, value);
  }

  /// The content attached to prayer alerts: a verse or a wisdom of Ahl al-Bayt.
  Future<String> contentType() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(contentTypeKey) ?? contentTypeVerse;
  }

  Future<void> setContentType(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(contentTypeKey, value);
  }

  Future<bool> weatherEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(weatherEnabledKey) ?? true;
  }

  Future<void> setWeatherEnabled({required bool value}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(weatherEnabledKey, value);
  }

  Future<bool> globalEventsEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(globalEventsEnabledKey) ?? true;
  }

  Future<void> setGlobalEventsEnabled({required bool value}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(globalEventsEnabledKey, value);
  }

  // ── Scheduling ──

  NotificationDetails get _details => const NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.max,
      priority: Priority.high,
      category: AndroidNotificationCategory.reminder,
    ),
  );

  /// Details for prayer reminders, optionally using the bundled adhan sound.
  NotificationDetails _prayerDetails({required bool adhanSound}) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        adhanSound ? _adhanChannelId : _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.max,
        priority: Priority.high,
        category: AndroidNotificationCategory.reminder,
        sound: adhanSound
            ? const RawResourceAndroidNotificationSound(_adhanRawSound)
            : null,
      ),
    );
  }

  NotificationDetails get _persistentDetails => const NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.low,
      priority: Priority.low,
      ongoing: true,
      autoCancel: false,
      onlyAlertOnce: true,
      showWhen: false,
      category: AndroidNotificationCategory.service,
    ),
  );

  /// Reschedules the five daily prayer alerts based on [times].
  Future<void> schedulePrayers({
    required PrayerTimesResult times,
    DateTime? now,
  }) async {
    await init();
    if (!_available) return;
    if (!await prayersEnabled()) return;

    final current = now ?? DateTime.now();
    final zone = tz.local;
    final adhanSound = await AdhanService().notificationSoundEnabled();
    final details = _prayerDetails(adhanSound: adhanSound);
    final adhanFireTimes = <DateTime>[];

    for (var i = 0; i < mainPrayerKeys.length; i++) {
      final key = mainPrayerKeys[i];
      final prayerTime = times.times[key];
      if (prayerTime == null) continue;

      final id = _prayerIdBase + i;
      var fireAt = prayerTime.subtract(const Duration(minutes: 5));
      if (!fireAt.isAfter(current)) {
        fireAt = fireAt.add(const Duration(days: 1));
      }
      adhanFireTimes.add(fireAt);

      final label = prayerLabels[key] ?? key;
      final body = await _contentBody(_dayOfYear(current) + i);
      final scheduled = tz.TZDateTime.from(fireAt, zone);

      await _schedule(
        id: id,
        title: 'اقتربت صلاة $label — بعد ٥ دقائق',
        body: body,
        scheduled: scheduled,
        repeat: DateTimeComponents.time,
        details: details,
      );
    }

    await _syncAdhanDnd(adhanSound: adhanSound, fireTimes: adhanFireTimes);
  }

  /// Keeps the native whole-phone silence (which also works while the app is
  /// fully closed, unlike [AdhanPlayerService]'s in-app one) in sync with
  /// the adhan-sound notification schedule and the user's own preference.
  Future<void> _syncAdhanDnd({
    required bool adhanSound,
    required List<DateTime> fireTimes,
  }) async {
    final wantsSilence = await AdhanService().silenceDuringAdhan();
    if (adhanSound && wantsSilence && fireTimes.isNotEmpty) {
      await const SystemService().scheduleAdhanDnd(fireTimes);
    } else {
      await const SystemService().cancelAdhanDnd();
    }
  }

  /// Builds the alert content according to the stored preference.
  Future<String> _contentBody(int seed) async {
    if (await contentType() == contentTypeWisdom) {
      try {
        final book = await AhkamService().load();
        final all = book.all;
        if (all.isNotEmpty) {
          return '«${all[seed.abs() % all.length].text}»';
        }
      } catch (_) {
        // Fall back to a verse when the wisdom dataset is unavailable.
      }
    }
    final verse = prayerVerseFor(seed);
    return '﴿${verse.text}﴾\n${verse.reference}';
  }

  /// Schedules the weekly Friday reminder about Surah Al-Kahf.
  Future<void> scheduleFriday({DateTime? now}) async {
    await init();
    if (!_available) return;
    if (!await fridayEnabled()) return;

    final current = now ?? DateTime.now();
    var next = tz.TZDateTime(
      tz.local,
      current.year,
      current.month,
      current.day,
      fridayHour,
    );
    while (next.weekday != DateTime.friday || !next.isAfter(current)) {
      next = next.add(const Duration(days: 1));
    }

    await _schedule(
      id: _fridayId,
      title: kahfReminderTitle,
      body: kahfReminderBody,
      scheduled: next,
      repeat: DateTimeComponents.dayOfWeekAndTime,
    );
  }

  Future<void> cancelPrayers() async {
    await init();
    if (!_available) return;
    for (var i = 0; i < mainPrayerKeys.length; i++) {
      await _plugin.cancel(id: _prayerIdBase + i);
    }
    await const SystemService().cancelAdhanDnd();
  }

  /// Schedules a morning reminder for the next [hijriScheduleDays] days that
  /// carry a hijri occasion.
  Future<void> scheduleHijriEvents({DateTime? now}) async {
    await init();
    if (!_available) return;

    await cancelHijriEvents();
    if (!await hijriEventsEnabled()) return;

    final current = now ?? DateTime.now();
    final service = HijriCalendarService();
    final preference = await service.loadPreference();

    for (var offset = 0; offset < hijriScheduleDays; offset++) {
      final day = DateTime(current.year, current.month, current.day + offset);
      final ResolvedHijri resolved;
      try {
        resolved = await service.resolve(day, preference: preference);
      } catch (_) {
        continue;
      }
      if (resolved.events.isEmpty) continue;

      final occasions = resolved.events
          .where(HijriCalendarService.isOccasion)
          .toList();
      if (occasions.isEmpty) continue;

      final fireAt = DateTime(day.year, day.month, day.day, hijriHour);
      if (!fireAt.isAfter(current)) continue;

      await _schedule(
        id: _hijriIdBase + offset,
        title: 'مناسبة اليوم — ${resolved.formatted}',
        body: occasions.join(' • '),
        scheduled: tz.TZDateTime.from(fireAt, tz.local),
      );
    }
  }

  Future<void> cancelHijriEvents() async {
    await init();
    if (!_available) return;
    for (var i = 0; i < hijriScheduleDays; i++) {
      await _plugin.cancel(id: _hijriIdBase + i);
    }
  }

  /// Shows (or refreshes) the persistent prayer-times notification.
  Future<void> showPersistentPrayerTimes({
    required PrayerTimesResult times,
  }) async {
    await init();
    if (!_available) return;

    if (!await persistentEnabled()) {
      await cancelPersistent();
      return;
    }

    final lines = <String>[];
    for (final key in mainPrayerKeys) {
      final time = times.times[key];
      if (time == null) continue;
      lines.add('${prayerLabels[key] ?? key} ${_clock(time)}');
    }
    if (lines.isEmpty) return;

    try {
      await _plugin.show(
        id: _persistentId,
        title: 'مواقيت الصلاة — ${times.city.name}',
        body: lines.join('  •  '),
        notificationDetails: _persistentDetails,
      );
    } catch (error) {
      debugPrint('NotificationService: persistent notification failed: $error');
    }
  }

  Future<void> cancelPersistent() async {
    await init();
    if (!_available) return;
    await _plugin.cancel(id: _persistentId);
  }

  /// Shows a one-off rain reminder for today, at most once per day.
  Future<void> showWeatherAlert({
    required String title,
    required String body,
  }) async {
    if (!await weatherEnabled()) return;
    if (!await _claimDay('notify_weather_last')) return;
    await _show(id: _weatherId, title: title, body: body, details: _details);
  }

  /// Shows a one-off "on this day" reminder, at most once per day.
  Future<void> showGlobalEventAlert({
    required String title,
    required String body,
  }) async {
    if (!await globalEventsEnabled()) return;
    if (!await _claimDay('notify_events_last')) return;
    await _show(
      id: _globalEventId,
      title: title,
      body: body,
      details: _details,
    );
  }

  Future<void> _show({
    required int id,
    required String title,
    required String body,
    required NotificationDetails details,
  }) async {
    await init();
    if (!_available) return;
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: details,
      );
    } catch (error) {
      debugPrint('NotificationService: failed to show $id: $error');
    }
  }

  /// Returns true the first time it is called on a given local day.
  Future<bool> _claimDay(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final stamp = '${now.year}-${now.month}-${now.day}';
    if (prefs.getString(key) == stamp) return false;
    await prefs.setString(key, stamp);
    return true;
  }

  static String _clock(DateTime time) {
    final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final period = time.hour < 12 ? 'ص' : 'م';
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute $period';
  }

  Future<void> cancelFriday() async {
    await init();
    if (!_available) return;
    await _plugin.cancel(id: _fridayId);
  }

  // ── Adhkar reminders ──

  Future<AdhkarReminderSettings> adhkarReminderSettings() async {
    final prefs = await SharedPreferences.getInstance();
    return AdhkarReminderSettings(
      morningEnabled: prefs.getBool(adhkarMorningEnabledKey) ?? false,
      morningHour: prefs.getInt(adhkarMorningHourKey) ?? 6,
      morningMinute: prefs.getInt(adhkarMorningMinuteKey) ?? 30,
      eveningEnabled: prefs.getBool(adhkarEveningEnabledKey) ?? false,
      eveningHour: prefs.getInt(adhkarEveningHourKey) ?? 18,
      eveningMinute: prefs.getInt(adhkarEveningMinuteKey) ?? 30,
    );
  }

  Future<void> saveAdhkarReminderSettings(
    AdhkarReminderSettings settings,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(adhkarMorningEnabledKey, settings.morningEnabled);
    await prefs.setInt(adhkarMorningHourKey, settings.morningHour);
    await prefs.setInt(adhkarMorningMinuteKey, settings.morningMinute);
    await prefs.setBool(adhkarEveningEnabledKey, settings.eveningEnabled);
    await prefs.setInt(adhkarEveningHourKey, settings.eveningHour);
    await prefs.setInt(adhkarEveningMinuteKey, settings.eveningMinute);
    await scheduleAdhkarReminders();
  }

  Future<void> scheduleAdhkarReminders({DateTime? now}) async {
    await init();
    if (!_available) return;
    await cancelAdhkarReminders();
    final settings = await adhkarReminderSettings();
    final current = now ?? DateTime.now();

    if (settings.morningEnabled) {
      await _schedule(
        id: _adhkarMorningId,
        title: 'أذكار الصباح',
        body: 'حان وقت أذكار الصباح — ابدأ يومك بذكر الله.',
        scheduled: _nextDaily(
          settings.morningHour,
          settings.morningMinute,
          current,
        ),
        repeat: DateTimeComponents.time,
        details: _adhkarDetails,
      );
    }
    if (settings.eveningEnabled) {
      await _schedule(
        id: _adhkarEveningId,
        title: 'أذكار المساء',
        body: 'حان وقت أذكار المساء — اختم نهارك بذكر الله.',
        scheduled: _nextDaily(
          settings.eveningHour,
          settings.eveningMinute,
          current,
        ),
        repeat: DateTimeComponents.time,
        details: _adhkarDetails,
      );
    }
  }

  Future<void> cancelAdhkarReminders() async {
    await init();
    if (!_available) return;
    await _plugin.cancel(id: _adhkarMorningId);
    await _plugin.cancel(id: _adhkarEveningId);
  }

  // ── Daily wird reminder ──

  Future<WirdReminderSettings> wirdReminderSettings() async {
    final prefs = await SharedPreferences.getInstance();
    return WirdReminderSettings(
      enabled: prefs.getBool(wirdEnabledKey) ?? false,
      hour: prefs.getInt(wirdHourKey) ?? 20,
      minute: prefs.getInt(wirdMinuteKey) ?? 0,
    );
  }

  Future<void> saveWirdReminderSettings(WirdReminderSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(wirdEnabledKey, settings.enabled);
    await prefs.setInt(wirdHourKey, settings.hour);
    await prefs.setInt(wirdMinuteKey, settings.minute);
    await scheduleWirdReminder();
  }

  Future<void> scheduleWirdReminder({DateTime? now}) async {
    await init();
    if (!_available) return;
    await cancelWirdReminder();
    final settings = await wirdReminderSettings();
    if (!settings.enabled) return;

    final current = now ?? DateTime.now();
    await _schedule(
      id: _wirdId,
      title: 'وِرد اليوم',
      body: 'لم ينتهِ اليوم بعد — خصص دقائق لقراءة وِردك من القرآن.',
      scheduled: _nextDaily(settings.hour, settings.minute, current),
      repeat: DateTimeComponents.time,
      details: _wirdDetails,
    );
  }

  Future<void> cancelWirdReminder() async {
    await init();
    if (!_available) return;
    await _plugin.cancel(id: _wirdId);
  }

  static const NotificationDetails _wirdDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'wird_reminder',
      'تذكير الورد اليومي',
      channelDescription: 'تذكير يومي بقراءة ورد من القرآن',
      category: AndroidNotificationCategory.reminder,
    ),
  );

  tz.TZDateTime _nextDaily(int hour, int minute, DateTime now) {
    var next = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!next.isAfter(now)) next = next.add(const Duration(days: 1));
    return next;
  }

  static const NotificationDetails _adhkarDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'adhkar_reminders',
      'تذكير الأذكار',
      channelDescription: 'تذكير صباحي ومسائي بأذكار المسلم',
      category: AndroidNotificationCategory.reminder,
    ),
  );

  static int _dayOfYear(DateTime date) =>
      date.difference(DateTime(date.year)).inDays + 1;

  Future<void> _schedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduled,
    DateTimeComponents? repeat,
    NotificationDetails? details,
  }) async {
    final resolved = details ?? _details;
    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduled,
        notificationDetails: resolved,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: repeat,
      );
    } catch (_) {
      // Fall back to an inexact alarm when exact alarms are not permitted.
      try {
        await _plugin.zonedSchedule(
          id: id,
          title: title,
          body: body,
          scheduledDate: scheduled,
          notificationDetails: resolved,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: repeat,
        );
      } catch (error) {
        debugPrint('NotificationService: failed to schedule $id: $error');
      }
    }
  }
}
