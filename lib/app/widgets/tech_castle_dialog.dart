import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:my_quran/app/services/tech_castle_link.dart';

/// A one-time invitation dialog for the "Tech Castle" community channel.
class TechCastleDialog extends StatelessWidget {
  const TechCastleDialog({super.key});

  static bool _shownThisSession = false;

  /// Shows the invitation once per app session.
  static Future<void> showIfNeeded(BuildContext context) async {
    if (_shownThisSession || !context.mounted) return;
    _shownThisSession = true;

    await showDialog<void>(
      context: context,
      builder: (_) => const TechCastleDialog(),
    );
  }

  Future<void> _subscribe(BuildContext context) async {
    final link = TechCastleLink.url;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final navigator = Navigator.of(context);

    if (link != null) {
      try {
        final opened = await launchUrl(
          Uri.parse(link),
          mode: LaunchMode.externalApplication,
        );
        if (opened) {
          if (navigator.mounted) navigator.pop();
          return;
        }
      } catch (_) {
        // Fall through to the error message below.
      }
    }

    messenger?.showSnackBar(
      const SnackBar(content: Text('تعذّر فتح الرابط، حاول لاحقاً')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 74,
                  height: 74,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [scheme.primary, scheme.tertiary],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: scheme.primary.withValues(alpha: 0.35),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.castle_rounded,
                    size: 38,
                    color: scheme.onPrimary,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'قلعة التقنيات',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'اشترك للمزيد من التطبيقات الفريدة والمميزة والمجانية تماماً',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    height: 1.8,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('لاحقاً'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _subscribe(context),
                        icon: const Icon(Icons.send_rounded, size: 18),
                        label: const Text('اشتراك'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
