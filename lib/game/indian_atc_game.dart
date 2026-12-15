import 'dart:math';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import '../../core/audio/atc_sound_manager.dart';
import '../../core/math/catmull_rom.dart';
import '../../core/math/hitbox_util.dart';
import '../../core/theme/atc_colors.dart';
import '../../core/theme/radar_theme.dart';
import '../../data/models/aircraft.dart';
import '../../data/models/airport.dart';
import '../../data/models/level_data.dart';
import '../../data/repositories/level_repository.dart';
import 'components/aircraft_component.dart';
import 'components/airport_component.dart';
import 'components/flight_path_component.dart';
import 'controllers/wave_spawner.dart';

/// Central Flame game loop implementing authentic Air Traffic Control rules:
/// 1. Aircraft spawning from all map edges with anti-overlap spacing
/// 2. Vector path drawing with runway matching & compatibility validation
/// 3. Speed management with authentic aircraft speeds (Commercial, Fighter, Small, Helicopter, Cargo)
/// 4. Multi-layer collision detection:
///    - Aircraft-to-aircraft: Safe (>80px), Warning (50-80px), Critical (25-50px), Crash (<25px)
///    - Aircraft-to-obstacle: Towers, buildings, mountains, restricted airspace
///    - Runway occupancy: Never allow two aircraft to land on the same runway simultaneously
///    - Path intersection: Predict arrival times at intersections and warn on time conflict
/// 5. Fuel management: Limited fuel, emergency low fuel state, crash on fuel exhaustion
/// 6. Smooth gradual turning (no teleporting, gradual angular velocity)
/// 7. Increased simultaneous aircraft traffic for rush hour gameplay
class IndianAtcGame extends FlameGame {
  final AirportData airport;
  final GameMode gameMode;
  final LevelData? levelData;
  final bool isStageChallenge;
  RadarTheme theme;

  final void Function(int landings, int score) onStatsChanged;
  final void Function(String message) onAtcRadioBroadcast;
  final void Function(String reason) onGameOver;
  final void Function(int stars, int score) onLevelCompleted;

  late AirportComponent airportComponent;
  late FlightPathComponent pathComponent;
  late WaveSpawner spawner;

  final List<AircraftModel> aircraftList = [];
  final Map<String, AircraftComponent> aircraftComponents = {};

  AircraftModel? selectedAircraft;
  final List<Offset> activeDrawingPoints = [];
  bool isDrawing = false;
  bool isLiveDrawingMatchedLanding = false;
  Offset? liveMatchedTargetPos;
  double? liveMatchedTargetHeading;

  // Route drawing backup for tap-without-drag / gesture cancel safety
  List<Offset> _backupPath = [];
  bool _backupIsLandingRoute = false;
  bool _backupIsLockedToRunway = false;
  String _backupAssignedRunway = '';
  AircraftStatus _backupStatus = AircraftStatus.flying;
  bool _hasMovedPastSlop = false;
  Offset? _panDownPos;

  // Track runway occupancy & dynamic Chapter hazards
  final Map<String, AircraftModel> occupiedRunways = {};
  final Set<String> reversedRunwayIds = {};
  final Set<String> closedRunwayIds = {};
  final List<StormCloud> stormClouds = [];
  final Set<String> _activeWarningPairs = {};

  double _windShiftTimer = 35.0;
  bool _windShiftWarned = false;
  double _closureTimer = 38.0;
  bool _closureWarned = false;
  String? _activeClosedRunwayId;
  double _closureRemaining = 0.0;

  int planesLanded = 0; // Airplanes only (adds +1 score & advances level targets)
  int helicoptersLanded = 0; // Separate airport operations counter (0 points)
  int warningsReceived = 0; // Distinct conflict episodes entering <= 80 units
  int previousClassicBest = 0;
  int get successfulLandings => planesLanded;
  int currentScore = 0;
  bool isGameOver = false;
  bool isCrashPending = false;
  double _crashDelayTimer = 0.0;
  String _pendingGameOverReason = '';
  bool isPaused = false;
  double gameSpeed = 1.0;
  double _tcasAudioCooldown = 0.0;
  double _fuelWarningCooldown = 0.0;

  static const double topHudSafeY = 92.0;

  IndianAtcGame({
    required this.airport,
    required this.theme,
    this.gameMode = GameMode.classic,
    this.levelData,
    this.isStageChallenge = false,
    required this.onStatsChanged,
    required this.onAtcRadioBroadcast,
    required this.onGameOver,
    required this.onLevelCompleted,
  });

  @override
  Color backgroundColor() => theme.airspaceBackground;

  void toggleGameSpeed() {
    gameSpeed = gameSpeed == 1.0 ? 2.0 : 1.0;
  }

  void setGameSpeed(double speed) {
    gameSpeed = speed;
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    final center = size / 2;

    previousClassicBest = GameProgressManager().classicHighScore;

    // 1. Airport Geometry Component
    airportComponent = AirportComponent(
      airport: airport,
      theme: theme,
      position: center,
      viewportSize: size,
      getOccupiedRunways: () => occupiedRunways.keys.toSet(),
      getReversedRunways: () => reversedRunwayIds,
      getClosedRunways: () => closedRunwayIds,
    );
    add(airportComponent);

    // 2. Flight Path Renderer Component with incoming edge alerts & storm clouds
    pathComponent = FlightPathComponent(
      getAircraftList: () => aircraftList,
      getSelectedAircraft: () => selectedAircraft,
      getActiveDrawingPath: () => activeDrawingPoints,
      isCurrentPathLandingMatch: () => isLiveDrawingMatchedLanding,
      getIsActivelyDrawing: () => isDrawing && _hasMovedPastSlop,
      getLiveMatchedTargetPos: () => liveMatchedTargetPos,
      getLiveMatchedTargetHeading: () => liveMatchedTargetHeading,
      getPendingAlerts: () => spawner.pendingAlerts,
      getStormClouds: () => stormClouds,
      theme: theme,
    );
    add(pathComponent);

    // Initialize Chapter 6 & 10 storm clouds if active
    if (gameMode == GameMode.level && (levelData?.hasStormClouds ?? false)) {
      _initStormClouds();
    }

    // 3. Progressive Wave Spawner (High density traffic with specified speeds)
    spawner = WaveSpawner(
      airport: airport,
      gameMode: gameMode,
      levelData: levelData,
      onDifficultyLevelUp: (level, title) {
        broadcastAndSpeak('SECTOR ALERT: $title');
        AtcSoundManager().playVectorAssigned();
      },
    );

    // Initial starting traffic (Spawns starter planes/helos matching mode)
    _spawnInitialAircraftFleet();

    final modeTitle = gameMode == GameMode.level
        ? (levelData?.tutorialHint ??
            'Level ${levelData?.levelNumber ?? 1}: Land ${levelData?.targetLandings ?? airport.targetLandings} planes.')
        : '${airport.iata} Airspace: High-density radar sector active. Maintain separation.';
    broadcastAndSpeak(modeTitle);
  }

