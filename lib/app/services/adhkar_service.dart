import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:my_quran/app/models/study.dart';

/// Loads the bundled adhkar (أذكار المسلم), fully offline.
class AdhkarService {
  AdhkarService._();

  static final AdhkarService instance = AdhkarService._();

  static const String _asset = 'assets/data/adhkar.json';

  List<AdhkarCategory>? _categories;

  Future<List<AdhkarCategory>> categories() async {
    final cached = _categories;
    if (cached != null) return cached;

    try {
      final raw = await rootBundle.loadString(_asset);
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final list = (decoded['categories'] as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(AdhkarCategory.fromJson)
          .toList(growable: false);
      _categories = list;
      return list;
    } catch (error) {
      debugPrint('AdhkarService load error: $error');
      return const [];
    }
  }
}
