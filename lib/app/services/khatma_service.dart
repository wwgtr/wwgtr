import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:my_quran/app/models/khatma.dart';
import 'package:my_quran/app/services/reading_stats_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Manages the user's khatma (full-Quran reading) plan.
class KhatmaService extends ChangeNotifier {
  KhatmaService._();

  static final KhatmaService instance = KhatmaService._();

  static const String _key = 'khatma_plan_v1';
  static const int totalPages = 604;

  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();
  KhatmaPlan? _plan;
  bool _loaded = false;

  KhatmaPlan? get plan => _plan;
  bool get hasPlan => _plan != null;

  Future<void> init() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final raw = await _prefs.getString(_key);
      if (raw != null) {
        _plan = KhatmaPlan.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      }
    } catch (error) {
      debugPrint('KhatmaService load error: $error');
    }
    notifyListeners();
  }

  Future<void> startPlan({required int totalDays, DateTime? startDate}) async {
    _plan = KhatmaPlan(
      startDate: startDate ?? DateTime.now(),
      totalDays: totalDays.clamp(1, 365),
    );
    await _prefs.setString(_key, jsonEncode(_plan!.toJson()));
    notifyListeners();
  }

  Future<void> cancelPlan() async {
    _plan = null;
    await _prefs.remove(_key);
    notifyListeners();
  }

  /// Computes current progress using the recorded [stats].
  KhatmaStatus? status(ReadingStatsService stats, {DateTime? now}) {
    final plan = _plan;
    if (plan == null) return null;

    final today = now ?? DateTime.now();
    final start = DateTime(
      plan.startDate.year,
      plan.startDate.month,
      plan.startDate.day,
    );
    final current = DateTime(today.year, today.month, today.day);
    final elapsed = current.difference(start).inDays + 1;
    final elapsedDays = elapsed.clamp(1, plan.totalDays);

    final pagesPerDay = plan.pagesPerDay;
    final pagesRead = stats.pagesSince(start).clamp(0, totalPages);
    final expectedPages = ((elapsed - 1) * pagesPerDay).clamp(0, totalPages);
    final startPageToday = ((elapsedDays - 1) * pagesPerDay + 1).clamp(
      1,
      totalPages,
    );
    final endPageToday = (elapsedDays * pagesPerDay).clamp(1, totalPages);

    return KhatmaStatus(
      plan: plan,
      elapsedDays: elapsedDays,
      daysRemaining: (plan.totalDays - elapsedDays).clamp(0, plan.totalDays),
      pagesRead: pagesRead,
      expectedPages: expectedPages,
      startPageToday: startPageToday,
      endPageToday: endPageToday,
      progress: pagesRead / totalPages,
    );
  }
}
