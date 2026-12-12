import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:my_quran/app/models/reciter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Handles recitation preferences, CDN URLs and the on-device audio cache.
class RecitationService {
  RecitationService();

  static const String _keyReciter = 'recitation_reciter_id';
  static const String _keySpeed = 'recitation_speed';
  static const String _keyRepeat = 'recitation_repeat';
  static const String _keyAutoScroll = 'recitation_auto_scroll';
  static const String _keyLastSurah = 'recitation_last_surah';
  static const String _keyLastAyah = 'recitation_last_ayah';

  /// EveryAyah public CDN base. Overridable for tests.
  static const String baseUrl = 'https://everyayah.com/data';

  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();

  // ── Pure helpers (unit-testable) ──

  /// Builds the CDN URL of a single ayah audio file.
  static String urlFor(Reciter reciter, int surah, int ayah) {
    final s = surah.toString().padLeft(3, '0');
    final a = ayah.toString().padLeft(3, '0');
    return '$baseUrl/${reciter.id}/$s$a.mp3';
  }

  /// Relative cache path of an ayah audio file.
  static String relativeCachePath(Reciter reciter, int surah, int ayah) {
    final a = ayah.toString().padLeft(3, '0');
    return '${reciter.id}/$surah/$a.mp3';
  }

  // ── Preferences ──

  Future<Reciter> loadReciter() async {
    final id = await _prefs.getString(_keyReciter);
    return Reciter.byId(id) ?? Reciter.defaultReciter;
  }

  Future<void> saveReciter(Reciter reciter) =>
      _prefs.setString(_keyReciter, reciter.id);

  Future<double> loadSpeed() async {
    final value = await _prefs.getDouble(_keySpeed);
    if (value == null) return 1;
    return value.clamp(0.5, 2);
  }

  Future<void> saveSpeed(double speed) => _prefs.setDouble(_keySpeed, speed);

  /// Repeat count for a single ayah. `0` means no repetition, `-1` is
  /// infinite.
  Future<int> loadRepeat() async {
    final value = await _prefs.getInt(_keyRepeat);
    if (value == null) return 0;
    return value.clamp(-1, 20);
  }

  Future<void> saveRepeat(int repeat) => _prefs.setInt(_keyRepeat, repeat);

  Future<bool> loadAutoScroll() async =>
      await _prefs.getBool(_keyAutoScroll) ?? true;

  Future<void> saveAutoScroll({required bool value}) =>
      _prefs.setBool(_keyAutoScroll, value);

  /// Last verse the user started listening to, used by the dashboard resume
  /// card. Returns null when nothing has been played yet.
  Future<({int surah, int ayah})?> loadLastListen() async {
    final surah = await _prefs.getInt(_keyLastSurah);
    final ayah = await _prefs.getInt(_keyLastAyah);
    if (surah == null || ayah == null) return null;
    if (surah < 1 || surah > 114 || ayah < 1) return null;
    return (surah: surah, ayah: ayah);
  }

  Future<void> saveLastListen({required int surah, required int ayah}) async {
    await _prefs.setInt(_keyLastSurah, surah);
    await _prefs.setInt(_keyLastAyah, ayah);
  }

  // ── Offline cache ──

  Future<Directory?> _cacheRoot() async {
    if (kIsWeb) return null;
    try {
      final dir = await getApplicationSupportDirectory();
      final root = Directory('${dir.path}/recitation');
      if (!root.existsSync()) root.createSync(recursive: true);
      return root;
    } catch (error) {
      debugPrint('RecitationService cache dir error: $error');
      return null;
    }
  }

  /// Returns the cached file for an ayah, or null when not downloaded.
  Future<File?> localFile(Reciter reciter, int surah, int ayah) async {
    final root = await _cacheRoot();
    if (root == null) return null;
    final file = File(
      '${root.path}/${relativeCachePath(reciter, surah, ayah)}',
    );
    return file.existsSync() ? file : null;
  }

