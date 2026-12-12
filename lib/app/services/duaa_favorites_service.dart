import 'package:shared_preferences/shared_preferences.dart';

/// Persists the user's favourite duas and ziyarat.
class DuaaFavoritesService {
  factory DuaaFavoritesService() => _instance;
  DuaaFavoritesService._internal();
  static final DuaaFavoritesService _instance =
      DuaaFavoritesService._internal();

  static const String key = 'duaa_favorites';

  Future<Set<String>> load() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(key) ?? const []).toSet();
  }

  Future<Set<String>> toggle(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final current = (prefs.getStringList(key) ?? const <String>[]).toSet();
    if (!current.add(id)) current.remove(id);
    await prefs.setStringList(key, current.toList(growable: false));
    return current;
  }
}
