import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:indian_atc/core/math/hitbox_util.dart';
import 'package:indian_atc/core/theme/atc_colors.dart';
import 'package:indian_atc/core/theme/radar_theme.dart';
import 'package:indian_atc/data/models/aircraft.dart';
import 'package:indian_atc/data/models/airport.dart';
import 'package:indian_atc/data/repositories/airport_repository.dart';
import 'package:indian_atc/game/components/aircraft_component.dart';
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

  test('Hitbox collision requires ACTUAL physical overlap (reproducing user screenshot)', () {
    // Aircraft 1: Blue IndiGo A320 on Runway 28, heading 1.57 (pointing down)
    final plane1 = AircraftModel(
      id: '6E-101',
      callsign: 'IndiGo 101',
      flightNumber: '6E 101',
      airlineName: 'IndiGo',
      aircraftType: 'A320',
      category: AircraftCategory.narrowBody,
      position: const Offset(300.0, 300.0),
      heading: 1.57,
      speed: 35.0,
      maxTurnRate: 1.5,
      wingspan: 26.0,
      primaryColor: AtcColors.solidBlue,
      secondaryColor: AtcColors.solidBlue,
      assignedRunway: '28',
      state: AircraftFlightState.landingRollout,
    );

    // Aircraft 2: Orange SpiceJet Q400 approaching Runway 28, ~40px behind plane 1
    // (This reproduces the exact situation in the user's screenshot)
    final plane2 = AircraftModel(
      id: 'SG-202',
      callsign: 'SpiceJet 202',
      flightNumber: 'SG 202',
      airlineName: 'SpiceJet',
      aircraftType: 'Q400',
      category: AircraftCategory.turboprop,
      position: const Offset(300.0, 260.0), // 40px gap
      heading: 1.57,
      speed: 20.0,
      maxTurnRate: 2.0,
      wingspan: 22.0,
      primaryColor: AtcColors.solidOrange,
      secondaryColor: AtcColors.solidOrange,
      assignedRunway: '28',
      state: AircraftFlightState.airborne,
      isLandingRoute: true,
    );

    // In user's screenshot, distance is ~40px: NO physical hitbox overlap!
    expect((plane1.position - plane2.position).distance, 40.0);
    expect(HitboxUtil.hasActualHitboxOverlap(plane1, plane2), isFalse);

    // When aircraft physically collide (nose touches tail at 12px separation):
    plane2.position = const Offset(300.0, 288.0); // 12px distance
    expect(HitboxUtil.hasActualHitboxOverlap(plane1, plane2), isTrue);
  });

  test('Airplane Landing Animation: Smooth rotation interpolation, flare scale, and configurable duration', () {
    // IndiGo A320 with configured duration 2.2s
    final airliner = AircraftModel(
      id: '6E-TEST',
      callsign: 'IndiGo',
      flightNumber: '6E 202',
      airlineName: 'IndiGo',
      aircraftType: 'A320',
      category: AircraftCategory.narrowBody,
      position: const Offset(100.0, 100.0),
      heading: 1.2, // Approaching at an angle
      speed: 35.0,
      maxTurnRate: 1.5,
      wingspan: 26.0,
      primaryColor: AtcColors.solidBlue,
      secondaryColor: AtcColors.solidBlue,
      assignedRunway: '28',
      state: AircraftFlightState.landingRollout,
      landingStartHeading: 1.2,
      targetRunwayHeading: 1.5708, // Runway heading (pi/2)
      landingTimer: 0.0,
      aircraftScale: 1.0,
    );

    // Configured duration for Commercial Airliner
    expect(airliner.landingDuration, 2.2);

    bool rolloutDone = false;
    final comp = AircraftComponent(
      model: airliner,
      theme: const DaylightSatelliteRadarTheme(),
      onRolloutCompleted: (plane) {
        rolloutDone = true;
      },
    );

    // At start: scale 1.0, heading 1.2
    expect(airliner.aircraftScale, 1.0);
    expect(airliner.heading, 1.2);

    // Update by 0.3s (midway through touchdown flare, < 0.4 * 2.2s = 0.88s)
    comp.update(0.3);

    // 1. Heading has smoothly interpolated towards runway heading (no sudden snap!)
    expect(airliner.heading > 1.2, isTrue);
    expect(airliner.heading < 1.5708, isTrue);

    // 2. Perspective touchdown flare & shrink: scale has smoothly decreased
    expect(airliner.aircraftScale < 1.0, isTrue);
    expect(airliner.aircraftScale >= 0.58, isTrue);

    // 3. Position has moved forward continuously (no teleportation)
    expect(airliner.position.dx > 100.0 || airliner.position.dy > 100.0, isTrue);
    expect(rolloutDone, isFalse);

    // Advance to end of landing animation (total 2.2s)
    comp.update(1.95);

    expect(rolloutDone, isTrue);
    expect(airliner.state, AircraftFlightState.landed);
    expect(airliner.heading, 1.5708);
    expect(airliner.aircraftScale, closeTo(0.58, 0.01));
    expect(airliner.opacity, 0.0);
  });

  test('Aircraft Landing Durations are configurable by aircraft type (1.5 - 3.0s)', () {
    final fighter = AircraftModel(
      id: 'F1',
      callsign: 'IAF',
      flightNumber: 'IAF 1',
      airlineName: 'IAF',
      aircraftType: 'Su-30MKI',
      category: AircraftCategory.militaryFighter,
      position: Offset.zero,
      heading: 0,
      speed: 45.0,
      maxTurnRate: 2.6,
      wingspan: 22.0,
      primaryColor: Colors.black,
      secondaryColor: Colors.black,
      assignedRunway: '28',
    );
    expect(fighter.landingDuration, 1.6); // 1.6s

    final turboprop = AircraftModel(
      id: 'Q1',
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
      secondaryColor: Colors.orange,
      assignedRunway: '28',
    );
    expect(turboprop.landingDuration, 1.8); // 1.8s

    final commercial = AircraftModel(
      id: 'C1',
      callsign: 'IndiGo',
      flightNumber: '6E 1',
      airlineName: 'IndiGo',
      aircraftType: 'A320',
      category: AircraftCategory.narrowBody,
      position: Offset.zero,
      heading: 0,
      speed: 35.0,
      maxTurnRate: 1.5,
      wingspan: 26.0,
      primaryColor: Colors.blue,
      secondaryColor: Colors.blue,
      assignedRunway: '28',
    );
    expect(commercial.landingDuration, 2.2); // 2.2s

    final heavy = AircraftModel(
      id: 'H1',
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
      primaryColor: Colors.blue,
      secondaryColor: Colors.blue,
      assignedRunway: '28',
    );
    expect(heavy.landingDuration, 2.8); // 2.8s
  });

  test('Drawn path to runway triggers landing match, touchdown, rollout, and successful score completion', () async {
    final airport = AirportRepository.stages[3]; // Pune Airport (PNQ) - single runway 10/28
    final rwy = airport.runways.first; // Runway 10/28, activeThreshold '28'

    final game = IndianAtcGame(
      airport: airport,
      theme: const DaylightSatelliteRadarTheme(),
      onStatsChanged: (_, _) {},
      onGameOver: (_) {},
      onLevelCompleted: (_, _) {},
      onAtcRadioBroadcast: (_) {},
    );
    game.onGameResize(Vector2(800, 600));
    await game.onLoad();

    // Active threshold for 28 is at positive end
    expect(rwy.isThresholdAtPositiveEnd, isTrue);
    final thresholdWorldPos = game.getRunwayThresholdPoint(rwy);
    final landingHdg = game.getRunwayLandingHeading(rwy);

    // Create plane entering airspace
    final plane = AircraftModel(
      id: '6E-PUNE',
      callsign: 'IndiGo 505',
      flightNumber: '6E 505',
      airlineName: 'IndiGo',
      aircraftType: 'A320',
      category: AircraftCategory.narrowBody,
      position: const Offset(50.0, 50.0),
      heading: 1.0,
      speed: 35.0,
      maxTurnRate: 1.5,
      wingspan: 26.0,
      primaryColor: rwy.runwayColor,
      secondaryColor: rwy.runwayColor,
      assignedRunway: '28',
    );
    game.addAircraft(plane);

    // 1. User draws path towards runway threshold from side/angle
    final (match, targetId, targetPos, heading) =
        game.evaluateLandingMatch(plane, thresholdWorldPos + const Offset(15.0, -10.0), null);
    expect(match, isTrue);
    expect(targetId, '28');
    expect(targetPos, thresholdWorldPos);
    expect(heading, landingHdg);

    // User also draws to runway body (e.g. middle of runway): must match!
    final airportCenter = Offset(game.size.x / 2, game.size.y / 2);
    final midRunway = airportCenter + rwy.centerOffset;
    final (midMatch, midId, _, _) = game.evaluateLandingMatch(plane, midRunway, null);
    expect(midMatch, isTrue);
    expect(midId, '28');

    // 2. Assign path and lock to runway
    plane.isLandingRoute = true;
    plane.assignedRunway = '28';
    plane.isLockedToRunway = true;
    final threshOffset = thresholdWorldPos - const Offset(10.0, 10.0); // Within 24px threshold
    plane.position = threshOffset;
    game.aircraftComponents[plane.id]!.position.setValues(threshOffset.dx, threshOffset.dy);

    expect(game.successfulLandings, 0);
    expect(game.currentScore, 0);

    // 3. Update game simulation: plane arrives at threshold and touches down
    game.update(0.016);
    expect(plane.state, AircraftFlightState.landingRollout);
    expect(game.occupiedRunways[rwy.id]?.id, plane.id);

    // 4. While rolling out, an airborne plane flies nearby: Altitude separation ensures NO mid-air crash!
    final airbornePlane = AircraftModel(
      id: 'AIR-1',
      callsign: 'SpiceJet',
      flightNumber: 'SG 999',
      airlineName: 'SpiceJet',
      aircraftType: 'Q400',
      category: AircraftCategory.turboprop,
      position: plane.position + const Offset(5.0, 5.0), // Physically overlapping in 2D
      heading: 0,
      speed: 20.0,
      maxTurnRate: 2.0,
      wingspan: 22.0,
      primaryColor: Colors.orange,
      secondaryColor: Colors.orange,
      assignedRunway: '28',
      state: AircraftFlightState.airborne,
    );
    game.addAircraft(airbornePlane);

    game.update(0.016);
    // Game should NOT be over because airborne plane has altitude separation from rolling plane!
    expect(game.isGameOver, isFalse);
    expect(game.isCrashPending, isFalse);

    // 5. Complete rollout animation for landing plane
    final comp = game.aircraftComponents[plane.id]!;
    comp.update(plane.landingDuration + 0.1);

    // Landed success: operations & score incremented, and plane removed from active flight
    expect(game.successfulLandings, 1);
    expect(game.currentScore > 0, isTrue);
    expect(plane.state, AircraftFlightState.landed);
    expect(game.aircraftList.contains(plane), isFalse);

    // Post-landing: plane is stationary and does not move
    final lastPos = comp.position.clone();
    comp.update(0.5);
    expect(comp.position, lastPos);
  });
}

