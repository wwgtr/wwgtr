import 'package:flutter/foundation.dart';

/// The kind of devotional text.
enum DuaaCategory {
  dua(label: 'أدعية'),
  sahifa(label: 'الصحيفة السجادية'),
  munajat(label: 'المناجاة'),
  wasaya(label: 'وصايا أهل البيت'),
  ziyarat(label: 'زيارات');

  const DuaaCategory({required this.label});

  final String label;

  static DuaaCategory fromName(String? value) {
    switch (value) {
      case 'sahifa':
        return DuaaCategory.sahifa;
      case 'munajat':
        return DuaaCategory.munajat;
      case 'wasaya':
        return DuaaCategory.wasaya;
      case 'ziyarat':
        return DuaaCategory.ziyarat;
      default:
        return DuaaCategory.dua;
    }
  }
}

final RegExp _diacritics = RegExp(r'[\u064B-\u0652\u0670\u0640]');

/// Normalizes Arabic text for tolerant searching (removes diacritics and
/// unifies the common letter variants).
String normalizeArabic(String input) {
  var value = input.replaceAll(_diacritics, '');
  value = value
      .replaceAll('أ', 'ا')
      .replaceAll('إ', 'ا')
      .replaceAll('آ', 'ا')
      .replaceAll('ٱ', 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه');
  return value.toLowerCase();
}

/// A single dua or ziyarah.
@immutable
class DuaaEntry {
  const DuaaEntry({
    required this.id,
    required this.title,
    required this.text,
    required this.category,
    this.source,
    this.benefits,
    this.audioUrl,
    this.imam,
  });

  factory DuaaEntry.fromJson(Map<String, dynamic> json) {
    return DuaaEntry(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      text: json['text']?.toString() ?? '',
      category: DuaaCategory.fromName(json['category']?.toString()),
      source: json['source']?.toString(),
      benefits: json['benefits']?.toString(),
      audioUrl: json['audio_url']?.toString(),
      imam: json['imam']?.toString(),
    );
  }

  final String id;
  final String title;
  final String text;
  final DuaaCategory category;
  final String? source;
  final String? benefits;
  final String? audioUrl;
  final String? imam;

  bool get hasAudio => audioUrl != null && audioUrl!.isNotEmpty;

  bool get hasSource => source != null && source!.isNotEmpty;

  bool get hasBenefits => benefits != null && benefits!.isNotEmpty;

  bool get hasImam => imam != null && imam!.isNotEmpty;

  /// A short one-line excerpt used in list tiles.
  String get preview {
    final flat = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    return flat.length <= 90 ? flat : '${flat.substring(0, 90)}…';
  }
}

/// The whole duas/ziyarat catalogue.
@immutable
class DuaaBook {
  const DuaaBook({required this.items, required this.version});

  factory DuaaBook.fromJson(Map<String, dynamic> json) {
    final meta = json['meta'] as Map<String, dynamic>? ?? const {};
    final raw = json['items'] as List<dynamic>? ?? const [];
    return DuaaBook(
      version: meta['version']?.toString() ?? '1.0',
      items: raw
          .whereType<Map<String, dynamic>>()
          .map(DuaaEntry.fromJson)
          .where((entry) => entry.id.isNotEmpty && entry.text.isNotEmpty)
          .toList(growable: false),
    );
  }

  final List<DuaaEntry> items;
  final String version;

  List<DuaaEntry> get duas => items
      .where((entry) => entry.category == DuaaCategory.dua)
      .toList(growable: false);

  List<DuaaEntry> get ziyarat => items
      .where((entry) => entry.category == DuaaCategory.ziyarat)
      .toList(growable: false);

  List<String> get imams {
    final values = items
        .map((entry) => entry.imam)
        .whereType<String>()
        .where((value) => value.isNotEmpty)
        .toSet()
        .toList();
    const order = [
      'النبي محمد (ص)',
      'الإمام علي (ع)',
      'السيدة فاطمة الزهراء (ع)',
      'الإمام الحسن (ع)',
      'الإمام الحسين (ع)',
      'الإمام السجاد (ع)',
      'الإمام الباقر (ع)',
      'الإمام الصادق (ع)',
      'الإمام الكاظم (ع)',
      'الإمام الرضا (ع)',
      'الإمام الجواد (ع)',
      'الإمام الحسن العسكري (ع)',
      'الإمام المهدي (عج)',
      'مسلم بن عقيل (ع)',
      'العباس بن علي (ع)',
    ];
    values.sort((a, b) {
      final ai = order.indexOf(a);
      final bi = order.indexOf(b);
      if (ai == -1 && bi == -1) return a.compareTo(b);
      if (ai == -1) return 1;
      if (bi == -1) return -1;
      return ai.compareTo(bi);
    });
    return values;
  }
}