  void _initStormClouds() {
    stormClouds.clear();
    final w = size.x > 0 ? size.x : 420.0;
    final h = size.y > 0 ? size.y : 780.0;
    stormClouds.addAll([
      StormCloud(position: Offset(w * 0.25, h * 0.34), velocity: const Offset(9, 4), radius: 44),
      StormCloud(position: Offset(w * 0.72, h * 0.60), velocity: const Offset(-8, -5), radius: 46),
    ]);
  }

  void broadcastAndSpeak(String message, {bool speak = true}) {
    onAtcRadioBroadcast(message);
    if (speak) {
      AtcSoundManager().speakAtcCallout(message);
    }
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (size.x > 0) {
      for (final plane in aircraftList) {
        if (plane.specSpeed > 0) {
          plane.speed = AircraftModel.scaleSpeedForWidth(plane.specSpeed, size.x);
        }
      }
    }
  }

  /// Spawns starter traffic matching the Start unlock tier (A6M Zero + Apache AH-64)
  /// coloured to match active airport runways and helipads.
  void _spawnInitialAircraftFleet() {
    final centerX = size.x / 2;
    final centerY = size.y / 2;
    final arrivalRunways = airport.runways.where((r) => !r.isTakeoffOnly).toList();
    final rwy0 = arrivalRunways.isNotEmpty ? arrivalRunways.first : airport.runways.first;

    // 1. Primary Propeller A6M Zero matching Primary Runway color (30% reduced baseline)
    final p1StartY = (size.y > topHudSafeY + 140)
        ? max(topHudSafeY + 28.0, size.y * 0.25)
        : size.y * 0.25;
    final zero1SpecSpeed =
        AircraftModel.defaultSpecSpeedForCategory(AircraftCategory.turboprop);
    final zero1Speed = AircraftModel.scaleSpeedForWidth(zero1SpecSpeed, size.x);
    final zero1 = AircraftModel(
      id: 'ZERO-101',
      callsign: 'A6M Zero',
      flightNumber: 'A6M-101',
      airlineName: 'A6M Zero',
      aircraftType: 'A6M Zero',
      category: AircraftCategory.turboprop,
      position: Offset(size.x + 12.0, p1StartY),
      heading: atan2(centerY - p1StartY, centerX - (size.x + 12.0)),
      speed: zero1Speed,
      specSpeed: zero1SpecSpeed,
      maxSpeed: zero1Speed,
      maxTurnRate: 2.1,
      wingspan: 19.0,
      primaryColor: rwy0.runwayColor,
      secondaryColor: rwy0.runwayColor,
      assignedRunway: rwy0.activeThresholdId,
      maxFuel: 180.0,
      currentFuel: 180.0,
      minRunwayLength: 120.0,
      status: AircraftStatus.flying,
    );
    addAircraft(zero1);

    // 2. Apache AH-64 Helicopter matching Helipad H1 color (only when helicopters unlocked!)
    final heloAllowed = gameMode != GameMode.level ||
        (levelData?.allowedCategories.contains(AircraftCategory.helicopter) ?? true);
    if (airport.helipads.isNotEmpty && heloAllowed) {
      final pad0 = airport.helipads.first;
      final p2StartY = (size.y > topHudSafeY + 140)
          ? max(topHudSafeY + 35.0, size.y * 0.72)
          : size.y * 0.72;
      final heloSpecSpeed =
          AircraftModel.defaultSpecSpeedForCategory(AircraftCategory.helicopter);
      final heloSpeed = AircraftModel.scaleSpeedForWidth(heloSpecSpeed, size.x);
      final helo = AircraftModel(
        id: 'AH64-102',
        callsign: 'Apache AH-64',
        flightNumber: 'AH-102',
        airlineName: 'Apache',
        aircraftType: 'Apache AH-64',
        category: AircraftCategory.helicopter,
        position: Offset(-14.0, p2StartY),
        heading: atan2(centerY - p2StartY, centerX - (-14.0)),
        speed: heloSpeed,
        specSpeed: heloSpecSpeed,
        maxSpeed: heloSpeed,
        maxTurnRate: 4.2,
        wingspan: 17.0,
        primaryColor: pad0.helipadColor,
        secondaryColor: pad0.helipadColor,
        assignedRunway: pad0.id,
        rolloutTotalDistance: 12.0,
        maxFuel: 180.0,
        currentFuel: 180.0,
        status: AircraftStatus.flying,
      );
      addAircraft(helo);
    }

    // 3. Multi-runway hub airports open with a 2nd A6M Zero matched to the 2nd runway color
    if (arrivalRunways.length >= 2) {
      final rwy1 = arrivalRunways[1];
      final thirdSpecSpeed =
          AircraftModel.defaultSpecSpeedForCategory(AircraftCategory.turboprop);
      final thirdSpeed = AircraftModel.scaleSpeedForWidth(thirdSpecSpeed, size.x);
      final leftEdgeY = (size.y > topHudSafeY + 140)
          ? max(topHudSafeY + 40.0, size.y * 0.40)
          : size.y * 0.40;
      final zero2 = AircraftModel(
        id: 'ZERO-103',
        callsign: 'A6M Zero',
        flightNumber: 'A6M-103',
        airlineName: 'A6M Zero',
        aircraftType: 'A6M Zero',
        category: AircraftCategory.turboprop,
        position: Offset(-14.0, leftEdgeY),
        heading: atan2(centerY - leftEdgeY, centerX - (-14.0)),
        speed: thirdSpeed,
        specSpeed: thirdSpecSpeed,
        maxSpeed: thirdSpeed,
        maxTurnRate: 2.1,
        wingspan: 19.0,
        primaryColor: rwy1.runwayColor,
        secondaryColor: rwy1.runwayColor,
        assignedRunway: rwy1.activeThresholdId,
        maxFuel: 180.0,
        currentFuel: 180.0,
        minRunwayLength: 120.0,
        status: AircraftStatus.flying,
      );
      addAircraft(zero2);
    }
  }

