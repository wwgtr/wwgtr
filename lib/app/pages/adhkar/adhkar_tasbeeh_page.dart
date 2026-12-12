import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:my_quran/app/utils.dart';
import 'package:my_quran/app/widgets/liquid_glass/liquid_glass.dart';

class AdhkarTasbeehPage extends StatefulWidget {
  const AdhkarTasbeehPage({super.key});

  @override
  State<AdhkarTasbeehPage> createState() => _AdhkarTasbeehPageState();
}

class _AdhkarTasbeehPageState extends State<AdhkarTasbeehPage> {
  static const List<_TasbeehPreset> _presets = <_TasbeehPreset>[
    _TasbeehPreset(
      label: 'سبحان الله',
      text: 'سُبْحَانَ اللَّهِ',
      icon: Icons.water_drop_outlined,
      color: Color(0xFF0F766E),
    ),
    _TasbeehPreset(
      label: 'الحمد لله',
      text: 'الْحَمْدُ لِلَّهِ',
      icon: Icons.favorite_outline,
      color: Color(0xFFB45309),
    ),
    _TasbeehPreset(
      label: 'الله أكبر',
      text: 'اللَّهُ أَكْبَرُ',
      icon: Icons.expand_less,
      color: Color(0xFF1D4ED8),
    ),
    _TasbeehPreset(
      label: 'لا إله إلا الله',
      text: 'لَا إِلَهَ إِلَّا اللَّهُ',
      icon: Icons.auto_awesome,
      color: Color(0xFF7C3AED),
    ),
    _TasbeehPreset(
      label: 'استغفار',
      text: 'أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ',
      icon: Icons.eco_outlined,
      color: Color(0xFF047857),
    ),
    _TasbeehPreset(
      label: 'الصلاة على النبي',
      text: 'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ',
      icon: Icons.volunteer_activism_outlined,
      color: Color(0xFFBE123C),
    ),
    _TasbeehPreset(
      label: 'تسبيح الزهراء (ع)',
      text: 'اللَّهُ أَكْبَرُ',
      icon: Icons.favorite_rounded,
      color: Color(0xFF0E7490),
      phases: [
        _TasbeehPhase(label: 'الله أكبر', text: 'اللَّهُ أَكْبَرُ', count: 34),
        _TasbeehPhase(label: 'الحمد لله', text: 'الْحَمْدُ لِلَّهِ', count: 33),
        _TasbeehPhase(
          label: 'سبحان الله',
          text: 'سُبْحَانَ اللَّهِ',
          count: 33,
        ),
      ],
    ),
    _TasbeehPreset(
      label: 'تسبيح النبي (ص)',
      text: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ',
      icon: Icons.nightlight_round,
      color: Color(0xFF4338CA),
    ),
    _TasbeehPreset(
      label: 'تسبيح أهل البيت (ع)',
      text:
          'سُبْحَانَ اللَّهِ وَالْحَمْدُ لِلَّهِ '
          'وَلَا إِلَهَ إِلَّا اللَّهُ وَاللَّهُ أَكْبَرُ',
      icon: Icons.diversity_3,
      color: Color(0xFF9A3412),
    ),
  ];

  int _presetIndex = 0;
  int _phaseIndex = 0;
  int _count = 0;
  int _target = 33;
  int _cycles = 0;
  int _total = 0;

  _TasbeehPreset get _preset => _presets[_presetIndex];

  bool get _isPhased => _preset.phases != null && _preset.phases!.isNotEmpty;

  _TasbeehPhase? get _phase => _isPhased ? _preset.phases![_phaseIndex] : null;

  int get _activeTarget => _phase?.count ?? _target;

  String get _activeText => _phase?.text ?? _preset.text;

