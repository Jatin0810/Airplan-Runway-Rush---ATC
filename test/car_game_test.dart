import 'dart:io';
import 'dart:math';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:indian_atc/car_game/data/car_level_repository.dart';
import 'package:indian_atc/car_game/data/car_models.dart';
import 'package:indian_atc/car_game/data/car_progress_manager.dart';
import 'package:indian_atc/car_game/game/car_traffic_game.dart';
import 'package:indian_atc/car_game/game/components/car_road_component.dart';
import 'package:indian_atc/car_game/game/components/car_route_component.dart';
import 'package:indian_atc/car_game/game/components/car_vehicle_component.dart';
import 'package:indian_atc/car_game/presentation/car_gameplay_screen.dart';
import 'package:indian_atc/car_game/presentation/car_level_select_screen.dart';
import 'package:indian_atc/car_game/presentation/car_main_menu_screen.dart';
import 'package:indian_atc/car_game/presentation/game_hub_screen.dart';
import 'package:indian_atc/car_game/presentation/game_settings_screen.dart';
import 'package:indian_atc/core/audio/atc_sound_manager.dart';
import 'package:indian_atc/core/theme/theme_provider.dart';
import 'package:indian_atc/data/repositories/level_repository.dart';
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
    await loadFontIfPresent('MaterialIcons', ['$materialFonts\\materialicons-regular.otf']);
    await loadFontIfPresent('monospace', [
      r'C:\Windows\Fonts\consola.ttf',
      r'C:\Windows\Fonts\consolab.ttf',
      '$materialFonts\\roboto-regular.ttf',
    ]);
  });

  group('Car Highway & Parking Game (Isolated Module)', () {
    test('CarProgressManager stays completely separate from Airplane GameProgressManager',
        () async {
      SharedPreferences.setMockInitialValues({});
      await GameProgressManager.init();
      await CarProgressManager.init();

      final air = GameProgressManager();
      final car = CarProgressManager();

      final initialAirLvl = air.highestUnlockedLevel;
      car.completeLevel(
        mode: CarGameMode.highwayRush,
        levelNumber: 1,
        maxLevels: 8,
        stars: 3,
        carsHandled: 3,
      );
      car.completeLevel(
        mode: CarGameMode.parkingPuzzle,
        levelNumber: 1,
        maxLevels: 10,
        stars: 2,
        carsHandled: 2,
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(car.unlockedHighwayLevel, 2);
      expect(car.unlockedPuzzleLevel, 2);
      expect(car.getStars(CarGameMode.highwayRush, 1), 3);
      expect(air.highestUnlockedLevel, initialAirLvl);
    });

    testWidgets('GameHub -> CarMainMenu -> CarLevelSelect -> CarGameplay renders cleanly at 360x780',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      SharedPreferences.setMockInitialValues({});
      await GameProgressManager.init();
      await CarProgressManager.init();

      final controller = RadarThemeController();
      final errors = <String>[];
      final prevOnError = FlutterError.onError;
      FlutterError.onError = (details) => errors.add(details.exceptionAsString());

      try {
        await tester.pumpWidget(
          RadarThemeScope(
            controller: controller,
            child: const MaterialApp(home: GameHubScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('AIRPLANE\nGAME'), findsOneWidget);
        expect(find.text('CAR PARKING\nGAME'), findsOneWidget);

        // Open Cartoon Settings from bottom dock, verify switches & restore muted state before back nav
        await tester.tap(find.text('SETTINGS'));
        await tester.pumpAndSettle();
        expect(find.byType(GameSettingsScreen), findsOneWidget);
        expect(find.text('SOUND FX'), findsOneWidget);
        await tester.tap(find.text('SOUND FX'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('SOUND FX'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('<'));
        await tester.pumpAndSettle();
        expect(find.byType(GameHubScreen), findsOneWidget);

        await tester.tap(find.text('CAR PARKING\nGAME'));
        await tester.pumpAndSettle();
        expect(find.byType(CarMainMenuScreen), findsOneWidget);
        expect(find.text('SELECT GAME MODE'), findsOneWidget);
        expect(find.text('HIGHWAY RUSH'), findsOneWidget);
        expect(find.text('PARKING PUZZLE'), findsOneWidget);
        expect(find.text('ENDLESS HIGHWAY'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.map_rounded));
        await tester.pumpAndSettle();
        expect(find.byType(CarLevelSelectScreen), findsOneWidget);
        expect(find.text('Highway 1: First Crossing'), findsOneWidget);

        await tester.tap(find.textContaining('PARKING PUZZLE'));
        await tester.pumpAndSettle();
        expect(find.text('Level 1: Swapped Detour'), findsOneWidget);

        await tester.tap(find.text('Level 1: Swapped Detour'));
        await tester.pump();
        await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 80)));
        await tester.pump();
        expect(find.byType(CarGameplayScreen), findsOneWidget);
        expect(find.text('START'), findsOneWidget);
        expect(errors, isEmpty, reason: 'Car UI overflowed: $errors');

        await tester.pump(const Duration(seconds: 4));
      } finally {
        FlutterError.onError = prevOnError;
      }
    });

    testWidgets('Parking Puzzle waits for START, enforces non-crossing & barriers, then parks all cars',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await CarProgressManager.init();

      bool won = false;
      String? lastStatus;
      final level3 = CarLevelRepository.getPuzzleLevel(3); // Swap bays with center barrier, crossing forbidden
      final game = CarTrafficGame(
        levelData: level3,
        onStatsChanged: (_, _, _) {},
        onStatusMessage: (m) => lastStatus = m,
        onPuzzleReadinessChanged: (_) {},
        onGameOver: (_) {},
        onLevelCompleted: (_, _) => won = true,
      );

      tester.view.physicalSize = const Size(400, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: SizedBox(
            width: 400,
            height: 760,
            child: GameWidget(game: game),
          ),
        ),
      );

      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 60)));
      await tester.pump();

      final redCar = game.cars.firstWhere((c) => c.colorType == CarColorType.red);
      final blueCar = game.cars.firstWhere((c) => c.colorType == CarColorType.blue);
      final redSlot = game.layout.parkingSlots.firstWhere((s) => s.id == 'P1');
      final blueSlot = game.layout.parkingSlots.firstWhere((s) => s.id == 'P2');
      final initialRedPos = redCar.position;

      // Cars stay stationary until START is tapped
      game.update(1.5);
      expect(redCar.position, initialRedPos);
      expect(redCar.state, CarState.waitingStart);

      // Drawing through center barrier must be rejected
      final barrierCenter = game.layout.barriers.first.rect.center;
      game.handlePanDown(redCar.position);
      game.handlePanUpdate(barrierCenter);
      game.handlePanUpdate(redSlot.center);
      game.handlePanEnd();
      expect(redCar.isRouteLocked, isFalse);
      expect(lastStatus, contains('barrier'));

      // Draw valid outer-corridor route for Red car (left & above P2 into P1)
      game.handlePanDown(redCar.position);
      game.handlePanUpdate(Offset(46, redCar.position.dy));
      game.handlePanUpdate(const Offset(46, 134));
      game.handlePanUpdate(Offset(redSlot.center.dx, 134));
      game.handlePanUpdate(redSlot.center);
      game.handlePanEnd();
      expect(redCar.isRouteLocked, isTrue, reason: 'Red rejected: $lastStatus');

      // Crossing Red's horizontal top leg must be rejected when allowRouteCrossing is false
      game.handlePanDown(blueCar.position);
      game.handlePanUpdate(const Offset(200, 120)); // Crosses Red at y=134
      game.handlePanUpdate(blueSlot.center);
      game.handlePanEnd();
      expect(blueCar.isRouteLocked, isFalse);
      expect(lastStatus, contains('cross'));

      // Draw valid inner route for Blue car under barrier top -> P2 without crossing Red
      game.handlePanDown(blueCar.position);
      game.handlePanUpdate(Offset(blueCar.position.dx, game.layout.barriers.first.rect.top - 42));
      game.handlePanUpdate(Offset(blueSlot.center.dx, game.layout.barriers.first.rect.top - 42));
      game.handlePanUpdate(blueSlot.center);
      game.handlePanEnd();
      expect(blueCar.isRouteLocked, isTrue, reason: 'Blue rejected: $lastStatus');
      expect(game.areAllPuzzleRoutesAssigned, isTrue);

      // Press START -> cars drive simultaneously and complete puzzle
      game.startPuzzleSimulation();
      expect(game.isPuzzleStarted, isTrue);

      for (int i = 0; i < 400; i++) {
        game.update(0.03);
        if (won) break;
      }

      expect(won, isTrue);
      expect(redCar.state, CarState.parked);
      expect(blueCar.state, CarState.parked);
    });

    testWidgets('Highway Mode: Sketch layout P1/P2/P3 + ongoing lanes, 10s stop timer & collision marker',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await CarProgressManager.init();

      String? crashReason;
      final hwy1 = CarLevelRepository.getHighwayLevel(1); // Exact sketch layout
      final game = CarTrafficGame(
        levelData: hwy1,
        onStatsChanged: (_, _, _) {},
        onStatusMessage: (_) {},
        onPuzzleReadinessChanged: (_) {},
        onGameOver: (r) => crashReason = r,
        onLevelCompleted: (_, _) {},
      );

      tester.view.physicalSize = const Size(400, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: SizedBox(
            width: 400,
            height: 760,
            child: GameWidget(game: game),
          ),
        ),
      );
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 60)));
      await tester.pump();

      // Verify exact sketch elements: 3 slots (P1 Red, P2 Blue, P3 Black), Exit, Ongoing lanes
      expect(game.layout.parkingSlots.map((s) => s.id), containsAll(['P1', 'P2', 'P3']));
      expect(game.layout.exitZones, isNotEmpty);
      expect(game.layout.highwayLanes.length, 2);

      final playerCar = game.cars.firstWhere((c) => !c.isNeutralTraffic);
      // Drive player car from entry up to the white stop line
      for (int i = 0; i < 120; i++) {
        game.update(0.03);
        if (playerCar.state == CarState.atStopPoint) break;
      }
      expect(playerCar.state, CarState.atStopPoint);
      expect(playerCar.stopWaitRemaining, closeTo(10.0, 0.2));

      // Wait full 10 seconds without drawing -> car must auto-launch forward!
      for (int i = 0; i < 400; i++) {
        game.update(0.03);
        if (playerCar.state == CarState.autoLaunching ||
            game.isCrashPending ||
            game.isGameOver) {
          break;
        }
      }
      expect(
        playerCar.state == CarState.autoLaunching ||
            playerCar.state == CarState.crashed ||
            game.isCrashPending ||
            game.isGameOver,
        isTrue,
      );

      // Step through remaining crash timer to verify collision highlight & gameOver callback
      for (int i = 0; i < 200; i++) {
        game.update(0.04);
        if (game.isGameOver) break;
      }
      expect(game.isGameOver, isTrue);
      expect(game.collisionWorldPos, isNotNull);
      expect(crashReason, isNotNull);
    });

    testWidgets('Highway Mode: Successful park in matching bay & cross-to-exit across empty gap',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await CarProgressManager.init();

      final hwySketch = CarLevelRepository.getHighwayLevel(1);
      final game = CarTrafficGame(
        levelData: hwySketch,
        onStatsChanged: (_, _, _) {},
        onStatusMessage: (_) {},
        onPuzzleReadinessChanged: (_) {},
        onGameOver: (_) {},
        onLevelCompleted: (_, _) {},
      );

      tester.view.physicalSize = const Size(400, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: SizedBox(
            width: 400,
            height: 760,
            child: GameWidget(game: game),
          ),
        ),
      );
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 60)));
      await tester.pump();

      // Move neutral highway cars far off center so center crossing gap is safely clear
      for (final c in game.cars.where((c) => c.isNeutralTraffic)) {
        c.position = const Offset(-500, -500);
      }

      final car = game.cars.firstWhere((c) => !c.isNeutralTraffic);
      for (int i = 0; i < 120; i++) {
        game.update(0.03);
        if (car.state == CarState.atStopPoint) break;
      }
      expect(car.state, CarState.atStopPoint);

      final Offset targetDest;
      if (car.objective == CarObjective.crossToExit) {
        targetDest = game.layout.exitZones.first.center;
      } else {
        targetDest = game.layout.parkingSlots
            .firstWhere((s) => s.colorType == car.colorType)
            .center;
      }

      game.handlePanDown(car.position);
      game.handlePanUpdate(Offset(200, car.position.dy));
      game.handlePanUpdate(Offset(200, targetDest.dy));
      game.handlePanUpdate(targetDest);
      game.handlePanEnd();

      expect(car.isRouteLocked, isTrue);
      expect(car.state, CarState.followingRoute);

      for (int i = 0; i < 260; i++) {
        for (final n in game.cars.where((c) => c.isNeutralTraffic)) {
          n.position = const Offset(-500, -500);
        }
        game.update(0.03);
        if (game.carsHandled >= 1) break;
      }

      expect(game.carsHandled, greaterThanOrEqualTo(1));
      expect(game.score, greaterThanOrEqualTo(1));
      expect(game.isGameOver, isFalse);
    });

    testWidgets('Car Game Golden PNGs - Highway Sketch & Parking Puzzle preview',
        (tester) async {
      Future<void> snapCarLevel(CarLevelData level, String path, {bool isHighway = false}) async {
        tester.view.physicalSize = const Size(400, 760);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final layout = level.buildLayout(const Size(400, 760));
        final cars = <CarModel>[];
        if (isHighway) {
          final ep = layout.entryPoints.first;
          final redSlot = layout.parkingSlots.first;
          final isClassicSketch =
              layout.highwayLanes[0].id == 'LANE-S' && layout.highwayLanes.length == 2;
          final s1 = isClassicSketch
              ? (position: Offset(layout.highwayLanes[1].x, 180.0), heading: -pi / 2)
              : layout.highwayLanes[1].sampleAtDistance(layout.highwayLanes[1].totalLength * 0.25);
          final s2 = isClassicSketch
              ? (position: Offset(layout.highwayLanes[0].x, 560.0), heading: pi / 2)
              : layout.highwayLanes[0].sampleAtDistance(layout.highwayLanes[0].totalLength * 0.72);
          final List<Offset> samplePath;
          if (isClassicSketch) {
            samplePath = [
              Offset(200, ep.stopLinePos.dy),
              Offset(200, redSlot.center.dy),
              redSlot.entryPoint,
              redSlot.center,
            ];
          } else {
            final hwRoad = layout.roads.firstWhere((r) => r.isHighway);
            if (hwRoad.laneDividerY != null) {
              final hy = hwRoad.laneDividerY!;
              samplePath = [
                Offset(ep.stopLinePos.dx, hy),
                Offset(redSlot.entryPoint.dx, hy),
                redSlot.entryPoint,
                redSlot.center,
              ];
            } else {
              final entrySpine = hwRoad.curveSpine != null
                  ? layout.highwayLanes[0]
                      .projectPoint(Offset(ep.stopLinePos.dx + cos(ep.heading) * 66, ep.stopLinePos.dy))
                  : null;
              final hwXAtEntry = entrySpine != null
                  ? (layout.roads.firstWhere((r) => r.isHighway).curveSpine!
                      .reduce((a, b) => (a.dy - ep.stopLinePos.dy).abs() < (b.dy - ep.stopLinePos.dy).abs() ? a : b)
                      .dx)
                  : 200.0;
              final hwXAtSlot = hwRoad.curveSpine != null
                  ? (hwRoad.curveSpine!
                      .reduce((a, b) => (a.dy - redSlot.center.dy).abs() < (b.dy - redSlot.center.dy).abs() ? a : b)
                      .dx)
                  : 200.0;
              samplePath = [
                Offset(hwXAtEntry, ep.stopLinePos.dy),
                Offset((hwXAtEntry + hwXAtSlot) * 0.5, (ep.stopLinePos.dy + redSlot.center.dy) * 0.5),
                Offset(hwXAtSlot, redSlot.center.dy),
                redSlot.entryPoint,
                redSlot.center,
              ];
            }
          }
          cars.addAll([
            CarModel(
              id: 'CAR-1',
              colorType: CarColorType.red,
              position: ep.stopLinePos,
              heading: ep.heading,
              speed: 90,
              state: CarState.atStopPoint,
              stopWaitRemaining: 8.0,
              brakeLightsOn: true,
              path: samplePath,
            ),
            CarModel(
              id: 'TRK-N1',
              colorType: CarColorType.neutral,
              isNeutralTraffic: true,
              position: s1.position,
              heading: s1.heading,
              speed: 78,
            ),
            CarModel(
              id: 'TRK-S1',
              colorType: CarColorType.neutral,
              isNeutralTraffic: true,
              position: s2.position,
              heading: s2.heading,
              speed: 74,
            ),
          ]);
        } else {
          for (final s in layout.initialPuzzleCars) {
            cars.add(CarModel(
              id: s.id,
              colorType: s.colorType,
              position: s.position,
              heading: s.heading,
              speed: s.speed,
            ));
          }
        }

        final previewGame = _StaticCarPreviewGame(layout: layout, previewCars: cars);
        final key = GlobalKey();
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            home: RepaintBoundary(
              key: key,
              child: Scaffold(
                body: GameWidget(game: previewGame),
              ),
            ),
          ),
        );
        await tester.pump();
        for (int i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        previewGame.pauseEngine();
        await tester.pump();
        await expectLater(find.byKey(key), matchesGoldenFile(path));
      }

      await snapCarLevel(CarLevelRepository.getHighwayLevel(1), 'goldens/car_highway_01_sketch.png', isHighway: true);
      await snapCarLevel(CarLevelRepository.getHighwayLevel(2), 'goldens/car_highway_02_canal.png', isHighway: true);
      await snapCarLevel(CarLevelRepository.getHighwayLevel(3), 'goldens/car_highway_03_curved.png', isHighway: true);
      await snapCarLevel(CarLevelRepository.getHighwayLevel(4), 'goldens/car_highway_04_diagonal.png', isHighway: true);
      await snapCarLevel(CarLevelRepository.getHighwayLevel(5), 'goldens/car_highway_05_river_gorge.png', isHighway: true);
      await snapCarLevel(CarLevelRepository.getHighwayLevel(6), 'goldens/car_highway_06_cbend.png', isHighway: true);
      await snapCarLevel(CarLevelRepository.getPuzzleLevel(3), 'goldens/car_puzzle_03.png', isHighway: false);
      await snapCarLevel(CarLevelRepository.getPuzzleLevel(12), 'goldens/car_puzzle_12_obstacles.png', isHighway: false);
    });

    testWidgets(
        'Highway Mode: 1st..4th queued entry cars stop with exact 2px gap and zero start-point crash',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await CarProgressManager.init();

      final baseHwySketch = CarLevelRepository.getHighwayLevel(1);
      final queueTestLevel = CarLevelData(
        levelNumber: 1,
        mode: CarGameMode.highwayRush,
        chapterTitle: 'Queue Test',
        title: 'Queue Spacing Verification',
        description: 'Queue test',
        hint: 'Queue test',
        allowRouteCrossing: true,
        hasOngoingHighway: true,
        stopWaitSeconds: 20.0,
        targetCarsCount: 6,
        spawnIntervalSeconds: 0.9,
        carSpeed: 92.0,
        vacateParkedAfterSec: 3.5,
        includeCrossExitCars: true,
        buildLayout: baseHwySketch.buildLayout,
      );

      final game = CarTrafficGame(
        levelData: queueTestLevel,
        onStatsChanged: (_, _, _) {},
        onStatusMessage: (_) {},
        onPuzzleReadinessChanged: (_) {},
        onGameOver: (_) {},
        onLevelCompleted: (_, _) {},
      );

      tester.view.physicalSize = const Size(400, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: SizedBox(
            width: 400,
            height: 760,
            child: GameWidget(game: game),
          ),
        ),
      );
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 60)));
      await tester.pump();

      // Advance simulation until 4 cars arrive and queue cleanly at ENTRY-L
      for (int i = 0; i < 240; i++) {
        for (final n in game.cars.where((c) => c.isNeutralTraffic)) {
          n.position = const Offset(-500, -500);
        }
        game.update(0.03);
      }

      expect(game.isCrashPending, isFalse);
      expect(game.isGameOver, isFalse);

      final queued = game.cars.where((c) => !c.isNeutralTraffic && c.isInEntryQueue).toList()
        ..sort((a, b) => b.position.dx.compareTo(a.position.dx));
      expect(queued.length, 4);

      // Verify Lead at stopLinePos and exact 2px bumper gap (34px center spacing) behind each car
      final stopX = game.layout.entryPoints.first.stopLinePos.dx;
      expect(queued[0].position.dx, closeTo(stopX, 0.5));
      expect(queued[0].isFrontOfQueue, isTrue);

      for (int k = 1; k < queued.length; k++) {
        final centerGap = queued[k - 1].position.dx - queued[k].position.dx;
        final bumperGap = centerGap - (queued[k - 1].length * 0.5 + queued[k].length * 0.5);
        expect(bumperGap, closeTo(2.0, 0.2));
        expect(queued[k].isFrontOfQueue, isFalse);
        expect(queued[k].stopWaitRemaining, closeTo(20.0, 0.05));
      }

      // Guide lead car away -> 2nd car slides smoothly up to stop line without crashing
      final lead = queued[0];
      final dest = lead.objective == CarObjective.crossToExit
          ? game.layout.exitZones.first.center
          : game.layout.parkingSlots.firstWhere((s) => s.colorType == lead.colorType).center;
      game.handlePanDown(lead.position);
      game.handlePanUpdate(Offset(200, lead.position.dy));
      game.handlePanUpdate(Offset(200, dest.dy));
      game.handlePanUpdate(dest);
      game.handlePanEnd();

      for (int i = 0; i < 100; i++) {
        for (final n in game.cars.where((c) => c.isNeutralTraffic)) {
          n.position = const Offset(-500, -500);
        }
        game.update(0.03);
      }

      expect(game.isCrashPending, isFalse);
      expect(game.isGameOver, isFalse);
      expect(queued[1].position.dx, closeTo(stopX, 0.5));
      expect(queued[1].isFrontOfQueue, isTrue);
    });

    testWidgets(
        'Highway Mode: Drawing route while car moves skips covered prefix so car never reverses or loops',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await CarProgressManager.init();

      final hwy1 = CarLevelRepository.getHighwayLevel(1);
      final game = CarTrafficGame(
        levelData: hwy1,
        onStatsChanged: (_, _, _) {},
        onStatusMessage: (_) {},
        onPuzzleReadinessChanged: (_) {},
        onGameOver: (_) {},
        onLevelCompleted: (_, _) {},
      );

      tester.view.physicalSize = const Size(400, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: SizedBox(
            width: 400,
            height: 760,
            child: GameWidget(game: game),
          ),
        ),
      );
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 60)));
      await tester.pump();

      for (final n in game.cars.where((c) => c.isNeutralTraffic)) {
        n.position = const Offset(-500, -500);
      }

      final car = game.cars.firstWhere((c) => !c.isNeutralTraffic);
      // Let car enter cleanly from off-edge (~x=30)
      for (int i = 0; i < 25; i++) {
        game.update(0.03);
      }
      final startX = car.position.dx;
      final destSlot = game.layout.parkingSlots.firstWhere((s) => s.colorType == car.colorType);

      // Simulate user touching moving car and slowly drawing rightward while car covers part of stroke
      game.handlePanDown(Offset(startX - 8, car.position.dy));
      final dragWaypoints = <Offset>[
        Offset(startX + 12, car.position.dy),
        Offset(startX + 42, car.position.dy),
        Offset(startX + 74, car.position.dy),
        Offset(156, car.position.dy + (destSlot.center.dy > car.position.dy ? 18 : -18)),
        Offset(186, (car.position.dy + destSlot.center.dy) * 0.5),
        destSlot.entryPoint,
        destSlot.center,
      ];

      for (final pt in dragWaypoints) {
        game.handlePanUpdate(pt);
        for (int s = 0; s < 6; s++) {
          for (final n in game.cars.where((c) => c.isNeutralTraffic)) {
            n.position = const Offset(-500, -500);
          }
          game.update(0.03);
        }
      }

      // Active preview must already have trimmed points behind the car's current X position
      expect(game.activePoints.first.dx, greaterThanOrEqualTo(car.position.dx));

      game.handlePanEnd();
      expect(car.isRouteLocked, isTrue);
      // Committed path must start ahead of car, never behind it
      expect(car.path.first.dx, greaterThan(car.position.dx));

      // Verify heading never flips backward (no U-turn / loop) as car reaches destination bay
      for (int i = 0; i < 200; i++) {
        for (final n in game.cars.where((c) => c.isNeutralTraffic)) {
          n.position = const Offset(-500, -500);
        }
        game.update(0.03);
        if (car.state == CarState.parked) break;
        if (i < 10) {
          expect(cos(car.heading), greaterThan(0.0));
        }
      }

      expect(car.state, CarState.parked);
      expect(game.isCrashPending, isFalse);
      expect(game.isGameOver, isFalse);
    });

    testWidgets(
        'Highway Mode: Partial or wrong route follows path & stops mid-highway, ongoing lane stops 5-6px behind, 2nd car 10s crashes',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await CarProgressManager.init();

      final hwySketch = CarLevelRepository.getHighwayLevel(1);
      final customHwy = CarLevelData(
        levelNumber: 1,
        mode: CarGameMode.highwayRush,
        chapterTitle: 'Traffic Stop Test',
        title: 'Traffic Stop Test',
        description: 'Test',
        hint: 'Test',
        allowRouteCrossing: true,
        hasOngoingHighway: true,
        stopWaitSeconds: 10.0,
        targetCarsCount: 5,
        spawnIntervalSeconds: 2.2,
        carSpeed: 92.0,
        vacateParkedAfterSec: 3.5,
        includeCrossExitCars: false,
        buildLayout: hwySketch.buildLayout,
      );

      final game = CarTrafficGame(
        levelData: customHwy,
        onStatsChanged: (_, _, _) {},
        onStatusMessage: (_) {},
        onPuzzleReadinessChanged: (_) {},
        onGameOver: (_) {},
        onLevelCompleted: (_, _) {},
      );

      tester.view.physicalSize = const Size(400, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: SizedBox(
            width: 400,
            height: 760,
            child: GameWidget(game: game),
          ),
        ),
      );
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 60)));
      await tester.pump();

      // Clear initial neutral cars out of LANE-S so gap is open while stopping Car 1 in LANE-S
      for (final c in game.cars.where((c) => c.isNeutralTraffic)) {
        c.position = const Offset(-500, -500);
      }

      final car1 = game.cars.firstWhere((c) => !c.isNeutralTraffic);
      for (int i = 0; i < 120; i++) {
        game.update(0.03);
        if (car1.state == CarState.atStopPoint) break;
      }

      // Draw a partial/wrong route ending right in the middle of LANE-S (x=175, y=380)
      final stopLanePoint = Offset(game.layout.highwayLanes[0].x, car1.position.dy);
      game.handlePanDown(car1.position);
      game.handlePanUpdate(stopLanePoint);
      game.handlePanEnd();

      // Car MUST follow even partial/incomplete route (never rejected!) and stop there
      expect(car1.state, CarState.followingRoute);
      for (int i = 0; i < 60; i++) {
        for (final c in game.cars.where((c) => c.isNeutralTraffic && c.position.dx < 0)) {
          c.position = const Offset(-500, -500);
        }
        game.update(0.03);
        if (car1.state == CarState.stoppedOnRoad) break;
      }
      expect(car1.state, CarState.stoppedOnRoad);
      expect(car1.brakeLightsOn, isTrue);
      expect(game.isCrashPending, isFalse);

      // Put a neutral truck in LANE-S (blocking lane, moving South) above Car 1, and another in LANE-N (open lane)
      final laneS = game.layout.highwayLanes[0]; // x=175, South (+pi/2)
      final laneN = game.layout.highwayLanes[1]; // x=225, North (-pi/2)
      final truckS = CarModel(
        id: 'TEST-TRK-S',
        colorType: CarColorType.neutral,
        isNeutralTraffic: true,
        position: Offset(laneS.x, car1.position.dy - 90),
        heading: laneS.heading,
        speed: laneS.speed,
        assignedSlotId: laneS.id,
        state: CarState.followingRoute,
      );
      final truckN = CarModel(
        id: 'TEST-TRK-N',
        colorType: CarColorType.neutral,
        isNeutralTraffic: true,
        position: Offset(laneN.x, car1.position.dy + 120),
        heading: laneN.heading,
        speed: laneN.speed,
        assignedSlotId: laneN.id,
        state: CarState.followingRoute,
      );
      game.cars.addAll([truckS, truckN]);

      final initialN = truckN.position.dy;
      for (int i = 0; i < 60; i++) {
        game.update(0.03);
      }

      // LANE-S truck stopped safely 5.5px behind sideways Car 1 without crashing!
      expect(truckS.brakeLightsOn, isTrue);
      expect(game.isCrashPending, isFalse);
      final diffAngle = car1.heading - laneS.heading;
      final carAlongHalf = (car1.length * 0.5) * cos(diffAngle).abs() +
          (car1.width * 0.5) * sin(diffAngle).abs();
      final bumperGap =
          (car1.position.dy - truckS.position.dy) - (carAlongHalf + truckS.length * 0.5);
      expect(bumperGap, inInclusiveRange(5.0, 6.0));

      // Meanwhile LANE-N continues flowing freely northbound!
      expect(truckN.position.dy, lessThan(initialN - 40));
      expect(truckN.brakeLightsOn, isFalse);

      // Keep placing a continuing LANE-N truck near crossing while 2nd car finishes 10s wait -> crashes!
      final car2 = game.cars.firstWhere((c) => !c.isNeutralTraffic && c.id != car1.id);
      for (int i = 0; i < 420; i++) {
        if (car2.state == CarState.atStopPoint && car2.stopWaitRemaining <= 0.15) {
          truckN.position = Offset(laneN.x, car2.position.dy + 22);
        }
        game.update(0.03);
        if (game.isGameOver) break;
      }
      expect(game.isCrashPending || game.isGameOver, isTrue);
    });

    testWidgets(
        'Harder Puzzle Obstacles: River+Bridge crossing (L6) and Trees+Mandatory TOLL Gate (L7)',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await CarProgressManager.init();

      String? statusMsg;
      // Verify Level 6 Twin Bridges over River
      final lvl6 = CarLevelRepository.getPuzzleLevel(6);
      final game6 = CarTrafficGame(
        levelData: lvl6,
        onStatsChanged: (_, _, _) {},
        onStatusMessage: (m) => statusMsg = m,
        onPuzzleReadinessChanged: (_) {},
        onGameOver: (_) {},
        onLevelCompleted: (_, _) {},
      );

      tester.view.physicalSize = const Size(400, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: SizedBox(width: 400, height: 760, child: GameWidget(game: game6)),
        ),
      );
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 60)));
      await tester.pump();

      final blackCar = game6.cars.firstWhere((c) => c.colorType == CarColorType.black);
      final blackSlot = game6.layout.parkingSlots.firstWhere((s) => s.colorType == CarColorType.black);

      // Driving straight across open river center (x=200) outside bridges must be rejected
      game6.handlePanDown(blackCar.position);
      game6.handlePanUpdate(Offset(200, game6.layout.barriers.first.rect.center.dy));
      game6.handlePanUpdate(blackSlot.center);
      game6.handlePanEnd();
      expect(blackCar.isRouteLocked, isFalse);
      expect(statusMsg, contains('bridge'));

      // Driving around through the right bridge (fx=0.73 -> x=292) succeeds!
      final bridgeX = game6.layout.roads.firstWhere((r) => r.isBridge).rect.center.dx;
      game6.handlePanDown(blackCar.position);
      game6.handlePanUpdate(Offset(bridgeX, 500));
      game6.handlePanUpdate(Offset(bridgeX, 260));
      game6.handlePanUpdate(blackSlot.center);
      game6.handlePanEnd();
      expect(blackCar.isRouteLocked, isTrue, reason: 'Failed on bridge route: $statusMsg');

      // Verify Level 7 Trees + Mandatory TOLL Gate Zone
      final lvl7 = CarLevelRepository.getPuzzleLevel(7);
      final game7 = CarTrafficGame(
        levelData: lvl7,
        onStatsChanged: (_, _, _) {},
        onStatusMessage: (m) => statusMsg = m,
        onPuzzleReadinessChanged: (_) {},
        onGameOver: (_) {},
        onLevelCompleted: (_, _) {},
      );
      await tester.pumpWidget(
        MaterialApp(
          home: SizedBox(width: 400, height: 760, child: GameWidget(game: game7)),
        ),
      );
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 60)));
      await tester.pump();

      final redCar = game7.cars.firstWhere((c) => c.colorType == CarColorType.red);
      final redSlot = game7.layout.parkingSlots.firstWhere((s) => s.colorType == CarColorType.red);
      final tree = game7.layout.barriers.firstWhere((b) => b.kind == BarrierKind.tree);
      final toll = game7.layout.checkpoints.first;

      // Hitting tree must reject
      game7.handlePanDown(redCar.position);
      game7.handlePanUpdate(tree.rect.center);
      game7.handlePanUpdate(redSlot.center);
      game7.handlePanEnd();
      expect(redCar.isRouteLocked, isFalse);
      expect(statusMsg?.toLowerCase(), contains('tree'));

      // Skipping TOLL gate (going straight up far left x=40) must reject
      game7.handlePanDown(redCar.position);
      game7.handlePanUpdate(const Offset(40, 500));
      game7.handlePanUpdate(const Offset(40, 250));
      game7.handlePanUpdate(redSlot.center);
      game7.handlePanEnd();
      expect(redCar.isRouteLocked, isFalse);
      expect(statusMsg, contains('TOLL'));

      // Passing through TOLL center then into Red bay succeeds!
      game7.handlePanDown(redCar.position);
      game7.handlePanUpdate(Offset(toll.rect.center.dx, 500));
      game7.handlePanUpdate(toll.rect.center);
      game7.handlePanUpdate(Offset(redSlot.center.dx, 260));
      game7.handlePanUpdate(redSlot.center);
      game7.handlePanEnd();
      expect(redCar.isRouteLocked, isTrue, reason: 'Failed on TOLL gate route: $statusMsg');
    });

    testWidgets(
        'Highway Mode: Stopped traffic waits 0.5s after blocker leaves lane before resuming + diverse designs & medium L1',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await CarProgressManager.init();

      final hwySketch = CarLevelRepository.getHighwayLevel(1);
      final game = CarTrafficGame(
        levelData: hwySketch,
        onStatsChanged: (_, _, _) {},
        onStatusMessage: (_) {},
        onPuzzleReadinessChanged: (_) {},
        onGameOver: (_) {},
        onLevelCompleted: (_, _) {},
      );

      tester.view.physicalSize = const Size(400, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: SizedBox(width: 400, height: 760, child: GameWidget(game: game)),
        ),
      );
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 60)));
      await tester.pump();

      for (final c in game.cars.where((c) => c.isNeutralTraffic)) {
        c.position = const Offset(-500, -500);
      }

      final car1 = game.cars.firstWhere((c) => !c.isNeutralTraffic);
      for (int i = 0; i < 120; i++) {
        game.update(0.03);
        if (car1.state == CarState.atStopPoint) break;
      }

      // Stop Car 1 directly in LANE-S
      final laneS = game.layout.highwayLanes[0];
      game.handlePanDown(car1.position);
      game.handlePanUpdate(Offset(laneS.x, car1.position.dy));
      game.handlePanEnd();
      for (int i = 0; i < 60; i++) {
        game.update(0.03);
        if (car1.state == CarState.stoppedOnRoad) break;
      }
      expect(car1.state, CarState.stoppedOnRoad);

      // Spawn a neutral truck in LANE-S directly behind Car 1 and let it come to full stop
      final truckS = CarModel(
        id: 'RESUME-TRK-S',
        colorType: CarColorType.neutral,
        isNeutralTraffic: true,
        position: Offset(laneS.x, car1.position.dy - 80),
        heading: laneS.heading,
        speed: laneS.speed,
        assignedSlotId: laneS.id,
        state: CarState.followingRoute,
      );
      game.cars.add(truckS);

      for (int i = 0; i < 50; i++) {
        game.update(0.03);
      }
      expect(truckS.brakeLightsOn, isTrue);
      expect(truckS.trafficResumeDelay, closeTo(0.5, 0.01));
      final stoppedY = truckS.position.dy;

      // Now draw a route for Car 1 leaving LANE-S -> TRK-S must wait full 0.5s before accelerating!
      final target = car1.objective == CarObjective.crossToExit
          ? game.layout.exitZones.first.center
          : game.layout.parkingSlots.firstWhere((s) => s.colorType == car1.colorType).center;
      game.handlePanDown(car1.position);
      game.handlePanUpdate(Offset(230, car1.position.dy));
      game.handlePanUpdate(Offset(230, target.dy));
      game.handlePanUpdate(target);
      game.handlePanEnd();

      // Advance 0.30s (within the 0.5s reaction wait window) -> truck MUST remain stationary!
      for (int i = 0; i < 10; i++) {
        game.update(0.03);
      }
      expect(truckS.position.dy, closeTo(stoppedY, 0.1));
      expect(truckS.brakeLightsOn, isTrue);
      expect(truckS.trafficResumeDelay, greaterThan(0.0));
      expect(game.isCrashPending, isFalse);

      // Advance another 0.45s (total 0.75s > 0.5s) -> truck resumes smoothly with brake lights off!
      for (int i = 0; i < 15; i++) {
        game.update(0.03);
      }
      expect(truckS.brakeLightsOn, isFalse);
      expect(truckS.position.dy, greaterThan(stoppedY + 6.0));
      expect(game.isCrashPending, isFalse);

      // Verify all 8 Highway levels have progressive targets (10, 14, 18..38), vacate timers,
      // and completely distinct designs with no consecutive duplicates!
      final targets = CarLevelRepository.highwayLevels.map((l) => l.targetCarsCount).toList();
      expect(targets, [10, 14, 18, 22, 26, 30, 34, 38]);
      for (final lvl in CarLevelRepository.highwayLevels) {
        expect(lvl.vacateParkedAfterSec, isNotNull);
      }

      final l2Canal = CarLevelRepository.getHighwayLevel(2).buildLayout(const Size(400, 760));
      final l3Curved = CarLevelRepository.getHighwayLevel(3).buildLayout(const Size(400, 760));
      final l4Diag = CarLevelRepository.getHighwayLevel(4).buildLayout(const Size(400, 760));
      final l5River = CarLevelRepository.getHighwayLevel(5).buildLayout(const Size(400, 760));
      final l6CBend = CarLevelRepository.getHighwayLevel(6).buildLayout(const Size(400, 760));
      expect((cos(l2Canal.highwayLanes.first.heading)).abs(), closeTo(1.0, 0.01)); // Horizontal E/W
      expect(l3Curved.highwayLanes.first.waypoints.length, greaterThan(10));
      expect((l4Diag.highwayLanes.first.waypoints.last.dx - l4Diag.highwayLanes.first.waypoints.first.dx).abs(), greaterThan(150));
      expect(l5River.barriers.any((b) => b.kind == BarrierKind.river), isTrue);
      expect(l5River.roads.any((r) => r.isBridge), isTrue);
      expect(l6CBend.entryPoints.first.id, 'ENTRY-R');

      // Verify Green EXIT car color exclusivity (never clashes with Blue/Yellow bays) & mid-road exit rescue
      final exitTestGame = CarTrafficGame(
        levelData: CarLevelRepository.getHighwayLevel(2),
        onStatsChanged: (_, _, _) {},
        onStatusMessage: (_) {},
        onPuzzleReadinessChanged: (_) {},
        onGameOver: (_) {},
        onLevelCompleted: (_, _) {},
      );
      await tester.pumpWidget(
        MaterialApp(
          home: SizedBox(width: 400, height: 760, child: GameWidget(game: exitTestGame)),
        ),
      );
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 60)));
      await tester.pump();
      for (final c in exitTestGame.cars.where((c) => c.isNeutralTraffic)) {
        c.position = const Offset(-500, -500);
      }
      final p2Slot = exitTestGame.layout.parkingSlots.firstWhere((s) => s.id == 'P2');
      final exitZone = exitTestGame.layout.exitZones.first;
      final testExitCar = CarModel(
        id: 'EXIT-GREEN-TEST',
        colorType: CarColorType.green,
        objective: CarObjective.crossToExit,
        entryId: exitTestGame.layout.entryPoints.first.id,
        position: exitTestGame.layout.entryPoints.first.stopLinePos,
        heading: -pi / 2,
        speed: 95.0,
        state: CarState.atStopPoint,
      );
      exitTestGame.cars.add(testExitCar);
      // Stopped rotated mid-highway can STILL be drawn to EXIT and complete!
      testExitCar.state = CarState.stoppedOnRoad;
      testExitCar.heading = 0.0; // Rotated sideways to original vertical ENTRY-B (-pi/2)!
      exitTestGame.handlePanDown(testExitCar.position);
      exitTestGame.handlePanUpdate(Offset(exitZone.center.dx, testExitCar.position.dy - 40));
      exitTestGame.handlePanUpdate(exitZone.center);
      exitTestGame.handlePanEnd();
      expect(testExitCar.assignedExitId, exitZone.id);
      expect(testExitCar.colorType, CarColorType.green);
      expect(p2Slot.colorType, CarColorType.blue);

      final p1Layout = CarLevelRepository.getPuzzleLevel(1).buildLayout(const Size(400, 760));
      expect(CarLevelRepository.getPuzzleLevel(1).allowRouteCrossing, isFalse);
      expect(p1Layout.initialPuzzleCars.length, 3);
      expect(p1Layout.barriers.length, greaterThanOrEqualTo(2));
    });
  });
}

class _StaticCarPreviewGame extends FlameGame {
  final CarMapLayout layout;
  final List<CarModel> previewCars;

  _StaticCarPreviewGame({required this.layout, required this.previewCars});

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    await add(CarRoadComponent(layout: layout, viewportSize: const Size(400, 760)));
    await add(
      CarRouteComponent(
        getCars: () => previewCars,
        getSelectedCar: () => null,
        getLivePoints: () => const [],
        isLiveDrawing: () => false,
        isLiveValid: () => true,
        getLiveTargetSnap: () => null,
        getCollisionPos: () => null,
      ),
    );
    for (final c in previewCars) {
      await add(CarVehicleComponent(model: c));
    }
  }
}
