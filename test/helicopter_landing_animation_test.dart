import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:indian_atc/core/theme/atc_colors.dart';
import 'package:indian_atc/core/theme/radar_theme.dart';
import 'package:indian_atc/data/models/aircraft.dart';
import 'package:indian_atc/data/models/level_data.dart';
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

  test('Helicopter smooth landing animation and helipad alignment', () {
    const padCenter = Offset(200.0, 300.0);
    const approachStart = Offset(185.0, 280.0);

    final helo = AircraftModel(
      id: 'PH-TEST-1',
      callsign: 'Pawan Hans',
      flightNumber: 'VT-PH1',
      airlineName: 'Pawan Hans',
      aircraftType: 'Helicopter',
      category: AircraftCategory.helicopter,
      position: approachStart,
      heading: 0.5,
      speed: 10.0,
      maxTurnRate: 4.5,
      wingspan: 18.0,
      primaryColor: AtcColors.solidRed,
      secondaryColor: AtcColors.solidRed,
      assignedRunway: 'H1',
      status: AircraftStatus.landing,
      state: AircraftFlightState.helicopterLanding,
      helipadLandingStart: approachStart,
      helipadCenter: padCenter,
      heloLandingTimer: 0.0,
      heloLandingDuration: 1.3,
      heloScale: 1.0,
      heloRotorSpeed: 32.0,
    );

    bool landedCallbackTriggered = false;
    final comp = AircraftComponent(
      model: helo,
      theme: const DaylightSatelliteRadarTheme(),
      onRolloutCompleted: (plane) {
        landedCallbackTriggered = true;
      },
    );

    // Initial state: At approach position, full altitude scale 1.0, max rotor speed 32.0
    expect(helo.position, approachStart);
    expect(helo.heloScale, 1.0);
    expect(helo.heloRotorSpeed, 32.0);

    // Mid-descent (t = 0.65s, exactly 50% of 1.3s duration)
    comp.update(0.65);

    // 1. Position has moved smoothly toward center (ease-in-out interpolated)
    expect(helo.position.dx > approachStart.dx, isTrue);
    expect(helo.position.dx < padCenter.dx, isTrue);
    expect(helo.position.dy > approachStart.dy, isTrue);
    expect(helo.position.dy < padCenter.dy, isTrue);

    // 2. Perspective descent: scale has decreased from 1.0 toward ground level (0.76)
    expect(helo.heloScale < 1.0, isTrue);
    expect(helo.heloScale > 0.76, isTrue);

    // 3. Rotor blade speed has reduced gradually
    expect(helo.heloRotorSpeed < 32.0, isTrue);
    expect(helo.heloRotorSpeed > 5.0, isTrue);
    expect(landedCallbackTriggered, isFalse);

    // Final touchdown settlement: update remaining 0.65s to reach 1.3s total
    comp.update(0.65);

    // 4. Completed landing animation
    expect(landedCallbackTriggered, isTrue);
    expect(helo.state, AircraftFlightState.landed);
    expect(helo.status, AircraftStatus.landed);

    // 5. Perfectly aligned at the exact center of the helipad
    expect((helo.position - padCenter).distance < 0.001, isTrue);
    expect(comp.position.x, closeTo(padCenter.dx, 0.001));
    expect(comp.position.y, closeTo(padCenter.dy, 0.001));

    // 6. Ground settled scale
    expect(helo.heloScale, 0.76);

    // 7. Post-Landing: remains positioned at the center of the helipad
    comp.update(1.0); // 1 second after landing
    expect(helo.position, padCenter);
    expect(comp.position.x, closeTo(padCenter.dx, 0.001));
    expect(comp.position.y, closeTo(padCenter.dy, 0.001));
    expect(helo.heloScale, 0.76);
    expect(helo.opacity, 1.0); // Remains fully visible and parked
  });

  test('Helicopter landing triggers touchdown scoring without premature removal', () async {
    final airport = AirportRepository.stages.first;
    const theme = DaylightSatelliteRadarTheme();

    int landingCount = 0;
    int currentScore = 0;

    final game = IndianAtcGame(
      airport: airport,
      theme: theme,
      gameMode: GameMode.classic,
      onStatsChanged: (landings, score) {
        landingCount = landings;
        currentScore = score;
      },
      onAtcRadioBroadcast: (_) {},
      onGameOver: (_) {},
      onLevelCompleted: (_, _) {},
    );

    game.onGameResize(Vector2(800, 600));
    await game.onLoad();

    final airportCenter = Offset(400, 300);
    final helipad = airport.helipads.first;
    final padWorldPos = airportCenter + helipad.offset;

    // Helicopter in approach within 20px of the helipad
    final helo = AircraftModel(
      id: 'PH-TOUCH-1',
      callsign: 'Pawan Hans',
      flightNumber: 'VT-PH9',
      airlineName: 'Pawan Hans',
      aircraftType: 'Helicopter',
      category: AircraftCategory.helicopter,
      position: padWorldPos + const Offset(12.0, -10.0),
      heading: 0.0,
      speed: 10.0,
      maxTurnRate: 4.5,
      wingspan: 18.0,
      primaryColor: helipad.helipadColor,
      secondaryColor: helipad.helipadColor,
      assignedRunway: helipad.id,
      isLandingRoute: true,
    );

    game.addAircraft(helo);

    // Run 1 frame of game update
    game.update(0.016);

    // Helicopter should now enter helicopterLanding state with pad marked occupied
    expect(helo.state, AircraftFlightState.helicopterLanding);
    expect(helo.status, AircraftStatus.landing);
    expect(game.occupiedRunways[helipad.id], helo);

    // Advance by 1.4s (landing animation completes)
    game.update(1.4);

    // Helicopter lands on pad: helicoptersLanded increments without counting toward airplane score/target
    expect(landingCount, 0);
    expect(currentScore, 0);
    expect(game.helicoptersLanded, 1);
    expect(game.planesLanded, 0);

    // IMPORTANT: Helicopter is NOT immediately deleted/removed!
    // It remains in aircraftList, positioned at the center of the helipad.
    expect(game.aircraftList.contains(helo), isTrue);
    expect(helo.state, AircraftFlightState.landed);
    expect((helo.position - padWorldPos).distance < 0.01, isTrue);
  });
}
