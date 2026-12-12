import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:my_quran/app/models/share_card.dart';

/// Raised when a picked file is not a usable font.
class UserFontException implements Exception {
  const UserFontException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// One font extracted from a picked file or archive, before installation.
typedef RawFont = ({String name, Uint8List bytes});

/// Installs fonts chosen by the user at runtime.
///
/// Files are copied into the app support directory, registered through
/// [FontLoader] under a stable `user_<hash>` family, and remembered in
/// preferences so they survive restarts. Any number of fonts can be imported,
/// either as individual TTF/OTF/TTC files or bundled inside a ZIP archive.
class UserFontService {
  UserFontService();

  static const String _prefsKey = 'user_fonts';

  /// The font file extensions the app understands.
  static const Set<String> supportedExtensions = {'ttf', 'otf', 'ttc'};

  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();

  /// Families already handed to the engine. Loading the same family twice is
  /// wasted work, and eagerly loading every installed font is what made the app
  /// heavy after importing dozens of fonts.
  static final Set<String> _registered = <String>{};

  static List<UserFont>? _cache;

  bool isRegistered(String family) => _registered.contains(family);

  /// Registers a single installed family on demand. This is cheap and safe to
  /// call from a list item that just scrolled into view.
  Future<bool> ensureRegistered(String family) async {
    if (family.isEmpty) return false;
    if (_registered.contains(family)) return true;
    final fonts = await loadInstalled();
    for (final font in fonts) {
      if (font.family != family) continue;
      if (!kIsWeb && !File(font.path).existsSync()) return false;
      return _register(font);
    }
    return false;
  }

  /// Registers the font used by the interface at startup, without touching the
  /// rest of the installed fonts.
  Future<void> restoreActive(String? family) async {
    if (family == null || family.isEmpty) return;
    await ensureRegistered(family);
  }

  Future<List<UserFont>> loadInstalled() async {
    final cached = _cache;
    if (cached != null) return cached;
    final raw = await _prefs.getString(_prefsKey);
    if (raw == null || raw.isEmpty) {
      _cache = const [];
      return const [];
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        _cache = const [];
        return const [];
      }
      final fonts = List<UserFont>.unmodifiable([
        for (final entry in decoded)
          if (entry is Map)
            ?UserFont.fromJson(Map<String, dynamic>.from(entry)),
      ]);
      _cache = fonts;
      return fonts;
    } catch (_) {
      _cache = const [];
      return const [];
    }
  }

  Future<void> _save(List<UserFont> fonts) async {
    _cache = List<UserFont>.unmodifiable(fonts);
    await _prefs.setString(
      _prefsKey,
      jsonEncode([for (final font in fonts) font.toJson()]),
    );
  }

  /// Registers every previously installed font. Safe to call on startup.
  Future<List<UserFont>> registerAll() async {
    final fonts = await loadInstalled();
    final valid = <UserFont>[];
    for (final font in fonts) {
      if (!kIsWeb && !File(font.path).existsSync()) continue;
      if (await _register(font)) valid.add(font);
    }
    if (valid.length != fonts.length) await _save(valid);
    return valid;
  }

  /// Picks a single font file, installs it and returns the new [UserFont], or
  /// `null` if the user cancelled.
  Future<UserFont?> importFont() async {
    final file = await openFile(acceptedTypeGroups: _fontTypeGroups);
    if (file == null) return null;

    final bytes = await file.readAsBytes();
    if (!_looksLikeFont(bytes)) {
      throw const UserFontException('الملف ليس خطاً صالحاً (TTF/OTF/TTC)');
    }
    final font = await _installOne(file.name, bytes);
    await _commit([font]);
    return font;
  }

  /// Picks any number of font files at once and installs every valid one.
  ///
  /// Invalid or unreadable files are skipped silently so a single bad pick
  /// never aborts the whole batch.
  Future<List<UserFont>> importFonts({
    void Function(int done, int total)? onProgress,
  }) async {
    final files = await openFiles(acceptedTypeGroups: _fontTypeGroups);
    if (files.isEmpty) return const [];
    return _installFiles(files, onProgress: onProgress);
  }

  /// Picks a ZIP archive and installs every font it contains.
  Future<List<UserFont>> importArchive({
    void Function(int done, int total)? onProgress,
  }) async {
    final file = await openFile(acceptedTypeGroups: _archiveTypeGroups);
    if (file == null) return const [];

    final bytes = await file.readAsBytes();
    final entries = fontsFromArchive(bytes);
    if (entries.isEmpty) {
      throw const UserFontException('لا يحتوي الملف المضغوط على خطوط صالحة');
    }
    return _installRaws(entries, onProgress: onProgress);
  }

  Future<List<UserFont>> _installFiles(
    List<XFile> files, {
    void Function(int done, int total)? onProgress,
  }) async {
    final raws = <RawFont>[];
    var done = 0;
    for (final file in files) {
      try {
        final bytes = await file.readAsBytes();
        if (_looksLikeFont(bytes)) {
          raws.add((name: file.name, bytes: bytes));
        }
      } catch (_) {
        // Skip unreadable files.
      }
      onProgress?.call(++done, files.length);
    }
    return _installRaws(raws);
  }

