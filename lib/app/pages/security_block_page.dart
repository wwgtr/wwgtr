import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:my_quran/app/services/security_service.dart';
import 'package:my_quran/app/widgets/liquid_glass/liquid_glass.dart';

/// Shown instead of the app when a critical tamper signal is detected.
///
/// It explains why the build was blocked and lets the user close the app.
class SecurityBlockApp extends StatelessWidget {
  const SecurityBlockApp({required this.report, super.key});

  final SecurityReport report;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'قُرآني',
      debugShowCheckedModeBanner: false,
      home: SecurityBlockPage(report: report),
    );
  }
}

class SecurityBlockPage extends StatelessWidget {
  const SecurityBlockPage({required this.report, super.key});

  final SecurityReport report;

  @override
  Widget build(BuildContext context) {
    final reasons = _reasons(report);

    return Scaffold(
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.gpp_maybe_outlined, size: 72),
                  const SizedBox(height: 16),
                  const Text(
                    'تعذّر تشغيل التطبيق',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'تم رصد تعديل غير مصرّح به على نسخة التطبيق أو محاولة '
                    'فحص/هندسة عكسية، لذلك تم إيقاف التشغيل لحماية التطبيق '
                    'وبياناتك. يُرجى تثبيت النسخة الأصلية من مصدرها الرسمي.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 15, height: 1.6),
                  ),
                  if (reasons.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    GlassCard(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final reason in reasons)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 2,
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.circle, size: 8),
                                    const SizedBox(width: 8),
                                    Expanded(child: Text(reason)),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: _close,
                    icon: const Icon(Icons.exit_to_app),
                    label: const Text('إغلاق التطبيق'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static List<String> _reasons(SecurityReport report) => [
    if (!report.signatureValid)
      'توقيع التطبيق (التوقيع الرقمي) غير مطابق للنسخة الأصلية.',
    if (report.frida) 'تم رصد أداة فحص/تعديل ذاكرة (Frida).',
    if (report.debugger) 'تم رصد مصحّح أخطاء (Debugger) متصل بالتطبيق.',
    if (report.rooted) 'الجهاز مروّت (Root).',
    if (report.emulator) 'التطبيق يعمل على محاكي.',
  ];

  void _close() {
    SystemNavigator.pop();
    exit(0);
  }
}
