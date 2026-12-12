import 'package:flutter/foundation.dart';

/// A person entry from the "ولادة واستشهاد" dataset.
@immutable
class MawlidEntry {
  const MawlidEntry({
    required this.category,
    required this.name,
    this.title,
    this.birth,
    this.death,
    this.burial,
    this.note,
  });

  final String category;
  final String name;
  final String? title;
  final String? birth;
  final String? death;
  final String? burial;
  final String? note;
}
