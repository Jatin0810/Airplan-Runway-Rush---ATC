import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:indian_atc/core/theme/atc_colors.dart';
import 'package:indian_atc/core/theme/radar_theme.dart';
import 'package:indian_atc/data/models/aircraft.dart';
import 'package:indian_atc/data/models/level_data.dart';
import 'package:indian_atc/data/repositories/airport_repository.dart';
import 'package:indian_atc/data/repositories/level_repository.dart';
import 'package:indian_atc/game/controllers/wave_spawner.dart';
import 'package:indian_atc/game/indian_atc_game.dart';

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
  test('IndianAtcGame pause and speed toggle test', () {
    final airport = AirportRepository.stages.first;
    const theme = DaylightSatelliteRadarTheme();

    final game = IndianAtcGame(
      airport: airport,
      theme: theme,
      gameMode: GameMode.classic,
      onStatsChanged: (_, _) {},
      onAtcRadioBroadcast: (_) {},
      onGameOver: (_) {},
      onLevelCompleted: (_, _) {},
    );

    expect(game.isPaused, isFalse);
    expect(game.gameSpeed, 1.0);

    game.toggleGameSpeed();
    expect(game.gameSpeed, 2.0);

    game.toggleGameSpeed();
    expect(game.gameSpeed, 1.0);

    game.pauseGame();
    expect(game.isPaused, isTrue);

    game.resumeGame();
    expect(game.isPaused, isFalse);
  });

  test('Aircraft Speeds match specification brackets', () {
    // 1. Commercial: 35 px/s
    final commercial = AircraftModel(
      id: 'COMM-1',
      callsign: 'IndiGo',
      flightNumber: '6E 101',
      airlineName: 'IndiGo',
      aircraftType: 'A320',
      category: AircraftCategory.narrowBody,
      position: Offset.zero,
      heading: 0,
      speed: 35.0,
      maxTurnRate: 1.5,
      wingspan: 26.0,
      primaryColor: Colors.blue,
      secondaryColor: Colors.white,
      assignedRunway: '27',
    );
    expect(commercial.speed == 35.0, isTrue);
    expect(commercial.isCommercial, isTrue);

    // 2. Fighter: 45 px/s
    final fighter = AircraftModel(
      id: 'FTR-1',
      callsign: 'IAF',
      flightNumber: 'IAF 1',
      airlineName: 'IAF',
      aircraftType: 'Su-30',
      category: AircraftCategory.militaryFighter,
      position: Offset.zero,
      heading: 0,
      speed: 45.0,
      maxTurnRate: 2.6,
      wingspan: 22.0,
      primaryColor: Colors.grey,
      secondaryColor: Colors.orange,
      assignedRunway: '27',
    );
    expect(fighter.speed == 45.0, isTrue);
    expect(fighter.isFighterJet, isTrue);

    // 3. Small Aircraft: 20 px/s
    final small = AircraftModel(
      id: 'SML-1',
      callsign: 'SpiceJet',
      flightNumber: 'SG 1',
      airlineName: 'SpiceJet',
      aircraftType: 'Q400',
      category: AircraftCategory.turboprop,
      position: Offset.zero,
      heading: 0,
      speed: 20.0,
      maxTurnRate: 2.0,
      wingspan: 22.0,
      primaryColor: Colors.orange,
      secondaryColor: Colors.yellow,
      assignedRunway: '27',
    );
    expect(small.speed == 20.0, isTrue);
    expect(small.isSmallAircraft, isTrue);

    // 4. Helicopter: 10 px/s
    final helo = AircraftModel(
      id: 'HELO-1',
      callsign: 'Pawan Hans',
      flightNumber: 'PH 1',
      airlineName: 'Pawan Hans',
      aircraftType: 'Copter',
      category: AircraftCategory.helicopter,
      position: Offset.zero,
      heading: 0,
      speed: 10.0,
      maxTurnRate: 4.5,
      wingspan: 18.0,
      primaryColor: Colors.orange,
      secondaryColor: Colors.white,
      assignedRunway: 'H1',
    );
    expect(helo.speed == 10.0, isTrue);
    expect(helo.isHelicopter, isTrue);

    // 5. Cargo Aircraft: 25 px/s
    final cargo = AircraftModel(
      id: 'CGO-1',
      callsign: 'Blue Dart',
      flightNumber: 'BD 1',
      airlineName: 'Blue Dart',
      aircraftType: 'B777F',
      category: AircraftCategory.wideBodyHeavy,
      position: Offset.zero,
      heading: 0,
      speed: 25.0,
      maxTurnRate: 1.2,
      wingspan: 33.0,
      primaryColor: const Color(0xFF1E3A8A),
      secondaryColor: Colors.yellow,
      assignedRunway: '27',
    );
    expect(cargo.speed == 25.0, isTrue);
    expect(cargo.isCargo, isTrue);
  });

  test('Fuel Management: depletion and emergency status', () {
    final plane = AircraftModel(
      id: 'FUEL-1',
      callsign: 'Test',
      flightNumber: 'T 1',
      airlineName: 'Test',
      aircraftType: 'A320',
      category: AircraftCategory.narrowBody,
      position: Offset.zero,
      heading: 0,
      speed: 85.0,
      maxTurnRate: 1.4,
      wingspan: 26.0,
      primaryColor: Colors.blue,
      secondaryColor: Colors.white,
      assignedRunway: '27',
      maxFuel: 100.0,
      currentFuel: 100.0,
    );

    expect(plane.isLowFuel, isFalse);
    expect(plane.fuelRatio, 1.0);

    // Deplete fuel to 20 seconds (<25%)
    plane.updateFuel(80.0);
    expect(plane.currentFuel, 20.0);
    expect(plane.isLowFuel, isTrue);
    expect(plane.status, AircraftStatus.emergency);

    // Deplete completely
    plane.updateFuel(25.0);
    expect(plane.currentFuel, 0.0);
    expect(plane.isOutofFuel, isTrue);
  });

  test('LevelRepository has 100 levels with progressive difficulty', () {
    expect(LevelRepository.levels.length, 100);

    final lvl1 = LevelRepository.getLevel(1);
    final lvl100 = LevelRepository.getLevel(100);

    expect(lvl1.targetLandings, 20);
    expect(lvl100.targetLandings, 280);
    expect(lvl1.spawnInterval, closeTo(6.0, 0.01));
    expect(lvl100.spawnInterval, closeTo(2.0, 0.01));
    expect(lvl1.maxSimultaneousAircraft, 3);
    expect(lvl100.maxSimultaneousAircraft, 10);
    expect(lvl1.chapterNumber, 1);
    expect(lvl100.chapterNumber, 10);
  });

  test('WaveSpawner increases traffic density for high activity gameplay', () {
    final airport = AirportRepository.stages[2]; // Mumbai
    final spawner = WaveSpawner(
      airport: airport,
      onDifficultyLevelUp: (_, _) {},
    );

    expect(spawner.currentLevel, 1);

    // Spawner handles landing progressions and scale
    spawner.onLandingRecorded(4);
    expect(spawner.currentLevel >= 2, isTrue);

    spawner.onLandingRecorded(20);
    expect(spawner.currentLevel >= 5, isTrue);
  });

  test('ATC Control Tower allows safe overflight without collision', () {
    final airport = AirportRepository.stages[2]; // Mumbai
    final atcTower = airport.obstacles.firstWhere((o) => o.type == 'tower');
    expect(atcTower.allowOverflight, isTrue);
  });

  test('Crash sequence blinks aircraft before triggering game over dialog', () async {
    final airport = AirportRepository.stages.first;
    const theme = DaylightSatelliteRadarTheme();
    bool dialogTriggered = false;

    final game = IndianAtcGame(
      airport: airport,
      theme: theme,
      gameMode: GameMode.classic,
      onStatsChanged: (_, _) {},
      onAtcRadioBroadcast: (_) {},
      onGameOver: (_) {
        dialogTriggered = true;
      },
      onLevelCompleted: (_, _) {},
    );

    game.onGameResize(Vector2(800, 600));
    await game.onLoad();

    // Initial state
    expect(game.isGameOver, isFalse);
    expect(game.isCrashPending, isFalse);

    final plane1 = AircraftModel(
      id: 'P1',
      callsign: 'T1',
      flightNumber: '1',
      airlineName: 'T',
      aircraftType: 'A320',
      category: AircraftCategory.narrowBody,
      position: const Offset(100, 100),
      heading: 0,
      speed: 35,
      maxTurnRate: 1.5,
      wingspan: 26,
      primaryColor: Colors.blue,
      secondaryColor: Colors.white,
      assignedRunway: '27',
    );
    final plane2 = AircraftModel(
      id: 'P2',
      callsign: 'T2',
      flightNumber: '2',
      airlineName: 'T',
      aircraftType: 'A320',
      category: AircraftCategory.narrowBody,
      position: const Offset(105, 105), // Distance < 25px (collision!)
      heading: 0,
      speed: 35,
      maxTurnRate: 1.5,
      wingspan: 26,
      primaryColor: Colors.blue,
      secondaryColor: Colors.white,
      assignedRunway: '27',
    );
    game.addAircraft(plane1);
    game.addAircraft(plane2);

    // Run 1 frame of update to trigger collision
    game.update(0.016);

    // Collision detected: game enters crash pending & blinking, but dialog NOT yet shown!
    expect(game.isGameOver, isTrue);
    expect(game.isCrashPending, isTrue);
    expect(dialogTriggered, isFalse);
    expect(plane1.status, AircraftStatus.crashed);
    expect(plane2.status, AircraftStatus.crashed);

    // After 1 second, still blinking and dialog still held
    game.update(1.0);
    expect(dialogTriggered, isFalse);
    expect(game.isCrashPending, isTrue);

    // After remaining 1.6 seconds (total > 2.5s), dialog is now shown!
    game.update(1.6);
    expect(dialogTriggered, isTrue);
    expect(game.isCrashPending, isFalse);
  });

  test('Aircraft Solid Colors Palette contains 6 distinct full vibrant colors', () {
    expect(AtcColors.aircraftSolidColors.length, 6);
    expect(AtcColors.aircraftSolidColors.contains(AtcColors.solidBlue), isTrue);
    expect(AtcColors.aircraftSolidColors.contains(AtcColors.solidOrange), isTrue);
    expect(AtcColors.aircraftSolidColors.contains(AtcColors.solidRed), isTrue);
    expect(AtcColors.aircraftSolidColors.contains(AtcColors.solidBlack), isTrue);
    expect(AtcColors.aircraftSolidColors.contains(AtcColors.solidGreen), isTrue);
    expect(AtcColors.aircraftSolidColors.contains(AtcColors.solidYellow), isTrue);
  });
}