  void addAircraft(AircraftModel model) {
    aircraftList.add(model);
    final comp = AircraftComponent(
      model: model,
      theme: theme,
      onRolloutCompleted: (plane) {
        _finalizeLandingSuccess(plane);
      },
      onHelicopterParkedCompleted: (plane) {
        occupiedRunways.removeWhere((_, p) => p.id == plane.id);
        removeAircraft(plane);
      },
    );
    aircraftComponents[model.id] = comp;
    add(comp);
  }

  void removeAircraft(AircraftModel model) {
    aircraftList.remove(model);
    final comp = aircraftComponents.remove(model.id);
    if (comp != null) {
      remove(comp);
    }
    // Release any runway occupied by this aircraft
    occupiedRunways.removeWhere((_, plane) => plane.id == model.id);
  }

  void updateTheme(RadarTheme newTheme) {
    theme = newTheme;
    airportComponent.updateTheme(newTheme);
    pathComponent.updateTheme(newTheme);
    for (final comp in aircraftComponents.values) {
      comp.updateTheme(newTheme);
    }
  }

  void pauseGame() {
    isPaused = true;
    paused = true;
  }

  void resumeGame() {
    isPaused = false;
    paused = false;
  }

  @override
  void update(double dt) {
    if (isPaused) return;

    // When aircraft crash, freeze non-crashed planes and blink explosion for 2.5s real time
    if (isCrashPending) {
      _crashDelayTimer -= dt;
      for (final p in aircraftList) {
        if (p.state == AircraftFlightState.crashed) {
          aircraftComponents[p.id]?.update(dt);
        }
      }
      if (_crashDelayTimer <= 0.0) {
        isCrashPending = false;
        onGameOver(_pendingGameOverReason);
      }
      return;
    }

    if (isGameOver) return;

    final effectiveDt = dt * gameSpeed;
    super.update(effectiveDt);

    // Keep activeDrawingPoints live-synced as selected aircraft advances along drawn points,
    // or abort immediately if selected aircraft entered landing/landed/crashed state.
    if (selectedAircraft != null && _isNonEditableState(selectedAircraft!)) {
      selectedAircraft!.path.clear();
      _clearDrawingSession(selectedAircraft!);
    } else if (isDrawing && _hasMovedPastSlop && selectedAircraft != null) {
      activeDrawingPoints
        ..clear()
        ..addAll(selectedAircraft!.path);
    }

    if (_tcasAudioCooldown > 0) {
      _tcasAudioCooldown = max(0.0, _tcasAudioCooldown - effectiveDt);
    }
    if (_fuelWarningCooldown > 0) {
      _fuelWarningCooldown = max(0.0, _fuelWarningCooldown - effectiveDt);
    }

    // 1. Spawner tick with active aircraft count and positions for anti-overlap
    final activePositions = aircraftList.map((p) => p.position).toList();
    spawner.update(
      effectiveDt,
      Size(size.x, size.y),
      aircraftList.length,
      activePositions,
      (newPlane) {
        addAircraft(newPlane);
        final arrivalMsg = AtcSoundManager().buildArrivalCallout(
          airline: newPlane.airlineName,
          flightNumber: newPlane.flightNumber,
        );
        broadcastAndSpeak(arrivalMsg);
      },
      onSpawnTakeoff: (departurePlane) {
        addAircraft(departurePlane);
        broadcastAndSpeak(
          'Departure: ${departurePlane.airlineName} ${departurePlane.flightNumber} rolling Runway ${departurePlane.assignedRunway}. Airborne outbound.',
        );
      },
      topMargin: topHudSafeY,
    );

    // 2. Fuel Management simulation
    _evaluateFuelManagement(effectiveDt);
    if (isGameOver) return;

    // 3. Multi-layer Collision Detection:
    // Layer 1: Aircraft-to-aircraft separation & mid-air collisions
    _evaluateAircraftSeparation();
    if (isGameOver) return;

    // Layer 2: Aircraft-to-obstacle collision (towers, mountains, restricted airspace)
    _evaluateObstacleCollisions();
    if (isGameOver) return;

    // Layer 3: Runway Occupancy enforcement & touchdown
    _evaluateRunwayOccupancyAndLandings(effectiveDt);
    if (isGameOver) return;

    // 4. Departure aircraft exit, stray arrival turn-back & Chapter hazards
    _evaluateDeparturesExit();
    _evaluateOffscreenArrivals(effectiveDt);
    _updateChapterHazards(effectiveDt);
    _checkVictoryCondition();
  }

  void _updateChapterHazards(double dt) {
    if (gameMode != GameMode.level || levelData == null || isGameOver) return;

    // Storm clouds movement & containment check
    if (levelData!.hasStormClouds && stormClouds.isNotEmpty) {
      for (final cloud in stormClouds) {
        cloud.position += cloud.velocity * dt;
        if (cloud.position.dx < 60 || cloud.position.dx > size.x - 60) {
          cloud.velocity = Offset(-cloud.velocity.dx, cloud.velocity.dy);
        }
        if (cloud.position.dy < topHudSafeY + 50 || cloud.position.dy > size.y - 90) {
          cloud.velocity = Offset(cloud.velocity.dx, -cloud.velocity.dy);
        }
      }
      for (final plane in aircraftList) {
        plane.isInStormCloud = stormClouds.any(
          (c) => (plane.position - c.position).distance <= c.radius,
        );
      }
    }

    // Wind shift reversing entry dots after 10-second warning
    if (levelData!.hasWindShift) {
      _windShiftTimer -= dt;
      if (_windShiftTimer <= 10.0 && !_windShiftWarned) {
        _windShiftWarned = true;
        broadcastAndSpeak('Wind shift in 10s! Entry points reversing soon.');
      }
      if (_windShiftTimer <= 0.0) {
        _windShiftTimer = 35.0;
        _windShiftWarned = false;
        for (final rwy in airport.runways.where((r) => !r.isTakeoffOnly)) {
          if (reversedRunwayIds.contains(rwy.id)) {
            reversedRunwayIds.remove(rwy.id);
          } else {
            reversedRunwayIds.add(rwy.id);
          }
        }
        broadcastAndSpeak('Wind shifted! Runway entry dots moved to opposite ends.');
      }
    }

    // Temporary 20-second runway maintenance closure after 8-second warning
    if (levelData!.hasRunwayClosure) {
      final arrivals = airport.runways.where((r) => !r.isTakeoffOnly).toList();
      if (arrivals.length >= 2) {
        if (_activeClosedRunwayId != null) {
          _closureRemaining -= dt;
          if (_closureRemaining <= 0.0) {
            closedRunwayIds.remove(_activeClosedRunwayId);
            broadcastAndSpeak('Runway $_activeClosedRunwayId reopened for landings.');
            _activeClosedRunwayId = null;
            _closureTimer = 36.0;
            _closureWarned = false;
          }
        } else {
          _closureTimer -= dt;
          if (_closureTimer <= 8.0 && !_closureWarned) {
            _closureWarned = true;
            broadcastAndSpeak('Runway ${arrivals.first.id} closing in 8s for maintenance!');
          }
          if (_closureTimer <= 0.0) {
            _activeClosedRunwayId = arrivals.first.id;
            closedRunwayIds.add(_activeClosedRunwayId!);
            _closureRemaining = 20.0;
            broadcastAndSpeak('Runway $_activeClosedRunwayId CLOSED for 20s!');
          }
        }
      }
    }
  }

