import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stores the user's personal explanation for each wisdom (حكمة).
///
/// Explanations are keyed by the wisdom number so they survive list rebuilds
/// and JSON reloads. The whole map is persisted as a small JSON object.
class HekmaNotesService extends ChangeNotifier {
  HekmaNotesService._();

  static final HekmaNotesService instance = HekmaNotesService._();

  static const String _prefsKey = 'hekma_explanations_v1';

  Map<int, String> _notes = const {};
  bool _initialized = false;

  Map<int, String> get notes => _notes;

  String? textFor(int number) {
    final text = _notes[number];
    return text == null || text.trim().isEmpty ? null : text;
  }

  Future<void> ensureInitialized() async {
    if (_initialized) return;
    _initialized = true;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return;
      final loaded = <int, String>{};
      decoded.forEach((key, value) {
        final number = int.tryParse('$key');
        if (number != null && value is String && value.trim().isNotEmpty) {
          loaded[number] = value.trim();
        }
      });
      _notes = loaded;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> save(int number, String text) async {
    await ensureInitialized();
    final value = text.trim();
    final next = Map<int, String>.from(_notes);
    if (value.isEmpty) {
      next.remove(number);
    } else {
      next[number] = value;
    }
    _notes = next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefsKey,
      jsonEncode({
        for (final entry in next.entries) '${entry.key}': entry.value,
      }),
    );
    notifyListeners();
  }

  Future<void> remove(int number) => save(number, '');

  @visibleForTesting
  Future<void> debugReload() async {
    _initialized = false;
    _notes = const {};
    await ensureInitialized();
  }

  @visibleForTesting
  Future<void> debugReset() async {
    _initialized = false;
    _notes = const {};
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefsKey);
  }
}
