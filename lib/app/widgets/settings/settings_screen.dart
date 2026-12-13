import 'dart:async';

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:my_quran/app/font_size_controller.dart';
import 'package:my_quran/app/models.dart';
import 'package:my_quran/app/models/share_card.dart';
import 'package:my_quran/app/pages/fonts_page.dart';
import 'package:my_quran/app/pages/islamic_hub_page.dart';
import 'package:my_quran/app/pages/journey_page.dart';
import 'package:my_quran/app/pages/memorization_page.dart';
import 'package:my_quran/app/pages/tajweed_guide_page.dart';
import 'package:my_quran/app/services/backup_service.dart';
import 'package:my_quran/app/services/offline_tafsir_service.dart';
import 'package:my_quran/app/services/reading_stats_service.dart';
import 'package:my_quran/app/services/search_service.dart';
import 'package:my_quran/app/services/settings_service.dart';
import 'package:my_quran/app/services/telegram_channel_link.dart';
import 'package:my_quran/app/services/user_font_service.dart';
import 'package:my_quran/app/settings_controller.dart';
import 'package:my_quran/app/tajweed.dart';
import 'package:my_quran/app/utils.dart';
import 'package:my_quran/app/widgets/adhan_settings_panel.dart';
import 'package:my_quran/app/widgets/whats_new_dialog.dart';
import 'package:my_quran/quran/quran.dart';
part 'general_settings.dart';
part 'appearance_settings.dart';
part 'adhan_settings.dart';
part 'sources_settings.dart';
part 'tracking_settings.dart';
part 'backup_settings.dart';
part 'export_settings.dart';
part 'about_settings.dart';

/// Single source of truth for the settings navigation (labels + icons).
const Map<SettingSection, ({String label, IconData icon})> kSettingSections = {
  SettingSection.reading: (label: 'القراءة', icon: Icons.menu_book_outlined),
  SettingSection.appearance: (label: 'المظهر', icon: Icons.palette_outlined),
  SettingSection.adhan: (
    label: 'الأذان والصلاة',
    icon: Icons.campaign_outlined,
  ),
  SettingSection.sources: (
    label: 'المصادر',
    icon: Icons.library_books_outlined,
  ),
  SettingSection.tracking: (label: 'المتابعة', icon: Icons.insights_outlined),
  SettingSection.data: (label: 'البيانات', icon: Icons.backup_outlined),
  SettingSection.export: (label: 'التصدير والصور', icon: Icons.image_outlined),
  SettingSection.about: (label: 'حول التطبيق', icon: Icons.info_outline),
};

