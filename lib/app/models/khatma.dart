/// A user-defined plan to finish the Quran within a number of days.
class KhatmaPlan {
  const KhatmaPlan({required this.startDate, required this.totalDays});

  factory KhatmaPlan.fromJson(Map<String, dynamic> json) => KhatmaPlan(
    startDate: DateTime.fromMillisecondsSinceEpoch(json['start'] as int),
    totalDays: json['days'] as int,
  );

  final DateTime startDate;
  final int totalDays;

  /// Pages that must be read each day (604 pages in total).
  int get pagesPerDay => (604 / totalDays).ceil();

  Map<String, dynamic> toJson() => {
    'start': startDate.millisecondsSinceEpoch,
    'days': totalDays,
  };
}

/// Computed progress of a [KhatmaPlan] at a point in time.
class KhatmaStatus {
  const KhatmaStatus({
    required this.plan,
    required this.elapsedDays,
    required this.daysRemaining,
    required this.pagesRead,
    required this.expectedPages,
    required this.startPageToday,
    required this.endPageToday,
    required this.progress,
  });

  final KhatmaPlan plan;
  final int elapsedDays;
  final int daysRemaining;
  final int pagesRead;
  final int expectedPages;
  final int startPageToday;
  final int endPageToday;
  final double progress;

  bool get isFinished => pagesRead >= 604;
  bool get onTrack => pagesRead >= expectedPages;
}
