import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:indian_atc/core/audio/atc_sound_manager.dart';
import 'package:indian_atc/core/theme/radar_theme.dart';
import 'package:indian_atc/core/theme/theme_provider.dart';
import 'package:indian_atc/data/models/level_data.dart';
import 'package:indian_atc/data/repositories/airport_repository.dart';
import 'package:indian_atc/data/repositories/level_repository.dart';
import 'package:indian_atc/presentation/screens/atc_gameplay_screen.dart';
import 'package:indian_atc/presentation/screens/main_menu_screen.dart';
import 'package:indian_atc/presentation/widgets/atc_pause_dialog.dart';
import 'package:indian_atc/presentation/widgets/how_to_play_dialog.dart';
import 'package:indian_atc/presentation/widgets/radar_theme_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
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
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('flutter_tts'),
      (MethodCall methodCall) async => 1,
    );
  });

  group('Production Readiness Verification', () {
    test('GameProgressManager persists and hydrates via SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({
        'indian_atc_progress_v1': jsonEncode({
          'highestUnlockedLevel': 7,
          'classicHighScore': 42,
          'classicMaxLandings': 42,
          'totalPlanesLanded': 120,
          'totalGamesPlayed': 9,
          'levelStars': {'1': 3, '2': 2},
        }),
      });

      await GameProgressManager.init();
      final progress = GameProgressManager();
      expect(progress.highestUnlockedLevel, 7);
      expect(progress.classicHighScore, 42);
      expect(progress.getStarsForLevel(1), 3);
      expect(progress.getStarsForLevel(2), 2);
      expect(progress.isLevelUnlocked(7), isTrue);
      expect(progress.isLevelUnlocked(8), isFalse);

      progress.completeLevel(7, 3, 35);
      progress.recordClassicScore(55, 55);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      final prefs = await SharedPreferences.getInstance();
      final savedJson = prefs.getString('indian_atc_progress_v1');
      expect(savedJson, isNotNull);
      final decoded = jsonDecode(savedJson!) as Map<String, dynamic>;
      expect(decoded['highestUnlockedLevel'], 8);
      expect(decoded['classicHighScore'], 55);
      expect((decoded['levelStars'] as Map)['7'], 3);
    });

    test('RadarThemeController and AtcSoundManager persist user preferences', () async {
      SharedPreferences.setMockInitialValues({
        'indian_atc_theme_index_v1': 2, // PhosphorGreenRadarTheme
        'indian_atc_muted_v1': true,
        'indian_atc_hindi_voice_v1': true,
      });

      final controller = RadarThemeController();
      await controller.loadSavedTheme();
      expect(controller.theme, isA<PhosphorGreenRadarTheme>());

      final sound = AtcSoundManager();
      await sound.loadSavedPreferences();
      expect(sound.isMuted, isTrue);
      expect(sound.isHindiVoice, isTrue);

      sound.toggleLanguage();
      controller.setTheme(const TacticalNightRadarTheme());
      await Future<void>.delayed(const Duration(milliseconds: 20));

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('indian_atc_theme_index_v1'), 1);
      expect(prefs.getBool('indian_atc_hindi_voice_v1'), isFalse);

      // Re-mute for clean quiet test suite teardown
      sound.setMuted(true);
    });

    testWidgets('MainMenu, Settings Voice/Privacy, and HowToPlay render cleanly without agency claim',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      SharedPreferences.setMockInitialValues({});
      await GameProgressManager.init();
      AtcSoundManager().setMuted(true);
      final controller = RadarThemeController();

      await tester.pumpWidget(
        RadarThemeScope(
          controller: controller,
          child: const MaterialApp(home: MainMenuScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Preserves clean Figma SELECT GAME MODE header & cards without government authority claim
      expect(find.text('SELECT GAME MODE'), findsOneWidget);
      expect(find.text('Choose your challenge.'), findsOneWidget);
      expect(find.text('CLASSIC MODE'), findsOneWidget);
      expect(find.text('LEVEL CHALLENGE'), findsOneWidget);
      expect(find.text('AIRPORT SELECT'), findsOneWidget);
      expect(find.textContaining('AIRPORTS AUTHORITY OF INDIA'), findsNothing);

      // Open How To Play & Privacy dialog
      await tester.tap(find.byIcon(Icons.help_outline_rounded));
      await tester.pumpAndSettle();
      expect(find.byType(HowToPlayDialog), findsOneWidget);
      expect(find.text('HOW TO PLAY & PRIVACY'), findsOneWidget);
      await tester.tap(find.text('GOT IT'));
      await tester.pumpAndSettle();

      // Open Settings modal sheet and test Hindi/English voice toggle + Rules button
      await tester.tap(find.byIcon(Icons.palette_outlined));
      await tester.pumpAndSettle();
      expect(find.byType(RadarThemeDialog), findsOneWidget);
      expect(find.text('Voice: EN-IN'), findsOneWidget);
      expect(find.text('Rules & Privacy'), findsOneWidget);

      await tester.tap(find.text('Voice: EN-IN'));
      await tester.pumpAndSettle();
      expect(find.text('Voice: HI-IN'), findsOneWidget);

      await tester.tap(find.text('Rules & Privacy'));
      await tester.pumpAndSettle();
      expect(find.byType(HowToPlayDialog), findsOneWidget);
    });

    testWidgets('AtcGameplayScreen PopScope pauses instead of abruptly quitting active flight',
        (tester) async {
      tester.view.physicalSize = const Size(400, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      SharedPreferences.setMockInitialValues({});
      AtcSoundManager().setMuted(true);
      final controller = RadarThemeController();
      final airport = AirportRepository.stages.first;

      await tester.pumpWidget(
        RadarThemeScope(
          controller: controller,
          child: MaterialApp(
            home: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    ctx,
                    MaterialPageRoute(
                      builder: (_) => AtcGameplayScreen(
                        airport: airport,
                        gameMode: GameMode.classic,
                      ),
                    ),
                  );
                },
                child: const Text('LAUNCH'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('LAUNCH'));
      await tester.pump();
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 120)));
      await tester.pump();

      expect(find.byType(AtcGameplayScreen), findsOneWidget);

      // System back press should pause & open AtcPauseDialog instead of popping screen
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(AtcGameplayScreen), findsOneWidget);
      expect(find.byType(AtcPauseDialog), findsOneWidget);

      // Drain 3-second broadcast dismiss timer before teardown
      await tester.pump(const Duration(seconds: 4));
    });
  });
}

