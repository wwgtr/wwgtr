import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import 'package:my_quran/app/models.dart';
import 'package:my_quran/app/models/ahkam.dart';
import 'package:my_quran/app/models/hijri.dart';
import 'package:my_quran/app/models/mawlid.dart';
import 'package:my_quran/app/services/hekma_notes_service.dart';
import 'package:my_quran/app/services/hijri_calendar_service.dart';
import 'package:my_quran/app/services/hijri_engine.dart';
import 'package:my_quran/app/services/notification_service.dart';
import 'package:my_quran/app/services/prayer_times_service.dart';
import 'package:my_quran/app/utils.dart';
import 'package:my_quran/app/widgets/adhan_settings_panel.dart';
import 'package:my_quran/app/widgets/background_card.dart';
import 'package:my_quran/app/widgets/day_share_card.dart';
import 'package:my_quran/app/widgets/hekma_share_card.dart';
import 'package:my_quran/app/widgets/liquid_glass/liquid_glass.dart';

// ─────────────────────────────────────────────────────────
// Today
// ─────────────────────────────────────────────────────────

class IslamicTodayTab extends StatelessWidget {
  const IslamicTodayTab({
    required this.calendar,
    required this.today,
    required this.book,
    required this.now,
    required this.times,
    required this.city,
    required this.method,
    required this.usingDeviceLocation,
    required this.locating,
    required this.prayersOn,
    required this.fridayOn,
    required this.hijriEventsOn,
    required this.weatherOn,
    required this.globalEventsOn,
    required this.persistentOn,
    required this.contentType,
    required this.batteryOptimizationsIgnored,
    required this.onCitySelected,
    required this.onMethodSelected,
    required this.onUseLocation,
    required this.onPrayersChanged,
    required this.onFridayChanged,
    required this.onHijriEventsChanged,
    required this.onWeatherChanged,
    required this.onGlobalEventsChanged,
    required this.onPersistentChanged,
    required this.onContentTypeChanged,
    required this.onRefreshBatteryStatus,
    required this.onRequestBatteryExemption,
    required this.onOpenAppSettings,
    required this.onOpenAutoStart,
    required this.onOpenNotificationSettings,
    required this.onRefreshApi,
    super.key,
  });

  final HijriCalendar? calendar;
  final ResolvedHijri? today;
  final AhkamBook? book;
  final DateTime now;
  final PrayerTimesResult? times;
  final PrayerCity city;
  final PrayerMethod method;
  final bool usingDeviceLocation;
  final bool locating;
  final bool prayersOn;
  final bool fridayOn;
  final bool hijriEventsOn;
  final bool weatherOn;
  final bool globalEventsOn;
  final bool persistentOn;
  final String contentType;
  final bool? batteryOptimizationsIgnored;
  final ValueChanged<int> onCitySelected;
  final ValueChanged<int> onMethodSelected;
  final VoidCallback onUseLocation;
  final ValueChanged<bool> onPrayersChanged;
  final ValueChanged<bool> onFridayChanged;
  final ValueChanged<bool> onHijriEventsChanged;
  final ValueChanged<bool> onWeatherChanged;
  final ValueChanged<bool> onGlobalEventsChanged;
  final ValueChanged<bool> onPersistentChanged;
  final ValueChanged<String> onContentTypeChanged;
  final VoidCallback onRefreshBatteryStatus;
  final VoidCallback onRequestBatteryExemption;
  final VoidCallback onOpenAppSettings;
  final VoidCallback onOpenAutoStart;
  final VoidCallback onOpenNotificationSettings;
  final VoidCallback onRefreshApi;