  /// Handles 30s Emergency Fuel countdowns (Chapter 5/10). Collisions or expired emergency fuel fail.
  void _evaluateFuelManagement(double dt) {
    for (final plane in aircraftList) {
      if (plane.state == AircraftFlightState.landingRollout ||
          plane.state == AircraftFlightState.helicopterLanding ||
          plane.state == AircraftFlightState.landed ||
          plane.state == AircraftFlightState.crashed) {
        continue;
      }
      plane.updateFuel(dt);

      if (plane.isEmergencyFuel) {
        plane.emergencyTimer -= dt;
        if (plane.emergencyTimer <= 0.0) {
          plane.emergencyTimer = 0.0;
          _triggerCrashGameOver(
            'EMERGENCY! ${plane.aircraftType} (${plane.flightNumber}) ran out of fuel!',
            [plane],
          );
          return;
        }
      }
    }
  }

  /// Rule 1: Aircraft-to-aircraft collision detection layers:
  /// Safe: > 80 px
  /// Warning: 50–80 px
  /// Critical: 25–50 px (TCAS alert)
  /// Collision: < 25 px (Fatal mid-air disaster)
  void _evaluateAircraftSeparation() {
    bool triggeredNewWarning = false;
    final currentWarningPairs = <String>{};

    // Reset transient warning state
    for (final plane in aircraftList) {
      plane.warningProximity = false;
      plane.tcasAlert = false;
    }

    for (int i = 0; i < aircraftList.length; i++) {
      final p1 = aircraftList[i];
      if (p1.state == AircraftFlightState.crashed) continue;

      for (int j = i + 1; j < aircraftList.length; j++) {
        final p2 = aircraftList[j];
        if (p2.state == AircraftFlightState.crashed) continue;

        final p1IsGround = p1.state == AircraftFlightState.landingRollout ||
            p1.state == AircraftFlightState.landed ||
            p1.state == AircraftFlightState.helicopterLanding ||
            p1.state == AircraftFlightState.takingOff;
        final p2IsGround = p2.state == AircraftFlightState.landingRollout ||
            p2.state == AircraftFlightState.landed ||
            p2.state == AircraftFlightState.helicopterLanding ||
            p2.state == AircraftFlightState.takingOff;

        // Only active airborne aircraft collide or trigger mid-air warnings
        if (p1IsGround || p2IsGround) {
          continue;
        }

        // Physical collision check
        if (HitboxUtil.hasActualHitboxOverlap(p1, p2)) {
          _triggerMidAirCollision(p1, p2);
          return;
        }

        final dist = (p1.position - p2.position).distance;
        final pairKey = p1.id.compareTo(p2.id) < 0 ? '${p1.id}|${p2.id}' : '${p2.id}|${p1.id}';

        // Warning range <= 80 units (critical pulse <= 35..50 units)
        if (dist <= 80.0) {
          p1.warningProximity = true;
          p2.warningProximity = true;
          if (dist <= 50.0) {
            p1.tcasAlert = true;
            p2.tcasAlert = true;
          }
          currentWarningPairs.add(pairKey);
          if (!_activeWarningPairs.contains(pairKey)) {
            _activeWarningPairs.add(pairKey);
            warningsReceived++;
            triggeredNewWarning = true;
          }
        } else if (dist > 85.0) {
          _activeWarningPairs.remove(pairKey);
        }
      }
    }

    // Clear stale pairs for removed/landed aircraft
    _activeWarningPairs.removeWhere(
      (k) => !currentWarningPairs.contains(k) &&
          !aircraftList.any((a) => k.contains(a.id)),
    );

    if (triggeredNewWarning && _tcasAudioCooldown <= 0.0) {
      AtcSoundManager().playTcasWarning();
      _tcasAudioCooldown = 1.6;
    }
  }

  void _triggerCrashGameOver(String reason, List<AircraftModel> crashedPlanes) {
    if (isGameOver) return;
    isGameOver = true;
    isCrashPending = true;
    _crashDelayTimer = 2.5; // Blink crashed aircraft for 2.5 seconds before dialog
    _pendingGameOverReason = reason;

    for (final p in crashedPlanes) {
      p.setStatus(AircraftStatus.crashed);
    }

    AtcSoundManager().playTcasWarning();

    if (gameMode == GameMode.classic) {
      GameProgressManager().recordClassicScore(currentScore, successfulLandings);
    }

    broadcastAndSpeak(reason);
  }

  void _triggerMidAirCollision(AircraftModel p1, AircraftModel p2) {
    final message =
        'DISASTER! Mid-air collision between ${p1.flightNumber} and ${p2.flightNumber}. Airspace closed.';
    _triggerCrashGameOver(message, [p1, p2]);
  }

  /// Rule 2: Aircraft-to-obstacle collision detection:
  /// Aircraft are permitted to safely fly above the ATC tower (user experience zone).
  void _evaluateObstacleCollisions() {
    final airportCenter = Offset(size.x / 2, size.y / 2);

    for (final plane in aircraftList) {
      if (plane.state == AircraftFlightState.landingRollout ||
          plane.state == AircraftFlightState.helicopterLanding ||
          plane.state == AircraftFlightState.landed ||
          plane.state == AircraftFlightState.crashed) {
        continue;
      }

      for (final obs in airport.obstacles) {
        // Aircraft are explicitly allowed to fly above the ATC tower & overflight zones!
        if (obs.allowOverflight || obs.type == 'tower') {
          continue;
        }

        final obsCenter = airportCenter + obs.offset;
        final dist = (plane.position - obsCenter).distance;

        // Effective obstacle collision radius includes plane wingspan
        if (dist < (obs.radius + plane.wingspan * 0.35)) {
          final message =
              'CRASH! ${plane.airlineName} ${plane.flightNumber} collided with ${obs.name}! Airspace emergency.';
          _triggerCrashGameOver(message, [plane]);
          return;
        }
      }
    }
  }

