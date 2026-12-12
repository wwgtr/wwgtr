import 'dart:async';

import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/foundation.dart' show kDebugMode, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:my_quran/app/font_size_controller.dart';
import 'package:my_quran/app/models.dart';
import 'package:my_quran/app/pages/dashboard_page.dart';
import 'package:my_quran/app/pages/security_block_page.dart';
import 'package:my_quran/app/services/adhan_scheduler.dart';
import 'package:my_quran/app/services/data_migration_service.dart';
import 'package:my_quran/app/services/notification_service.dart';
import 'package:my_quran/app/services/reading_position_service.dart';
import 'package:my_quran/app/services/search_service.dart';
import 'package:my_quran/app/services/security_service.dart';
import 'package:my_quran/app/services/settings_service.dart';
import 'package:my_quran/app/services/user_font_service.dart';
import 'package:my_quran/app/settings_controller.dart';
import 'package:my_quran/app/theme.dart';
import 'package:my_quran/app/utils.dart';
import 'package:my_quran/quran/quran.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Refuse to run a tampered or instrumented release build (repackaged /
  // re-signed APK, Frida, or an attached debugger). Debug builds are exempt so
  // development and tests keep working.
  if (!kDebugMode && SecurityService.isSupported) {
    final report = await const SecurityService().report();
    if (report.hasCriticalThreat) {
      runApp(SecurityBlockApp(report: report));
      return;
    }
  }

  // Initialize search index in background
  unawaited(NotificationService().init());
  unawaited(NotificationService().scheduleHijriEvents());
  unawaited(AdhanScheduler().start());

  final settingsController = SettingsController(
    settingsService: SettingsService(),
  );
  await settingsController.init();

  unawaited(SearchService.init(settingsController.fontFamily.name));

  await Quran.instance.initialize(fontFamily: settingsController.fontFamily);
  await FontSizeController().initialize();
  // Only the font used by the interface is registered at startup; the rest are
  // loaded lazily when they are shown or selected.
  await UserFontService().restoreActive(settingsController.appFontFamily);

  SearchService.plainVerseProvider = Quran.instance.getVerseInPlainText;

  final lastPosition = await ReadingPositionService.loadPosition();
  debugPrint('📱 Last Position: $lastPosition');

  // FORCE TRANSPARENT STATUS BAR
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  // Edge-to-Edge mode for Android 10+ (Removes bottom black bar)
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  await DataMigrationService.migrateBookmarkNotesToNotes();

  if (kIsWeb) {
    // Needed to show verse menu dialog correctly on Web right-clicking.
    await BrowserContextMenu.disableContextMenu();
  }

  // Warm up the liquid-glass shaders so the first glass surface on screen
  // doesn't paint a frame or two of FakeGlass while they compile.
  await LiquidGlass.precache();

  runApp(MyApp(lastPosition, settingsController));
}

class MyApp extends StatelessWidget {
  const MyApp(this.lastPosition, this.settingsController, {super.key});
  final ReadingPosition? lastPosition;
  final SettingsController settingsController;

  @override
  Widget build(BuildContext context) {
    return DynamicColorBuilder(
      builder: (lightDynamic, darkDynamic) {
        settingsController.setDynamicColorSupport(
          supported: lightDynamic != null,
          lightScheme: lightDynamic,
          darkScheme: darkDynamic,
        );

        return ListenableBuilder(
          listenable: settingsController,
          builder: (context, child) {
            var appTheme = settingsController.appTheme;
            if (appTheme == AppTheme.dynamic &&
                !settingsController.supportsDynamicColor) {
              appTheme = AppTheme.myQuran;
            }

            final themes = buildThemes(
              appTheme,
              themeMode: settingsController.themeMode,
              deviceLightScheme: lightDynamic,
              deviceDarkScheme: darkDynamic,
              fontFamily: settingsController.appFontFamily,
            );

            return MaterialApp(
              title: 'My Quran',
              debugShowCheckedModeBanner: false,
              locale: const Locale('ar'),
              supportedLocales: const [Locale('ar')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              theme: themes.theme,
              darkTheme: themes.darkTheme,
              themeMode: settingsController.themeMode,
              builder: (context, child) => Directionality(
                textDirection: TextDirection.rtl,
                child: Theme(
                  data: Theme.of(context).copyWith(
                    textTheme: context.textTheme.apply(
                      bodyColor: context.colorScheme.onSurface,
                      displayColor: context.colorScheme.onSurface,
                    ),
                  ),
                  // One shared glass layer for the whole app: every
                  // GlassSurface/GlassCard/GlassAppBar below samples this
                  // single backdrop instead of each paying for its own.
                  child: LiquidGlassLayer(
                    settings: LiquidGlassSettings.ios27Regular(
                      brightness: Theme.of(context).brightness,
                    ),
                    child: child!,
                  ),
                ),
              ),
              home: DashboardPage(
                lastPosition: lastPosition,
                settingsController: settingsController,
              ),
            );
          },
        );
      },
    );
  }
}
