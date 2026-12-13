/// Models for the bundled full text of Mafatih al-Jinan.
class MafatihInfo {
  const MafatihInfo({
    required this.title,
    required this.author,
    required this.parts,
  });

  factory MafatihInfo.fromJson(Map<String, dynamic> json) {
    return MafatihInfo(
      title: json['title'] as String? ?? 'مفاتيح الجنان',
      author: json['author'] as String? ?? '',
      parts: (json['parts'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(MafatihPartInfo.fromJson)
          .toList(growable: false),
    );
  }

  final String title;
  final String author;
  final List<MafatihPartInfo> parts;
}

class MafatihPartInfo {
  const MafatihPartInfo({
    required this.id,
    required this.title,
    required this.group,
    required this.sections,
  });

  factory MafatihPartInfo.fromJson(Map<String, dynamic> json) {
    return MafatihPartInfo(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      group: json['group'] as String? ?? '',
      sections: (json['sections'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(MafatihSectionInfo.fromJson)
          .toList(growable: false),
    );
  }

  final String id;
  final String title;
  final String group;
  final List<MafatihSectionInfo> sections;
}

class MafatihSectionInfo {
  const MafatihSectionInfo({
    required this.id,
    required this.title,
    required this.itemCount,
  });

  factory MafatihSectionInfo.fromJson(Map<String, dynamic> json) {
    return MafatihSectionInfo(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      itemCount: (json['itemCount'] as num?)?.toInt() ?? 0,
    );
  }

  final String id;
  final String title;
  final int itemCount;
}

class MafatihBook {
  const MafatihBook({
    required this.title,
    required this.author,
    required this.parts,
  });

  factory MafatihBook.fromJson(Map<String, dynamic> json) {
    return MafatihBook(
      title: json['title'] as String? ?? 'مفاتيح الجنان',
      author: json['author'] as String? ?? '',
      parts: (json['parts'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(MafatihPart.fromJson)
          .toList(growable: false),
    );
  }

  final String title;
  final String author;
  final List<MafatihPart> parts;
}

class MafatihPart {
  const MafatihPart({
    required this.id,
    required this.title,
    required this.group,
    required this.intro,
    required this.sections,
  });

  factory MafatihPart.fromJson(Map<String, dynamic> json) {
    return MafatihPart(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      group: json['group'] as String? ?? '',
      intro: json['intro'] as String? ?? '',
      sections: (json['sections'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(MafatihSection.fromJson)
          .toList(growable: false),
    );
  }

  final String id;
  final String title;
  final String group;
  final String intro;
  final List<MafatihSection> sections;
}

class MafatihSection {
  const MafatihSection({
    required this.id,
    required this.title,
    required this.intro,
    required this.items,
  });

  factory MafatihSection.fromJson(Map<String, dynamic> json) {
    return MafatihSection(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      intro: json['intro'] as String? ?? '',
      items: (json['items'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(MafatihItem.fromJson)
          .toList(growable: false),
    );
  }

  final String id;
  final String title;
  final String intro;
  final List<MafatihItem> items;

  bool get isEmpty =>
      intro.trim().isEmpty && items.every((item) => item.text.trim().isEmpty);
}

/// A resolved cross-reference for a "فهرس" (index) entry: the actual
/// section it refers to and, when the title match was precise enough, the
/// exact item within it.
class MafatihIndexTarget {
  const MafatihIndexTarget({
    required this.partTitle,
    required this.section,
    this.itemId,
  });

  final String partTitle;
  final MafatihSection section;
  final String? itemId;
}

class MafatihFootnote {
  const MafatihFootnote({required this.number, required this.text});

  factory MafatihFootnote.fromJson(Map<String, dynamic> json) {
    return MafatihFootnote(
      number: json['n'] as String? ?? '',
      text: json['text'] as String? ?? '',
    );
  }

  final String number;
  final String text;
}

class MafatihItem {
  const MafatihItem({
    required this.id,
    required this.title,
    required this.text,
    this.type = '',
    this.footnotes = const [],
    this.narrations = const [],
    this.notices = const [],
  });

  factory MafatihItem.fromJson(Map<String, dynamic> json) {
    return MafatihItem(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      text: json['text'] as String? ?? '',
      type: json['type'] as String? ?? '',
      footnotes: (json['footnotes'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(MafatihFootnote.fromJson)
          .toList(growable: false),
      narrations: (json['narrations'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(growable: false),
      notices: (json['notices'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(growable: false),
    );
  }

  final String id;
  final String title;
  final String text;
  final String type;
  final List<MafatihFootnote> footnotes;
  final List<String> narrations;
  final List<String> notices;
}
