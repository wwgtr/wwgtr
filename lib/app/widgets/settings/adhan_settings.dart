part of 'settings_screen.dart';

class AdhanSettings extends StatelessWidget {
  const AdhanSettings({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AdhanSettingsPanel(),
        const SizedBox(height: 8),
        SettingsGroup(
          title: 'المواقيت والمدينة',
          children: [
            _ActionRow(
              icon: Icons.access_time,
              title: 'مواقيت الصلاة وتنبيهاتها',
              subtitle: 'اختر مدينتك وطريقة الحساب وتفعيل تنبيهات الصلاة',
              onTap: () => openIslamicHubTab(context, 0),
            ),
          ],
        ),
      ],
    );
  }
}
