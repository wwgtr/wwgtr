import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:my_quran/quran/quran.dart';

/// Aggregated reading statistics for display and export.
@immutable
class ReadingStats {
  const ReadingStats({
    required this.todayPages,
    required this.totalUniquePages,
    required this.cumulativePages,
    required this.streakDays,
    required this.longestStreakDays,
    required this.activeDays,
    required this.bestDayPages,
    required this.last7Days,
    required this.todayMinutes,
    required this.totalMinutes,
    required this.todayVerses,
    required this.totalVerses,
  });

  /// Distinct pages read today.
  final int todayPages;

  /// Distinct pages read since the app was first used (coverage).
  final int totalUniquePages;

  /// Sum of daily page counts (reading effort, may exceed the page total).
  final int cumulativePages;

  /// Consecutive days (ending today or yesterday) with at least one page.
  final int streakDays;

  /// Longest consecutive run of active days ever recorded.
  final int longestStreakDays;

  /// Number of days with at least one page read.
  final int activeDays;

  /// Highest page count in a single day.
  final int bestDayPages;

  /// Page counts for the last 7 days, oldest first.
  final List<int> last7Days;

  /// Active reading minutes today.
  final int todayMinutes;

  /// Active reading minutes since the app was first used.
  final int totalMinutes;

  /// Estimated verses read today.
  final int todayVerses;

  /// Estimated verses across all distinct pages read.
  final int totalVerses;

  /// Fraction of the Quran covered (distinct pages / total pages).
  double get coverage =>
      (totalUniquePages / Quran.totalPagesCount).clamp(0.0, 1.0);

  /// Percent of the Quran covered, rounded for display.
  int get coveragePercent => (coverage * 100).round();

  static const ReadingStats empty = ReadingStats(
    todayPages: 0,
    totalUniquePages: 0,
    cumulativePages: 0,
    streakDays: 0,
    longestStreakDays: 0,
    activeDays: 0,
    bestDayPages: 0,
    last7Days: [0, 0, 0, 0, 0, 0, 0],
    todayMinutes: 0,
    totalMinutes: 0,
    todayVerses: 0,
    totalVerses: 0,
  );
}

/// Records which Quran pages the user reads each day, how long they read and
/// derives streaks, coverage and richer analytics.
///
/// Storage is a compact per-day rollup (pages + active seconds). A background
/// session tracker feeds [recordSeconds] while the reader is in the foreground.
class ReadingStatsService extends ChangeNotifier {
  ReadingStatsService._();

  static final ReadingStatsService instance = ReadingStatsService._();

  static const String _key = 'reading_stats_v1';
  static const int _storageVersion = 2;
  static const int _maxDays = 400;
  static const int _maxSecondsPerDay = 24 * 60 * 60;

  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();
  final Map<String, Set<int>> _days = {};
  final Map<String, int> _seconds = {};
  bool _loaded = false;

  ReadingStats _stats = ReadingStats.empty;
  ReadingStats get stats => _stats;

  /// Cumulative active seconds recorded today (for a live in-reader display).
  int get todaySeconds {
    final value = _seconds[_dateKey(DateTime.now())] ?? 0;
    return value;
  }

  static String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  Future<void> init() async {
    if (_loaded) return;
    _loaded = true;
    await _load();
  }