  /// Rule 3: Runway Occupancy System:
  /// - Never allow two aircraft to land on the same runway simultaneously.
  /// - A runway becomes occupied when an aircraft enters its landing zone.
  /// - Release the runway after the aircraft exits the runway.
  void _evaluateRunwayOccupancyAndLandings(double dt) {
    final airportCenter = Offset(size.x / 2, size.y / 2);

    // Clean up occupiedRunways for aircraft no longer in airspace
    occupiedRunways.removeWhere((rwyId, plane) {
      return !aircraftList.contains(plane) ||
          plane.state == AircraftFlightState.crashed;
    });

    for (final plane in aircraftList) {
      if (plane.isDeparture ||
          plane.state == AircraftFlightState.takingOff ||
          plane.state == AircraftFlightState.landingRollout ||
          plane.state == AircraftFlightState.helicopterLanding ||
          plane.state == AircraftFlightState.landed ||
          plane.state == AircraftFlightState.crashed) {
        continue;
      }

      // 1. Helicopter touchdown on Helipad (requires player-assigned landing route)
      if (plane.isHelicopter) {
        if (!plane.isLandingRoute) continue;

        for (final pad in airport.helipads) {
          if (plane.assignedRunway.isNotEmpty && plane.assignedRunway != pad.id) {
            continue;
          }
          if (plane.primaryColor.toARGB32() != pad.helipadColor.toARGB32()) {
            continue;
          }
          final padWorldPos = airportCenter + pad.offset;
          final distToPad = (plane.position - padWorldPos).distance;

          // Hold in gentle orbit if helipad is temporarily occupied by a parked helicopter
          final occupant = occupiedRunways[pad.id];
          if (distToPad <= 40.0 && occupant != null && occupant.id != plane.id) {
            plane.path.clear();
            plane.setStatus(AircraftStatus.approaching);
            break;
          }

          // Helicopter arrives within 34px of clear helipad on landing route
          if (distToPad <= 34.0 &&
              (occupant == null || occupant.id == plane.id)) {
            occupiedRunways[pad.id] = plane;
            plane.setStatus(AircraftStatus.landing);
            plane.state = AircraftFlightState.helicopterLanding;
            plane.path.clear();
            plane.isLivePreviewLanding = false;
            if (selectedAircraft?.id == plane.id) {
              _clearDrawingSession(plane);
            }
            plane.helipadCenter = padWorldPos;
            plane.helipadLandingStart = plane.position;
            plane.heloLandingTimer = 0.0;
            plane.heloLandingDuration = 1.3;
            plane.heloScale = 1.0;
            plane.heloRotorSpeed = 32.0;
            plane.heloLandedDwellTimer = 0.0;

            final callout = AtcSoundManager().buildTouchdownCallout(
              airline: plane.airlineName,
              flightNumber: plane.flightNumber,
              city: airport.city,
            );
            broadcastAndSpeak(callout);
            break;
          }
        }
        continue;
      }

      // 2. Airplanes Approach and Runway Touchdown (ONLY on user-cleared landing routes)
      if (!plane.isLandingRoute) continue;

      for (final rwy in airport.runways) {
        if (rwy.isTakeoffOnly || closedRunwayIds.contains(rwy.id)) continue;
        if (plane.assignedRunway.isNotEmpty &&
            plane.assignedRunway != rwy.activeThresholdId) {
          continue;
        }
        if (!rwy.allowedCategories.contains(plane.category) ||
            rwy.lengthPixels < plane.minRunwayLength) {
          continue;
        }
        if (plane.primaryColor.toARGB32() != rwy.runwayColor.toARGB32()) {
          continue;
        }

        final isReversed = reversedRunwayIds.contains(rwy.id);
        final thresholdPoint = getRunwayThresholdPoint(rwy);
        final distToThreshold = (plane.position - thresholdPoint).distance;
        final (projT, distToBody) = rwy.projectionOnRunway(
          plane.position,
          airportCenter,
          reversed: isReversed,
        );

        final currentOccupant = occupiedRunways[rwy.id];
        final isRunwayClear = currentOccupant == null || currentOccupant.id == plane.id;

        // Approaching landing zone: mark runway approaching once (never overwrite rollout!)
        if (distToThreshold <= 70.0 &&
            plane.state != AircraftFlightState.ilsLocalizerCapture) {
          if (isRunwayClear) {
            occupiedRunways[rwy.id] = plane;
          }
          plane.setStatus(AircraftStatus.approaching);
        }

        // If runway is occupied by another aircraft rolling out, trailing aircraft executes go-around
        if (!isRunwayClear && distToThreshold <= 42.0) {
          plane.state = AircraftFlightState.airborne;
          plane.status = AircraftStatus.flying;
          plane.isLandingRoute = false;
          plane.isLockedToRunway = false;
          plane.assignedRunway = '';
          plane.path.clear();
          plane.heading = CatmullRomSplineUtil.normalizeAngle(plane.heading + 0.85);

          AtcSoundManager().playTcasWarning();
          broadcastAndSpeak(
            '${plane.airlineName} ${plane.flightNumber}, GO AROUND! Runway ${rwy.activeThresholdId} occupied!',
          );
          break;
        }

        // Touchdown strictly at runway threshold (within 8px along drawn path, or 16px when
        // already cleared inside threshold zone) so slower aircraft land onto the painted runway.
        final thresholdTriggerDist = plane.path.isEmpty ? 16.0 : 8.0;
        final reachedThreshold = distToThreshold <= thresholdTriggerDist ||
            (plane.path.isEmpty && projT <= 0.18 && distToBody <= 16.0);

        if (isRunwayClear && reachedThreshold) {
          occupiedRunways[rwy.id] = plane;
          plane.setStatus(AircraftStatus.landing);
          plane.state = AircraftFlightState.landingRollout;
          plane.path.clear();
          plane.isLivePreviewLanding = false;
          if (selectedAircraft?.id == plane.id) {
            _clearDrawingSession(plane);
          }

          // Animation parameters for smooth centerline flare, shrink & hide
          plane.landingStartPos = plane.position;
          plane.landingRunwayStart = thresholdPoint;
          plane.landingRunwayEnd = rwy.getLandingRolloutEndPoint(
            airportCenter,
            ratio: 0.72,
            reversed: isReversed,
          );
          plane.landingStartHeading = plane.heading;
          plane.targetRunwayHeading = getRunwayLandingHeading(rwy);
          plane.landingTimer = 0.0;
          plane.aircraftScale = 1.0;
          plane.opacity = 1.0;
          plane.rolloutTraveled = 0.0;
          plane.rolloutTotalDistance = rwy.lengthPixels * 0.72;

          AtcSoundManager().playTouchdownSuccess();
          final callout = AtcSoundManager().buildTouchdownCallout(
            airline: plane.airlineName,
            flightNumber: plane.flightNumber,
            city: airport.city,
          );
          broadcastAndSpeak(callout);
          break;
        }
      }
    }
  }

