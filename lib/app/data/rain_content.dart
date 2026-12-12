/// A verse or supplication shown when rain is detected in the user's area.
class RainContent {
  const RainContent({required this.text, required this.reference});

  final String text;
  final String reference;
}

/// Verses and supplications related to rain.
const List<RainContent> rainContents = [
  RainContent(
    text:
        'وَهُوَ الَّذِي يُنَزِّلُ الْغَيْثَ مِن بَعْدِ مَا قَنَطُوا '
        'وَيَنشُرُ رَحْمَتَهُ',
    reference: 'الشورى: ٢٨',
  ),
  RainContent(
    text:
        'وَنَزَّلْنَا مِنَ السَّمَاءِ مَاءً مُّبَارَكًا فَأَنبَتْنَا بِهِ '
        'جَنَّاتٍ وَحَبَّ الْحَصِيدِ',
    reference: 'ق: ٩',
  ),
  RainContent(
    text:
        'وَأَنزَلْنَا مِنَ السَّمَاءِ مَاءً بِقَدَرٍ '
        'فَأَسْكَنَّاهُ فِي الْأَرْضِ',
    reference: 'المؤمنون: ١٨',
  ),
  RainContent(
    text: 'اللَّهُمَّ صَيِّبًا نَافِعًا',
    reference: 'دعاء عند نزول المطر',
  ),
  RainContent(
    text: 'اللَّهُمَّ اسْقِنَا غَيْثًا مُغِيثًا مَرِيئًا مَرِيعًا',
    reference: 'دعاء الاستسقاء',
  ),
];

/// Deterministic rain content for [date] so the card is stable through the day.
RainContent rainContentFor(DateTime date) {
  final day =
      DateTime.utc(date.year, date.month, date.day).millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;
  return rainContents[day % rainContents.length];
}