  Future<List<UserFont>> _installRaws(
    List<RawFont> raws, {
    void Function(int done, int total)? onProgress,
  }) async {
    final added = <UserFont>[];
    var done = 0;
    for (final raw in raws) {
      try {
        // Registration is deferred until the font is actually used; this keeps
        // large imports (100+ fonts) from loading every face into memory.
        added.add(await _installOne(raw.name, raw.bytes, register: false));
      } catch (_) {
        // Skip fonts the platform refuses to register.
      }
      onProgress?.call(++done, raws.length);
    }
    await _commit(added);
    return added;
  }

  Future<UserFont> _installOne(
    String name,
    Uint8List bytes, {
    bool register = true,
  }) async {
    final family = 'user_${_hash(bytes)}';
    final label = _label(name);
    var path = '';

    if (!kIsWeb) {
      final dir = Directory(
        '${(await getApplicationSupportDirectory()).path}/fonts',
      );
      if (!dir.existsSync()) dir.createSync(recursive: true);
      path = '${dir.path}/$family${_extension(name)}';
      await File(path).writeAsBytes(bytes, flush: true);
    }

    final font = UserFont(family: family, label: label, path: path);
    if (register) await _register(font, bytes: bytes);
    return font;
  }

  Future<void> _commit(List<UserFont> added) async {
    final installed = await loadInstalled();
    final byFamily = <String, UserFont>{for (final f in installed) f.family: f};
    for (final font in added) {
      byFamily[font.family] = font;
    }
    await _save(byFamily.values.toList(growable: false));
  }

  /// Extracts every valid font from a ZIP archive without touching the disk.
  static List<RawFont> fontsFromArchive(Uint8List bytes) {
    final result = <RawFont>[];
    try {
      final archive = ZipDecoder().decodeBytes(bytes);
      for (final file in archive) {
        if (!file.isFile) continue;
        final name = file.name;
        if (!supportedExtensions.contains(_extensionName(name))) continue;
        final Uint8List content;
        try {
          content = Uint8List.fromList(file.content as List<int>);
        } catch (_) {
          continue;
        }
        if (!_looksLikeFont(content)) continue;
        result.add((name: name, bytes: content));
      }
    } catch (_) {
      return const [];
    }
    return result;
  }

  /// Removes the font from the export list. The copied file is kept on disk to
  /// avoid destroying user data.
  Future<void> forget(UserFont font) async {
    final installed = await loadInstalled();
    await _save([
      for (final existing in installed)
        if (existing.family != font.family) existing,
    ]);
  }

  Future<bool> _register(UserFont font, {Uint8List? bytes}) async {
    if (_registered.contains(font.family)) return true;
    try {
      final loader = FontLoader(font.family);
      if (bytes != null) {
        loader.addFont(Future.value(ByteData.sublistView(bytes)));
      } else {
        final file = File(font.path);
        loader.addFont(file.readAsBytes().then(ByteData.sublistView));
      }
      await loader.load();
      _registered.add(font.family);
      return true;
    } catch (_) {
      return false;
    }
  }

  static const List<XTypeGroup> _fontTypeGroups = [
    XTypeGroup(
      label: 'خطوط',
      extensions: ['ttf', 'otf', 'ttc'],
      mimeTypes: [
        'font/ttf',
        'font/otf',
        'application/x-font-ttf',
        'application/x-font-otf',
        'application/octet-stream',
      ],
    ),
  ];

  static const List<XTypeGroup> _archiveTypeGroups = [
    XTypeGroup(
      label: 'ملف مضغوط',
      extensions: ['zip'],
      mimeTypes: ['application/zip', 'application/x-zip-compressed'],
    ),
  ];

  static bool _looksLikeFont(Uint8List bytes) {
    if (bytes.length < 4) return false;
    final b = bytes;
    final ascii = String.fromCharCodes(b.sublist(0, 4));
    if (ascii == 'OTTO' || ascii == 'true' || ascii == 'ttcf') return true;
    return b[0] == 0x00 && b[1] == 0x01 && b[2] == 0x00 && b[3] == 0x00;
  }

  static String _extension(String name) {
    final ext = _extensionName(name);
    return '.$ext';
  }

  static String _extensionName(String name) {
    final dot = name.lastIndexOf('.');
    if (dot < 0 || dot == name.length - 1) return 'ttf';
    return name.substring(dot + 1).toLowerCase();
  }

  static String _label(String name) {
    final normalized = name.replaceAll(r'\', '/');
    final base = normalized.substring(normalized.lastIndexOf('/') + 1);
    final dot = base.lastIndexOf('.');
    return dot < 0 ? base : base.substring(0, dot);
  }

  static String _hash(Uint8List bytes) {
    var hash = 0x811C9DC5;
    for (final byte in bytes) {
      hash ^= byte;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }
}
