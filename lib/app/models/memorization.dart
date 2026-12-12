/// A range of verses marked as memorized (or being memorized).
class MemorizedRange {
  const MemorizedRange({
    required this.id,
    required this.surah,
    required this.start,
    required this.end,
    required this.createdAt,
    this.repetitions = 0,
  });

  factory MemorizedRange.fromJson(Map<String, dynamic> json) => MemorizedRange(
    id: json['id'] as String,
    surah: json['surah'] as int,
    start: json['start'] as int,
    end: json['end'] as int,
    createdAt: DateTime.fromMillisecondsSinceEpoch(json['createdAt'] as int),
    repetitions: json['repetitions'] as int? ?? 0,
  );

  final String id;
  final int surah;
  final int start;
  final int end;
  final DateTime createdAt;
  final int repetitions;

  int get verseCount => end - start + 1;

  bool contains(int surahNumber, int verse) =>
      surahNumber == surah && verse >= start && verse <= end;

  Map<String, dynamic> toJson() => {
    'id': id,
    'surah': surah,
    'start': start,
    'end': end,
    'createdAt': createdAt.millisecondsSinceEpoch,
    'repetitions': repetitions,
  };

  MemorizedRange copyWith({int? repetitions}) => MemorizedRange(
    id: id,
    surah: surah,
    start: start,
    end: end,
    createdAt: createdAt,
    repetitions: repetitions ?? this.repetitions,
  );
}