  void _tap() {
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _count += 1;
      _total += 1;
      if (_count >= _activeTarget) {
        if (_isPhased && _phaseIndex < _preset.phases!.length - 1) {
          _phaseIndex += 1;
        } else {
          _cycles += 1;
          _phaseIndex = 0;
        }
        _count = 0;
        unawaited(HapticFeedback.heavyImpact());
      }
    });
  }

  void _reset() {
    unawaited(HapticFeedback.mediumImpact());
    setState(() {
      _count = 0;
      _phaseIndex = 0;
    });
  }

  void _select(int index) {
    setState(() {
      _presetIndex = index;
      _phaseIndex = 0;
      _count = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = _activeTarget == 0 ? 0.0 : _count / _activeTarget;
    return Scaffold(
      appBar: GlassAppBar(
        title: const Text('المسبحة'),
        actions: [
          TextButton.icon(
            onPressed: _reset,
            icon: const Icon(Icons.restart_alt, size: 18),
            label: const Text('تصفير'),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            children: [
              SizedBox(
                height: 64,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  itemCount: _presets.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final preset = _presets[index];
                    final selected = index == _presetIndex;
                    return ChoiceChip(
                      selected: selected,
                      onSelected: (_) => _select(index),
                      avatar: Icon(
                        preset.icon,
                        size: 18,
                        color: selected
                            ? theme.colorScheme.onSecondaryContainer
                            : preset.color,
                      ),
                      label: Text(preset.label),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              if (_isPhased)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: [
                      for (var i = 0; i < _preset.phases!.length; i++)
                        _PhaseChip(
                          label: _preset.phases![i].label,
                          active: i == _phaseIndex,
                          done: i < _phaseIndex,
                          color: _preset.color,
                        ),
                    ],
                  ),
                ),
              Text(
                _activeText,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  height: 1.8,
                ),
              ),
              const SizedBox(height: 24),
              GestureDetector(
                onTap: _tap,
                onLongPress: _reset,
                child: SizedBox(
                  width: 260,
                  height: 260,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 260,
                        height: 260,
                        child: TweenAnimationBuilder<double>(
                          tween: Tween<double>(begin: 0, end: progress),
                          duration: const Duration(milliseconds: 180),
                          builder: (context, value, _) =>
                              CircularProgressIndicator(
                                value: value,
                                strokeWidth: 12,
                                backgroundColor:
                                    theme.colorScheme.surfaceContainerHighest,
                                color: _preset.color,
                              ),
                        ),
                      ),
                      Container(
                        width: 210,
                        height: 210,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: theme.colorScheme.surfaceContainerLow,
                          boxShadow: [
                            BoxShadow(
                              color: _preset.color.withValues(alpha: 0.12),
                              blurRadius: 24,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              getArabicNumber(_count),
                              style: theme.textTheme.displayLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: _preset.color,
                              ),
                            ),
                            Text(
                              'من ${getArabicNumber(_activeTarget)}',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'اضغط للتسبيح',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              if (_isPhased)
                Text(
                  'المرحلة ${getArabicNumber(_phaseIndex + 1)} من '
                  '${getArabicNumber(_preset.phases!.length)}',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                )
              else
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 33, label: Text('٣٣')),
                    ButtonSegment(value: 100, label: Text('١٠٠')),
                    ButtonSegment(value: 1000, label: Text('١٠٠٠')),
                  ],
                  selected: {_target},
                  onSelectionChanged: (value) => setState(() {
                    _target = value.first;
                    _count = 0;
                  }),
                ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _StatPill(label: 'الدورات', value: getArabicNumber(_cycles)),
                  const SizedBox(width: 12),
                  _StatPill(
                    label: 'إجمالي التسبيح',
                    value: getArabicNumber(_total),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                'اضغط على الدائرة للتسبيح، واضغط مطولًا لإعادة العدّ.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _TasbeehPreset {
  const _TasbeehPreset({
    required this.label,
    required this.text,
    required this.icon,
    required this.color,
    this.phases,
  });

  final String label;
  final String text;
  final IconData icon;
  final Color color;
  final List<_TasbeehPhase>? phases;
}

class _TasbeehPhase {
  const _TasbeehPhase({
    required this.label,
    required this.text,
    required this.count,
  });

  final String label;
  final String text;
  final int count;
}

class _PhaseChip extends StatelessWidget {
  const _PhaseChip({
    required this.label,
    required this.active,
    required this.done,
    required this.color,
  });

  final String label;
  final bool active;
  final bool done;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: active
            ? color.withValues(alpha: 0.14)
            : theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: active ? color : theme.colorScheme.outlineVariant,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (done) ...[
            Icon(Icons.check_circle, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: active ? color : theme.colorScheme.onSurfaceVariant,
              fontWeight: active ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
