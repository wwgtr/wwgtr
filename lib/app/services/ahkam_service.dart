import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:my_quran/app/models/ahkam.dart';

/// Loads and caches the "نور الأبرار" wisdoms of Imam Ali asset.
class AhkamService {
  factory AhkamService() => _instance;
  AhkamService._internal();
  static final AhkamService _instance = AhkamService._internal();

  static const String assetPath = 'assets/data/ahkam_ali.json';

  AhkamBook? _cache;

  Future<AhkamBook> load() async {
    final cached = _cache;
    if (cached != null) return cached;

    final raw = await rootBundle.loadString(assetPath);
    final book = AhkamBook.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    _cache = book;
    return book;
  }
}
