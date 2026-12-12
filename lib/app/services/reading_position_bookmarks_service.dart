import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:my_quran/app/models.dart';

/// A named reading position the user explicitly saved to return to later.
class SavedReadingPosition {
  const SavedReadingPosition({
    required this.id,
    required this.label,
    required this.position,
    required this.createdAt,
  });

  factory SavedReadingPosition.fromJson(Map<String, dynamic> json) {
    return SavedReadingPosition(
      id: json['id'] as String,
      label: json['label'] as String? ?? '',
      position: ReadingPosition.fromJson(
        json['position'] as Map<String, dynamic>,
      ),
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  final String id;
  final String label;
  final ReadingPosition position;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label,
    'position': position.toJson(),
    'createdAt': createdAt.toIso8601String(),
  };
}

/// Persists the user's explicitly saved reading positions.
class ReadingPositionBookmarksService {
  static const String _key = 'saved_reading_positions';
  static final SharedPreferencesAsync _prefs = SharedPreferencesAsync();

  static Future<List<SavedReadingPosition>> load() async {
    final raw = await _prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final items = decoded
          .map((e) => SavedReadingPosition.fromJson(e as Map<String, dynamic>))
          .toList();
      items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return items;
    } catch (_) {
      return [];
    }
  }

  static Future<void> _saveAll(List<SavedReadingPosition> items) async {
    await _prefs.setString(
      _key,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  static Future<SavedReadingPosition> add(
    ReadingPosition position,
    String label,
  ) async {
    final items = await load();
    final entry = SavedReadingPosition(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      label: label,
      position: position,
      createdAt: DateTime.now(),
    );
    items.insert(0, entry);
    await _saveAll(items);
    return entry;
  }

  static Future<void> remove(String id) async {
    final items = await load();
    items.removeWhere((e) => e.id == id);
    await _saveAll(items);
  }
}
