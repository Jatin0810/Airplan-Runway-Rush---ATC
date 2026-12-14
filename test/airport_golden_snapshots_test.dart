import 'dart:io';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:indian_atc/core/audio/atc_sound_manager.dart';
import 'package:indian_atc/core/theme/radar_theme.dart';
import 'package:indian_atc/core/theme/theme_provider.dart';
import 'package:indian_atc/data/models/airport.dart';
import 'package:indian_atc/data/models/level_data.dart';
import 'package:indian_atc/data/repositories/airport_repository.dart';
import 'package:indian_atc/data/repositories/classic_airport_generator.dart';
import 'package:indian_atc/data/repositories/level_repository.dart';
import 'package:indian_atc/game/components/airport_component.dart';
import 'package:indian_atc/presentation/widgets/atc_tactical_bar.dart';

class _StaticAirportPreviewGame extends FlameGame {
  final AirportData airport;
  final RadarTheme theme;
  final Set<String> reversedIds;
  final Set<String> closedIds;

  _StaticAirportPreviewGame({
    required this.airport,
    required this.theme,
    this.reversedIds = const {},
    this.closedIds = const {},
  });

  @override
  Color backgroundColor() => theme.airspaceBackground;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    await add(
      AirportComponent(
        airport: airport,
        theme: theme,
        position: size / 2,
        viewportSize: size,
        getReversedRunways: () => reversedIds,
        getClosedRunways: () => closedIds,
      ),
    );
  }
}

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
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('flutter_tts'),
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
    await loadFontIfPresent('MaterialIcons', [
      '$materialFonts\\materialicons-regular.otf',
    ]);
    await loadFontIfPresent('Roboto', [
      '$materialFonts\\roboto-regular.ttf',
      '$materialFonts\\roboto-medium.ttf',
      '$materialFonts\\roboto-bold.ttf',
    ]);
    await loadFontIfPresent('monospace', [
      r'C:\Windows\Fonts\consola.ttf',
      r'C:\Windows\Fonts\consolab.ttf',
      '$materialFonts\\roboto-regular.ttf',
    ]);
  });

  /// Renders a deterministic paused viewport matching the real gameplay screen
  /// (`AtcTacticalBar`, `GameWidget` satellite + vector runways/helipads/storms,
  /// and bottom speed/pause controls) and compares/updates [goldenPath].
  Future<void> expectAirportGolden({
    required WidgetTester tester,
    required AirportData airport,
    required GameMode gameMode,
    LevelData? levelData,
    bool isStageChallenge = false,
    Set<String> reversedIds = const {},
    Set<String> closedIds = const {},
    required String goldenPath,
  }) async {
    tester.view.physicalSize = const Size(400, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = RadarThemeController();
    final effectiveTheme =
        (gameMode == GameMode.level && (levelData?.isNightOps ?? false))
            ? const TacticalNightRadarTheme()
            : controller.theme;

    final game = _StaticAirportPreviewGame(
      airport: airport,
      theme: effectiveTheme,
      reversedIds: reversedIds,
      closedIds: closedIds,
    );

    final targetLandings = levelData?.targetLandings ?? airport.targetLandings;
    final key = GlobalKey();

    await tester.pumpWidget(
      RadarThemeScope(
        controller: controller,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          home: RepaintBoundary(
            key: key,
            child: Scaffold(
              backgroundColor: effectiveTheme.airspaceBackground,
              body: Stack(
                children: [
                  Positioned.fill(
                    child: GameWidget(game: game),
                  ),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: AtcTacticalBar(
                      airport: airport,
                      theme: effectiveTheme,
                      gameMode: gameMode,
                      isStageChallenge: isStageChallenge,
                      levelNumber: levelData?.levelNumber,
                      targetLandings: targetLandings,
                      currentLandings: 0,
                      currentScore: 0,
                      showWind: gameMode == GameMode.level &&
                          (levelData?.hasWindShift ?? false),
                      isWindReversed: reversedIds.isNotEmpty,
                      onThemePressed: () {},
                    ),
                  ),
                  Positioned(
                    bottom: 24,
                    left: 20,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.5),
                          width: 1.5,
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.fast_forward_rounded, size: 18, color: Colors.white),
                          SizedBox(width: 4),
                          Text(
                            'x1',
                            style: TextStyle(
                              color: Colors.white,
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 24,
                    right: 20,
                    child: Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.72),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.5),
                          width: 1.5,
                        ),
                      ),
                      child: const Icon(
                        Icons.pause_rounded,
                        size: 24,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    // Pump so GameWidget attaches and kicks off async onLoad() & AirportComponent
    // asset decode (mumbai_satellite.webp), then advance Flame frames so all
    // pending child components mount and paint before pausing for determinism.
    await tester.pump();
    for (int i = 0; i < 8; i++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 40));
      });
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(game.isLoaded, isTrue, reason: 'Game failed to finish onLoad()');
    expect(game.children, isNotEmpty, reason: 'AirportComponent failed to mount');

    game.pauseEngine();
    await tester.pump();

    await expectLater(
      find.byKey(key),
      matchesGoldenFile(goldenPath),
    );

    // Clean unmount
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  }

  group('Classic Mode Procedural Airport Golden PNGs (Templates 1-10)', () {
    final classicFileSlugs = <ClassicAirportTemplate, String>{
      ClassicAirportTemplate.twoHorizontal: 'classic_01_two_horizontal',
      ClassicAirportTemplate.twoVertical: 'classic_02_two_vertical',
      ClassicAirportTemplate.twoDiagonal: 'classic_03_two_diagonal',
      ClassicAirportTemplate.parallelDiagonal: 'classic_04_parallel_diagonal',
      ClassicAirportTemplate.crossRunways: 'classic_05_cross_runways',
      ClassicAirportTemplate.threeMixedAngles: 'classic_06_three_mixed_angles',
      ClassicAirportTemplate.triangleLayout: 'classic_07_triangle_layout',
      ClassicAirportTemplate.threeIntersecting: 'classic_08_three_intersecting',
      ClassicAirportTemplate.fourAroundAirport: 'classic_09_four_around_airport',
      ClassicAirportTemplate.randomMixed: 'classic_10_random_mixed',
    };

    for (final template in ClassicAirportTemplate.values) {
      final slug = classicFileSlugs[template]!;
      testWidgets('Golden PNG - ${template.title} (${template.difficulty})', (tester) async {
        final seed = 4821 + template.index * 137;
        final airport = ClassicAirportGenerator.generate(
          seed: seed,
          forceTemplate: template,
        );
        await expectAirportGolden(
          tester: tester,
          airport: airport,
          gameMode: GameMode.classic,
          goldenPath: 'goldens/$slug.png',
        );
      });
    }
  });

  group('Level Mode & All Airport Stage Runway Golden PNGs', () {
    final stageConfigs = <(String code, String slug, int levelNum)>[
      ('VASU', 'stage_01_vasu_surat', 1),
      ('VAAH', 'stage_02_vaah_ahmedabad', 15),
      ('VABB', 'stage_03_vabb_mumbai', 25),
      ('VAPO', 'stage_04_vapo_pune', 35),
      ('VOBL', 'stage_05_vobl_bengaluru', 45),
      ('VIDP', 'stage_06_vidp_delhi', 55),
    ];

    for (final (code, slug, levelNum) in stageConfigs) {
      testWidgets('Golden PNG - Stage Airport $code (Level $levelNum)', (tester) async {
        final airport = AirportRepository.getAirportByCode(code);
        final levelData = LevelRepository.getLevel(levelNum);
        final reversedIds = levelData.hasWindShift
            ? {airport.runways.firstWhere((r) => !r.isTakeoffOnly).id}
            : const <String>{};
        await expectAirportGolden(
          tester: tester,
          airport: airport,
          gameMode: GameMode.level,
          levelData: levelData,
          reversedIds: reversedIds,
          goldenPath: 'goldens/$slug.png',
        );
      });
    }

    testWidgets('Golden PNG - Level 65 Chapter 7 Night Operations (VABB)', (tester) async {
      final airport = AirportRepository.getAirportByCode('VABB');
      final levelData = LevelRepository.getLevel(65);
      await expectAirportGolden(
        tester: tester,
        airport: airport,
        gameMode: GameMode.level,
        levelData: levelData,
        goldenPath: 'goldens/level_065_ch7_night_vabb.png',
      );
    });

    testWidgets('Golden PNG - Level 85 Chapter 9 Runway Closure (VIDP)', (tester) async {
      final airport = AirportRepository.getAirportByCode('VIDP');
      final levelData = LevelRepository.getLevel(85);
      await expectAirportGolden(
        tester: tester,
        airport: airport,
        gameMode: GameMode.level,
        levelData: levelData,
        closedIds: {airport.runways.first.id},
        goldenPath: 'goldens/level_085_ch9_closure_vidp.png',
      );
    });

    testWidgets('Golden PNG - Level 100 Chapter 10 Airport Master (VIDP)', (tester) async {
      final airport = AirportRepository.getAirportByCode('VIDP');
      final levelData = LevelRepository.getLevel(100);
      await expectAirportGolden(
        tester: tester,
        airport: airport,
        gameMode: GameMode.level,
        levelData: levelData,
        goldenPath: 'goldens/level_100_ch10_master_vidp.png',
      );
    });
  });
}