  // --- Runway & Helipad Landing Target Calculations ---
  Offset getRunwayThresholdPoint(RunwayData rwy) {
    final airportCenter = Offset(size.x / 2, size.y / 2);
    return rwy.getThresholdWorldPoint(
      airportCenter,
      reversed: reversedRunwayIds.contains(rwy.id),
    );
  }

  double getRunwayLandingHeading(RunwayData rwy) {
    return rwy.getLandingHeading(
      reversed: reversedRunwayIds.contains(rwy.id),
    );
  }

  /// Checks if a touch position matches ANY valid arrival runway or helipad
  /// and validates runway color, openness, length, and approach direction.
  (bool isMatch, String targetId, Offset targetPos, double heading) evaluateLandingMatch(
    AircraftModel plane,
    Offset tipPos,
    double? approachHeading,
  ) {
    if (plane.isDeparture) {
      return (false, '', Offset.zero, 0.0);
    }

    final airportCenter = Offset(size.x / 2, size.y / 2);

    // 1. Helicopter Landing check on matching-color Helipad
    if (plane.isHelicopter) {
      for (final pad in airport.helipads) {
        final padPos = airportCenter + pad.offset;
        if ((tipPos - padPos).distance <= 36.0 &&
            plane.primaryColor.toARGB32() == pad.helipadColor.toARGB32()) {
          return (true, pad.id, padPos, 0.0);
        }
      }
      return (false, '', Offset.zero, 0.0);
    }

    // 2. Airplanes: Check against open, compatible, matching-color arrival runways
    for (final rwy in airport.runways) {
      if (rwy.isTakeoffOnly || closedRunwayIds.contains(rwy.id)) continue;

      final isReversed = reversedRunwayIds.contains(rwy.id);
      final thresholdPos = getRunwayThresholdPoint(rwy);
      final distToThreshold = (tipPos - thresholdPos).distance;
      final (projT, distToBody) = rwy.projectionOnRunway(
        tipPos,
        airportCenter,
        reversed: isReversed,
      );

      // Connect when user draws into threshold zone OR first 52% landing zone of runway
      final inLandingZone = distToThreshold <= 38.0 || (projT <= 0.52 && distToBody <= 24.0);
      if (!inLandingZone) continue;

      if (plane.primaryColor.toARGB32() != rwy.runwayColor.toARGB32()) continue;
      if (!rwy.allowedCategories.contains(plane.category)) continue;
      if (rwy.lengthPixels < plane.minRunwayLength) continue;

      final targetHeading = getRunwayLandingHeading(rwy);
      if (approachHeading != null) {
        final diff =
            CatmullRomSplineUtil.normalizeAngle(approachHeading - targetHeading).abs();
        if (diff > 1.25) continue; // Reject wrong-way / >72deg cross-end approaches
      }

      return (true, rwy.activeThresholdId, thresholdPos, targetHeading);
    }

    return (false, '', Offset.zero, 0.0);
  }

  String? _buildRunwayRejectionHint(
    AircraftModel plane,
    Offset tipPos,
    double? approachHeading,
  ) {
    if (plane.isDeparture) return null;
    final airportCenter = Offset(size.x / 2, size.y / 2);

    if (plane.isHelicopter) {
      for (final pad in airport.helipads) {
        if ((tipPos - (airportCenter + pad.offset)).distance <= 40.0 &&
            plane.primaryColor.toARGB32() != pad.helipadColor.toARGB32()) {
          final colorLabel = AtcColors.colorName(plane.primaryColor);
          return 'Color mismatch! Land $colorLabel ${plane.aircraftType} on the $colorLabel helipad.';
        }
      }
      return null;
    }

    for (final rwy in airport.runways) {
      final thresholdPos = getRunwayThresholdPoint(rwy);
      final distToThreshold = (tipPos - thresholdPos).distance;
      final distToBody = rwy.distanceToRunway(tipPos, airportCenter);
      if (distToThreshold > 42.0 && distToBody > 26.0) continue;

      if (rwy.isTakeoffOnly) {
        return 'Runway ${rwy.id} is departure-only! Vector to a matching arrival runway.';
      }
      if (closedRunwayIds.contains(rwy.id)) {
        return 'Runway ${rwy.id} CLOSED for maintenance! Hold aircraft clear.';
      }
      if (plane.primaryColor.toARGB32() != rwy.runwayColor.toARGB32()) {
        final colorLabel = AtcColors.colorName(plane.primaryColor);
        return 'Color mismatch! Land $colorLabel ${plane.aircraftType} on a $colorLabel runway.';
      }
      if (!rwy.allowedCategories.contains(plane.category) ||
          rwy.lengthPixels < plane.minRunwayLength) {
        return 'Runway ${rwy.activeThresholdId} too short for ${plane.aircraftType}! Use main runway.';
      }
      if (approachHeading != null) {
        final targetHeading = getRunwayLandingHeading(rwy);
        final diff =
            CatmullRomSplineUtil.normalizeAngle(approachHeading - targetHeading).abs();
        if (diff > 1.25) {
          return 'Align with Runway ${rwy.activeThresholdId} entry direction!';
        }
      }
    }
    return null;
  }

