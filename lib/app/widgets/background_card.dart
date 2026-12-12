import 'package:flutter/material.dart';
import 'package:my_quran/app/widgets/liquid_glass/liquid_glass.dart';

/// A card that helps the user exempt the app from battery optimizations so
/// notifications and the adhan keep working in the background.
class BackgroundCard extends StatelessWidget {
  const BackgroundCard({
    required this.ignoringOptimizations,
    required this.onRefresh,
    required this.onRequestExemption,
    required this.onOpenAppSettings,
    required this.onOpenAutoStart,
    required this.onOpenNotificationSettings,
    super.key,
  });

  /// `true` when the app is already exempt, `null` while unknown.
  final bool? ignoringOptimizations;
  final VoidCallback onRefresh;
  final VoidCallback onRequestExemption;
  final VoidCallback onOpenAppSettings;
  final VoidCallback onOpenAutoStart;
  final VoidCallback onOpenNotificationSettings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final exempt = ignoringOptimizations;
    final ok = exempt ?? false;

    return GlassCard(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.battery_saver_outlined,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'عمل الأذان والتنبيهات في الخلفية',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'تحديث الحالة',
                  icon: const Icon(Icons.refresh, size: 20),
                  onPressed: onRefresh,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  ok ? Icons.check_circle : Icons.warning_amber_rounded,
                  size: 18,
                  color: ok ? Colors.green : theme.colorScheme.error,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    exempt == null
                        ? 'جارٍ التحقق من حالة التطبيق…'
                        : ok
                        ? 'التطبيق مستثنى من توفير الطاقة'
                        : 'قد تُؤخَّر التنبيهات بسبب توفير الطاقة',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                if (!ok && exempt != null)
                  FilledButton.tonalIcon(
                    onPressed: onRequestExemption,
                    icon: const Icon(Icons.battery_charging_full, size: 18),
                    label: const Text('إلغاء توفير الطاقة'),
                  ),
                OutlinedButton.icon(
                  onPressed: onOpenAutoStart,
                  icon: const Icon(Icons.restart_alt, size: 18),
                  label: const Text('التشغيل التلقائي'),
                ),
                OutlinedButton.icon(
                  onPressed: onOpenNotificationSettings,
                  icon: const Icon(Icons.notifications_outlined, size: 18),
                  label: const Text('إعدادات الإشعارات'),
                ),
                OutlinedButton.icon(
                  onPressed: onOpenAppSettings,
                  icon: const Icon(Icons.settings_outlined, size: 18),
                  label: const Text('إعدادات التطبيق'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
