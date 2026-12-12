import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Turns coordinates into a human readable place name.
///
/// Uses the keyless BigDataCloud reverse geocoding endpoint. Every failure is
/// swallowed and returns `null` so callers can fall back to a generic label.
class GeocodingService {
  const GeocodingService();

  static const String _base =
      'https://api.bigdatacloud.net/data/reverse-geocode-client';

  Future<String?> reverse({
    required double latitude,
    required double longitude,
  }) async {
    try {
      final uri = Uri.parse(
        '$_base?latitude=$latitude&longitude=$longitude'
        '&localityLanguage=ar',
      );
      final response = await http.get(uri).timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body);
      if (decoded is! Map) return null;
      return _pickName(Map<String, dynamic>.from(decoded));
    } catch (error) {
      debugPrint('GeocodingService.reverse failed: $error');
      return null;
    }
  }

  static String? _pickName(Map<String, dynamic> json) {
    for (final key in const [
      'city',
      'locality',
      'principalSubdivision',
      'countryName',
    ]) {
      final value = json[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return null;
  }
}
