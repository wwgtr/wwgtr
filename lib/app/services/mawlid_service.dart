import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:my_quran/app/models/mawlid.dart';

/// Loads and caches the "ولادة واستشهاد" (births & martyrdoms) asset.
class MawlidService {
  factory MawlidService() => _instance;
  MawlidService._internal();
  static final MawlidService _instance = MawlidService._internal();

  static const String assetPath = 'assets/data/mawalid_shahadat.json';

  List<MawlidEntry>? _cache;

  Future<List<MawlidEntry>> load() async {
    final cached = _cache;
    if (cached != null) return cached;

    final raw = await rootBundle.loadString(assetPath);
    final map = jsonDecode(raw) as Map<String, dynamic>;
    final entries = <MawlidEntry>[];

    for (final entry in map.entries) {
      if (entry.key == 'ملاحظة') continue;
      final value = entry.value;
      if (value is Map<String, dynamic>) {
        entries.add(_fromMap(entry.key, value));
      } else if (value is List) {
        for (final item in value) {
          if (item is Map<String, dynamic>) {
            entries.add(_fromMap(entry.key, item));
          }
        }
      }
    }

    _cache = entries;
    return entries;
  }

  MawlidEntry _fromMap(String category, Map<String, dynamic> json) {
    return MawlidEntry(
      category: category,
      name: json['الاسم']?.toString() ?? '',
      title: json['اللقب']?.toString(),
      birth: json['الولادة']?.toString(),
      death: (json['الاستشهاد'] ?? json['الوفاة'])?.toString(),
      burial: (json['مدفنه'] ?? json['مكان_الوفاة'])?.toString(),
      note: json['ملاحظة']?.toString(),
    );
  }
}
