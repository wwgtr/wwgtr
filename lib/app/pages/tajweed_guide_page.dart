import 'package:flutter/material.dart';

import 'package:my_quran/app/models.dart';
import 'package:my_quran/app/settings_controller.dart';
import 'package:my_quran/app/tajweed.dart';
import 'package:my_quran/app/widgets/liquid_glass/liquid_glass.dart';

/// A short, practical guide to the tajweed rules used while reading the
/// Quran. The colouring in the reader is a reading aid; this page explains the
/// rule behind each colour and gives a Quranic example.
class TajweedGuidePage extends StatefulWidget {
  const TajweedGuidePage({this.settingsController, super.key});

  final SettingsController? settingsController;

  @override
  State<TajweedGuidePage> createState() => _TajweedGuidePageState();
}

class _TajweedGuidePageState extends State<TajweedGuidePage> {
  final TextEditingController _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final controller = widget.settingsController;
    final entries = _entries.where(_matches).toList(growable: false);

    return Scaffold(
      appBar: const GlassAppBar(title: Text('أحكام التجويد')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: LinearGradient(
                colors: [cs.primaryContainer, cs.tertiaryContainer],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.menu_book_rounded, color: cs.onPrimaryContainer),
                    const SizedBox(width: 8),
                    Text(
                      'دليل مختصر لأحكام التلاوة',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: cs.onPrimaryContainer,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'المدود، الغنة، الإدغام بأنواعه، الإخفاء والإقلاب والإظهار، '
                  'القلقلة، التفخيم والترقيق، والوقف والابتداء.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: cs.onPrimaryContainer,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (controller != null)
            GlassCard(
              margin: EdgeInsets.zero,
              child: ListenableBuilder(
                listenable: controller,
                builder: (context, _) => SwitchListTile(
                  value: controller.tajweedColors,
                  onChanged: (value) => controller.tajweedColors = value,
                  secondary: const Icon(Icons.palette_outlined),
                  title: const Text('تلوين الأحكام في المصحف'),
                  subtitle: const Text(
                    'يظهر التلوين داخل صفحات المصحف عند تفعيله',
                  ),
                ),
              ),
            ),
          if (controller != null && controller.tajweedColors) ...[
            const SizedBox(height: 10),
            const TajweedLegend(),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _search,
            onChanged: (value) => setState(() => _query = value.trim()),
            decoration: InputDecoration(
              hintText: 'ابحث في الأحكام',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'مسح',
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _search.clear();
                        setState(() => _query = '');
                      },
                    ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (entries.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text(
                  'لا توجد أحكام مطابقة',
                  style: TextStyle(color: cs.onSurfaceVariant),
                ),
              ),
            ),
          for (var index = 0; index < entries.length; index++) ...[
            _RuleCard(
              entry: entries[index],
              initiallyExpanded: _query.isNotEmpty && index == 0,
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 8),
          Text(
            'هذا الدليل للتذكير والمساعدة، ولا يغني عن التلقّي والمشافهة عن '
            'شيخ مجيد. التلوين آلي إرشادي وقد يختلف حكم الكلمة بحسب موضع '
            'الوقف.',
            style: theme.textTheme.bodySmall?.copyWith(
              height: 1.5,
              color: cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  bool _matches(_RuleEntry entry) {
    final query = _query.trim();
    if (query.isEmpty) return true;
    return entry.title.contains(query) ||
        entry.definition.contains(query) ||
        entry.letters.any((letter) => letter.contains(query));
  }

  List<_RuleEntry> get _entries => const [
    _RuleEntry(
      title: 'المد الطبيعي',
      definition:
          'مد الصوت بمقدار حركتين عند وجود حرف مدّ (ألف بعد فتح، أو واو '
          'بعد ضم، أو ياء بعد كسر) دون همزة أو سكون بعده.',
      letters: ['ا', 'و', 'ي'],
      example: 'قَالَ · يَقُولُ · قِيلَ',
      reference: 'مثال: ﴿قَالَ إِنِّي عَبْدُ اللَّهِ﴾',
      rule: TajweedRule.madd,
    ),
    _RuleEntry(
      title: 'المد المتصل',
      definition:
          'أن يأتي حرف المد والهمزة في كلمة واحدة، ويمد وجوبًا بمقدار '
          'أربع أو خمس حركات.',
      letters: ['ـَآ', 'ـُوٓ', 'ـِـيٓ'],
      example: 'جَاءَ · سُوءٌ · جِيءَ',
      reference: 'مثال: ﴿جَاءَ الْحَقُّ﴾',
      rule: TajweedRule.madd,
    ),
    _RuleEntry(
      title: 'المد المنفصل',
      definition:
          'أن يكون حرف المد في آخر كلمة والهمزة في أول الكلمة التالية، '
          'ويمد جوازًا بمقدار أربع أو خمس حركات.',
      letters: ['ـَا', 'ـُو', 'ـِي'],
      example: 'بِمَا أُنزِلَ · قُوا أَنفُسَكُمْ',
      reference: 'مثال: ﴿بِمَا أُنزِلَ إِلَيْكَ﴾',
      rule: TajweedRule.madd,
    ),
    _RuleEntry(
      title: 'المد اللازم',
      definition:
          'أن يأتي بعد حرف المد حرف ساكن أصلي أو حرف مشدد في كلمة واحدة، '
          'فيمد وجوبًا ست حركات.',
      letters: ['ـٰ', 'ـُو', 'ـِي'],
      example: 'الضَّالِّينَ · الْمَحْيَا',
      reference: 'مثال: ﴿وَلَا الضَّالِّينَ﴾',
      rule: TajweedRule.madd,
    ),
    _RuleEntry(
      title: 'المد العارض للسكون',
      definition:
          'أن يأتي بعد حرف المد سكون عارض بسبب الوقف، فيمد بمقدار حركتين '
          'أو أربع أو ست حركات عند الوقف.',
      letters: ['ـَا', 'ـُو', 'ـِي'],
      example: 'الرَّحِيمِ · الْعَالَمِينَ',
      reference: 'مثال عند الوقف: ﴿الرَّحْمَٰنِ الرَّحِيمِ﴾',
      rule: TajweedRule.madd,
    ),
    _RuleEntry(
      title: 'الغنة',
      definition:
          'صوت يخرج من الخيشوم عند النطق بالنون أو الميم المشددتين، '
          'ومقدارها حركتان.',
      letters: ['نّ', 'مّ'],
      example: 'إِنَّ · ثُمَّ · عَمَّ',
      reference: 'مثال: ﴿إِنَّ اللَّهَ مَعَ الصَّابِرِينَ﴾',
      rule: TajweedRule.ghunnah,
    ),
    _RuleEntry(
      title: 'الإدغام بغنة',
      definition:
          'إدخال النون الساكنة أو التنوين في الحرف التالي مع بقاء الغنة، '
          'وحروفه مجموعة في «ينمو».',
      letters: ['ي', 'ن', 'م', 'و'],
      example: 'مَن يَعْمَلْ · مِن نِّعْمَةٍ · مِن مَّالٍ',
      reference: 'مثال: ﴿مَن يَعْمَلْ مِنَ الصَّالِحَاتِ﴾',
      rule: TajweedRule.idgham,
    ),
    _RuleEntry(
      title: 'الإدغام بغير غنة',
      definition:
          'إدخال النون الساكنة أو التنوين في اللام أو الراء إدغامًا كاملًا '
          'دون غنة.',
      letters: ['ل', 'ر'],
      example: 'مِن رَّبِّهِمْ · فَمَن لَّمْ',
      reference: 'مثال: ﴿مِن رَّبِّهِمْ﴾',
      rule: TajweedRule.idgham,
    ),
    _RuleEntry(
      title: 'الإدغام الشفوي',
      definition:
          'إدغام الميم الساكنة في الميم التي بعدها، مع الغنة، ويسمى '
          'إدغام المتماثلين الصغير.',
      letters: ['م + م'],
      example: 'لَهُم مَّا · عَلَيْهِم مَّا',
      reference: 'مثال: ﴿لَهُم مَّا يَشَاءُونَ﴾',
      rule: TajweedRule.idgham,
    ),
    _RuleEntry(
      title: 'الإخفاء الحقيقي',
      definition:
          'إخفاء النون الساكنة أو التنوين عند أحد حروف الإخفاء الخمسة عشر، '
          'مع بقاء الغنة بمقدار حركتين.',
      letters: [
        'ص',
        'ذ',
        'ث',
        'ك',
        'ج',
        'ش',
        'ق',
        'س',
        'د',
        'ط',
        'ز',
        'ف',
        'ت',
        'ض',
        'ظ',
      ],
      example: 'مِن قَبْلُ · أَنْزَلَ · مِن دُونِ',
      reference: 'مثال: ﴿مِن قَبْلِ أَن نَّطْمِسَ﴾',
      rule: TajweedRule.ikhfa,
    ),
    _RuleEntry(
      title: 'الإخفاء الشفوي',
      definition:
          'إخفاء الميم الساكنة عند الباء مع الغنة، ويسمى إخفاءً شفويًا '
          'لخروج الميم والباء من الشفتين.',
      letters: ['م + ب'],
      example: 'تَرْمِيهِم بِحِجَارَةٍ · أَنْعَمْتَ',
      reference: 'مثال: ﴿تَرْمِيهِم بِحِجَارَةٍ﴾',
      rule: TajweedRule.ikhfa,
    ),
    _RuleEntry(
      title: 'الإقلاب',
      definition:
          'قلب النون الساكنة أو التنوين ميمًا مخفاة عند الباء، مع الغنة '
          'بمقدار حركتين.',
      letters: ['ن + ب', 'تنوين + ب'],
      example: 'مِن بَعْدِ · أَنبِئْهُم · سَمِيعٌ بَصِيرٌ',
      reference: 'مثال: ﴿مِن بَعْدِهِ﴾',
      rule: TajweedRule.iqlab,
    ),
    _RuleEntry(
      title: 'الإظهار الحلقي',
      definition:
          'إظهار النون الساكنة أو التنوين بوضوح عند حروف الحلق الستة، '
          'دون غنة زائدة.',
      letters: ['ء', 'ه', 'ع', 'ح', 'غ', 'خ'],
      example: 'مَنْ آمَنَ · مِنْ هَادٍ · أَنْعَمْتَ',
      reference: 'مثال: ﴿مَنْ آمَنَ﴾',
      rule: TajweedRule.izhar,
    ),
    _RuleEntry(
      title: 'الإظهار الشفوي',
      definition:
          'إظهار الميم الساكنة عند جميع الحروف إلا الباء والميم، من غير '
          'غنة زائدة.',
      letters: ['م + غير ب وم'],
      example: 'عَلَيْهِمْ غَيْرِ · أَمْ لَهُمْ',
      reference: 'مثال: ﴿أَنْعَمْتَ عَلَيْهِمْ غَيْرِ﴾',
      rule: TajweedRule.izhar,
    ),
    _RuleEntry(
      title: 'القلقلة',
      definition:
          'اضطراب الحرف عند النطق به ساكنًا حتى يسمع له نبرة، وحروفها '
          '«قطب جد». وهي صغرى في وسط الكلمة وكبرى عند الوقف.',
      letters: ['ق', 'ط', 'ب', 'ج', 'د'],
      example: 'يَجْعَلُونَ · يَقْطَعُ · أَحَدْ',
      reference: 'مثال: ﴿قُلْ هُوَ اللَّهُ أَحَدٌ﴾ عند الوقف',
      rule: TajweedRule.qalqalah,
    ),
    _RuleEntry(
      title: 'التفخيم والترقيق',
      definition:
          'تفخيم الحروف الاستعلائية السبعة «خص ضغط قظ» وترقيق ما سواها، '
          'مع مراعاة الراء واللام في مواضعهما.',
      letters: ['خ', 'ص', 'ض', 'غ', 'ط', 'ق', 'ظ'],
      example: 'اللَّهُ · الْقُرْآنُ · خَلَقَ',
      reference: 'حروف الاستعلاء: خص ضغط قظ',
      rule: null,
    ),
    _RuleEntry(
      title: 'الوقف والابتداء',
      definition:
          'الوقف: قطع الصوت زمنًا للتنفس. والابتداء: استئناف القراءة. '
          'وينقسم إلى تام وكاف وحسن وقبيح بحسب تمام المعنى.',
      letters: ['وقف تام', 'وقف كاف', 'وقف حسن'],
      example: 'الوقف على المعنى دون إخلال',
      reference: 'يراعى موضع الوقف في المصحف وعلاماته',
      rule: null,
    ),
  ];
}

class _RuleEntry {
  const _RuleEntry({
    required this.title,
    required this.definition,
    required this.letters,
    required this.example,
    required this.reference,
    required this.rule,
  });

  final String title;
  final String definition;
  final List<String> letters;
  final String example;
  final String reference;
  final TajweedRule? rule;
}

class _RuleCard extends StatelessWidget {
  const _RuleCard({required this.entry, required this.initiallyExpanded});

  final _RuleEntry entry;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final colour = entry.rule?.colorFor(theme.brightness) ?? cs.primary;

    return GlassCard(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        leading: Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(shape: BoxShape.circle, color: colour),
        ),
        title: Text(
          entry.title,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          entry.definition,
          maxLines: initiallyExpanded ? null : 2,
          overflow: initiallyExpanded ? null : TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(
            color: cs.onSurfaceVariant,
            height: 1.4,
          ),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Divider(height: 1),
          const SizedBox(height: 10),
          Text(
            'الحروف',
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final letter in entry.letters)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colour.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: colour.withValues(alpha: 0.4)),
                  ),
                  child: Text(
                    letter,
                    style: TextStyle(
                      color: colour,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'مثال',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  entry.example,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontFamily: FontFamily.rustam.name,
                    fontSize: 18,
                    height: 1.9,
                    color: cs.onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  entry.reference,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