  /// Keeps planes without a path flying straight and banking back cleanly at the screen edge.
  void _evaluateOffscreenArrivals(double dt) {
    if (size.x <= 0 || size.y <= 0) return;
    final airportCenter = Offset(size.x / 2, size.y / 2);

    for (final plane in aircraftList) {
      if (plane.isDeparture ||
          plane.path.isNotEmpty ||
          plane.state == AircraftFlightState.takingOff ||
          plane.state == AircraftFlightState.landingRollout ||
          plane.state == AircraftFlightState.helicopterLanding ||
          plane.state == AircraftFlightState.landed ||
          plane.state == AircraftFlightState.crashed) {
        continue;
      }

      final minY = (size.y > topHudSafeY + 140) ? (topHudSafeY + 6.0) : 8.0;
      const edgePad = 10.0;
      final atEdge = plane.position.dx <= edgePad ||
          plane.position.dx >= size.x - edgePad ||
          plane.position.dy <= minY ||
          plane.position.dy >= size.y - edgePad;
      if (!atEdge) continue;

      final toCenter = airportCenter - plane.position;
      final dot = cos(plane.heading) * toCenter.dx + sin(plane.heading) * toCenter.dy;

      // Turn cleanly back toward radar airspace whenever hitting screen edge outbound
      if (dot < 0) {
        final targetHeading = atan2(toCenter.dy, toCenter.dx);
        plane.heading = CatmullRomSplineUtil.steerTowards(
          currentHeading: plane.heading,
          targetHeading: targetHeading,
          maxTurnRate: max(plane.maxTurnRate, 2.0) * dt * 3.0,
        );
      }
    }
  }

  /// Evaluates 3rd Runway Departures exiting the airspace
  void _evaluateDeparturesExit() {
    final toRemoveDepartures = <AircraftModel>[];

    for (final plane in aircraftList) {
      if (plane.isDeparture && plane.state == AircraftFlightState.departing) {
        const margin = 35.0;
        final isOffScreen = plane.position.dx < -margin ||
            plane.position.dx > size.x + margin ||
            plane.position.dy < -margin ||
            plane.position.dy > size.y + margin;

        if (isOffScreen) {
          toRemoveDepartures.add(plane);
        }
      }
    }

    for (final dep in toRemoveDepartures) {
      removeAircraft(dep);
      planesLanded++;
      currentScore += 1;
      spawner.onLandingRecorded(planesLanded);
      onStatsChanged(planesLanded, currentScore);

      AtcSoundManager().playTouchdownSuccess();
      broadcastAndSpeak(
        '${dep.aircraftType} ${dep.flightNumber}, departure clear of sector.',
        speak: false,
      );

      _checkVictoryCondition();
    }
  }

  void _finalizeLandingSuccess(AircraftModel plane) {
    plane.path.clear();
    plane.isLivePreviewLanding = false;
    if (selectedAircraft?.id == plane.id) {
      _clearDrawingSession(plane);
    }
    plane.setStatus(AircraftStatus.landed);

    if (plane.isHelicopter) {
      // Helicopters are separate airport operations: 0 points and do not count toward target!
      helicoptersLanded++;
    } else {
      planesLanded++;
      currentScore += 1; // Exactly 1 point per landed airplane
      spawner.onLandingRecorded(planesLanded);
      if (gameMode == GameMode.classic) {
        GameProgressManager().updateClassicBestIfHigher(currentScore);
      }
    }

    AtcSoundManager().playTouchdownSuccess();
    onStatsChanged(planesLanded, currentScore);

    // Stop spawning additional arrivals as soon as airplane target is met
    if (gameMode == GameMode.level || isStageChallenge) {
      final target = levelData?.targetLandings ?? airport.targetLandings;
      if (planesLanded >= target) {
        spawner.stopSpawning = true;
      }
    }

    _checkVictoryCondition();

    // Airplanes are removed after rollout; helicopters remain parked briefly at pad center
    if (!plane.isHelicopter) {
      occupiedRunways.removeWhere((_, p) => p.id == plane.id);
      removeAircraft(plane);
    }
  }

  void _checkVictoryCondition() {
    if ((gameMode == GameMode.level || isStageChallenge) && !isGameOver) {
      final target = levelData?.targetLandings ?? airport.targetLandings;
      if (planesLanded >= target) {
        spawner.stopSpawning = true;
        // Wait for remaining non-helicopter airplanes to resolve before completing level
        final remainingActivePlanes = aircraftList.any(
          (a) =>
              !a.isHelicopter &&
              a.state != AircraftFlightState.landed &&
              a.state != AircraftFlightState.crashed,
        );
        if (!remainingActivePlanes) {
          isGameOver = true;
          final stars =
              warningsReceived == 0 ? 3 : (warningsReceived <= 2 ? 2 : 1);
          if (gameMode == GameMode.level) {
            final lvl = levelData?.levelNumber ?? 1;
            GameProgressManager().completeLevel(lvl, stars, currentScore);
          }
          onLevelCompleted(stars, currentScore);
        }
      }
    }
  }

  bool _isNonEditableState(AircraftModel plane) {
    return plane.state == AircraftFlightState.landingRollout ||
        plane.state == AircraftFlightState.helicopterLanding ||
        plane.state == AircraftFlightState.landed ||
        plane.state == AircraftFlightState.crashed ||
        plane.state == AircraftFlightState.takingOff ||
        plane.status == AircraftStatus.landing ||
        plane.status == AircraftStatus.landed ||
        plane.status == AircraftStatus.crashed;
  }

  // --- Real-time Interactive Pixel-to-Pixel Route Drawing ---
  void handlePanDown(Offset screenPos) {
    if (isGameOver || isPaused) return;

    // Allow tapping a waiting departure aircraft on takeoff runway to clear for launch
    for (final plane in aircraftList) {
      if (plane.state == AircraftFlightState.takingOff &&
          plane.isWaitingTakeoff &&
          (plane.position - screenPos).distance <= 46.0) {
        plane.isWaitingTakeoff = false;
        AtcSoundManager().playVectorAssigned();
        broadcastAndSpeak(
          '${plane.aircraftType} ${plane.flightNumber}, cleared for takeoff!',
        );
        return;
      }
    }

    AircraftModel? closestPlane;
    double closestDist = double.infinity;

    for (final plane in aircraftList) {
      if (_isNonEditableState(plane)) {
        continue;
      }

      final dist = (plane.position - screenPos).distance;
      final selectRadius = max(plane.wingspan * 2.3, 46.0);
      if (dist < selectRadius && dist < closestDist) {
        closestDist = dist;
        closestPlane = plane;
      }
    }

    if (closestPlane == null) return;

    // Chapter 6 & 10 Storm Cloud rule: aircraft inside clouds cannot be redirected
    if (closestPlane.isInStormCloud) {
      AtcSoundManager().playTcasWarning();
      broadcastAndSpeak(
        '${closestPlane.aircraftType} inside storm cloud — wait until clear!',
      );
      return;
    }

    selectedAircraft = closestPlane;
    aircraftComponents[closestPlane.id]?.isSelected = true;

    // Preserve previous route until pointer actually moves past drag slop
    _backupPath = List<Offset>.from(closestPlane.path);
    _backupIsLandingRoute = closestPlane.isLandingRoute;
    _backupIsLockedToRunway = closestPlane.isLockedToRunway;
    _backupAssignedRunway = closestPlane.assignedRunway;
    _backupStatus = closestPlane.status;
    _hasMovedPastSlop = false;
    _panDownPos = screenPos;

    isDrawing = true;
    isLiveDrawingMatchedLanding = closestPlane.isLandingRoute;
    liveMatchedTargetPos = null;
    liveMatchedTargetHeading = null;
    activeDrawingPoints.clear();

    AtcSoundManager().playAircraftSelected();
  }

