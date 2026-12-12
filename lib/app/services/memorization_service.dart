import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:my_quran/app/models/memorization.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

/// Persists the ranges of the Quran the user has memorized.
class MemorizationService extends ChangeNotifier {
  MemorizationService._();

  static final MemorizationService instance = MemorizationService._();

  static const String _key = 'memorization_ranges_v1';

  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();
  final Uuid _uuid = const Uuid();
  List<MemorizedRange> _ranges = [];
  bool _loaded = false;

  List<MemorizedRange> get ranges => List.unmodifiable(_ranges);

  /// Total number of memorized verses across all ranges.
  int get verseCount => _ranges.fold(0, (sum, range) => sum + range.verseCount);

  Future<void> init() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final raw = await _prefs.getStringList(_key);
      if (raw != null) {
        _ranges = raw
            .map(
              (item) => MemorizedRange.fromJson(
                jsonDecode(item) as Map<String, dynamic>,
              ),
            )
            .toList();
      }
    } catch (error) {
      debugPrint('MemorizationService load error: $error');
    }
    notifyListeners();
  }

  Future<void> _persist() async {
    try {
      await _prefs.setStringList(
        _key,
        _ranges.map((range) => jsonEncode(range.toJson())).toList(),
      );
    } catch (error) {
      debugPrint('MemorizationService persist error: $error');
    }
  }

  bool isMemorized(int surah, int verse) =>
      _ranges.any((range) => range.contains(surah, verse));

  bool isRangeCovered(int surah, int start, int end) {
    for (var verse = start; verse <= end; verse++) {
      if (!isMemorized(surah, verse)) return false;
    }
    return true;
  }

  Future<MemorizedRange> addRange({
    required int surah,
    required int start,
    required int end,
    int repetitions = 0,
  }) async {
    await init();
    final normalStart = start <= end ? start : end;
    final normalEnd = start <= end ? end : start;
    final range = MemorizedRange(
      id: _uuid.v4(),
      surah: surah,
      start: normalStart,
      end: normalEnd,
      createdAt: DateTime.now(),
      repetitions: repetitions,
    );
    _ranges = [..._ranges, range];
    await _persist();
    notifyListeners();
    return range;
  }

  Future<void> removeRange(String id) async {
    _ranges = _ranges.where((range) => range.id != id).toList();
    await _persist();
    notifyListeners();
  }

  Future<void> incrementRepetitions(String id) async {
    _ranges = _ranges
        .map(
          (range) => range.id == id
              ? range.copyWith(repetitions: range.repetitions + 1)
              : range,
        )
        .toList();
    await _persist();
    notifyListeners();
  }
}
