import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:my_quran/app/models/study.dart';

/// Tracks how many times each dhikr was recited today, plus the user's daily
/// goal streak. The progress is local and resets automatically each day.
class AdhkarProgressService extends ChangeNotifier {
  AdhkarProgressService._();

  static final AdhkarProgressService instance = AdhkarProgressService._();

  static const String storageKey = 'adhkar_progress_v1';
  static const String fontSizeKey = 'adhkar_font_size_v1';

  static const List<String> dailyCoreCategories = <String>[
    'morning',
    'evening',
  ];

  bool _initialized = false;
  String _day = '';
  final Map<String, int> _counts = <String, int>{};
  final Map<String, int> _log = <String, int>{};
  int _streak = 0;
  String _lastGoalDay = '';
  double _fontSize = 20;

  bool get isInitialized => _initialized;
  String get day => _day;
  Map<String, int> get counts => Map<String, int>.unmodifiable(_counts);
  Map<String, int> get log => Map<String, int>.unmodifiable(_log);
  int get streak => _streak;
  double get fontSize => _fontSize;

  Future<void> ensureInitialized({DateTime? now}) async {
    if (_initialized) {
      _rolloverIfNeeded(now ?? DateTime.now());
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          _day = decoded['day'] as String? ?? '';
          final counts = decoded['counts'];
          if (counts is Map<String, dynamic>) {
            counts.forEach((key, value) {
              if (value is int && value > 0) _counts[key] = value;
            });
          }
          final log = decoded['log'];
          if (log is Map<String, dynamic>) {
            log.forEach((key, value) {
              if (value is int && value >= 0) _log[key] = value;
            });
          }
          _streak = decoded['streak'] as int? ?? 0;
          _lastGoalDay = decoded['lastGoalDay'] as String? ?? '';
        }
      } catch (error) {
        debugPrint('AdhkarProgressService decode error: $error');
      }
    }
    _fontSize = prefs.getDouble(fontSizeKey) ?? 20;
    _initialized = true;
    _rolloverIfNeeded(now ?? DateTime.now());
    if (_day.isEmpty) {
      _day = _dayKey(now ?? DateTime.now());
      _log.putIfAbsent(_day, () => 0);
      unawaited(_persist());
    }
    notifyListeners();
  }

  /// Re-evaluates the daily goal after the caller refreshed its categories.
  Future<void> syncToday(
    List<AdhkarCategory> categories, {
    DateTime? now,
  }) async {
    await ensureInitialized(now: now);
    _updateGoal(categories);
    notifyListeners();
  }

  int countFor(AdhkarItem item) => _counts[item.id] ?? 0;

  bool isComplete(AdhkarItem item) => countFor(item) >= item.effectiveRepeat;

  int doneForCategory(AdhkarCategory category) =>
      category.items.where(isComplete).length;

  bool isCategoryComplete(AdhkarCategory category) =>
      category.items.isNotEmpty &&
      doneForCategory(category) == category.items.length;

  double categoryProgress(AdhkarCategory category) {
    if (category.items.isEmpty) return 0;
    return doneForCategory(category) / category.items.length;
  }

  int get completedItems => _counts.values.where((value) => value > 0).length;

  /// Increments the counter. Returns `true` when the recommended count has
  /// just been reached (or was already reached).
  Future<bool> increment(AdhkarItem item, {DateTime? now}) async {
    await ensureInitialized(now: now);
    if (isComplete(item)) return true;
    _counts[item.id] = countFor(item) + 1;
    final today = _dayKey(now ?? DateTime.now());
    _log[today] = (_log[today] ?? 0) + 1;
    await _persist();
    notifyListeners();
    return isComplete(item);
  }

  Future<void> decrement(AdhkarItem item, {DateTime? now}) async {
    await ensureInitialized(now: now);
    final current = countFor(item);
    if (current <= 0) return;
    final next = current - 1;
    if (next == 0) {
      _counts.remove(item.id);
    } else {
      _counts[item.id] = next;
    }
    final today = _dayKey(now ?? DateTime.now());
    final logged = _log[today] ?? 0;
    _log[today] = logged > 0 ? logged - 1 : 0;
    await _persist();
    notifyListeners();
  }

  Future<void> resetItem(AdhkarItem item) async {
    await ensureInitialized();
    _counts.remove(item.id);
    await _persist();
    notifyListeners();
  }

  Future<void> resetCategory(AdhkarCategory category) async {
    await ensureInitialized();
    for (final item in category.items) {
      _counts.remove(item.id);
    }
    await _persist();
    notifyListeners();
  }

  Future<void> setFontSize(double value) async {
    _fontSize = value.clamp(14, 36).toDouble();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(fontSizeKey, _fontSize);
    notifyListeners();
  }

  /// Resets today's counters while keeping the streak and day log.
  Future<void> restartToday({DateTime? now}) async {
    await ensureInitialized(now: now);
    _counts.clear();
    final today = _dayKey(now ?? DateTime.now());
    _log[today] = 0;
    await _persist();
    notifyListeners();
  }

  @visibleForTesting
  Future<void> debugSetDay(String day) async {
    await ensureInitialized();
    _day = day;
    _counts.clear();
    _log.putIfAbsent(day, () => 0);
    await _persist();
    notifyListeners();
  }

  @visibleForTesting
  void debugResetInMemory() {
    _initialized = false;
    _day = '';
    _counts.clear();
    _log.clear();
    _streak = 0;
    _lastGoalDay = '';
    _fontSize = 20;
  }

  void _rolloverIfNeeded(DateTime now) {
    final today = _dayKey(now);
    if (_day == today) return;
    _day = today;
    _counts.clear();
    _log.putIfAbsent(today, () => 0);
    final cutoff = now.subtract(const Duration(days: 30));
    _log.removeWhere((key, _) {
      final parsed = DateTime.tryParse(key);
      return parsed != null && parsed.isBefore(cutoff);
    });
    unawaited(_persist());
  }

  void _updateGoal(List<AdhkarCategory> categories) {
    if (categories.isEmpty || _day.isEmpty) return;
    final core = categories
        .where((category) => dailyCoreCategories.contains(category.id))
        .toList(growable: false);
    if (core.isEmpty) return;
    final total = core.fold<int>(
      0,
      (sum, category) => sum + category.items.length,
    );
    final done = core.fold<int>(
      0,
      (sum, category) => sum + doneForCategory(category),
    );
    if (total == 0 || done < total || _lastGoalDay == _day) return;
    final previous = DateTime.tryParse(_lastGoalDay);
    final current = DateTime.tryParse(_day);
    if (previous != null &&
        current != null &&
        current.difference(previous).inDays == 1) {
      _streak += 1;
    } else {
      _streak = 1;
    }
    _lastGoalDay = _day;
    unawaited(_persist());
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      storageKey,
      jsonEncode(<String, Object>{
        'day': _day,
        'counts': _counts,
        'log': _log,
        'streak': _streak,
        'lastGoalDay': _lastGoalDay,
      }),
    );
  }

  static String _dayKey(DateTime value) {
    final local = value.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    return '${local.year}-$month-$day';
  }
}
