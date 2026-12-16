import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'car_game/data/car_progress_manager.dart';
import 'car_game/presentation/car_game_ui_kit.dart';
import 'core/audio/atc_sound_manager.dart';
import 'core/constants/app_strings.dart';
import 'core/theme/theme_provider.dart';
import 'data/repositories/level_repository.dart';
import 'presentation/screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await GameProgressManager.init();
  await CarProgressManager.init();
  await AtcSoundManager().loadSavedPreferences();
  final themeController = RadarThemeController();
  await themeController.loadSavedTheme();

  // Lock portrait orientation on handheld mobile devices while preserving edge-to-edge UI
  if (!kIsWeb) {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
    ]);

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );
  }

  runApp(IndianAtcApp(themeController: themeController));
}

class IndianAtcApp extends StatefulWidget {
  final RadarThemeController? themeController;

  const IndianAtcApp({super.key, this.themeController});

  @override
  State<IndianAtcApp> createState() => _IndianAtcAppState();
}

class _IndianAtcAppState extends State<IndianAtcApp> {
  late final RadarThemeController _themeController;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.themeController == null;
    _themeController = widget.themeController ?? RadarThemeController();
  }

  @override
  void dispose() {
    if (_ownsController) {
      _themeController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RadarThemeScope(
      controller: _themeController,
      child: Builder(
        builder: (context) {
          return MaterialApp(
            title: AppStrings.appName,
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              brightness: Brightness.dark,
              primaryColor: ArcadePalette.primaryBackground,
              scaffoldBackgroundColor: ArcadePalette.primaryBackground,
              useMaterial3: true,
              fontFamily: 'monospace',
            ),
            // Full screen on Android devices/tablets; clean centered viewport on desktop web
            builder: (context, child) {
              if (!kIsWeb) {
                return child ?? const SizedBox.shrink();
              }
              return Container(
                color: const Color(0xFF030712),
                alignment: Alignment.center,
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: child,
                ),
              );
            },
            home: const SplashScreen(),
          );
        },
      ),
    );
  }
}