/// Extra keywords so the settings search can find rows by their content.
const List<({SettingSection section, String label, String keywords})>
kSettingSearchIndex = [
  (
    section: SettingSection.reading,
    label: 'وضع الكتاب',
    keywords: 'تقليب الصفحات بالسحب افقي',
  ),
  (
    section: SettingSection.reading,
    label: 'إبقاء الشاشة مضاءة',
    keywords: 'انطفاء اضاءة',
  ),
  (
    section: SettingSection.reading,
    label: 'عرض رقم الحزب',
    keywords: 'حزب ربع جزء الشريط المثبت',
  ),
  (
    section: SettingSection.reading,
    label: 'إخفاء رقم الربع',
    keywords: 'حزب ربع',
  ),
  (
    section: SettingSection.reading,
    label: 'التمرير التلقائي',
    keywords: 'تمرير سرعة',
  ),
  (
    section: SettingSection.appearance,
    label: 'السمة',
    keywords: 'لون وضع داكن فاتح ديناميكي مظهر',
  ),
  (
    section: SettingSection.appearance,
    label: 'خلفية سوداء',
    keywords: 'اسود اموليد',
  ),
  (
    section: SettingSection.appearance,
    label: 'الخط',
    keywords: 'حجم ارتفاع سماكة نوع حفص ورش',
  ),
  (
    section: SettingSection.appearance,
    label: 'الرواية',
    keywords: 'حفص ورش رواية',
  ),
  (
    section: SettingSection.appearance,
    label: 'محاذاة النص',
    keywords: 'تنسيق ضبط توسيط',
  ),
  (
    section: SettingSection.appearance,
    label: 'تلوين أحكام التجويد',
    keywords: 'تجويد مد غنة قلقلة إدغام إخفاء إقلاب إظهار ألوان',
  ),
  (
    section: SettingSection.adhan,
    label: 'الأذان',
    keywords: 'مؤذن صوت تنبيه صلاة تشغيل',
  ),
  (
    section: SettingSection.adhan,
    label: 'صوت الإشعار',
    keywords: 'اشعار نغمة تنبيه',
  ),
  (
    section: SettingSection.sources,
    label: 'مصدر التفسير الافتراضي',
    keywords: 'تفسير الميزان الأمثل مجمع البيان النور',
  ),
  (
    section: SettingSection.sources,
    label: 'الإعراب',
    keywords: 'اعراب الكرباسي نحو',
  ),
  (
    section: SettingSection.tracking,
    label: 'إحصاءات القراءة',
    keywords: 'احصائيات صفحات اسبوع',
  ),
  (section: SettingSection.tracking, label: 'الختمة', keywords: 'ختمة جزء ورد'),
  (
    section: SettingSection.tracking,
    label: 'الحفظ',
    keywords: 'حفظ مراجعة ايات',
  ),
  (
    section: SettingSection.data,
    label: 'النسخ الاحتياطي',
    keywords: 'تصدير استيراد ملف نسخة',
  ),
  (
    section: SettingSection.data,
    label: 'إعادة تعيين',
    keywords: 'اعادة تعيين مسح',
  ),
  (
    section: SettingSection.export,
    label: 'مشاركة الآية كصورة',
    keywords: 'تصدير صورة بطاقة مشاركة انستغرام ستوري ثيم خط',
  ),
  (
    section: SettingSection.export,
    label: 'خطوط المستخدم',
    keywords: 'خط مخصص ملف خط ttf otf استيراد',
  ),
  (
    section: SettingSection.export,
    label: 'الصيغة والمقاس',
    keywords: 'png jpeg webp pdf ابعاد دقة بكسل',
  ),
  (section: SettingSection.about, label: 'ما الجديد', keywords: 'تحديثات'),
  (
    section: SettingSection.about,
    label: 'قناة التحديثات على تليجرام',
    keywords: 'تليجرام telegram قناة techcsl اشتراك',
  ),
  (
    section: SettingSection.about,
    label: 'المصادر والتراخيص',
    keywords: 'مصادر ترخيص كتاب',
  ),
  (section: SettingSection.about, label: 'الإصدار', keywords: 'اصدار رقم'),
  (
    section: SettingSection.about,
    label: 'إهداء',
    keywords: 'اهداء ارواح ياسين كامل مطر مهند حسن حسين ناصر نعيم عامر',
  ),
];

