import 'package:flutter/foundation.dart';

/// A single wisdom (حكمة) of Imam Ali (peace be upon him).
@immutable
class Hekma {
  const Hekma({required this.number, required this.text});

  factory Hekma.fromJson(Map<String, dynamic> json) {
    return Hekma(
      number: json['الرقم'] as int? ?? 0,
      text: stripTrailingNumber(json['النص'] as String? ?? ''),
    );
  }

  final int number;
  final String text;

  /// Removes the trailing ordinal that some source entries append to the text
  /// (e.g. `.(١)` or `(١٢).`). The ordinal is already shown as a badge, so it
  /// should not appear inside the wisdom itself. Applied repeatedly because a
  /// few entries carry two concatenated ordinals.
  static String stripTrailingNumber(String text) {
    final pattern = RegExp(r'[\s\.،!?]*\(\s*[0-9٠-٩]+\s*\)[\s\.،!?]*$');
    var result = text.trim();
    var previous = '';
    while (result != previous) {
      previous = result;
      result = result.replaceFirst(pattern, '').trimRight();
    }
    return result;
  }
}

/// A section inside a chapter, holding a list of wisdoms.
@immutable
class AhkamSection {
  const AhkamSection({required this.title, required this.items});

  factory AhkamSection.fromJson(Map<String, dynamic> json) {
    final rawItems = json['الحكم'] as List<dynamic>? ?? const [];
    return AhkamSection(
      title: json['العنوان'] as String? ?? '',
      items: rawItems
          .map((e) => Hekma.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  final String title;
  final List<Hekma> items;
}

/// A chapter of the book (grouped by letter or introductory section).
@immutable
class AhkamChapter {
  const AhkamChapter({
    required this.name,
    required this.description,
    required this.sections,
  });

  factory AhkamChapter.fromJson(Map<String, dynamic> json) {
    final rawSections = json['الفصول'] as List<dynamic>? ?? const [];
    return AhkamChapter(
      name: json['الباب'] as String? ?? '',
      description: json['وصف'] as String? ?? '',
      sections: rawSections
          .map((e) => AhkamSection.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  final String name;
  final String description;
  final List<AhkamSection> sections;

  /// All wisdoms of this chapter in reading order.
  List<Hekma> get all =>
      sections.expand((s) => s.items).toList(growable: false);
}

/// The complete book: نور الأبرار المبين من حكم أمير المؤمنين.
@immutable
class AhkamBook {
  const AhkamBook({
    required this.title,
    required this.note,
    required this.total,
    required this.chapters,
  });

  factory AhkamBook.fromJson(Map<String, dynamic> json) {
    final rawChapters = json['الأبواب'] as List<dynamic>? ?? const [];
    return AhkamBook(
      title: json['الكتاب'] as String? ?? '',
      note: json['ملاحظة'] as String? ?? '',
      total: json['إجمالي_عدد_الحكم'] as int? ?? 0,
      chapters: rawChapters
          .map((e) => AhkamChapter.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  final String title;
  final String note;
  final int total;
  final List<AhkamChapter> chapters;

  List<Hekma> get all => chapters.expand((c) => c.all).toList(growable: false);

  /// A deterministic "wisdom of the day" based on [date].
  Hekma? hekmaOfDay(DateTime date) {
    final list = all;
    if (list.isEmpty) return null;
    final dayNumber =
        DateTime.utc(date.year, date.month, date.day).millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;
    return list[dayNumber % list.length];
  }
}
