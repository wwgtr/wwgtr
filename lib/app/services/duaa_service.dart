import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:my_quran/app/models/duaa.dart';

/// Loads the bundled duas and ziyarat catalogue.
class DuaaService {
  factory DuaaService() => _instance;
  DuaaService._internal();
  static final DuaaService _instance = DuaaService._internal();

  static const String assetPath = 'assets/data/duaas.json';

  DuaaBook? _cached;

  Future<DuaaBook> load() async {
    final cached = _cached;
    if (cached != null) return cached;

    final raw = await rootBundle.loadString(assetPath);
    final book = DuaaBook.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    _cached = book;
    return book;
  }
}
