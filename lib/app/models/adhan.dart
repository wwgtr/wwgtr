import 'package:flutter/foundation.dart';

/// A muezzin (reciter) whose adhan recording can be streamed or downloaded.
@immutable
class AdhanReciter {
  const AdhanReciter({
    required this.id,
    required this.name,
    required this.audioUrl,
  });

  factory AdhanReciter.fromJson(Map<String, dynamic> json) {
    return AdhanReciter(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      audioUrl: json['audio_url']?.toString() ?? '',
    );
  }

  final String id;
  final String name;
  final String audioUrl;
}
