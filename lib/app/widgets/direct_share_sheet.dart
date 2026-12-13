import 'package:flutter/material.dart';
import 'package:my_quran/app/services/system_service.dart';
import 'package:share_plus/share_plus.dart';

/// A direct-share target offered alongside the system chooser.
class _DirectShareTarget {
  const _DirectShareTarget(this.label, this.icon, this.package, this.color);

  final String label;
  final IconData icon;
  final String package;
  final Color color;
}

const List<_DirectShareTarget> _targets = [
  _DirectShareTarget(
    'واتساب',
    Icons.chat,
    'com.whatsapp',
    Color(0xFF25D366),
  ),
  _DirectShareTarget(
    'تيليجرام',
    Icons.send,
    'org.telegram.messenger',
    Color(0xFF229ED9),
  ),
];

/// Shows a small sheet offering to share [text] straight into WhatsApp or
/// Telegram (skipping the system chooser) when they're installed, plus a
/// "مشاركة عامة" row that opens the normal system share sheet.
Future<void> showDirectShareSheet(
  BuildContext context, {
  required String text,
  String? subject,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (_) => _DirectShareSheet(text: text, subject: subject),
  );
}

class _DirectShareSheet extends StatefulWidget {
  const _DirectShareSheet({required this.text, this.subject});

  final String text;
  final String? subject;

  @override
  State<_DirectShareSheet> createState() => _DirectShareSheetState();
}

class _DirectShareSheetState extends State<_DirectShareSheet> {
  final _system = const SystemService();
  List<bool>? _installed;

  @override
  void initState() {
    super.initState();
    _checkInstalled();
  }

  Future<void> _checkInstalled() async {
    final installed = await Future.wait(
      _targets.map((target) => _system.isAppInstalled(target.package)),
    );
    if (mounted) setState(() => _installed = installed);
  }

  Future<void> _shareTo(_DirectShareTarget target) async {
    final ok = await _system.shareTextToApp(widget.text, target.package);
    if (!mounted) return;
    Navigator.pop(context);
    if (!ok) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('${target.label} غير مثبت')));
    }
  }

  Future<void> _shareGeneral() async {
    Navigator.pop(context);
    await SharePlus.instance.share(
      ShareParams(text: widget.text, subject: widget.subject),
    );
  }

  @override
  Widget build(BuildContext context) {
    final installed = _installed;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _targets.length; i++)
                  if (installed == null || installed[i])
                    _DirectShareButton(
                      target: _targets[i],
                      onTap: () => _shareTo(_targets[i]),
                    ),
                _DirectShareButton(
                  target: const _DirectShareTarget(
                    'مشاركة عامة',
                    Icons.share,
                    '',
                    Colors.grey,
                  ),
                  onTap: _shareGeneral,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DirectShareButton extends StatelessWidget {
  const _DirectShareButton({required this.target, required this.onTap});

  final _DirectShareTarget target;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: target.color.withValues(alpha: 0.15),
              child: Icon(target.icon, color: target.color),
            ),
            const SizedBox(height: 6),
            Text(target.label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
