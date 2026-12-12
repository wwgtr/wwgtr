// ignore_for_file: avoid_positional_boolean_parameters (ok for one param)

import 'dart:async';
import 'dart:convert';
import 'dart:ui' show FontWeight;

import 'package:flutter/material.dart' show ThemeMode;
import 'package:my_quran/app/models.dart';
import 'package:my_quran/app/models/share_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsService {
  static const String _appThemeKey = 'app_theme';
  static const String _trueBlackKey = 'true_black';
  static const String _hizbDisplayKey = 'hizb_display';

  final _prefs = SharedPreferencesAsync();

  Future<void> setLanguage(String language) async {
    await _prefs.setString('language', language);
  }

  Future<String> loadLanguage() async {
    final language = await _prefs.getString('language') ?? 'ar';
    return language;
  }

  Future<void> setFontFamily(FontFamily fontFamily) async {
    await _prefs.setInt('fontFamily', fontFamily.index);
  }

  Future<FontFamily> loadFontFamily() async {
    final index = await _prefs.getInt('fontFamily');
    if (index != null && index >= 0 && index < FontFamily.values.length) {
      return FontFamily.values[index];
    }
    unawaited(setFontFamily(FontFamily.defaultFontFamily)); // update if invalid
    return FontFamily.defaultFontFamily;
  }

  static const String _appFontKey = 'app_font';

  Future<void> setAppFont(AppFont font) async {
    await _prefs.setString(_appFontKey, font.name);
  }

  Future<AppFont> loadAppFont() async {
    final name = await _prefs.getString(_appFontKey);
    try {
      return name == null ? AppFont.system : AppFont.values.byName(name);
    } catch (_) {
      return AppFont.system;
    }
  }

  static const String _appFontUserFamilyKey = 'app_font_user_family';

  Future<void> setAppFontUserFamily(String? family) async {
    if (family == null || family.isEmpty) {
      await _prefs.remove(_appFontUserFamilyKey);
    } else {
      await _prefs.setString(_appFontUserFamilyKey, family);
    }
  }

  Future<String?> loadAppFontUserFamily() async {
    return _prefs.getString(_appFontUserFamilyKey);
  }

  Future<void> setFontSize(int fontSize) async {
    await _prefs.setInt('fontSize', fontSize);
  }

  Future<int> loadFontSize() async {
    final fontSize = await _prefs.getInt('fontSize') ?? 18;
    return fontSize;
  }

  Future<void> setTheme(ThemeMode themeMode) async {
    await _prefs.setInt('theme', themeMode.index);
  }

  Future<ThemeMode> loadTheme() async {
    final themeIndex = await _prefs.getInt('theme') ?? 0;
    return ThemeMode.values[themeIndex];
  }

  Future<void> setFontWeight(FontWeight fontWeight) async {
    await _prefs.setInt('fontWeight', fontWeight.value);
  }

  Future<FontWeight> loadFontWeight() async {
    final stored = await _prefs.getInt('fontWeight');
    if (stored != null) {
      // New format stores the precise weight value (100-900).
      if (stored >= 100) {
        for (final weight in FontWeight.values) {
          if (weight.value == stored) return weight;
        }
      }
      // Legacy format stored the enum index (0-8).
      if (stored >= 0 && stored < FontWeight.values.length) {
        return FontWeight.values[stored];
      }
    }
    return FontWeight.w500;
  }

  Future<void> setIsHorizontalScrolling(bool value) async {
    await _prefs.setBool('is_horizontal', value);
  }

  Future<bool> loadIsHorizontalScroling() async {
    return await _prefs.getBool('is_horizontal') ?? false;
  }

  Future<bool> loadKeepScreenOn() async {
    return await _prefs.getBool('keep_screen_on') ?? false;
  }

  Future<void> setKeepScreenOn(bool value) async {
    await _prefs.setBool('keep_screen_on', value);
  }

  static const String _autoScrollEnabledKey = 'auto_scroll_enabled';
  static const String _autoScrollIntervalKey = 'auto_scroll_interval_ms';

  Future<bool> loadAutoScrollEnabled() async {
    return await _prefs.getBool(_autoScrollEnabledKey) ?? false;
  }

  Future<void> setAutoScrollEnabled(bool value) async {
    await _prefs.setBool(_autoScrollEnabledKey, value);
  }

  /// Auto-scroll advance interval in milliseconds (smaller = faster).
  Future<int> loadAutoScrollIntervalMs() async {
    return await _prefs.getInt(_autoScrollIntervalKey) ?? 20000;
  }

  Future<void> setAutoScrollIntervalMs(int value) async {
    await _prefs.setInt(_autoScrollIntervalKey, value);
  }

  Future<AppTheme> loadAppTheme() async {
    final value = await _prefs.getString(_appThemeKey);
    return AppTheme.values.firstWhere(
      (e) => e.name == value,
      orElse: () => AppTheme.myQuran,
    );
  }

  Future<void> setAppTheme(AppTheme theme) async {
    await _prefs.setString(_appThemeKey, theme.name);
  }

  static const String _textAlignKey = 'text_align';

  Future<TextAlignOption> loadTextAlign() async {
    final value = await _prefs.getString(_textAlignKey);
    return TextAlignOption.values.firstWhere(
      (e) => e.name == value,
      orElse: () => TextAlignOption.justify,
    );
  }

  static const String _themeModeKey = 'theme_mode';
  Future<void> setTextAlign(TextAlignOption align) async {
    await _prefs.setString(_textAlignKey, align.name);
  }

  Future<ThemeMode> loadThemeMode() async {
    final value = await _prefs.getString(_themeModeKey);
    return switch (value) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    await _prefs.setString(_themeModeKey, mode.name);
  }

  Future<void> setUseTrueBlackBgColor(bool value) async {
    await _prefs.setBool(_trueBlackKey, value);
  }

  Future<bool> loadUseTrueBlackBgColor() async {
    return await _prefs.getBool(_trueBlackKey) ?? false;
  }

  static const String _readerTintKey = 'reader_tint';

  Future<void> setReaderTint(ReaderTint value) async {
    await _prefs.setString(_readerTintKey, value.name);
  }

  Future<ReaderTint> loadReaderTint() async {
    final name = await _prefs.getString(_readerTintKey);
    try {
      return name == null ? ReaderTint.theme : ReaderTint.values.byName(name);
    } catch (_) {
      return ReaderTint.theme;
    }
  }

  static const String _instantTafsirKey = 'instant_tafsir_on_tap';

  Future<void> setInstantTafsirOnTap(bool value) async {
    await _prefs.setBool(_instantTafsirKey, value);
  }

  Future<bool> loadInstantTafsirOnTap() async {
    return await _prefs.getBool(_instantTafsirKey) ?? false;
  }

  static const String _tajweedColorsKey = 'tajweed_colors';

  Future<void> setTajweedColors(bool value) async {
    await _prefs.setBool(_tajweedColorsKey, value);
  }

  Future<bool> loadTajweedColors() async {
    return await _prefs.getBool(_tajweedColorsKey) ?? false;
  }

  Future<void> setHizbDisplay(HizbDisplay value) async {
    await _prefs.setString(_hizbDisplayKey, value.name);
  }

  Future<HizbDisplay> loadHizbDisplay() async {
    final name = await _prefs.getString(_hizbDisplayKey);
    try {
      return name == null
          ? HizbDisplay.hidden
          : HizbDisplay.values.byName(name);
    } catch (e) {
      return HizbDisplay.hidden;
    }
  }

  static const String _tafsirSourceKey = 'tafsir_default_source';

  Future<void> setTafsirDefaultSource(String sourceId) async {
    await _prefs.setString(_tafsirSourceKey, sourceId);
  }

  Future<String> loadTafsirDefaultSource() async {
    return await _prefs.getString(_tafsirSourceKey) ?? 'online';
  }

  static const String _exportPrefsKey = 'export_prefs';

  Future<void> saveExportPreferences(ExportPreferences prefs) async {
    await _prefs.setString(_exportPrefsKey, jsonEncode(prefs.toJson()));
  }

  Future<ExportPreferences> loadExportPreferences() async {
    final raw = await _prefs.getString(_exportPrefsKey);
    if (raw == null || raw.isEmpty) return const ExportPreferences();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return ExportPreferences.fromJson(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}
    return const ExportPreferences();
  }
}