void openIslamicHubTab(BuildContext context, int tab) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => IslamicHubPage(initialTab: tab)),
  );
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    required this.fontController,
    required this.settingsController,
    this.embedded = false,
    this.initialSection,
    super.key,
  });

  final SettingsController settingsController;
  final FontSizeController fontController;

  /// When true, renders without a [Scaffold] so it can live inside a dialog.
  final bool embedded;

  /// Optional section to open when the screen is pushed from a shortcut.
  final SettingSection? initialSection;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _searching = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    final initial = widget.initialSection;
    if (initial != null) {
      widget.settingsController.section = initial;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Widget> _sectionWidgets(SettingSection section) => [
    if (section == SettingSection.reading)
      ReadingSettings(settingsController: widget.settingsController),
    if (section == SettingSection.appearance)
      AppearanceSettings(
        fontController: widget.fontController,
        settingsController: widget.settingsController,
      ),
    if (section == SettingSection.adhan) const AdhanSettings(),
    if (section == SettingSection.sources) const SourcesSettings(),
    if (section == SettingSection.tracking) const TrackingSettings(),
    if (section == SettingSection.data) const DataSettings(),
    if (section == SettingSection.export) const ExportSettings(),
    if (section == SettingSection.about) const AboutSettings(),
  ];

  String _sectionTitle(SettingSection s) => kSettingSections[s]!.label;

  List<SettingSection> get _searchResults {
    final query = _query.trim();
    if (query.isEmpty) return const [];
    return <SettingSection>{
      for (final entry in kSettingSearchIndex)
        if (entry.label.contains(query) || entry.keywords.contains(query))
          entry.section,
    }.toList(growable: false);
  }

  Widget _header(BuildContext context, SettingSection section) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 14, 8, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              _sectionTitle(section),
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          if (widget.embedded) const CloseButton(),
        ],
      ),
    );
  }

  Widget _searchField() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: TextField(
        controller: _searchController,
        autofocus: true,
        onChanged: (value) => setState(() => _query = value),
        decoration: InputDecoration(
          isDense: true,
          hintText: 'ابحث في الإعدادات',
          prefixIcon: const Icon(Icons.search, size: 20),
          suffixIcon: IconButton(
            tooltip: 'إغلاق البحث',
            icon: const Icon(Icons.close, size: 18),
            onPressed: () {
              _searchController.clear();
              setState(() {
                _query = '';
                _searching = false;
              });
            },
          ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
  }

  Widget _searchResultsView(BuildContext context) {
    final theme = Theme.of(context);
    final results = _searchResults;
    if (results.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.search_off,
              size: 48,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 8),
            Text('لا توجد نتائج مطابقة', style: theme.textTheme.bodyMedium),
          ],
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        for (final section in results)
          Card(
            margin: const EdgeInsets.symmetric(vertical: 4),
            child: ListTile(
              leading: Icon(kSettingSections[section]!.icon),
              title: Text(kSettingSections[section]!.label),
              trailing: const Icon(Icons.chevron_left),
              onTap: () {
                widget.settingsController.section = section;
                setState(() {
                  _query = '';
                  _searching = false;
                  _searchController.clear();
                });
              },
            ),
          ),
      ],
    );
  }

  Widget searchIconAction() {
    return IconButton(
      tooltip: 'بحث',
      icon: const Icon(Icons.search),
      onPressed: () => setState(() => _searching = true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final compact = isCompactWidth(context);
    final body = ListenableBuilder(
      listenable: Listenable.merge([
        widget.fontController,
        widget.settingsController,
      ]),
      builder: (context, _) {
        final section = widget.settingsController.section;
        if (_searching) {
          return Column(
            children: [
              _searchField(),
              Expanded(child: _searchResultsView(context)),
            ],
          );
        }
        if (compact) {
          return _compactBody(context, section);
        }
        return _desktopBody(context, section);
      },
    );

    if (!widget.embedded) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('الإعدادات'),
          actions: [searchIconAction()],
        ),
        body: body,
      );
    }

    final screenHeight = MediaQuery.sizeOf(context).height;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: screenHeight * 0.85,
        maxWidth: 700,
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: context.colorScheme.surfaceContainer,
        ),
        child: body,
      ),
    );
  }

  Widget _compactBody(BuildContext context, SettingSection section) {
    return Column(
      children: [
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            children: [
              for (final entry in kSettingSections.entries)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: ChoiceChip(
                    avatar: Icon(entry.value.icon, size: 18),
                    label: Text(entry.value.label),
                    selected: section == entry.key,
                    onSelected: (_) =>
                        widget.settingsController.section = entry.key,
                  ),
                ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: ListView(
              key: ValueKey(section),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: _sectionWidgets(section),
            ),
          ),
        ),
      ],
    );
  }

  Widget _desktopBody(BuildContext context, SettingSection section) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    return SizedBox(
      height: screenHeight * 0.75,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SettingsNavigator(controller: widget.settingsController),
          const VerticalDivider(width: 1),
          Expanded(
            child: Column(
              children: [
                _header(context, section),
                const Divider(height: 1),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: ListView(
                      key: ValueKey(section),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 16,
                      ),
                      children: _sectionWidgets(section),
                    ),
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

// ───────────────────────── design system ─────────────────────────

class _SettingsIcon extends StatelessWidget {
  const _SettingsIcon(this.icon, {this.color, this.enabled = true});

  final IconData icon;
  final Color? color;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final tint = !enabled ? scheme.onSurfaceVariant : (color ?? scheme.primary);
    return Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: tint.applyOpacity(enabled ? 0.12 : 0.06),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, size: 20, color: tint.applyOpacity(enabled ? 1 : 0.5)),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.enabled = true,
    this.iconColor,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool enabled;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              _SettingsIcon(icon, color: iconColor, enabled: enabled),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: enabled
                            ? scheme.onSurface
                            : scheme.onSurface.applyOpacity(0.4),
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: scheme.onSurfaceVariant.applyOpacity(
                            enabled ? 1 : 0.5,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 10), trailing!],
            ],
          ),
        ),
      ),
    );
  }
}