  Future<bool> isDownloaded(Reciter reciter, int surah, int ayah) async =>
      (await localFile(reciter, surah, ayah)) != null;

  /// Number of downloaded ayahs for a surah, out of [totalAyahs].
  Future<int> downloadedCount(
    Reciter reciter,
    int surah,
    int totalAyahs,
  ) async {
    final root = await _cacheRoot();
    if (root == null) return 0;
    final dir = Directory('${root.path}/${reciter.id}/$surah');
    if (!dir.existsSync()) return 0;
    var count = 0;
    for (var ayah = 1; ayah <= totalAyahs; ayah++) {
      final file = File('${dir.path}/${ayah.toString().padLeft(3, '0')}.mp3');
      if (file.existsSync()) count++;
    }
    return count;
  }

  /// Surah numbers that have at least one ayah cached for [reciter].
  Future<Set<int>> downloadedSurahs(Reciter reciter) async {
    final root = await _cacheRoot();
    if (root == null) return const {};
    final dir = Directory('${root.path}/${reciter.id}');
    if (!dir.existsSync()) return const {};
    final result = <int>{};
    await for (final entity in dir.list()) {
      if (entity is Directory) {
        final surah = int.tryParse(
          entity.path.split(Platform.pathSeparator).last,
        );
        if (surah != null) result.add(surah);
      }
    }
    return result;
  }

  Future<void> _downloadAyah(
    http.Client client,
    Reciter reciter,
    int surah,
    int ayah,
    Directory root,
  ) async {
    final target = File(
      '${root.path}/${relativeCachePath(reciter, surah, ayah)}',
    );
    if (target.existsSync()) return;
    target.parent.createSync(recursive: true);

    final response = await client.get(Uri.parse(urlFor(reciter, surah, ayah)));
    if (response.statusCode != 200) {
      throw HttpException(
        'HTTP ${response.statusCode} for ${reciter.id} $surah:$ayah',
      );
    }
    await target.writeAsBytes(response.bodyBytes, flush: true);
  }

  /// Downloads a single ayah to the cache (no-op when already cached or on
  /// web, where there is no writable cache directory).
  Future<void> downloadAyah(Reciter reciter, int surah, int ayah) async {
    final root = await _cacheRoot();
    if (root == null) return;
    final client = http.Client();
    try {
      await _downloadAyah(client, reciter, surah, ayah, root);
    } finally {
      client.close();
    }
  }

  /// Downloads a whole surah to the cache.
  ///
  /// [onProgress] receives (completed, total). Already cached ayahs are
  /// skipped. Stops early (and reports through [onError]) on failures.
  Future<void> downloadSurah(
    Reciter reciter,
    int surah, {
    required int totalAyahs,
    void Function(int done, int total)? onProgress,
    void Function(Object error)? onError,
  }) async {
    final root = await _cacheRoot();
    if (root == null) return;

    final client = http.Client();
    var done = 0;
    try {
      for (var ayah = 1; ayah <= totalAyahs; ayah++) {
        try {
          await _downloadAyah(client, reciter, surah, ayah, root);
        } catch (error) {
          onError?.call(error);
        }
        done++;
        onProgress?.call(done, totalAyahs);
      }
    } finally {
      client.close();
    }
  }

  /// Deletes every cached ayah of [surah] for [reciter].
  Future<void> deleteSurah(Reciter reciter, int surah) async {
    final root = await _cacheRoot();
    if (root == null) return;
    final dir = Directory('${root.path}/${reciter.id}/$surah');
    if (dir.existsSync()) {
      await dir.delete(recursive: true);
    }
  }

  /// Total size of the recitation cache in bytes.
  Future<int> cacheSize() async {
    final root = await _cacheRoot();
    if (root == null || !root.existsSync()) return 0;
    var total = 0;
    await for (final entity in root.list(recursive: true)) {
      if (entity is File) total += await entity.length();
    }
    return total;
  }

  Future<void> clearCache() async {
    final root = await _cacheRoot();
    if (root != null && root.existsSync()) {
      await root.delete(recursive: true);
    }
  }
}
