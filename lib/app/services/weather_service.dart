import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Current weather for a coordinate, as needed for the rain reminder.
@immutable
class WeatherResult {
  const WeatherResult({
    required this.temperature,
    required this.weatherCode,
    required this.precipitation,
    required this.description,
  });

  final double temperature;
  final int weatherCode;
  final double precipitation;
  final String description;

  /// Whether the current conditions indicate rain.
  bool get isRaining => precipitation > 0 || _rainCodes.contains(weatherCode);

  // WMO weather codes that represent rain/drizzle/showers/thunderstorms.
  static const Set<int> _rainCodes = {
    51, 53, 55, 56, 57, // drizzle
    61, 63, 65, 66, 67, // rain
    80, 81, 82, // rain showers
    95, 96, 99, // thunderstorms
  };
}

/// Fetches current weather from the keyless Open-Meteo API.
class WeatherService {
  const WeatherService();

  static const String _base = 'https://api.open-meteo.com/v1/forecast';

  Future<WeatherResult?> current({
    required double latitude,
    required double longitude,
  }) async {
    try {
      final uri = Uri.parse(
        '$_base?latitude=$latitude&longitude=$longitude'
        '&current=temperature_2m,precipitation,weather_code'
        '&timezone=auto',
      );
      final response = await http.get(uri).timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body);
      if (decoded is! Map) return null;
      final current = decoded['current'];
      if (current is! Map) return null;

      final code = _asInt(current['weather_code']);
      final temperature = _asDouble(current['temperature_2m']);
      final precipitation = _asDouble(current['precipitation']);
      return WeatherResult(
        temperature: temperature,
        weatherCode: code,
        precipitation: precipitation,
        description: _describe(code),
      );
    } catch (error) {
      debugPrint('WeatherService.current failed: $error');
      return null;
    }
  }

  static int _asInt(Object? value) => switch (value) {
    final num n => n.toInt(),
    final String s => int.tryParse(s) ?? 0,
    _ => 0,
  };

  static double _asDouble(Object? value) => switch (value) {
    final num n => n.toDouble(),
    final String s => double.tryParse(s) ?? 0,
    _ => 0,
  };

  static String _describe(int code) {
    if (code == 0) return 'صحو';
    if (code <= 3) return 'غائم جزئيًا';
    if (code == 45 || code == 48) return 'ضباب';
    if (code >= 51 && code <= 57) return 'رذاذ';
    if (code >= 61 && code <= 67) return 'مطر';
    if (code >= 71 && code <= 77) return 'ثلج';
    if (code >= 80 && code <= 82) return 'زخات مطر';
    if (code >= 95) return 'عاصفة رعدية';
    return 'غير معروف';
  }
}
