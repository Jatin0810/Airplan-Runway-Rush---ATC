import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:indian_atc/car_game/data/car_level_repository.dart';
import 'package:indian_atc/car_game/data/car_models.dart';
import 'package:indian_atc/car_game/data/car_progress_manager.dart';
import 'package:indian_atc/car_game/presentation/car_gameplay_screen.dart';
import 'package:indian_atc/car_game/presentation/car_level_select_screen.dart';
import 'package:indian_atc/car_game/presentation/car_main_menu_screen.dart';
import 'package:indian_atc/car_game/presentation/game_hub_screen.dart';
import 'package:indian_atc/car_game/presentation/game_settings_screen.dart';
import 'package:indian_atc/core/audio/atc_sound_manager.dart';
import 'package:indian_atc/core/constants/app_strings.dart';
import 'package:indian_atc/core/theme/theme_provider.dart';
import 'package:indian_atc/data/repositories/level_repository.dart';
import 'package:indian_atc/presentation/screens/main_menu_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers.global'),
      (MethodCall methodCall) async => 1,
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers'),
      (MethodCall methodCall) async => 1,
    );
    AtcSoundManager().setMuted(true);

    Future<void> loadFontIfPresent(String family, List<String> paths) async {
      final existing = paths.where((p) => File(p).existsSync()).toList();
      if (existing.isEmpty) return;
      final loader = FontLoader(family);
      for (final p in existing) {
        final bytes = await File(p).readAsBytes();
        loader.addFont(Future.value(ByteData.sublistView(bytes)));
      }
      await loader.load();
    }

    final flutterRoot = Platform.environment['FLUTTER_ROOT'] ?? r'D:\Flutter sdk\flutter';
    final materialFonts = '$flutterRoot\\bin\\cache\\artifacts\\material_fonts';
    await loadFontIfPresent('MaterialIcons', ['$materialFonts\\materialicons-regular.otf']);
    await loadFontIfPresent('Roboto', [
      '$materialFonts\\roboto-regular.ttf',
      r'C:\Windows\Fonts\segoeui.ttf',
      r'C:\Windows\Fonts\segoeuib.ttf',
    ]);
  });

  Widget wrapForGolden(Widget screen) {
    final controller = RadarThemeController();
    return RadarThemeScope(
      controller: controller,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(fontFamily: 'Roboto'),
        home: screen,
      ),
    );
  }

  testWidgets('Render visual golden PNGs for Hub, Car Lobby, and Stage Select screens',
      (tester) async {
    tester.view.physicalSize = const Size(400, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    SharedPreferences.setMockInitialValues({});
    await GameProgressManager.init();
    await CarProgressManager.init();
    final carProgress = CarProgressManager();
    carProgress.completeLevel(
      mode: CarGameMode.highwayRush,
      levelNumber: 1,
      maxLevels: 8,
      stars: 3,
      carsHandled: 10,
    );
    carProgress.completeLevel(
      mode: CarGameMode.highwayRush,
      levelNumber: 2,
      maxLevels: 8,
      stars: 2,
      carsHandled: 13,
    );
    carProgress.completeLevel(
      mode: CarGameMode.parkingPuzzle,
      levelNumber: 1,
      maxLevels: 12,
      stars: 3,
      carsHandled: 3,
    );
    carProgress.completeLevel(
      mode: CarGameMode.parkingPuzzle,
      levelNumber: 2,
      maxLevels: 12,
      stars: 3,
      carsHandled: 3,
    );
    carProgress.recordEndlessScore(24);
    await tester.pump(const Duration(milliseconds: 20));

    await tester.pumpWidget(wrapForGolden(const GameHubScreen()));
    await tester.runAsync(() async {
      final element = tester.element(find.byType(GameHubScreen));
      await precacheImage(const AssetImage(AppStrings.appLogoAsset), element);
    });
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(GameHubScreen),
      matchesGoldenFile('goldens/car_ui_game_hub.png'),
    );

    await tester.pumpWidget(wrapForGolden(const CarMainMenuScreen()));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(CarMainMenuScreen),
      matchesGoldenFile('goldens/car_ui_main_menu.png'),
    );

    await tester.pumpWidget(wrapForGolden(const MainMenuScreen()));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MainMenuScreen),
      matchesGoldenFile('goldens/air_ui_main_menu.png'),
    );

    await tester.pumpWidget(wrapForGolden(const CarLevelSelectScreen(initialTab: 0)));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(CarLevelSelectScreen),
      matchesGoldenFile('goldens/car_ui_level_select_highway.png'),
    );

    await tester.pumpWidget(wrapForGolden(const CarLevelSelectScreen(initialTab: 1)));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(CarLevelSelectScreen),
      matchesGoldenFile('goldens/car_ui_level_select_puzzle.png'),
    );

    await tester.pumpWidget(wrapForGolden(const GameSettingsScreen()));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(GameSettingsScreen),
      matchesGoldenFile('goldens/car_ui_settings.png'),
    );

    await tester.pumpWidget(
      wrapForGolden(
        CarGameplayScreen(levelData: CarLevelRepository.getPuzzleLevel(1)),
      ),
    );
    await tester.pump();
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 80)));
    await tester.pump();
    await expectLater(
      find.byType(CarGameplayScreen),
      matchesGoldenFile('goldens/car_ui_gameplay_hud.png'),
    );
  });
}
