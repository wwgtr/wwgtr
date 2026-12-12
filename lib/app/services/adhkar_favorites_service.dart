import 'package:shared_preferences/shared_preferences.dart';

/// Persists the user's favourite adhkar by id.
class AdhkarFavoritesService {
  AdhkarFavoritesService._();

  static final AdhkarFavoritesService instance = AdhkarFavoritesService._();

  static const String storageKey = 'adhkar_favorites_v1';

  Future<Set<String>> load() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(storageKey) ?? const <String>[]).toSet();
  }

  Future<Set<String>> toggle(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final current = (prefs.getStringList(storageKey) ?? const <String>[])
        .toSet();
    if (!current.add(id)) current.remove(id);
    await prefs.setStringList(storageKey, current.toList(growable: false));
    return current;
  }
}