class SettingsGroup extends StatelessWidget {
  const SettingsGroup({required this.children, this.title, super.key});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(6, 0, 6, 8),
              child: Text(
                title!,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.1,
                  color: scheme.primary,
                ),
              ),
            ),
          Container(
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(16),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  children[i],
                  if (i != children.length - 1)
                    Divider(
                      height: 1,
                      indent: 62,
                      color: scheme.outlineVariant.applyOpacity(0.35),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── helpers ─────────────────────────

ButtonStyle _segmentStyle(ColorScheme colorScheme) {
  return ButtonStyle(
    textStyle: const WidgetStatePropertyAll(
      TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
    ),
    foregroundColor: WidgetStateColor.resolveWith(
      (states) => states.contains(WidgetState.selected)
          ? colorScheme.onPrimary
          : colorScheme.onSurfaceVariant,
    ),
    backgroundColor: WidgetStateColor.resolveWith(
      (states) => states.contains(WidgetState.selected)
          ? colorScheme.primary
          : Colors.transparent,
    ),
    side: WidgetStatePropertyAll(BorderSide(color: colorScheme.outlineVariant)),
  );
}

class SettingsNavigator extends StatelessWidget {
  const SettingsNavigator({required this.controller, super.key});

  final SettingsController controller;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return NavigationRail(
      selectedIndex: SettingSection.values.indexOf(controller.section),
      onDestinationSelected: (index) =>
          controller.section = SettingSection.values[index],
      labelType: NavigationRailLabelType.all,
      backgroundColor: scheme.surfaceContainer,
      indicatorColor: scheme.primaryContainer,
      selectedIconTheme: IconThemeData(color: scheme.onPrimaryContainer),
      selectedLabelTextStyle: TextStyle(
        color: scheme.primary,
        fontWeight: FontWeight.w700,
      ),
      unselectedLabelTextStyle: TextStyle(color: scheme.onSurfaceVariant),
      destinations: [
        for (final s in SettingSection.values)
          NavigationRailDestination(
            icon: Icon(kSettingSections[s]!.icon),
            label: Text(kSettingSections[s]!.label),
          ),
      ],
    );
  }
}

// ───────────────────────── toggle row ─────────────────────────

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
    this.enabled = true,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return _SettingsTile(
      icon: icon,
      title: title,
      subtitle: subtitle,
      enabled: enabled,
      iconColor: value ? null : context.colorScheme.onSurfaceVariant,
      onTap: () => onChanged(!value),
      trailing: Switch(
        value: value,
        onChanged: enabled ? onChanged : null,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }
}

// ───────────────────────── action row ─────────────────────────

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return _SettingsTile(
      icon: icon,
      title: title,
      subtitle: subtitle,
      onTap: onTap,
      trailing: Icon(
        Icons.chevron_right,
        color: scheme.onSurfaceVariant.applyOpacity(0.6),
      ),
    );
  }
}

// ───────────────────────── stepper row ─────────────────────────

class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.label,
    required this.icon,
    required this.value,
    required this.onDecrease,
    required this.onIncrease,
    this.isDefault = false,
    this.onReset,
  });

  final String label;
  final IconData icon;
  final String value;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;
  final VoidCallback? onReset;
  final bool isDefault;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return _SettingsTile(
      icon: icon,
      title: label,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (onReset != null && !isDefault)
            IconButton(
              onPressed: onReset,
              icon: const Icon(Icons.restore, size: 18),
              tooltip: 'الافتراضي',
              visualDensity: VisualDensity.compact,
              color: scheme.primary,
            ),
          _Stepper(
            value: value,
            onDecrease: onDecrease,
            onIncrease: onIncrease,
          ),
        ],
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.value,
    required this.onDecrease,
    required this.onIncrease,
  });

  final String value;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: scheme.outlineVariant.applyOpacity(0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepperButton(icon: Icons.remove, onPressed: onDecrease),
          SizedBox(
            width: 40,
            child: Text(
              value,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                fontFamily: FontFamily.arabicNumbersFontFamily.name,
                color: scheme.onSurface,
              ),
            ),
          ),
          _StepperButton(icon: Icons.add, onPressed: onIncrease),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return InkWell(
      onTap: onPressed,
      customBorder: const CircleBorder(),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Icon(
          icon,
          size: 16,
          color: onPressed != null
              ? scheme.onSurface
              : scheme.onSurface.applyOpacity(0.25),
        ),
      ),
    );
  }
}

// ───────────────────────── segmented row ─────────────────────────

class _SegmentedRow extends StatelessWidget {
  const _SegmentedRow({
    required this.label,
    required this.icon,
    required this.child,
  });

  final String label;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            spacing: 14,
            children: [
              Icon(icon, size: 22, color: colorScheme.onSurfaceVariant),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(width: double.infinity, child: child),
        ],
      ),
    );
  }
}