  @override
  Widget build(BuildContext context) {
    final hekma = book?.hekmaOfDay(now);
    final events =
        calendar?.upcomingEvents(now, limit: 8) ?? const <HijriEvent>[];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        _DateHero(today: today, now: now, times: times),
        if (today != null && times != null) ...[
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            onPressed: () => showDayShareSheet(
              context,
              data: DayCardData(
                today: today!,
                gregorian: now,
                cityName: times!.city.name,
                methodLabel: times!.methodLabel,
                times: times!.times,
                wisdom: hekma?.text,
                wisdomSource: hekma == null
                    ? null
                    : 'نور الأبرار المبين — حكمة '
                          '${getArabicNumber(hekma.number)}',
              ),
            ),
            icon: const Icon(Icons.image_outlined),
            label: const Text('تصدير بطاقة اليوم'),
          ),
        ],
        const SizedBox(height: 16),
        _CityMethodCard(
          city: city,
          method: method,
          usingDeviceLocation: usingDeviceLocation,
          locating: locating,
          onCitySelected: onCitySelected,
          onMethodSelected: onMethodSelected,
          onUseLocation: onUseLocation,
        ),
        if (times != null) ...[
          const SizedBox(height: 16),
          _PrayerTimesSection(times: times!, now: now, onRefresh: onRefreshApi),
        ],
        const SizedBox(height: 16),
        const AdhanSettingsPanel(),
        const SizedBox(height: 16),
        _AlertsCard(
          prayersOn: prayersOn,
          fridayOn: fridayOn,
          hijriEventsOn: hijriEventsOn,
          weatherOn: weatherOn,
          globalEventsOn: globalEventsOn,
          persistentOn: persistentOn,
          contentType: contentType,
          onPrayersChanged: onPrayersChanged,
          onFridayChanged: onFridayChanged,
          onHijriEventsChanged: onHijriEventsChanged,
          onWeatherChanged: onWeatherChanged,
          onGlobalEventsChanged: onGlobalEventsChanged,
          onPersistentChanged: onPersistentChanged,
          onContentTypeChanged: onContentTypeChanged,
        ),
        const SizedBox(height: 16),
        BackgroundCard(
          ignoringOptimizations: batteryOptimizationsIgnored,
          onRefresh: onRefreshBatteryStatus,
          onRequestExemption: onRequestBatteryExemption,
          onOpenAppSettings: onOpenAppSettings,
          onOpenAutoStart: onOpenAutoStart,
          onOpenNotificationSettings: onOpenNotificationSettings,
        ),
        if (hekma != null) ...[
          const SizedBox(height: 16),
          _WisdomCard(hekma: hekma),
        ],
        if (events.isNotEmpty) ...[
          const SizedBox(height: 16),
          _UpcomingSection(events: events),
        ],
      ],
    );
  }
}

class _DateHero extends StatelessWidget {
  const _DateHero({
    required this.today,
    required this.now,
    required this.times,
  });

  final ResolvedHijri? today;
  final DateTime now;
  final PrayerTimesResult? times;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hijriText = today == null
        ? 'جارٍ تحديد التاريخ الهجري'
        : '${getArabicNumber(today!.day)} ${today!.monthName} '
              '${getArabicNumber(today!.year)} هـ';
    final gregorianText = today == null
        ? ''
        : '${today!.weekdayName} • ${getArabicNumber(now.day)}/'
              '${getArabicNumber(now.month)}/${getArabicNumber(now.year)} م';

