import 'dart:math';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:indian_atc/core/audio/atc_sound_manager.dart';
import 'package:indian_atc/core/math/catmull_rom.dart';
import 'package:indian_atc/core/theme/atc_colors.dart';
import 'package:indian_atc/core/theme/radar_theme.dart';
import 'package:indian_atc/core/theme/theme_provider.dart';
import 'package:indian_atc/data/models/aircraft.dart';
import 'package:indian_atc/data/models/airport.dart';
import 'package:indian_atc/data/models/level_data.dart';
import 'package:indian_atc/data/repositories/airport_repository.dart';
import 'package:indian_atc/data/repositories/level_repository.dart';
import 'package:indian_atc/game/controllers/wave_spawner.dart';
import 'package:indian_atc/game/indian_atc_game.dart';
import 'package:indian_atc/presentation/screens/airport_select_screen.dart';
import 'package:indian_atc/presentation/screens/atc_gameplay_screen.dart';
import 'package:indian_atc/presentation/screens/level_select_screen.dart';
import 'package:indian_atc/presentation/screens/main_menu_screen.dart';
import 'package:indian_atc/presentation/widgets/atc_pause_dialog.dart';
import 'package:indian_atc/presentation/widgets/landing_results_dialog.dart';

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
    AtcSoundManager().setMuted(true);
  });

  testWidgets('UI responsiveness: Zero RenderFlex overflows at 360x780 and 412x915 across all screens & dialogs',
      (tester) async {
    final errors = <String>[];
    final prev = FlutterError.onError;
    FlutterError.onError = (details) => errors.add(details.exceptionAsString());

    try {
      final controller = RadarThemeController();

      for (final size in const [Size(360, 780), Size(412, 915)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;

        // 1. MainMenuScreen
        await tester.pumpWidget(
          RadarThemeScope(
            controller: controller,
            child: const MaterialApp(home: MainMenuScreen()),
          ),
        );
        await tester.pumpAndSettle();
        expect(errors, isEmpty, reason: 'MainMenuScreen overflowed at $size: $errors');

        // 2. AirportSelectScreen
        await tester.pumpWidget(
          RadarThemeScope(
            controller: controller,
            child: const MaterialApp(home: AirportSelectScreen()),
          ),
        );
        await tester.pumpAndSettle();
        expect(errors, isEmpty, reason: 'AirportSelectScreen overflowed at $size: $errors');

        // 3. LevelSelectScreen
        await tester.pumpWidget(
          RadarThemeScope(
            controller: controller,
            child: const MaterialApp(home: LevelSelectScreen()),
          ),
        );
        await tester.pumpAndSettle();
        expect(errors, isEmpty, reason: 'LevelSelectScreen overflowed at $size: $errors');

        // 4. AtcGameplayScreen (Level 100 BLR)
        await tester.pumpWidget(
          RadarThemeScope(
            controller: controller,
            child: MaterialApp(
              home: AtcGameplayScreen(
                airport: AirportRepository.getAirportByCode('VOBL'),
                gameMode: GameMode.level,
                levelData: LevelRepository.getLevel(100),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
        expect(errors, isEmpty, reason: 'AtcGameplayScreen overflowed at $size: $errors');

        // 5. AtcPauseDialog
        await tester.pumpWidget(
          RadarThemeScope(
            controller: controller,
            child: MaterialApp(
              home: Scaffold(
                body: AtcPauseDialog(
                  theme: controller.theme,
                  airport: AirportRepository.stages[2],
                  landings: 12,
                  score: 3450,
                  activeAircraftCount: 6,
                  onResume: () {},
                  onRestart: () {},
                  onExit: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(errors, isEmpty, reason: 'AtcPauseDialog overflowed at $size: $errors');

        // 6. LandingResultsDialog
        await tester.pumpWidget(
          RadarThemeScope(
            controller: controller,
            child: MaterialApp(
              home: Scaffold(
                body: LandingResultsDialog(
                  theme: controller.theme,
                  gameMode: GameMode.level,
                  isVictory: true,
                  stars: 3,
                  landings: 35,
                  score: 8500,
                  statusReason: 'Sector mission objective achieved!',
                  onRetry: () {},
                  onNextStage: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(errors, isEmpty, reason: 'LandingResultsDialog overflowed at $size: $errors');
      }
    } finally {
      FlutterError.onError = prev;
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    }
  });

  testWidgets('Pixel-to-pixel route drawing: no straight-line hijack and accidental tap preserves clearance',
      (tester) async {
    tester.view.physicalSize = const Size(480, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final mumbai = AirportRepository.stages[2]; // VABB
    final game = IndianAtcGame(
      airport: mumbai,
      theme: const DaylightSatelliteRadarTheme(),
      onStatsChanged: (_, _) {},
      onAtcRadioBroadcast: (_) {},
      onGameOver: (_) {},
      onLevelCompleted: (_, _) {},
    );

    await tester.pumpWidget(
      MaterialApp(
        home: GestureDetector(
          onPanDown: (d) => game.handlePanDown(d.localPosition),
          onPanUpdate: (d) => game.handlePanUpdate(d.localPosition),
          onPanEnd: (_) => game.handlePanEnd(),
          onPanCancel: () => game.handlePanCancel(),
          child: GameWidget(game: game),
        ),
      ),
    );
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await tester.pump();

    final plane = game.aircraftList.firstWhere((p) => p.id == 'ZERO-101');
    final comp = game.aircraftComponents[plane.id]!;
    comp.position.setValues(100, 300);
    plane.position = const Offset(100, 300);
    plane.heading = 0.0;

    // 1. Fine pixel-to-pixel curved path passing near runway 14/32 and curving east past 09/27
    final gesture = await tester.startGesture(const Offset(100, 300));
    // Move past drag slop and draw dense 5px waypoints
    for (int i = 1; i <= 12; i++) {
      await gesture.moveTo(Offset(100 + i * 5.0, 300 + i * 3.0));
    }
    // Drag near middle of airport / runway 14/32 (176, 336) then keep curving east & south around 09/27
    await gesture.moveTo(const Offset(175, 340));
    expect(plane.isLockedToRunway, isFalse); // Must NOT prematurely hijack while drawing!
    await gesture.moveTo(const Offset(360, 440));
    await gesture.moveTo(const Offset(420, 420));
    await gesture.moveTo(const Offset(390, 402));
    await gesture.moveTo(const Offset(358, 400)); // End cleanly at Runway 27 threshold heading West!
    expect(plane.isLivePreviewLanding, isTrue); // Turns white immediately while finger reaches runway!
    await gesture.up();
    await tester.pump();

    // All fine waypoints were recorded pixel-to-pixel and ended at threshold 27
    expect(plane.path.length >= 12, isTrue);
    expect(plane.isLandingRoute, isTrue);
    expect(plane.assignedRunway, '27');

    // 2. Accidental tap without drag (onPanCancel) MUST preserve the plane's landing clearance!
    final savedLen = plane.path.length;
    await tester.tapAt(plane.position);
    await tester.pump();
    expect(game.isDrawing, isFalse);
    expect(game.selectedAircraft, isNull);
    expect(plane.isLandingRoute, isTrue);
    expect(plane.path.length, savedLen);
  });

  testWidgets('Full mounted GameWidget airplane landing: exact single touchdown, centerline rollout, size shrink & hide',
      (tester) async {
    tester.view.physicalSize = const Size(480, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final broadcasts = <String>[];
    final mumbai = AirportRepository.stages[2];
    final rwy27 = mumbai.runways[0];

    final game = IndianAtcGame(
      airport: mumbai,
      theme: const DaylightSatelliteRadarTheme(),
      onStatsChanged: (_, _) {},
      onAtcRadioBroadcast: broadcasts.add,
      onGameOver: (_) {},
      onLevelCompleted: (_, _) {},
    );

    await tester.pumpWidget(
      MaterialApp(
        home: GestureDetector(
          onPanDown: (d) => game.handlePanDown(d.localPosition),
          onPanUpdate: (d) => game.handlePanUpdate(d.localPosition),
          onPanEnd: (_) => game.handlePanEnd(),
          onPanCancel: () => game.handlePanCancel(),
          child: GameWidget(game: game),
        ),
      ),
    );
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await tester.pump();

    final plane = game.aircraftList.firstWhere((p) => p.id == 'ZERO-101');
    final comp = game.aircraftComponents[plane.id]!;
    comp.position.setValues(430, 420);
    plane.position = const Offset(430, 420);
    plane.heading = pi;

    // Move other initial planes far apart heading safely away
    double yOff = 150;
    for (final other in game.aircraftList) {
      if (other.id != plane.id) {
        game.aircraftComponents[other.id]!.position.setValues(45, yOff);
        other.position = Offset(45, yOff);
        other.heading = pi;
        yOff += 180;
      }
    }

    // Draw clean final approach path to Runway 27 threshold (357.5, 400)
    final gesture = await tester.startGesture(const Offset(430, 420));
    await gesture.moveTo(const Offset(405, 412));
    await gesture.moveTo(const Offset(382, 405));
    await gesture.moveTo(const Offset(358, 400));
    await gesture.up();
    await tester.pump();

    expect(plane.isLandingRoute, isTrue);
    expect(plane.assignedRunway, '27');

    // Step frames until touchdown & complete rollout + shrink + hide
    double minScaleSeen = 1.0;
    double minOpacityBeforeRemove = 1.0;
    double maxObservedRolloutSpeed = 0.0;
    Offset? rolloutEndPos;
    Offset? prevRolloutPos;

    for (int f = 0; f < 400; f++) {
      game.update(0.016);
      if (plane.state == AircraftFlightState.landingRollout) {
        if (prevRolloutPos != null) {
          final frameSpeed = (plane.position - prevRolloutPos).distance / 0.016;
          if (frameSpeed > maxObservedRolloutSpeed) {
            maxObservedRolloutSpeed = frameSpeed;
          }
        }
        prevRolloutPos = plane.position;
        if (plane.aircraftScale < minScaleSeen) minScaleSeen = plane.aircraftScale;
        if (plane.opacity < minOpacityBeforeRemove) minOpacityBeforeRemove = plane.opacity;
        rolloutEndPos = plane.position;
      }
      if (!game.aircraftList.contains(plane)) {
        break;
      }
    }

    // Verify 100% proper landing:
    // 1. Touchdown fired ONCE (not 228 times!)
    final touchdownBroadcastCount =
        broadcasts.where((b) => b.contains('touchdown confirmed')).length;
    expect(touchdownBroadcastCount, 1);

    // 2. Runway speed never spikes suddenly above approach speed (maintains <= 35 px/s + tiny lateral align)
    expect(maxObservedRolloutSpeed, lessThanOrEqualTo(plane.speed * 1.25));

    // 3. Rolled down the painted runway centerline (y == 400, x between 122.5 and 357.5)
    final center = const Offset(240, 400);
    final stopPt = rwy27.getStopWorldPoint(center);
    final threshPt = rwy27.getThresholdWorldPoint(center);
    expect(rolloutEndPos, isNotNull);
    expect(rolloutEndPos!.dy, closeTo(400.0, 4.0));
    expect(rolloutEndPos.dx >= stopPt.dx && rolloutEndPos.dx <= threshPt.dx, isTrue);

    // 4. Size visibly reduced down to 0.58 and plane faded out & hid upon completion
    expect(minScaleSeen, closeTo(0.58, 0.03));
    expect(minOpacityBeforeRemove, lessThan(0.25));
    expect(game.aircraftList.contains(plane), isFalse);
    expect(game.successfulLandings, 1);
    expect(game.currentScore, 1);
  });

  test('WaveSpawner: incoming edge alerts, easy-to-hard time escalation, and white cleared preview state', () async {
    final spawner = WaveSpawner(
      airport: AirportRepository.stages[2],
      onDifficultyLevelUp: (_, _) {},
    );

    final spawned = <AircraftModel>[];
    // Advance 5.0 seconds -> should schedule an incoming edge alert first
    for (int i = 0; i < 5; i++) {
      spawner.update(1.0, const Size(480, 800), 2, const [Offset(240, 400)], spawned.add);
    }
    expect(spawner.pendingAlerts.isNotEmpty || spawned.isNotEmpty, isTrue);

    // Advance 2.0 more seconds -> queued alert finishes 1.8s edge warning and spawns aircraft
    for (int i = 0; i < 4; i++) {
      spawner.update(0.5, const Size(480, 800), 2, const [Offset(240, 400)], spawned.add);
    }
    expect(spawned.isNotEmpty, isTrue);

    // Time-based easy-to-hard escalation even before high landing counts
    for (int i = 0; i < 80; i++) {
      spawner.update(1.0, const Size(480, 800), 2, const [Offset(240, 400)], spawned.add);
    }
    expect(spawner.currentLevel >= 3, isTrue);
  });

  test('Airport rules: Goa Cargo safety, Level 12+ no head-on takeoff on single-runway, reverse rejection & offscreen turnback',
      () async {
    // 1. Goa (Stage 1) must NOT spawn un-landable Cargo B777F
    final goa = AirportRepository.stages[0]; // VASU
    final goaGame = IndianAtcGame(
      airport: goa,
      theme: const DaylightSatelliteRadarTheme(),
      onStatsChanged: (_, _) {},
      onAtcRadioBroadcast: (_) {},
      onGameOver: (_) {},
      onLevelCompleted: (_, _) {},
    );
    goaGame.onGameResize(Vector2(480, 800));
    await goaGame.onLoad();
    expect(goaGame.aircraftList.any((a) => a.category == AircraftCategory.wideBodyHeavy), isFalse);

    // 2. Untouched plane with isLandingRoute == false must NOT auto-land near threshold
    final rwy22 = goa.runways.first;
    final thresh22 = goaGame.getRunwayThresholdPoint(rwy22);
    final unrouted = AircraftModel(
      id: 'UNROUTED',
      callsign: 'Test',
      flightNumber: 'T 1',
      airlineName: 'Test',
      aircraftType: 'A320',
      category: AircraftCategory.narrowBody,
      position: thresh22,
      heading: goaGame.getRunwayLandingHeading(rwy22),
      speed: 35,
      maxTurnRate: 1.5,
      wingspan: 26,
      primaryColor: rwy22.runwayColor,
      secondaryColor: rwy22.runwayColor,
      assignedRunway: rwy22.activeThresholdId,
      isLandingRoute: false,
    );
    goaGame.addAircraft(unrouted);
    goaGame.update(0.016);
    expect(unrouted.state, isNot(AircraftFlightState.landingRollout));

    // 3. Reverse (180-deg wrong direction) approach must be rejected!
    final wrongHeading = goaGame.getRunwayLandingHeading(rwy22) + pi;
    final (wrongMatch, _, _, _) =
        goaGame.evaluateLandingMatch(unrouted, thresh22, wrongHeading);
    expect(wrongMatch, isFalse);

    // 4. Correct forward approach matches
    final (rightMatch, targetId, _, _) = goaGame.evaluateLandingMatch(
      unrouted,
      thresh22,
      goaGame.getRunwayLandingHeading(rwy22),
    );
    expect(rightMatch, isTrue);
    expect(targetId, '22');

    // 5. Level 12+ on non-takeoff airports must NOT activate fake 3rd-runway takeoffs
    final lvl12 = LevelRepository.getLevel(12); // VAAH (Ahmedabad)
    final lvlGame = IndianAtcGame(
      airport: AirportRepository.getAirportByCode(lvl12.airportCode),
      theme: const DaylightSatelliteRadarTheme(),
      gameMode: GameMode.level,
      levelData: lvl12,
      onStatsChanged: (_, _) {},
      onAtcRadioBroadcast: (_) {},
      onGameOver: (_) {},
      onLevelCompleted: (_, _) {},
    );
    lvlGame.onGameResize(Vector2(480, 800));
    await lvlGame.onLoad();
    expect(lvlGame.spawner.hasTakeoffRunway, isFalse);

    // 6. Delhi parallel runways have well-separated centers (>55px vertical separation)
    final delhi = AirportRepository.stages[5];
    final dCenter = const Offset(240, 400);
    final p0 = delhi.runways[0].getThresholdWorldPoint(dCenter);
    final p1 = delhi.runways[1].getThresholdWorldPoint(dCenter);
    final p2 = delhi.runways[2].getThresholdWorldPoint(dCenter);
    expect((p0 - p1).distance > 55.0, isTrue);
    expect((p1 - p2).distance > 55.0, isTrue);

    // 7. Off-screen outbound arrival turns smoothly back inward
    final stray = goaGame.aircraftList.first;
    goaGame.aircraftComponents[stray.id]!.position.setValues(-30, 400);
    stray.position = const Offset(-30, 400);
    stray.heading = pi; // Headed straight out left edge
    stray.path.clear();
    final initialHdg = stray.heading;
    for (int i = 0; i < 60; i++) {
      goaGame.update(0.016);
    }
    expect(stray.heading, isNot(closeTo(initialHdg, 0.2)));
    expect(stray.position.dx > -60.0, isTrue);
  });

  testWidgets(
      'Planes Control smooth route drawing: filters micro-pixel jitter, keeps live path synced, and flies smooth banked turns',
      (tester) async {
    // 1. Touch noise filter & subdivision unit verification
    final sampled = <Offset>[];
    const start = Offset(100, 300);
    CatmullRomSplineUtil.appendFilteredTouchPoint(sampled, start, const Offset(108, 300));
    // Sub-5px tremor must be ignored
    CatmullRomSplineUtil.appendFilteredTouchPoint(sampled, start, const Offset(110, 301));
    expect(sampled.length, 1);

    // Tiny backward hook (<12px reversal) must be rejected
    CatmullRomSplineUtil.appendFilteredTouchPoint(sampled, start, const Offset(116, 300));
    CatmullRomSplineUtil.appendFilteredTouchPoint(sampled, start, const Offset(110, 301));
    expect(sampled.length, 2);

    // Alternating +-3px pixel-staircase jitter gets visibly damped
    CatmullRomSplineUtil.appendFilteredTouchPoint(sampled, start, const Offset(124, 303));
    CatmullRomSplineUtil.appendFilteredTouchPoint(sampled, start, const Offset(132, 297));
    CatmullRomSplineUtil.appendFilteredTouchPoint(sampled, start, const Offset(140, 300));
    expect((sampled[2].dy - 300).abs(), lessThan(3.0));

    // Fast swipe (>14px jump) subdivides cleanly without angular chords
    CatmullRomSplineUtil.appendFilteredTouchPoint(sampled, start, const Offset(200, 340));
    expect(sampled.last, const Offset(200, 340));
    expect(sampled.length, greaterThan(8));

    // C1 midpoint Bezier builds cleanly for sparse and dense lengths
    expect(CatmullRomSplineUtil.buildSmoothSplinePath(start, sampled).getBounds().width,
        greaterThan(80.0));

    // 2. Live sync while moving & smooth forward-heading banking without crab-sliding
    tester.view.physicalSize = const Size(480, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final mumbai = AirportRepository.stages[2]; // VABB
    final game = IndianAtcGame(
      airport: mumbai,
      theme: const DaylightSatelliteRadarTheme(),
      onStatsChanged: (_, _) {},
      onAtcRadioBroadcast: (_) {},
      onGameOver: (_) {},
      onLevelCompleted: (_, _) {},
    );

    await tester.pumpWidget(
      MaterialApp(
        home: GestureDetector(
          onPanDown: (d) => game.handlePanDown(d.localPosition),
          onPanUpdate: (d) => game.handlePanUpdate(d.localPosition),
          onPanEnd: (_) => game.handlePanEnd(),
          onPanCancel: () => game.handlePanCancel(),
          child: GameWidget(game: game),
        ),
      ),
    );
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await tester.pump();

    final plane = game.aircraftList.firstWhere((p) => p.id == 'ZERO-101');
    final comp = game.aircraftComponents[plane.id]!;
    comp.position.setValues(260, 260);
    plane.position = const Offset(260, 260);
    plane.heading = 0.0; // Facing East

    // Move other planes out of separation range
    double yOff = 150;
    for (final other in game.aircraftList) {
      if (other.id != plane.id) {
        game.aircraftComponents[other.id]!.position.setValues(40, yOff);
        other.position = Offset(40, yOff);
        other.heading = pi;
        yOff += 180;
      }
    }

    // Start dragging a wide U-turn toward Runway 27 threshold (357.5, 400)
    final gesture = await tester.startGesture(const Offset(260, 260));
    await gesture.moveTo(const Offset(330, 270));
    await gesture.moveTo(const Offset(410, 320));

    // Plane moves while finger is still held down -> live drawing list MUST consume passed front points
    for (int f = 0; f < 15; f++) {
      game.update(0.016);
    }
    expect(game.activeDrawingPoints, equals(plane.path));
    final distToFirstAfterMove = (plane.path.first - plane.position).distance;
    expect(distToFirstAfterMove, lessThan(130.0));

    // Complete finger stroke to Runway 27 approach zone
    await gesture.moveTo(const Offset(415, 385));
    await gesture.moveTo(const Offset(375, 402));
    expect(game.isLiveDrawingMatchedLanding, isTrue);
    expect(game.liveMatchedTargetPos, isNotNull);

    await gesture.up();
    await tester.pump();

    // Smoothly track curved bank turn: heading must evolve gradually & position moves along nose
    double maxTurnPerFrame = 0.0;
    double prevHdg = plane.heading;
    Offset prevPos = plane.position;
    for (int f = 0; f < 80; f++) {
      game.update(0.016);
      if (plane.state == AircraftFlightState.landingRollout) break;
      final turnStep = CatmullRomSplineUtil.normalizeAngle(plane.heading - prevHdg).abs();
      if (turnStep > maxTurnPerFrame) maxTurnPerFrame = turnStep;

      final stepVec = plane.position - prevPos;
      if (stepVec.distance > 0.1) {
        final moveAngle = atan2(stepVec.dy, stepVec.dx);
        expect(
          CatmullRomSplineUtil.normalizeAngle(moveAngle - plane.heading).abs(),
          lessThan(0.01),
        );
      }
      prevHdg = plane.heading;
      prevPos = plane.position;
    }
    expect(maxTurnPerFrame, lessThanOrEqualTo(plane.maxTurnRate * 0.016 * 3.2 + 0.002));
  });

  test('New fleet spec: color-matched landings, 1000-unit speed scaling, 0/5/15/30 unlocks & 1-pt scoring',
      () async {
    // 1. Speed scaling matches 30 / 45 / 60 / 85 / 110 on 1000-unit width & scales to viewport
    expect(AircraftModel.scaleSpeedForWidth(30.0, 1000.0), 30.0);
    expect(AircraftModel.scaleSpeedForWidth(45.0, 1000.0), 45.0);
    expect(AircraftModel.scaleSpeedForWidth(60.0, 1000.0), 60.0);
    expect(AircraftModel.scaleSpeedForWidth(85.0, 1000.0), 85.0);
    expect(AircraftModel.scaleSpeedForWidth(110.0, 1000.0), 110.0);
    expect(AircraftModel.scaleSpeedForWidth(110.0, 500.0), closeTo(55.0, 0.01));

    // 2. Classic Landing unlock progression (0 / 10 / 25 / 50 landings)
    final mumbai = AirportRepository.stages[2]; // VABB: Red 09/27, Blue 14/32, Yellow H1, Purple H2
    final spawner = WaveSpawner(
      airport: mumbai,
      onDifficultyLevelUp: (_, _) {},
    );

    Set<AircraftCategory> sampleCategories() {
      final seen = <AircraftCategory>{};
      for (int i = 0; i < 60; i++) {
        spawner.update(7.0, const Size(1000, 800), 0, const [], (p) => seen.add(p.category));
        spawner.update(2.0, const Size(1000, 800), 0, const [], (p) => seen.add(p.category));
      }
      return seen;
    }

    final startCats = sampleCategories();
    expect(startCats.contains(AircraftCategory.wideBodyHeavy), isFalse);
    expect(startCats.contains(AircraftCategory.militaryFighter), isFalse);
    expect(startCats.contains(AircraftCategory.narrowBody), isFalse);

    spawner.onLandingRecorded(10);
    final at10Cats = sampleCategories();
    expect(at10Cats.contains(AircraftCategory.wideBodyHeavy), isTrue); // Antonov 225 unlocked
    expect(at10Cats.contains(AircraftCategory.militaryFighter), isFalse);

    spawner.onLandingRecorded(25);
    final at25Cats = sampleCategories();
    expect(at25Cats.contains(AircraftCategory.militaryFighter), isTrue); // F-14 Tomcat unlocked
    expect(at25Cats.contains(AircraftCategory.narrowBody), isFalse);

    spawner.onLandingRecorded(50);
    final at50Cats = sampleCategories();
    expect(at50Cats.contains(AircraftCategory.narrowBody), isTrue); // SR-71 unlocked

    // 3. Strict colour matching: Red plane lands ONLY on Red runway 27, rejected on Blue runway 14
    final game = IndianAtcGame(
      airport: mumbai,
      theme: const DaylightSatelliteRadarTheme(),
      onStatsChanged: (_, _) {},
      onAtcRadioBroadcast: (_) {},
      onGameOver: (_) {},
      onLevelCompleted: (_, _) {},
    );
    game.onGameResize(Vector2(480, 800));
    await game.onLoad();

    final redRwy = mumbai.runways[0]; // Red 09/27
    final blueRwy = mumbai.runways[1]; // Blue 14/32
    final depRwy = mumbai.runways[2]; // Neutral Departure 04R/22L
    final yellowPad = mumbai.helipads[0]; // Yellow H1
    final purplePad = mumbai.helipads[1]; // Purple H2

    // Distinct colors + unique accessibility shapes for Red/Blue/Yellow/Purple/Green
    expect(yellowPad.helipadColor.toARGB32(), isNot(purplePad.helipadColor.toARGB32()));
    final symbols = {
      AtcColors.symbolForColor(AtcColors.solidRed),
      AtcColors.symbolForColor(AtcColors.solidBlue),
      AtcColors.symbolForColor(AtcColors.solidYellow),
      AtcColors.symbolForColor(AtcColors.solidPurple),
      AtcColors.symbolForColor(AtcColors.solidGreen),
    };
    expect(symbols.length, 5);

    // Proportional smaller plane size & generous 46px+ touch radius
    final redZero = game.aircraftList.firstWhere((p) => p.id == 'ZERO-101');
    expect(redZero.wingspan, lessThanOrEqualTo(22.0));
    expect(redZero.primaryColor.toARGB32(), redRwy.runwayColor.toARGB32());

    // Wrong color (Blue runway vs Red plane) MUST fail!
    final blueThresh = game.getRunwayThresholdPoint(blueRwy);
    expect(depRwy.distanceToRunway(blueThresh, const Offset(240, 400)), greaterThan(100.0));
    final blueHdg = game.getRunwayLandingHeading(blueRwy);
    final (wrongColorMatch, _, _, _) = game.evaluateLandingMatch(redZero, blueThresh, blueHdg);
    expect(wrongColorMatch, isFalse);

    // Matching color (Red runway vs Red plane) succeeds!
    final redThresh = game.getRunwayThresholdPoint(redRwy);
    final redHdg = game.getRunwayLandingHeading(redRwy);
    final (rightColorMatch, _, _, _) = game.evaluateLandingMatch(redZero, redThresh, redHdg);
    expect(rightColorMatch, isTrue);

    // Helipad color matching: Yellow Apache lands on Yellow H1, rejected on Purple H2
    final yellowHelo = game.aircraftList.firstWhere((p) => p.id == 'AH64-102');
    expect(yellowHelo.wingspan, lessThanOrEqualTo(20.0));
    expect(yellowHelo.primaryColor.toARGB32(), yellowPad.helipadColor.toARGB32());
    const center = Offset(240, 400);
    final (badPadMatch, _, _, _) =
        game.evaluateLandingMatch(yellowHelo, center + purplePad.offset, null);
    final (goodPadMatch, _, _, _) =
        game.evaluateLandingMatch(yellowHelo, center + yellowPad.offset, null);
    expect(badPadMatch, isFalse);
    expect(goodPadMatch, isTrue);

    // 4. Warning event counter increments ONCE per distinct <=80u conflict & hysteresis resets >85u
    final zero2 = game.aircraftList.firstWhere((p) => p.id == 'ZERO-103');
    game.aircraftComponents[redZero.id]!.position.setValues(200, 200);
    redZero.position = const Offset(200, 200);
    game.aircraftComponents[zero2.id]!.position.setValues(260, 200);
    zero2.position = const Offset(260, 200); // 60u separation -> inside 80u warning range
    game.update(0.001);
    expect(game.warningsReceived, 1);
    game.update(0.001); // Same conflict episode does NOT double-count!
    expect(game.warningsReceived, 1);
    game.aircraftComponents[zero2.id]!.position.setValues(320, 200);
    zero2.position = const Offset(320, 200); // > 85u ends episode
    game.update(0.001);
    game.aircraftComponents[zero2.id]!.position.setValues(265, 200);
    zero2.position = const Offset(265, 200); // Re-entering counts as new warning event
    game.update(0.001);
    expect(game.warningsReceived, 2);

    // Touch radius accepts finger tap up to 46px away cleanly
    game.handlePanDown(redZero.position - const Offset(45.0, 0.0));
    expect(game.selectedAircraft, redZero);
    game.handlePanCancel();

    // Bottom edge warning indicators stay clear of bottom-left x1 and bottom-right pause buttons
    for (int i = 0; i < 40; i++) {
      spawner.update(1.0, const Size(360, 780), 0, const [], (_) {});
      for (final alert in spawner.pendingAlerts) {
        final pos = alert.indicatorPos;
        final hitsBottomLeft = pos.dx < 105 && pos.dy > 690;
        final hitsBottomRight = pos.dx > 255 && pos.dy > 690;
        expect(hitsBottomLeft, isFalse);
        expect(hitsBottomRight, isFalse);
      }
    }
  });

  testWidgets('Clean gameplay HUD: single bottom controls, settings menu, large score & 3s radio auto-hide',
      (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final themeCtrl = RadarThemeController();
    await tester.pumpWidget(
      RadarThemeScope(
        controller: themeCtrl,
        child: MaterialApp(
          home: AtcGameplayScreen(airport: AirportRepository.stages[2]),
        ),
      ),
    );
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
    await tester.pump();

    // Only one pause icon (bottom) & one x1 speed toggle (bottom); no OPS/WIND/RWY/LIGHT clutter
    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
    expect(find.text('x1'), findsOneWidget);
    expect(find.text('1X'), findsNothing);
    expect(find.text('LIGHT'), findsNothing);
    expect(find.textContaining('OPS:'), findsNothing);
    expect(find.textContaining('WIND'), findsNothing);
    expect(find.textContaining('RWY '), findsNothing);
    expect(find.text('SCORE'), findsOneWidget);

    // Radio message banner is visible on launch, then auto-hides after ~3 seconds
    expect(find.textContaining('radar sector active'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('radar sector active'), findsNothing);

    // Tapping top-right Settings gear opens SETTINGS menu with Light/Dark toggle
    await tester.tap(find.byIcon(Icons.settings_rounded));
    await tester.pumpAndSettle();
    expect(find.text('SETTINGS'), findsOneWidget);
    expect(find.text('Light Mode'), findsOneWidget);

    await tester.tap(find.text('Light Mode'));
    await tester.pumpAndSettle();
    expect(find.text('Dark Mode'), findsOneWidget);
  });
}