  Future<void> _load() async {
    try {
      final raw = await _prefs.getString(_key);
      if (raw != null) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic> &&
            decoded['v'] == _storageVersion) {
          final days = decoded['days'] as Map<String, dynamic>? ?? const {};
          for (final entry in days.entries) {
            final pages = (entry.value as List).whereType<num>();
            _days[entry.key] = pages.map((e) => e.toInt()).toSet();
          }
          final seconds =
              decoded['seconds'] as Map<String, dynamic>? ?? const {};
          for (final entry in seconds.entries) {
            final value = entry.value;
            if (value is num) _seconds[entry.key] = value.toInt();
          }
        } else if (decoded is Map<String, dynamic>) {
          // Legacy format: { date: [pages] }.
          for (final entry in decoded.entries) {
            final pages = (entry.value as List).whereType<num>();
            _days[entry.key] = pages.map((e) => e.toInt()).toSet();
          }
        }
      }
    } catch (error) {
      debugPrint('ReadingStatsService load error: $error');
    }
    _recompute();
  }

  Future<void> _persist() async {
    try {
      final keys = <String>{..._days.keys, ..._seconds.keys}.toList()..sort();
      final trimmed = keys.length > _maxDays
          ? keys.sublist(keys.length - _maxDays)
          : keys;
      final json = {
        'v': _storageVersion,
        'days': {
          for (final key in trimmed)
            if (_days[key]?.isNotEmpty ?? false)
              key: _days[key]!.toList()..sort(),
        },
        'seconds': {
          for (final key in trimmed)
            if ((_seconds[key] ?? 0) > 0) key: _seconds[key],
        },
      };
      await _prefs.setString(_key, jsonEncode(json));
    } catch (error) {
      debugPrint('ReadingStatsService persist error: $error');
    }
  }

  /// Records that [page] was read today.
  Future<void> recordPage(int page) async {
    await init();
    final key = _dateKey(DateTime.now());
    final set = _days.putIfAbsent(key, () => <int>{});
    if (set.add(page)) {
      _recompute();
      await _persist();
      notifyListeners();
    }
  }

  /// Adds [seconds] of active reading time to today.
  Future<void> recordSeconds(int seconds) async {
    if (seconds <= 0) return;
    await init();
    final key = _dateKey(DateTime.now());
    final next = ((_seconds[key] ?? 0) + seconds).clamp(0, _maxSecondsPerDay);
    if (next == _seconds[key]) return;
    _seconds[key] = next;
    _recompute();
    await _persist();
    notifyListeners();
  }

  /// Clears all recorded reading statistics.
  Future<void> reset() async {
    await init();
    _days.clear();
    _seconds.clear();
    _recompute();
    await _prefs.remove(_key);
    notifyListeners();
  }

  /// Distinct pages read on or after [date].
  int pagesSince(DateTime date) {
    final start = DateTime(date.year, date.month, date.day);
    final pages = <int>{};
    for (final entry in _days.entries) {
      final parsed = DateTime.tryParse(entry.key);
      if (parsed == null || parsed.isBefore(start)) continue;
      pages.addAll(entry.value);
    }
    return pages.length;
  }

  /// All distinct pages ever read.
  Set<int> get uniquePages {
    final pages = <int>{};
    _days.values.forEach(pages.addAll);
    return pages;
  }

  /// Distinct pages read on [date].
  int pagesOn(DateTime date) => _days[_dateKey(date)]?.length ?? 0;

  /// Active reading minutes on [date].
  int minutesOn(DateTime date) => (_seconds[_dateKey(date)] ?? 0) ~/ 60;

  /// Page counts for the last [days] days, oldest first (today last).
  List<int> pagesForLastNDays(int days, {DateTime? now}) {
    final today = now ?? DateTime.now();
    return [
      for (var i = days - 1; i >= 0; i--)
        pagesOn(today.subtract(Duration(days: i))),
    ];
  }

  /// Active minutes for the last [days] days, oldest first (today last).
  List<int> minutesForLastNDays(int days, {DateTime? now}) {
    final today = now ?? DateTime.now();
    return [
      for (var i = days - 1; i >= 0; i--)
        minutesOn(today.subtract(Duration(days: i))),
    ];
  }

  /// Number of pages read, per surah, across all distinct pages.
  ///
  /// Only counts each page once. Returns an empty map until the Quran data is
  /// available.
  Map<int, int> surahCoverage() {
    final pageData = Quran.instance.pageData;
    if (pageData.isEmpty) return const {};
    final result = <int, int>{};
    for (final page in uniquePages) {
      final index = page - 1;
      if (index < 0 || index >= pageData.length) continue;
      for (final entry in pageData[index]) {
        final surah = entry['surah'];
        if (surah == null) continue;
        result[surah] = (result[surah] ?? 0) + 1;
      }
    }
    return result;
  }

  /// Estimated number of verses contained in [pages].
  int versesForPages(Iterable<int> pages) {
    final perPage = _versesPerPage();
    if (perPage == null) {
      return (pages.length * Quran.totalVerseCount / Quran.totalPagesCount)
          .round();
    }
    var total = 0;
    for (final page in pages) {
      final index = page - 1;
      if (index < 0 || index >= perPage.length) continue;
      total += perPage[index];
    }
    return total;
  }

  List<int>? _versesPerPageCache;

  List<int>? _versesPerPage() {
    if (_versesPerPageCache != null) return _versesPerPageCache;
    final pageData = Quran.instance.pageData;
    if (pageData.isEmpty) return null;
    final counts = <int>[];
    for (var i = 0; i < pageData.length; i++) {
      counts.add(Quran.instance.getVerseCountByPage(i + 1));
    }
    _versesPerPageCache = counts;
    return counts;
  }

  void _recompute() {
    final today = DateTime.now();
    final todayKey = _dateKey(today);
    final todayPages = _days[todayKey]?.length ?? 0;

    final allPages = <int>{};
    var activeDays = 0;
    var best = 0;
    var cumulative = 0;
    for (final entry in _days.entries) {
      if (entry.value.isEmpty) continue;
      activeDays++;
      cumulative += entry.value.length;
      allPages.addAll(entry.value);
      if (entry.value.length > best) best = entry.value.length;
    }

    final totalSeconds = _seconds.values.fold<int>(0, (a, b) => a + b);

    // Streak: count backwards from today; allow today to be empty so a user
    // who has not read yet today keeps yesterday's streak.
    var streak = 0;
    var cursor = today;
    if (_days[_dateKey(today)]?.isEmpty ?? true) {
      cursor = today.subtract(const Duration(days: 1));
    }
    while (_days[_dateKey(cursor)]?.isNotEmpty ?? false) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }

    final last7 = <int>[];
    for (var i = 6; i >= 0; i--) {
      final day = today.subtract(Duration(days: i));
      last7.add(_days[_dateKey(day)]?.length ?? 0);
    }

    _stats = ReadingStats(
      todayPages: todayPages,
      totalUniquePages: allPages.length,
      cumulativePages: cumulative,
      streakDays: streak,
      longestStreakDays: _longestStreak(),
      activeDays: activeDays,
      bestDayPages: best,
      last7Days: last7,
      todayMinutes: (_seconds[todayKey] ?? 0) ~/ 60,
      totalMinutes: totalSeconds ~/ 60,
      todayVerses: versesForPages(_days[todayKey] ?? const <int>{}),
      totalVerses: versesForPages(allPages),
    );
  }

  int _longestStreak() {
    final keys =
        _days.entries
            .where((entry) => entry.value.isNotEmpty)
            .map((entry) => entry.key)
            .toList()
          ..sort();
    var longest = 0;
    var run = 0;
    DateTime? previous;
    for (final key in keys) {
      final date = DateTime.tryParse(key);
      if (date == null) continue;
      if (previous != null && date.difference(previous).inDays == 1) {
        run++;
      } else {
        run = 1;
      }
      if (run > longest) longest = run;
      previous = date;
    }
    return longest;
  }
}