    final next = times?.nextPrayer(now);
    String? countdown;
    if (next != null) {
      final diff = next.value.difference(now);
      final hours = diff.inHours;
      final minutes = diff.inMinutes.remainder(60);
      final label = prayerLabels[next.key] ?? next.key;
      countdown = hours > 0
          ? '$label بعد ${getArabicNumber(hours)} س '
                '${getArabicNumber(minutes)} د'
          : '$label بعد ${getArabicNumber(minutes)} دقيقة';
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: [cs.primaryContainer, cs.tertiaryContainer],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.nights_stay_outlined, color: cs.onPrimaryContainer),
              const SizedBox(width: 8),
              Text(
                'التاريخ الهجري',
                style: TextStyle(
                  color: cs.onPrimaryContainer,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            hijriText,
            style: TextStyle(
              fontFamily: FontFamily.rustam.name,
              fontSize: 26,
              height: 1.6,
              fontWeight: FontWeight.w600,
              color: cs.onPrimaryContainer,
            ),
          ),
          if (gregorianText.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              gregorianText,
              style: TextStyle(
                color: cs.onPrimaryContainer.withValues(alpha: 0.8),
              ),
            ),
          ],
          if (today != null && today!.hasEvents) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: cs.surface.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.star, size: 16, color: cs.onPrimaryContainer),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      today!.events.first,
                      style: TextStyle(
                        color: cs.onPrimaryContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (countdown != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: cs.surface.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.timer_outlined,
                    size: 18,
                    color: cs.onPrimaryContainer,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      countdown,
                      style: TextStyle(
                        color: cs.onPrimaryContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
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

class _CityMethodCard extends StatelessWidget {
  const _CityMethodCard({
    required this.city,
    required this.method,
    required this.usingDeviceLocation,
    required this.locating,
    required this.onCitySelected,
    required this.onMethodSelected,
    required this.onUseLocation,
  });

  final PrayerCity city;
  final PrayerMethod method;
  final bool usingDeviceLocation;
  final bool locating;
  final ValueChanged<int> onCitySelected;
  final ValueChanged<int> onMethodSelected;
  final VoidCallback onUseLocation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cityIndex = prayerCities.indexOf(city);
    final methodIndex = prayerMethods.indexOf(method);

    return GlassCard(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            _LabeledDropdown<int>(
              icon: Icons.location_on_outlined,
              label: 'المدينة',
              value: usingDeviceLocation
                  ? null
                  : (cityIndex < 0 ? 0 : cityIndex),
              hint: usingDeviceLocation ? city.name : null,
              items: [
                for (var i = 0; i < prayerCities.length; i++)
                  DropdownMenuItem(value: i, child: Text(prayerCities[i].name)),
              ],
              onChanged: (value) {
                if (value != null) onCitySelected(value);
              },
            ),
            const SizedBox(height: 8),
            _LabeledDropdown<int>(
              icon: Icons.calculate_outlined,
              label: 'الطريقة',
              value: methodIndex < 0 ? 0 : methodIndex,
              items: [
                for (var i = 0; i < prayerMethods.length; i++)
                  DropdownMenuItem(
                    value: i,
                    child: Text(
                      prayerMethods[i].label,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (value) {
                if (value != null) onMethodSelected(value);
              },
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: Text(
                    usingDeviceLocation
                        ? 'المواقيت محسوبة حسب موقعك الحالي'
                        : 'اختر مدينتك أو استخدم موقعك',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                TextButton.icon(
                  onPressed: locating ? null : onUseLocation,
                  icon: locating
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.gps_fixed, size: 18),
                  label: const Text('استخدام موقعي'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AlertsCard extends StatelessWidget {
  const _AlertsCard({
    required this.prayersOn,
    required this.fridayOn,
    required this.hijriEventsOn,
    required this.weatherOn,
    required this.globalEventsOn,
    required this.persistentOn,
    required this.contentType,
    required this.onPrayersChanged,
    required this.onFridayChanged,
    required this.onHijriEventsChanged,
    required this.onWeatherChanged,
    required this.onGlobalEventsChanged,
    required this.onPersistentChanged,
    required this.onContentTypeChanged,
  });

  final bool prayersOn;
  final bool fridayOn;
  final bool hijriEventsOn;
  final bool weatherOn;
  final bool globalEventsOn;
  final bool persistentOn;
  final String contentType;
  final ValueChanged<bool> onPrayersChanged;
  final ValueChanged<bool> onFridayChanged;
  final ValueChanged<bool> onHijriEventsChanged;
  final ValueChanged<bool> onWeatherChanged;
  final ValueChanged<bool> onGlobalEventsChanged;
  final ValueChanged<bool> onPersistentChanged;
  final ValueChanged<String> onContentTypeChanged;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          SwitchListTile(
            secondary: const Icon(Icons.notifications_active_outlined),
            title: const Text('تنبيه قبل الصلاة بخمس دقائق'),
            subtitle: Text(
              contentType == NotificationService.contentTypeWisdom
                  ? 'يُرفق مع كل تنبيه حكمة من حكم الإمام علي (ع)'
                  : 'يُرفق مع كل تنبيه آية عن الصلاة',
            ),
            value: prayersOn,
            onChanged: onPrayersChanged,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: SegmentedButton<String>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: NotificationService.contentTypeVerse,
                  label: Text('آية'),
                  icon: Icon(Icons.menu_book_outlined, size: 18),
                ),
                ButtonSegment(
                  value: NotificationService.contentTypeWisdom,
                  label: Text('قول'),
                  icon: Icon(Icons.auto_awesome_outlined, size: 18),
                ),
              ],
              selected: {contentType},
              onSelectionChanged: (v) => onContentTypeChanged(v.first),
            ),
          ),
          const Divider(height: 1),
          SwitchListTile(
            secondary: const Icon(Icons.menu_book_outlined),
            title: const Text('تذكير يوم الجمعة'),
            subtitle: const Text('قراءة سورة الكهف'),
            value: fridayOn,
            onChanged: onFridayChanged,
          ),
          const Divider(height: 1),
          SwitchListTile(
            secondary: const Icon(Icons.event_available_outlined),
            title: const Text('تنبيه المناسبات الهجرية'),
            subtitle: const Text('إشعار في الصباح عند وجود مناسبة'),
            value: hijriEventsOn,
            onChanged: onHijriEventsChanged,
          ),
          const Divider(height: 1),
          SwitchListTile(
            secondary: const Icon(Icons.water_drop_outlined),
            title: const Text('تنبيه المطر وآية المطر'),
            subtitle: const Text('إشعار بآية أو دعاء عند نزول المطر في منطقتك'),
            value: weatherOn,
            onChanged: onWeatherChanged,
          ),
          const Divider(height: 1),
          SwitchListTile(
            secondary: const Icon(Icons.public),
            title: const Text('الأحداث العالمية اليومية'),
            subtitle: const Text(
              'إشعار بحدث وقع في مثل هذا اليوم مع سنة وقوعه',
            ),
            value: globalEventsOn,
            onChanged: onGlobalEventsChanged,
          ),
          const Divider(height: 1),
          SwitchListTile(
            secondary: const Icon(Icons.push_pin_outlined),
            title: const Text('إشعار دائم بمواقيت الصلاة'),
            subtitle: const Text('تظهر المواقيت بشكل دائم في لوحة الإشعارات'),
            value: persistentOn,
            onChanged: onPersistentChanged,
          ),
        ],
      ),
    );
  }
}

class _LabeledDropdown<T> extends StatelessWidget {
  const _LabeledDropdown({
    required this.icon,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.hint,
  });

  final IconData icon;
  final String label;
  final T? value;
  final String? hint;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 8),
        Text('$label:'),
        const SizedBox(width: 12),
        Expanded(
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              isExpanded: true,
              value: value,
              hint: hint == null
                  ? null
                  : Text(hint!, overflow: TextOverflow.ellipsis),
              items: items,
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}

class _PrayerTimesSection extends StatelessWidget {
  const _PrayerTimesSection({
    required this.times,
    required this.now,
    required this.onRefresh,
  });

  final PrayerTimesResult times;
  final DateTime now;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final nextKey = times.nextPrayer(now)?.key;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.mosque_outlined, color: theme.colorScheme.primary),
            const SizedBox(width: 8),
            Text(
              'مواقيت الصلاة',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const Spacer(),
            Text(
              times.source == 'api' ? 'من الخدمة' : 'حساب محلي',
              style: theme.textTheme.labelSmall,
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(times.methodLabel, style: theme.textTheme.bodySmall),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 1.15,
          children: [
            for (final key in prayerKeys)
              _PrayerTile(
                label: prayerLabels[key] ?? key,
                icon: _prayerIcon(key),
                time: times.times[key],
                isNext: key == nextKey,
              ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Text(times.city.name, style: theme.textTheme.bodySmall),
            const Spacer(),
            TextButton.icon(
              onPressed: onRefresh,
              icon: const Icon(Icons.cloud_sync_outlined, size: 18),
              label: const Text('تحديث من الخدمة'),
            ),
          ],
        ),
      ],
    );
  }
}

class _PrayerTile extends StatelessWidget {
  const _PrayerTile({
    required this.label,
    required this.icon,
    required this.time,
    required this.isNext,
  });

  final String label;
  final IconData icon;
  final DateTime? time;
  final bool isNext;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final background = isNext
        ? cs.primaryContainer
        : cs.surfaceContainerHighest;
    final foreground = isNext ? cs.onPrimaryContainer : cs.onSurface;

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
        border: isNext ? Border.all(color: cs.primary, width: 1.5) : null,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 18, color: foreground),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: foreground,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            time == null ? '—' : _formatTime(time!),
            style: TextStyle(
              fontFamily: FontFamily.arabicNumbersFontFamily.name,
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }
}

class _WisdomCard extends StatelessWidget {
  const _WisdomCard({required this.hekma});

  final Hekma hekma;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [cs.secondaryContainer, cs.tertiaryContainer],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome, color: cs.onSecondaryContainer),
              const SizedBox(width: 8),
              Text(
                'حكمة اليوم من أمير المؤمنين',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: cs.onSecondaryContainer,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            hekma.text,
            style: TextStyle(
              fontFamily: FontFamily.rustam.name,
              fontSize: 18,
              height: 1.9,
              color: cs.onSecondaryContainer,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                'نور الأبرار • ${getArabicNumber(hekma.number)}',
                style: TextStyle(
                  fontSize: 12,
                  color: cs.onSecondaryContainer.withValues(alpha: 0.8),
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'نسخ',
                icon: Icon(Icons.copy, color: cs.onSecondaryContainer),
                onPressed: () => _copyText(context, hekma.text),
              ),
              IconButton(
                tooltip: 'تصدير كصورة',
                icon: Icon(Icons.ios_share, color: cs.onSecondaryContainer),
                onPressed: () =>
                    unawaited(showHekmaShareSheet(context, hekma: hekma)),
              ),
              IconButton(
                tooltip: 'مشاركة',
                icon: Icon(
                  Icons.share_outlined,
                  color: cs.onSecondaryContainer,
                ),
                onPressed: () => _shareText(hekma.text),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _UpcomingSection extends StatelessWidget {
  const _UpcomingSection({required this.events});

  final List<HijriEvent> events;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.event_note_outlined, color: theme.colorScheme.primary),
            const SizedBox(width: 8),
            Text(
              'مناسبات قادمة',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        for (final event in events)
          GlassCard(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: theme.colorScheme.secondaryContainer,
                child: Text(
                  getArabicNumber(event.hijriDay),
                  style: TextStyle(
                    fontFamily: FontFamily.arabicNumbersFontFamily.name,
                    color: theme.colorScheme.onSecondaryContainer,
                  ),
                ),
              ),
              title: Text(event.events.first),
              subtitle: Text('${event.monthName} • ${event.gregorianDate}'),
            ),
          ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────
// Calendar
// ─────────────────────────────────────────────────────────

class IslamicCalendarTab extends StatefulWidget {
  const IslamicCalendarTab({
    required this.service,
    required this.now,
    required this.preference,
    required this.onPreferenceChanged,
    super.key,
  });

  final HijriCalendarService service;
  final DateTime now;
  final HijriPreference preference;
  final ValueChanged<HijriPreference> onPreferenceChanged;

  @override
  State<IslamicCalendarTab> createState() => _IslamicCalendarTabState();
}

class _IslamicCalendarTabState extends State<IslamicCalendarTab> {
  static const List<String> _weekdays = [
    'السبت',
    'الأحد',
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
  ];

  int _year = 1448;
  int _month = 1;
  String _monthName = '';
  List<HijriDayCell> _cells = const [];
  bool _loading = true;
  int? _selectedDay;

  @override
  void initState() {
    super.initState();
    unawaited(_init());
  }

  @override
  void didUpdateWidget(covariant IslamicCalendarTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.preference.source != widget.preference.source ||
        oldWidget.preference.offsetDays != widget.preference.offsetDays) {
      unawaited(_init());
    }
  }

  Future<void> _init() async {
    final resolved = await widget.service.resolve(
      widget.now,
      preference: widget.preference,
    );
    _year = resolved.year;
    _month = resolved.month;
    await _loadMonth();
    if (!mounted) return;
    final iso = HijriCalendar.formatIso(widget.now);
    for (final cell in _cells) {
      if (HijriCalendar.formatIso(cell.gregorian) == iso) {
        _selectedDay = cell.hijriDay;
        break;
      }
    }
    setState(() {});
  }

  Future<void> _loadMonth() async {
    setState(() => _loading = true);
    final cells = await widget.service.monthDays(_year, _month);
    final name = await _resolveMonthName();
    if (!mounted) return;
    setState(() {
      _cells = cells;
      _monthName = name;
      _loading = false;
    });
  }

  Future<String> _resolveMonthName() async {
    final calendar = await widget.service.maybeCalendar();
    if (calendar != null && calendar.yearHijri == _year) {
      for (final m in calendar.months) {
        if (m.monthOrder == _month) return m.name;
      }
    }
    return hijriMonthNames[(_month - 1).clamp(0, 11)];
  }

  void _shift(int delta) {
    var month = _month + delta;
    var year = _year;
    if (month < 1) {
      month = 12;
      year -= 1;
    } else if (month > 12) {
      month = 1;
      year += 1;
    }
    setState(() {
      _year = year;
      _month = month;
      _selectedDay = null;
    });
    unawaited(_loadMonth());
  }

  HijriDayCell? get _selected {
    for (final cell in _cells) {
      if (cell.hijriDay == _selectedDay) return cell;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final leading = _cells.isEmpty
        ? 0
        : (_cells.first.gregorian.weekday - DateTime.saturday + 7) % 7;
    final todayIso = HijriCalendar.formatIso(widget.now);
    final selected = _selected;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: _HijriSettingsCard(
            preference: widget.preference,
            onChanged: widget.onPreferenceChanged,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              IconButton(
                tooltip: 'الشهر السابق',
                onPressed: () => _shift(-1),
                icon: const Icon(Icons.chevron_right),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      '$_monthName ${getArabicNumber(_year)} هـ',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (_cells.isNotEmpty)
                      Text(
                        '${_shortDate(_cells.first.gregorian)} - '
                        '${_shortDate(_cells.last.gregorian)}',
                        style: theme.textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'الشهر التالي',
                onPressed: () => _shift(1),
                icon: const Icon(Icons.chevron_left),
              ),
              IconButton(
                tooltip: 'اليوم',
                onPressed: () => unawaited(_init()),
                icon: const Icon(Icons.today_outlined),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              for (final name in _weekdays)
                Expanded(
                  child: Center(
                    child: Text(name, style: theme.textTheme.labelSmall),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : GridView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisSpacing: 4,
                    crossAxisSpacing: 4,
                    childAspectRatio: 0.9,
                  ),
                  itemCount: leading + _cells.length,
                  itemBuilder: (context, index) {
                    if (index < leading) return const SizedBox.shrink();
                    final cell = _cells[index - leading];
                    return _HijriDayCellView(
                      cell: cell,
                      isToday:
                          HijriCalendar.formatIso(cell.gregorian) == todayIso,
                      isSelected: cell.hijriDay == _selectedDay,
                      onTap: () => setState(() => _selectedDay = cell.hijriDay),
                    );
                  },
                ),
        ),
        if (selected != null && selected.hasEvents)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: _SelectedCellDetails(
              cell: selected,
              monthName: _monthName,
              year: _year,
            ),
          ),
      ],
    );
  }
}

class _HijriSettingsCard extends StatelessWidget {
  const _HijriSettingsCard({required this.preference, required this.onChanged});

  final HijriPreference preference;
  final ValueChanged<HijriPreference> onChanged;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                const Icon(Icons.account_balance_outlined, size: 20),
                const SizedBox(width: 8),
                const Text('المصدر:'),
                const SizedBox(width: 12),
                Expanded(
                  child: SegmentedButton<HijriSource>(
                    segments: const [
                      ButtonSegment(
                        value: HijriSource.najaf,
                        label: Text('النجف'),
                      ),
                      ButtonSegment(
                        value: HijriSource.calculated,
                        label: Text('حسابي'),
                      ),
                    ],
                    selected: {preference.source},
                    showSelectedIcon: false,
                    onSelectionChanged: (values) =>
                        onChanged(preference.copyWith(source: values.first)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                const Icon(Icons.tune, size: 20),
                const SizedBox(width: 8),
                const Expanded(child: Text('تعديل يدوي (بالأيام)')),
                IconButton(
                  tooltip: 'إنقاص يوم',
                  onPressed: () => onChanged(
                    preference.copyWith(offsetDays: preference.offsetDays - 1),
                  ),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text(
                  getArabicNumber(preference.offsetDays),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                IconButton(
                  tooltip: 'إضافة يوم',
                  onPressed: () => onChanged(
                    preference.copyWith(offsetDays: preference.offsetDays + 1),
                  ),
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HijriDayCellView extends StatelessWidget {
  const _HijriDayCellView({
    required this.cell,
    required this.isToday,
    required this.isSelected,
    required this.onTap,
  });

  final HijriDayCell cell;
  final bool isToday;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final background = isToday
        ? cs.primary
        : isSelected
        ? cs.primaryContainer
        : cs.surfaceContainerHighest;
    final foreground = isToday
        ? cs.onPrimary
        : isSelected
        ? cs.onPrimaryContainer
        : cs.onSurface;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              getArabicNumber(cell.hijriDay),
              style: TextStyle(
                fontFamily: FontFamily.arabicNumbersFontFamily.name,
                fontWeight: FontWeight.bold,
                color: foreground,
              ),
            ),
            const SizedBox(height: 2),
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: cell.hasEvents ? cs.tertiary : Colors.transparent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectedCellDetails extends StatelessWidget {
  const _SelectedCellDetails({
    required this.cell,
    required this.monthName,
    required this.year,
  });

  final HijriDayCell cell;
  final String monthName;
  final int year;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GlassCard(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${getArabicNumber(cell.hijriDay)} $monthName '
              '${getArabicNumber(year)} هـ',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              _gregorianLabel(cell.gregorian),
              style: theme.textTheme.bodySmall,
            ),
            const Divider(height: 18),
            for (final event in cell.events)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.star_border,
                      size: 18,
                      color: theme.colorScheme.tertiary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(event)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// Ahkam (wisdoms)
// ─────────────────────────────────────────────────────────

class IslamicAhkamTab extends StatefulWidget {
  const IslamicAhkamTab({required this.book, super.key});

  final AhkamBook? book;

  @override
  State<IslamicAhkamTab> createState() => _IslamicAhkamTabState();
}

class _IslamicAhkamTabState extends State<IslamicAhkamTab> {
  final TextEditingController _search = TextEditingController();
  final HekmaNotesService _notes = HekmaNotesService.instance;
  int _chapterIndex = 0;

  @override
  void initState() {
    super.initState();
    _notes.addListener(_onNotesChanged);
    unawaited(_notes.ensureInitialized());
  }

  void _onNotesChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _notes.removeListener(_onNotesChanged);
    _search.dispose();
    super.dispose();
  }

  Future<void> _editExplanation(Hekma hekma) async {
    final controller = TextEditingController(
      text: _notes.textFor(hekma.number),
    );
    final saved = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('شرح الحكمة ${getArabicNumber(hekma.number)}'),
        content: TextField(
          controller: controller,
          autofocus: true,
          minLines: 3,
          maxLines: 6,
          maxLength: 600,
          textDirection: TextDirection.rtl,
          decoration: const InputDecoration(
            hintText: 'اكتب شرحًا أو تأملًا شخصيًا لهذه الحكمة',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (saved == null) return;
    await _notes.save(hekma.number, saved);
  }

  void _exportHekma(Hekma hekma) {
    unawaited(
      showHekmaShareSheet(
        context,
        hekma: hekma,
        explanation: _notes.textFor(hekma.number),
        onExplanationSaved: (text) => _notes.save(hekma.number, text),
      ),
    );
  }

  List<Hekma> get _items {
    final book = widget.book;
    if (book == null) return const [];
    final query = _search.text.trim();
    if (query.isNotEmpty) {
      return book.all
          .where((h) => h.text.contains(query))
          .take(300)
          .toList(growable: false);
    }
    if (book.chapters.isEmpty) return const [];
    final index = _chapterIndex.clamp(0, book.chapters.length - 1);
    return book.chapters[index].all;
  }

  @override
  Widget build(BuildContext context) {
    final book = widget.book;
    if (book == null) {
      return const Center(child: Text('لا تتوفر بيانات الحكم'));
    }

    final items = _items;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              isDense: true,
              prefixIcon: const Icon(Icons.search),
              hintText: 'ابحث في ${getArabicNumber(book.total)} حكمة',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
        if (_search.text.trim().isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                isExpanded: true,
                value: _chapterIndex.clamp(0, book.chapters.length - 1),
                items: [
                  for (var i = 0; i < book.chapters.length; i++)
                    DropdownMenuItem(
                      value: i,
                      child: Text(
                        book.chapters[i].name,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _chapterIndex = value);
                },
              ),
            ),
          ),
        const SizedBox(height: 4),
        Expanded(
          child: items.isEmpty
              ? const Center(child: Text('لا توجد نتائج'))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: items.length,
                  itemBuilder: (context, i) => _HekmaCard(
                    hekma: items[i],
                    explanation: _notes.textFor(items[i].number) ?? '',
                    onEditExplanation: () => _editExplanation(items[i]),
                    onExport: () => _exportHekma(items[i]),
                  ),
                ),
        ),
      ],
    );
  }
}

class _HekmaCard extends StatelessWidget {
  const _HekmaCard({
    required this.hekma,
    required this.explanation,
    required this.onEditExplanation,
    required this.onExport,
  });

  final Hekma hekma;
  final String explanation;
  final VoidCallback onEditExplanation;
  final VoidCallback onExport;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: cs.secondaryContainer,
                  child: Text(
                    getArabicNumber(hekma.number),
                    style: TextStyle(
                      fontSize: 11,
                      fontFamily: FontFamily.arabicNumbersFontFamily.name,
                      color: cs.onSecondaryContainer,
                    ),
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'شرح الحكمة',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.edit_note, size: 20),
                  onPressed: onEditExplanation,
                ),
                IconButton(
                  tooltip: 'نسخ',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.copy, size: 18),
                  onPressed: () => _copyText(context, hekma.text),
                ),
                IconButton(
                  tooltip: 'تصدير كصورة',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.ios_share, size: 18),
                  onPressed: onExport,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Text(
                hekma.text,
                style: TextStyle(
                  fontFamily: FontFamily.rustam.name,
                  fontSize: 17,
                  height: 1.9,
                  color: cs.onSurface,
                ),
              ),
            ),
            if (explanation.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.lightbulb_outline,
                          size: 16,
                          color: cs.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'الشرح',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: cs.primary,
                          ),
                        ),
                        const Spacer(),
                        InkWell(
                          onTap: onEditExplanation,
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              Icons.edit_outlined,
                              size: 16,
                              color: cs.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      explanation,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.7,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ] else
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: onEditExplanation,
                  icon: const Icon(Icons.add_comment_outlined, size: 17),
                  label: const Text('إضافة شرح'),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// Mawlid (births & martyrdoms)
// ─────────────────────────────────────────────────────────

class IslamicMawlidTab extends StatefulWidget {
  const IslamicMawlidTab({required this.entries, super.key});

  final List<MawlidEntry> entries;

  @override
  State<IslamicMawlidTab> createState() => _IslamicMawlidTabState();
}

class _IslamicMawlidTabState extends State<IslamicMawlidTab> {
  String _category = 'الكل';

  @override
  Widget build(BuildContext context) {
    final categories = <String>[
      'الكل',
      ...{for (final entry in widget.entries) entry.category},
    ];

    final filtered = _category == 'الكل'
        ? widget.entries
        : widget.entries
              .where((e) => e.category == _category)
              .toList(growable: false);

    return Column(
      children: [
        SizedBox(
          height: 52,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final category = categories[i];
              return ChoiceChip(
                label: Text(category),
                selected: category == _category,
                onSelected: (_) => setState(() => _category = category),
              );
            },
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            itemCount: filtered.length,
            itemBuilder: (context, i) => _MawlidCard(entry: filtered[i]),
          ),
        ),
      ],
    );
  }
}

class _MawlidCard extends StatelessWidget {
  const _MawlidCard({required this.entry});

  final MawlidEntry entry;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              entry.name,
              style: TextStyle(
                fontFamily: FontFamily.rustam.name,
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: cs.onSurface,
              ),
            ),
            if (entry.title != null && entry.title!.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                entry.title!,
                style: TextStyle(color: cs.primary, fontSize: 13),
              ),
            ],
            const SizedBox(height: 8),
            if (entry.birth != null && entry.birth!.isNotEmpty)
              _InfoRow(
                icon: Icons.celebration_outlined,
                color: cs.tertiary,
                label: 'الولادة',
                value: entry.birth!,
              ),
            if (entry.death != null && entry.death!.isNotEmpty)
              _InfoRow(
                icon: Icons.spa_outlined,
                color: cs.error,
                label: 'الشهادة',
                value: entry.death!,
              ),
            if (entry.burial != null && entry.burial!.isNotEmpty)
              _InfoRow(
                icon: Icons.place_outlined,
                color: cs.onSurfaceVariant,
                label: 'المدفن',
                value: entry.burial!,
              ),
            if (entry.note != null && entry.note!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                entry.note!,
                style: TextStyle(
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                  color: cs.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// Helpers
// ─────────────────────────────────────────────────────────

IconData _prayerIcon(String key) => switch (key) {
  'imsak' => Icons.nightlight_round,
  'fajr' => Icons.wb_twilight,
  'sunrise' => Icons.wb_sunny_outlined,
  'dhuhr' => Icons.light_mode_outlined,
  'asr' => Icons.wb_sunny,
  'sunset' => Icons.wb_twilight_outlined,
  'maghrib' => Icons.nights_stay_outlined,
  'isha' => Icons.dark_mode_outlined,
  'midnight' => Icons.bedtime_outlined,
  _ => Icons.schedule,
};

String _formatTime(DateTime time) {
  final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
  final period = time.hour < 12 ? 'ص' : 'م';
  final minute = time.minute < 10
      ? '٠${getArabicNumber(time.minute)}'
      : getArabicNumber(time.minute);
  return '${getArabicNumber(hour)}:$minute $period';
}

String _shortDate(DateTime date) =>
    '${getArabicNumber(date.day)}/${getArabicNumber(date.month)}';

String _gregorianLabel(DateTime date) =>
    '${hijriWeekdayName(date.weekday)} • ${getArabicNumber(date.day)}/'
    '${getArabicNumber(date.month)}/${getArabicNumber(date.year)} م';

void _copyText(BuildContext context, String text) {
  Clipboard.setData(ClipboardData(text: text));
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(const SnackBar(content: Text('تم النسخ')));
}

Future<void> _shareText(String text) {
  return SharePlus.instance.share(ShareParams(text: text));
}
