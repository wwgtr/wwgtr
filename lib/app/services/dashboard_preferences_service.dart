// Boolean flags mirror the persisted schema, and the JSON factory is kept
// beside the fields it parses for readability.
// ignore_for_file: avoid_positional_boolean_parameters, sort_constructors_first

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Cards that can be shown, hidden and reordered on the dashboard.
enum DashboardSection {
  continueReading,
  adhkar,
  prayerTimes,
  khatma,
  listen,
  occasions,
  journey,
  quickActions,
  events,
}

extension DashboardSectionUi on DashboardSection {
  String get label => switch (this) {
    DashboardSection.continueReading => 'أكمل القراءة',
    DashboardSection.adhkar => 'أذكار اللحظة',
    DashboardSection.prayerTimes => 'مواقيت الصلاة',
    DashboardSection.khatma => 'الختمة',
    DashboardSection.listen => 'استئناف التلاوة',
    DashboardSection.occasions => 'المناسبة القادمة',
    DashboardSection.journey => 'رحلتي',
    DashboardSection.quickActions => 'الوصول السريع',
    DashboardSection.events => 'حدث في مثل هذا اليوم',
  };

  IconData get icon => switch (this) {
    DashboardSection.continueReading => Icons.play_circle_outline,
    DashboardSection.adhkar => Icons.auto_awesome,
    DashboardSection.prayerTimes => Icons.access_time,
    DashboardSection.khatma => Icons.flag_outlined,
    DashboardSection.listen => Icons.headphones_outlined,
    DashboardSection.occasions => Icons.event_outlined,
    DashboardSection.journey => Icons.insights_outlined,
    DashboardSection.quickActions => Icons.grid_view_rounded,
    DashboardSection.events => Icons.public,
  };
}

/// Persisted dashboard layout: section order, hidden cards and density.
@immutable
class DashboardPreferences {
  const DashboardPreferences({
    this.order = defaultOrder,
    this.hidden = const {},
    this.compact = false,
    this.smartOrder = true,
  });

  static const List<DashboardSection> defaultOrder = [
    DashboardSection.continueReading,
    DashboardSection.adhkar,
    DashboardSection.prayerTimes,
    DashboardSection.khatma,
    DashboardSection.listen,
    DashboardSection.occasions,
    DashboardSection.journey,
    DashboardSection.quickActions,
    DashboardSection.events,
  ];

  final List<DashboardSection> order;
  final Set<DashboardSection> hidden;
  final bool compact;
  final bool smartOrder;

  /// [order] with unknown/missing sections normalised.
  List<DashboardSection> get normalizedOrder {
    final result = <DashboardSection>[];
    for (final section in order) {
      if (!result.contains(section)) result.add(section);
    }
    for (final section in defaultOrder) {
      if (!result.contains(section)) result.add(section);
    }
    return result;
  }

  List<DashboardSection> get visibleOrder =>
      normalizedOrder.where((section) => !hidden.contains(section)).toList();

  DashboardPreferences copyWith({
    List<DashboardSection>? order,
    Set<DashboardSection>? hidden,
    bool? compact,
    bool? smartOrder,
  }) => DashboardPreferences(
    order: order ?? this.order,
    hidden: hidden ?? this.hidden,
    compact: compact ?? this.compact,
    smartOrder: smartOrder ?? this.smartOrder,
  );

  Map<String, dynamic> toJson() => {
    'order': order.map((section) => section.name).toList(),
    'hidden': hidden.map((section) => section.name).toList(),
    'compact': compact,
    'smartOrder': smartOrder,
  };

  factory DashboardPreferences.fromJson(Map<String, dynamic> json) {
    final order = <DashboardSection>[];
    final rawOrder = json['order'];
    if (rawOrder is List) {
      for (final value in rawOrder) {
        final section = _byName(value);
        if (section != null && !order.contains(section)) order.add(section);
      }
    }

    final hidden = <DashboardSection>{};
    final rawHidden = json['hidden'];
    if (rawHidden is List) {
      for (final value in rawHidden) {
        final section = _byName(value);
        if (section != null) hidden.add(section);
      }
    }

    return DashboardPreferences(
      order: order.isEmpty ? defaultOrder : order,
      hidden: hidden,
      compact: json['compact'] == true,
      smartOrder: json['smartOrder'] != false,
    );
  }

  static DashboardSection? _byName(Object? value) {
    if (value is! String) return null;
    for (final section in DashboardSection.values) {
      if (section.name == value) return section;
    }
    return null;
  }
}

/// Loads and stores the dashboard layout, notifying the page on every change.
class DashboardPreferencesService extends ChangeNotifier {
  DashboardPreferencesService._();

  static final DashboardPreferencesService instance =
      DashboardPreferencesService._();

  static const String prefsKey = 'dashboard_prefs_v1';

  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();

  DashboardPreferences _value = const DashboardPreferences();
  bool _loaded = false;

  DashboardPreferences get value => _value;
  bool get isLoaded => _loaded;

  Future<void> ensureInitialized() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final raw = await _prefs.getString(prefsKey);
      if (raw != null) {
        _value = DashboardPreferences.fromJson(
          jsonDecode(raw) as Map<String, dynamic>,
        );
      }
    } catch (error) {
      debugPrint('DashboardPreferencesService load error: $error');
    }
    notifyListeners();
  }

  Future<void> setCompact(bool value) =>
      _update(_value.copyWith(compact: value));

  Future<void> setSmartOrder(bool value) =>
      _update(_value.copyWith(smartOrder: value));

  Future<void> toggleHidden(DashboardSection section, bool hidden) {
    final next = {..._value.hidden};
    if (hidden) {
      next.add(section);
    } else {
      next.remove(section);
    }
    return _update(_value.copyWith(hidden: next));
  }

  Future<void> reorder(int oldIndex, int newIndex) {
    final order = [..._value.normalizedOrder];
    if (oldIndex < 0 || oldIndex >= order.length) return Future.value();
    final target = newIndex.clamp(0, order.length - 1);
    final section = order.removeAt(oldIndex);
    order.insert(target, section);
    return _update(_value.copyWith(order: order));
  }

  Future<void> reset() => _update(const DashboardPreferences());

  Future<void> _update(DashboardPreferences next) async {
    _value = next;
    notifyListeners();
    try {
      await _prefs.setString(prefsKey, jsonEncode(next.toJson()));
    } catch (error) {
      debugPrint('DashboardPreferencesService save error: $error');
    }
  }

  @visibleForTesting
  void debugResetInMemory() {
    _loaded = false;
    _value = const DashboardPreferences();
  }
}
