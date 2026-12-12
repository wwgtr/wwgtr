import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:my_quran/app/models/adhan.dart';
import 'package:my_quran/app/services/prayer_times_service.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Loads the adhan reciter catalogue and manages the user's adhan settings and
/// the offline audio cache.
class AdhanService {
  factory AdhanService() => _instance;
  AdhanService._internal();
  static final AdhanService _instance = AdhanService._internal();

  static const String assetPath = 'assets/data/adhan_reciters.json';

  static const String enabledKey = 'adhan_enabled';
  static const String reciterKey = 'adhan_reciter_id';
  static const String prayersKey = 'adhan_prayers';
  static const String notificationSoundKey = 'adhan_notification_sound';
  static const String favoritesKey = 'adhan_favorites';
  static const String silenceKey = 'adhan_silence';

  static const Set<String> _audioExtensions = {
    'mp3',
    'm4a',
    'ogg',
    'wav',
    'aac',
  };

  List<AdhanReciter>? _reciters;

  /// The bundled reciter catalogue (cached after the first load).
  Future<List<AdhanReciter>> reciters() async {
    final cached = _reciters;
    if (cached != null) return cached;

    final raw = await rootBundle.loadString(assetPath);
    final decoded = jsonDecode(raw) as List<dynamic>;
    final list = decoded
        .whereType<Map<String, dynamic>>()
        .map(AdhanReciter.fromJson)
        .where((r) => r.id.isNotEmpty && r.audioUrl.isNotEmpty)
        .toList(growable: false);
    _reciters = list;
    return list;
  }

  // ── Preferences ──

  Future<bool> enabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(enabledKey) ?? false;
  }

  Future<void> setEnabled({required bool value}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(enabledKey, value);
  }

  Future<String?> selectedReciterId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(reciterKey);
  }

  Future<AdhanReciter?> selectedReciter() async {
    final list = await reciters();
    if (list.isEmpty) return null;
    final id = await selectedReciterId();
    return list.firstWhere((r) => r.id == id, orElse: () => list.first);
  }

  Future<void> setSelectedReciterId(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(reciterKey, id);
  }

  // ── Favorites ──
  //
  // Reciters pinned by the user (and, above all, by the muezzin) so they can be
  // reached in one tap at prayer time.

  Future<Set<String>> favoriteIds() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(favoritesKey) ?? const <String>[]).toSet();
  }

  Future<void> setFavoriteIds(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(favoritesKey, ids.toList(growable: false));
  }

  /// Toggles [id] and returns `true` when it is now a favorite.
  Future<bool> toggleFavorite(String id) async {
    final ids = await favoriteIds();
    final added = !ids.contains(id);
    if (added) {
      ids.add(id);
    } else {
      ids.remove(id);
    }
    await setFavoriteIds(ids);
    return added;
  }

  /// The favorite reciters, in catalogue order (unknown ids are ignored).
  Future<List<AdhanReciter>> favoriteReciters() async {
    final ids = await favoriteIds();
    if (ids.isEmpty) return const [];
    return (await reciters())
        .where((r) => ids.contains(r.id))
        .toList(growable: false);
  }

  /// Prayers that should play the adhan (defaults to all obligatory prayers).
  Future<Set<String>> enabledPrayers() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getStringList(prayersKey);
    if (stored == null) return mainPrayerKeys.toSet();
    return stored.toSet();
  }

  Future<void> setEnabledPrayers(Set<String> keys) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(prayersKey, keys.toList(growable: false));
  }

  Future<bool> notificationSoundEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(notificationSoundKey) ?? false;
  }

  Future<void> setNotificationSoundEnabled({required bool value}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(notificationSoundKey, value);
  }

  /// Whether notifications and calls should be silenced while the adhan plays.
  Future<bool> silenceDuringAdhan() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(silenceKey) ?? false;
  }

  Future<void> setSilenceDuringAdhan({required bool value}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(silenceKey, value);
  }

  // ── Offline cache ──

  Future<Directory> _cacheDir() async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory('${base.path}/adhan');
    if (!dir.existsSync()) await dir.create(recursive: true);
    return dir;
  }

  /// The file extension derived from the audio URL (defaults to `mp3`).
  String _extension(AdhanReciter reciter) {
    final path = Uri.tryParse(reciter.audioUrl)?.path ?? reciter.audioUrl;
    final dot = path.lastIndexOf('.');
    if (dot != -1 && dot < path.length - 1) {
      final ext = path.substring(dot + 1).toLowerCase();
      if (_audioExtensions.contains(ext)) return ext;
    }
    return 'mp3';
  }

  File _cacheFile(Directory dir, AdhanReciter reciter) =>
      File('${dir.path}/${reciter.id}.${_extension(reciter)}');

  Future<File?> localFile(AdhanReciter reciter) async {
    final dir = await _cacheDir();
    final file = _cacheFile(dir, reciter);
    return file.existsSync() && file.lengthSync() > 0 ? file : null;
  }

  /// Downloads the reciter's audio once and returns the cached file.
  Future<File?> download(
    AdhanReciter reciter, {
    void Function(double progress)? onProgress,
  }) async {
    final existing = await localFile(reciter);
    if (existing != null) return existing;

    final dir = await _cacheDir();
    final file = _cacheFile(dir, reciter);
    final client = http.Client();
    try {
      final response = await client.send(
        http.Request('GET', Uri.parse(reciter.audioUrl)),
      );
      if (response.statusCode != 200) return null;

      final total = response.contentLength;
      final sink = file.openWrite();
      var received = 0;
      await for (final chunk in response.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (total != null && total > 0) {
          onProgress?.call(received / total);
        }
      }
      await sink.close();
      return file;
    } catch (_) {
      try {
        if (file.existsSync()) await file.delete();
      } catch (_) {}
      return null;
    } finally {
      client.close();
    }
  }

  Future<void> deleteReciter(AdhanReciter reciter) async {
    try {
      final dir = await _cacheDir();
      final file = _cacheFile(dir, reciter);
      if (file.existsSync()) await file.delete();
      final legacy = File('${dir.path}/${reciter.id}.mp3');
      if (legacy.path != file.path && legacy.existsSync()) {
        await legacy.delete();
      }
    } catch (_) {}
  }

  Future<void> clearCache() async {
    try {
      final dir = await _cacheDir();
      if (dir.existsSync()) await dir.delete(recursive: true);
    } catch (_) {}
  }
}
