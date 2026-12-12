import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// A historical / world event that happened on a given calendar day.
@immutable
class GlobalEvent {
  const GlobalEvent({required this.year, required this.text});

  /// The year the event took place.
  final int year;
  final String text;
}

/// Fetches "on this day" world events from the keyless Wikimedia feed.
class GlobalEventsService {
  GlobalEventsService();

  static const String _base =
      'https://api.wikimedia.org/feed/v1/wikipedia/ar/onthisday/events';

  final Map<String, List<GlobalEvent>> _cache = {};

  /// Events that occurred on [date] (month/day), ordered by year.
  Future<List<GlobalEvent>> eventsFor(DateTime date) async {
    final key =
        '${date.month.toString().padLeft(2, '0')}'
        '${date.day.toString().padLeft(2, '0')}';
    final cached = _cache[key];
    if (cached != null) return cached;

    try {
      final uri = Uri.parse(
        '$_base/${key.substring(0, 2)}/${key.substring(2)}',
      );
      final response = await http
          .get(
            uri,
            headers: const {
              'User-Agent': 'MyQuranApp/1.0 (Quran reading application)',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) return const [];
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map) return const [];
      final raw = decoded['events'];
      if (raw is! List) return const [];

      final events = <GlobalEvent>[];
      for (final entry in raw) {
        if (entry is! Map) continue;
        final text = (entry['text'] as String?)?.trim();
        if (text == null || text.isEmpty) continue;
        events.add(
          GlobalEvent(year: (entry['year'] as num?)?.toInt() ?? 0, text: text),
        );
      }
      events.sort((a, b) => a.year.compareTo(b.year));

      _cache[key] = events;
      return events;
    } catch (error) {
      debugPrint('GlobalEventsService.eventsFor failed: $error');
      return const [];
    }
  }
}
