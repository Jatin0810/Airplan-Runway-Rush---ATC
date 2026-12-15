import 'dart:math';
import 'dart:ui' as ui;
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:indian_atc/core/audio/atc_sound_manager.dart';
import 'package:indian_atc/core/theme/radar_theme.dart';
import 'package:indian_atc/data/models/aircraft.dart';
import 'package:indian_atc/data/repositories/airport_repository.dart';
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
    AtcSoundManager().setMuted(true);
  });

  group('Speed Reduction (30% -> 0.7x) & Route Cleanup on Landing', () {
    test('All aircraft and helicopter speeds are reduced by 30% (0.7x baseline)', () {
      expect(AircraftModel.speedFactor, 0.7);
      expect(
        AircraftModel.defaultSpecSpeedForCategory(AircraftCategory.helicopter),
        closeTo(21.0, 0.001),
      );
      expect(
        AircraftModel.defaultSpecSpeedForCategory(AircraftCategory.turboprop),
        closeTo(31.5, 0.001),
      );
      expect(
        AircraftModel.defaultSpecSpeedForCategory(AircraftCategory.wideBodyHeavy),
        closeTo(42.0, 0.001),
      );
      expect(
        AircraftModel.defaultSpecSpeedForCategory(AircraftCategory.militaryFighter),
        closeTo(59.5, 0.001),
      );
      expect(
        AircraftModel.defaultSpecSpeedForCategory(AircraftCategory.narrowBody),
        closeTo(77.0, 0.001),
      );

      final mumbai = AirportRepository.stages[2];
      final spawner = WaveSpawner(
        airport: mumbai,
        onDifficultyLevelUp: (_, _) {},
      );
      spawner.onLandingRecorded(60); // Unlock all aircraft types

      final spawned = <AircraftModel>[];
      for (int i = 0; i < 80; i++) {
        spawner.update(7.0, const Size(1000, 800), 0, const [], spawned.add);
        spawner.update(2.1, const Size(1000, 800), 0, const [], spawned.add);
      }

      for (final p in spawned) {
        final expected = AircraftModel.defaultSpecSpeedForCategory(p.category);
        expect(p.specSpeed, closeTo(expected, 0.001));
        expect(p.speed, closeTo(expected, 0.001));
      }
    });

    testWidgets(
        'Helicopter clears drawn route completely on landing and gesture release cannot restore backup route',
        (tester) async {
      tester.view.physicalSize = const Size(480, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final mumbai = AirportRepository.stages[2]; // VABB: Yellow H1 at (-115, 70), Purple H2 at (105, -55)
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
          home: SizedBox(
            width: 480,
            height: 800,
            child: GameWidget(game: game),
          ),
        ),
      );
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
      await tester.pump();

      // Position starter helicopter cleanly outside H1 and draw a multi-point landing route
      final helo = game.aircraftList.firstWhere((p) => p.isHelicopter);
      final heloComp = game.aircraftComponents[helo.id]!;
      final h1World = Offset(240, 400) + mumbai.helipads.first.offset; // (125, 470)

      heloComp.position.setValues(65, 520);
      helo.position = const Offset(65, 520);
      helo.heading = -0.5;

      game.spawner.stopSpawning = true;
      // Move starter airplanes safely apart heading away so no mid-air crash freezes sim
      double otherY = 120.0;
      for (final other in game.aircraftList) {
        if (!other.isHelicopter) {
          game.aircraftComponents[other.id]!.position.setValues(430, otherY);
          other.position = Offset(430, otherY);
          other.heading = 0.0;
          otherY += 160.0;
        }
      }

      // 1. Player draws curved route all the way to H1 and releases
      game.handlePanDown(helo.position);
      game.handlePanUpdate(const Offset(80, 505));
      game.handlePanUpdate(const Offset(102, 488));
      game.handlePanUpdate(h1World);
      game.handlePanEnd();

      expect(helo.isLandingRoute, isTrue);
      expect(helo.path.isNotEmpty, isTrue);

      // 2. Simulate player accidentally touching/holding near helicopter right before touchdown
      // while helicopter flies into the 34px touchdown zone and begins helicopterLanding.
      game.handlePanDown(helo.position);
      expect(game.isDrawing, isTrue);
      expect(game.selectedAircraft?.id, helo.id);

      for (int i = 0; i < 320; i++) {
        game.update(0.03);
        if (helo.state == AircraftFlightState.helicopterLanding) {
          break;
        }
      }
      expect(helo.state, AircraftFlightState.helicopterLanding);
      expect(helo.path, isEmpty);
      expect(game.activeDrawingPoints, isEmpty);
      expect(game.isDrawing, isFalse);

      // Even if panUpdate/panEnd/panCancel fire late after landing started, route must NEVER reappear
      game.handlePanUpdate(const Offset(60, 540));
      game.handlePanEnd();
      game.handlePanCancel();
      expect(helo.path, isEmpty);
      expect(game.activeDrawingPoints, isEmpty);

      // Finish helicopter landing dwell into landed state
      for (int i = 0; i < 80; i++) {
        game.update(0.03);
        if (helo.state == AircraftFlightState.landed) break;
      }
      expect(helo.state, AircraftFlightState.landed);
      expect(helo.path, isEmpty);

      // Verify FlightPathComponent renders ZERO pixels for landed/landing aircraft
      // even if a stale route list is ever present on the model.
      helo.path = [const Offset(65, 520), h1World];
      game.aircraftList.removeWhere((p) => p.id != helo.id);
      game.spawner.pendingAlerts.clear();
      game.stormClouds.clear();

      final byteCount = await tester.runAsync(() async {
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        game.pathComponent.render(canvas);
        final picture = recorder.endRecording();
        final image = await picture.toImage(480, 800);
        final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        int nonZeroAlpha = 0;
        if (data != null) {
          final bytes = data.buffer.asUint8List();
          for (int idx = 3; idx < bytes.length; idx += 4) {
            if (bytes[idx] != 0) nonZeroAlpha++;
          }
        }
        image.dispose();
        picture.dispose();
        return nonZeroAlpha;
      });
      expect(byteCount, 0);
    });

    testWidgets(
        'Airplane clears drawn route immediately upon landingRollout and panEnd cannot restore backup',
        (tester) async {
      tester.view.physicalSize = const Size(480, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final mumbai = AirportRepository.stages[2]; // VABB Red Runway 09/27 threshold (357.5, 400)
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
          home: SizedBox(
            width: 480,
            height: 800,
            child: GameWidget(game: game),
          ),
        ),
      );
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
      await tester.pump();

      final plane = game.aircraftList.firstWhere((p) => p.id == 'ZERO-101');
      final comp = game.aircraftComponents[plane.id]!;
      comp.position.setValues(405, 408);
      plane.position = const Offset(405, 408);
      plane.heading = pi;

      game.spawner.stopSpawning = true;
      double otherY = 120.0;
      for (final other in game.aircraftList) {
        if (other.id != plane.id) {
          game.aircraftComponents[other.id]!.position.setValues(60, otherY);
          other.position = Offset(60, otherY);
          other.heading = pi;
          otherY += 160.0;
        }
      }

      game.handlePanDown(plane.position);
      game.handlePanUpdate(const Offset(390, 404));
      game.handlePanUpdate(const Offset(374, 402));
      game.handlePanUpdate(const Offset(358, 400));
      game.handlePanEnd();
      expect(plane.isLandingRoute, isTrue);

      // Simulate touching plane right before threshold touchdown and releasing after touchdown
      game.handlePanDown(plane.position);
      for (int i = 0; i < 200; i++) {
        game.update(0.03);
        if (plane.state == AircraftFlightState.landingRollout) break;
      }
      expect(plane.state, AircraftFlightState.landingRollout);
      expect(plane.path, isEmpty);
      expect(game.isDrawing, isFalse);

      game.handlePanUpdate(const Offset(430, 460));
      game.handlePanEnd();
      game.handlePanCancel();

      expect(plane.path, isEmpty);
      expect(game.activeDrawingPoints, isEmpty);
      expect(plane.state, AircraftFlightState.landingRollout);
    });
  });
}