  double? _computeTailHeading(List<Offset> points, Offset fallbackStart) {
    if (points.isEmpty) return null;
    final tip = points.last;
    for (int i = points.length - 2; i >= 0; i--) {
      if ((tip - points[i]).distance >= 12.0) {
        return atan2(tip.dy - points[i].dy, tip.dx - points[i].dx);
      }
    }
    if ((tip - fallbackStart).distance >= 4.0) {
      return atan2(tip.dy - fallbackStart.dy, tip.dx - fallbackStart.dx);
    }
    return null;
  }

  void handlePanUpdate(Offset screenPos) {
    if (isGameOver || isPaused) return;
    if (!isDrawing || selectedAircraft == null) return;
    final plane = selectedAircraft!;
    if (_isNonEditableState(plane)) {
      plane.path.clear();
      _clearDrawingSession(plane);
      return;
    }

    if (!_hasMovedPastSlop) {
      final startOrigin = _panDownPos ?? plane.position;
      if ((screenPos - startOrigin).distance < 4.0) return;

      _hasMovedPastSlop = true;
      plane.path.clear();
      plane.isLockedToRunway = false;
      plane.isLandingRoute = false;
      plane.assignedRunway = '';
      plane.setStatus(AircraftStatus.pathAssigned);

      onAtcRadioBroadcast(
        '${plane.airlineName} ${plane.flightNumber}, route initiated.',
      );
    }

    final prevCount = plane.path.length;
    CatmullRomSplineUtil.appendFilteredTouchPoint(
      plane.path,
      plane.position,
      screenPos,
    );
    if (plane.path.length == prevCount && prevCount > 0) return;

    activeDrawingPoints
      ..clear()
      ..addAll(plane.path);

    final tip = plane.path.last;
    final approachHeading = _computeTailHeading(plane.path, plane.position);
    final (isMatch, _, targetPos, targetHeading) =
        evaluateLandingMatch(plane, tip, approachHeading);
    isLiveDrawingMatchedLanding = isMatch;
    plane.isLivePreviewLanding = isMatch;
    liveMatchedTargetPos = isMatch ? targetPos : null;
    liveMatchedTargetHeading = isMatch ? targetHeading : null;
  }

  void handlePanEnd() {
    if (!isDrawing || selectedAircraft == null) return;
    final plane = selectedAircraft!;

    if (_isNonEditableState(plane)) {
      plane.path.clear();
      _clearDrawingSession(plane);
      return;
    }

    if (isGameOver || isPaused || !_hasMovedPastSlop || plane.path.isEmpty) {
      _restoreBackupRoute(plane);
      _clearDrawingSession(plane);
      return;
    }

    if (!plane.isDeparture) {
      final last = plane.path.last;
      final approachHeading = _computeTailHeading(plane.path, plane.position);
      final (matches, targetId, targetPos, targetHeading) =
          evaluateLandingMatch(plane, last, approachHeading);

      if (matches) {
        plane.isLandingRoute = true;
        plane.isLockedToRunway = true;
        plane.assignedRunway = targetId;
        plane.path = CatmullRomSplineUtil.finalizeLandingTail(
          drawnPoints: plane.path,
          targetPos: targetPos,
          targetHeading: targetHeading,
          isHelicopter: plane.isHelicopter,
        );

        AtcSoundManager().playVectorAssigned();
        final clearance = AtcSoundManager().buildClearanceCallout(
          airline: plane.airlineName,
          flightNumber: plane.flightNumber,
          runway: targetId,
        );
        broadcastAndSpeak(clearance);
      } else {
        plane.isLandingRoute = false;
        plane.isLockedToRunway = false;
        final hint = _buildRunwayRejectionHint(plane, last, approachHeading);
        if (hint != null) {
          onAtcRadioBroadcast(hint);
        }
      }
    }

    _clearDrawingSession(plane);
  }

  void handlePanCancel() {
    if (!isDrawing || selectedAircraft == null) return;
    final plane = selectedAircraft!;
    if (_isNonEditableState(plane)) {
      plane.path.clear();
      _clearDrawingSession(plane);
      return;
    }
    _restoreBackupRoute(plane);
    _clearDrawingSession(plane);
  }

  void _restoreBackupRoute(AircraftModel plane) {
    if (_isNonEditableState(plane)) {
      plane.path.clear();
      return;
    }
    plane.path = List<Offset>.from(_backupPath);
    plane.isLandingRoute = _backupIsLandingRoute;
    plane.isLockedToRunway = _backupIsLockedToRunway;
    plane.assignedRunway = _backupAssignedRunway;
    if (_backupStatus != AircraftStatus.landing &&
        _backupStatus != AircraftStatus.landed) {
      plane.status = _backupStatus;
      if (_backupPath.isEmpty && !plane.isDeparture) {
        plane.state = AircraftFlightState.airborne;
      }
    }
  }

  void _clearDrawingSession(AircraftModel plane) {
    aircraftComponents[plane.id]?.isSelected = false;
    plane.isLivePreviewLanding = false;
    isDrawing = false;
    isLiveDrawingMatchedLanding = false;
    liveMatchedTargetPos = null;
    liveMatchedTargetHeading = null;
    _hasMovedPastSlop = false;
    _panDownPos = null;
    _backupPath = [];
    selectedAircraft = null;
    activeDrawingPoints.clear();
  }
}
