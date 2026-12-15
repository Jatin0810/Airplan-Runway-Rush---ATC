import 'dart:math';
import 'package:flutter/material.dart';
import '../../data/models/aircraft.dart';
import '../../data/models/airport.dart';
import '../../data/models/level_data.dart';

class IncomingSpawnAlert {
  final AircraftModel plane;
  final Offset indicatorPos;
  final double heading;
  double countdown;
  final double duration;

  IncomingSpawnAlert({
    required this.plane,
    required this.indicatorPos,
    required this.heading,
    this.duration = 1.8,
  }) : countdown = duration;
}

/// Manages dynamic difficulty progression (easy-to-hard over time & landings),
/// landing-milestone aircraft unlocks, color-matched spawning, incoming edge
/// radar warnings, and scaled speeds relative to a 1000-unit screen width:
/// - Apache AH-64 (Helicopter): 30 units/sec (Start)
/// - A6M Zero (Propeller): 45 units/sec (Start)
/// - Antonov 225 (Heavy cargo): 60 units/sec (05 landings)
/// - F-14 Tomcat (Jet): 85 units/sec (15 landings)
/// - SR-71 (Supersonic): 110 units/sec (30 landings)
class WaveSpawner {
  final AirportData airport;
  final GameMode gameMode;
  final LevelData? levelData;
  final void Function(int level, String title) onDifficultyLevelUp;

  final Random _random = Random();
  double _timer = 5.0; // Triggers 1st incoming warning arrow promptly after start
  double _takeoffTimer = 0.0;
  double _elapsedSeconds = 0.0;
  int _flightCounter = 100;

  int _currentLevel = 1;
  int _landingsCount = 0; // Airplanes landed only (helicopters excluded)
  bool stopSpawning = false;
  double _emergencySpawnCooldown = 14.0;

  final List<IncomingSpawnAlert> pendingAlerts = [];

  WaveSpawner({
    required this.airport,
    this.gameMode = GameMode.classic,
    this.levelData,
    required this.onDifficultyLevelUp,
  }) {
    if (gameMode == GameMode.level && levelData != null) {
      _currentLevel = levelData!.levelNumber;
    }
  }

  int get currentLevel => _currentLevel;

  bool get hasTakeoffRunway => airport.runways.any((r) => r.isTakeoffOnly);

  double get takeoffInterval => levelData?.takeoffInterval ?? 24.0;

  void onLandingRecorded(int totalLandings) {
    _landingsCount = totalLandings;
    _recomputeClassicDifficulty();
  }

  void _recomputeClassicDifficulty() {
    if (gameMode == GameMode.level) return;

    final previousLevel = _currentLevel;

    // Combine landings + elapsed active flight time so difficulty rises naturally over time
    int landingsStage = 1;
    if (_landingsCount >= 50) {
      landingsStage = 8;
    } else if (_landingsCount >= 38) {
      landingsStage = 7;
    } else if (_landingsCount >= 28) {
      landingsStage = 6;
    } else if (_landingsCount >= 18) {
      landingsStage = 5;
    } else if (_landingsCount >= 12) {
      landingsStage = 4;
    } else if (_landingsCount >= 7) {
      landingsStage = 3;
    } else if (_landingsCount >= 3) {
      landingsStage = 2;
    }

    int timeStage = 1;
    if (_elapsedSeconds >= 260) {
      timeStage = 6;
    } else if (_elapsedSeconds >= 190) {
      timeStage = 5;
    } else if (_elapsedSeconds >= 130) {
      timeStage = 4;
    } else if (_elapsedSeconds >= 75) {
      timeStage = 3;
    } else if (_elapsedSeconds >= 32) {
      timeStage = 2;
    }

    final targetStage = max(landingsStage, timeStage);
    if (targetStage > _currentLevel) {
      _currentLevel = targetStage;
    }

    if (_currentLevel > previousLevel) {
      final title = _getLevelTitle(_currentLevel);
      onDifficultyLevelUp(_currentLevel, title);
    }
  }

  String _getLevelTitle(int level) {
    switch (level) {
      case 1:
        return 'Sector Stage 1: Cadet Orientation';
      case 2:
        return 'Sector Stage 2: Turboprops & Helicopters';
      case 3:
        return 'Sector Stage 3: Heavy B777 Cargo Operations';
      case 4:
        return 'Sector Stage 4: IAF Supersonic Fighters';
      case 5:
        return 'Sector Stage 5: Busy Arrival Stream';
      case 6:
        return 'Sector Stage 6: Rush Hour Saturation';
      case 7:
        return 'Sector Stage 7: Severe Airspace Congestion';
      case 8:
      default:
        return 'Sector Stage $level: Sky Command Overload';
    }
  }

  /// Classic progression spawn intervals matching Section 2.1 (gradually smoothed)
  double get _spawnInterval {
    if (gameMode == GameMode.level && levelData != null) {
      return levelData!.spawnInterval.clamp(2.0, 6.5);
    }
    if (_landingsCount >= 100) return 2.0;
    if (_landingsCount >= 75) return 2.2;
    if (_landingsCount >= 50) return 2.5;
    if (_landingsCount >= 25) return 3.5;
    if (_landingsCount >= 10) return 5.0;
    return 6.0;
  }

  /// Classic max active aircraft caps matching Section 2.1
  int get _maxSimultaneousAircraft {
    if (gameMode == GameMode.level && levelData != null) {
      return levelData!.maxSimultaneousAircraft.clamp(3, 10);
    }
    if (_landingsCount >= 100) return 10;
    if (_landingsCount >= 75) return 9;
    if (_landingsCount >= 50) return 8;
    if (_landingsCount >= 25) return 6;
    if (_landingsCount >= 10) return 4;
    return 3;
  }

  void update(
    double dt,
    Size bounds,
    int currentActiveCount,
    List<Offset> activeAircraftPositions,
    Function(AircraftModel) onSpawnArrival, {
    Function(AircraftModel)? onSpawnTakeoff,
    double topMargin = 92.0,
  }) {
    _elapsedSeconds += dt;
    _recomputeClassicDifficulty();

    if (stopSpawning) {
      pendingAlerts.clear();
      return;
    }

    _timer += dt;
    if (gameMode == GameMode.level && (levelData?.hasEmergencyFuel ?? false)) {
      _emergencySpawnCooldown -= dt;
    }

    // 1. Advance existing incoming edge warning indicators and spawn when countdown finishes
    final readyAlerts = <IncomingSpawnAlert>[];
    for (final alert in pendingAlerts) {
      alert.countdown -= dt;
      if (alert.countdown <= 0.0) {
        readyAlerts.add(alert);
      }
    }
    for (final ready in readyAlerts) {
      pendingAlerts.remove(ready);
      final conflictAtEdge = activeAircraftPositions.any(
        (p) => (p - ready.plane.position).distance < 55.0,
      );
      if (!conflictAtEdge) {
        onSpawnArrival(ready.plane);
      }
    }

    // 2. Schedule next incoming aircraft warning alert
    final totalQueuedOrActive = currentActiveCount + pendingAlerts.length;
    if (totalQueuedOrActive < _maxSimultaneousAircraft && _timer >= _spawnInterval) {
      final occupiedWithPending = [
        ...activeAircraftPositions,
        ...pendingAlerts.map((a) => a.plane.position),
      ];
      final alert = _generateIncomingAlert(
        bounds,
        occupiedWithPending,
        topMargin,
      );
      if (alert != null) {
        _timer = 0.0;
        pendingAlerts.add(alert);
      }
    }

    // 3. Dedicated 3rd Runway Take-Off Departures Scheduling
    if (hasTakeoffRunway && onSpawnTakeoff != null) {
      _takeoffTimer += dt;
      if (_takeoffTimer >= takeoffInterval) {
        final takeoffRunway = airport.runways.firstWhere((r) => r.isTakeoffOnly);
        final airportCenter = Offset(bounds.width / 2, bounds.height / 2);
        final departurePlane = _generateTakeoffAircraft(
          takeoffRunway,
          airportCenter,
          bounds.width,
        );
        final tooClose = activeAircraftPositions.any(
          (p) => (p - departurePlane.position).distance < 60.0,
        );
        if (!tooClose) {
          _takeoffTimer = 0.0;
          onSpawnTakeoff(departurePlane);
        }
      }
    }
  }

  AircraftModel _generateTakeoffAircraft(
    RunwayData rwy,
    Offset airportCenter,
    double viewportWidth,
  ) {
    _flightCounter++;
    final rad = rwy.headingDeg * (pi / 180.0);
    final halfLen = rwy.lengthPixels / 2;
    final thresholdPos = airportCenter +
        rwy.centerOffset -
        Offset(cos(rad) * (halfLen - 12), sin(rad) * (halfLen - 12));

    final fleet = [
      (
        'A6M Zero',
        'ZR-${200 + _random.nextInt(699)}',
        'A6M Zero',
        AircraftCategory.turboprop,
        rwy.runwayColor,
        AircraftModel.defaultSpecSpeedForCategory(AircraftCategory.turboprop),
        2.1,
      ),
      (
        'Antonov 225',
        'AN-${100 + _random.nextInt(499)}',
        'An-225',
        AircraftCategory.wideBodyHeavy,
        rwy.runwayColor,
        AircraftModel.defaultSpecSpeedForCategory(AircraftCategory.wideBodyHeavy),
        1.2,
      ),
      (
        'F-14 Tomcat',
        'F14-${300 + _random.nextInt(399)}',
        'F-14 Tomcat',
        AircraftCategory.militaryFighter,
        rwy.runwayColor,
        AircraftModel.defaultSpecSpeedForCategory(AircraftCategory.militaryFighter),
        2.6,
      ),
    ];
    final selected = fleet[_random.nextInt(fleet.length)];
    final scaledSpeed = AircraftModel.scaleSpeedForWidth(selected.$6, viewportWidth);

    return AircraftModel(
      id: 'DEP-$_flightCounter',
      callsign: selected.$1,
      flightNumber: selected.$2,
      airlineName: selected.$1,
      aircraftType: selected.$3,
      category: selected.$4,
      position: thresholdPos,
      heading: rad,
      speed: scaledSpeed,
      specSpeed: selected.$6,
      maxTurnRate: selected.$7,
      wingspan: 21.0,
      primaryColor: selected.$5,
      secondaryColor: selected.$5,
      assignedRunway: rwy.id,
      state: AircraftFlightState.takingOff,
      status: AircraftStatus.flying,
      isDeparture: true,
      isWaitingTakeoff: gameMode == GameMode.level && (levelData?.hasTakeoffRunway ?? false),
      rolloutSpeed: scaledSpeed * 0.6,
      rolloutTotalDistance: rwy.lengthPixels * 0.85,
      maxFuel: 180.0,
      currentFuel: 180.0,
    );
  }

  IncomingSpawnAlert? _generateIncomingAlert(
    Size bounds, [
    List<Offset>? existingPositions,
    double topMargin = 115.0,
  ]) {
    if (bounds.width <= 40 || bounds.height <= 40) return null;

    // Calculate spawn coordinates with anti-overlap safety (>95px preferred, >=65px floor)
    Offset? bestPos;
    int bestEdge = 0;
    double bestMinDist = -1.0;

    final safeTopY = (bounds.height > topMargin + 140) ? topMargin : bounds.height * 0.14;
    final sideYMin = min(bounds.height * 0.68, safeTopY + 26.0);
    // Reserve bottom 98px for left/right HUD buttons so spawns never hide behind them
    final sideYMax = max(sideYMin + 20.0, min(bounds.height * 0.74, bounds.height - 98.0));

    for (int attempts = 0; attempts < 12; attempts++) {
      final edge = _random.nextInt(4); // 0: Top (below HUD), 1: Right, 2: Bottom, 3: Left
      double x = 0;
      double y = 0;

      switch (edge) {
        case 0:
          x = bounds.width * 0.16 + _random.nextDouble() * bounds.width * 0.68;
          y = max(0.0, safeTopY - 8.0);
          break;
        case 1:
          x = bounds.width + 14;
          y = sideYMin + _random.nextDouble() * (sideYMax - sideYMin);
          break;
        case 2:
          // Strictly center band between bottom-left (x1) and bottom-right (pause) buttons
          x = bounds.width * 0.30 + _random.nextDouble() * bounds.width * 0.40;
          y = bounds.height + 14;
          break;
        case 3:
          x = -14;
          y = sideYMin + _random.nextDouble() * (sideYMax - sideYMin);
          break;
      }
      final candidate = Offset(x, y);

      if (existingPositions == null || existingPositions.isEmpty) {
        bestPos = candidate;
        bestEdge = edge;
        bestMinDist = 999.0;
        break;
      }

      double minDist = double.infinity;
      for (final p in existingPositions) {
        final d = (p - candidate).distance;
        if (d < minDist) minDist = d;
      }
      if (minDist > bestMinDist) {
        bestMinDist = minDist;
        bestPos = candidate;
        bestEdge = edge;
      }
      if (minDist >= 95.0) {
        break;
      }
    }

    if (bestPos == null ||
        (existingPositions != null && existingPositions.isNotEmpty && bestMinDist < 65.0)) {
      return null;
    }

    final category = _pickWeightedCategory();
    final plane = _buildAircraftForCategory(
      category: category,
      spawnPos: bestPos,
      bounds: bounds,
    );

    // Position the warning arrow clearly inside the visible screen border
    final Offset indicatorPos;
    switch (bestEdge) {
      case 0:
        indicatorPos = Offset(bestPos.dx, safeTopY + 14.0);
        break;
      case 1:
        indicatorPos = Offset(bounds.width - 20.0, bestPos.dy);
        break;
      case 2:
        indicatorPos = Offset(bestPos.dx, bounds.height - 26.0);
        break;
      case 3:
      default:
        indicatorPos = Offset(20.0, bestPos.dy);
        break;
    }

    return IncomingSpawnAlert(
      plane: plane,
      indicatorPos: indicatorPos,
      heading: plane.heading,
      duration: 2.0,
    );
  }

  /// Returns required Classic landings before [category] appears (0 / 10 / 25 / 50).
  static int unlockLandingsForCategory(AircraftCategory category) {
    switch (category) {
      case AircraftCategory.helicopter: // Apache AH-64 (0+)
      case AircraftCategory.turboprop: // A6M Zero (0+)
        return 0;
      case AircraftCategory.wideBodyHeavy: // Antonov 225 (10+)
        return 10;
      case AircraftCategory.militaryFighter: // F-14 Tomcat (25+)
        return 25;
      case AircraftCategory.narrowBody: // SR-71 Supersonic (50+)
        return 50;
    }
  }

  /// Selects an aircraft category respecting Classic landing unlocks (0/10/25/50)
  /// or Level Chapter allowed categories.
  AircraftCategory _pickWeightedCategory() {
    final allowed = levelData?.allowedCategories;
    final isLevel = gameMode == GameMode.level && allowed != null;
    bool canSpawn(AircraftCategory cat, double minLen) {
      if (!airport.canAcceptCategory(cat, minLen)) return false;
      if (isLevel) {
        return allowed.contains(cat);
      }
      return _landingsCount >= unlockLandingsForCategory(cat) &&
          (allowed == null || allowed.contains(cat));
    }

    final candidates = <(AircraftCategory, double)>[];

    if (canSpawn(AircraftCategory.turboprop, 120.0)) {
      candidates.add((AircraftCategory.turboprop, 45.0)); // A6M Zero
    }
    if (canSpawn(AircraftCategory.helicopter, 0.0)) {
      candidates.add((AircraftCategory.helicopter, 26.0)); // Apache AH-64
    }
    if (canSpawn(AircraftCategory.wideBodyHeavy, 210.0)) {
      candidates.add((AircraftCategory.wideBodyHeavy, 24.0)); // Antonov 225
    }
    if (canSpawn(AircraftCategory.militaryFighter, 120.0)) {
      candidates.add((AircraftCategory.militaryFighter, 22.0)); // F-14 Tomcat
    }
    if (canSpawn(AircraftCategory.narrowBody, 180.0)) {
      candidates.add((AircraftCategory.narrowBody, 18.0)); // SR-71
    }

    if (candidates.isEmpty) {
      return AircraftCategory.turboprop;
    }

    final totalWeight = candidates.fold<double>(0.0, (sum, e) => sum + e.$2);
    var r = _random.nextDouble() * totalWeight;
    for (final entry in candidates) {
      r -= entry.$2;
      if (r <= 0) return entry.$1;
    }
    return candidates.last.$1;
  }

  AircraftModel _buildAircraftForCategory({
    required AircraftCategory category,
    required Offset spawnPos,
    required Size bounds,
  }) {
    _flightCounter++;
    final startX = spawnPos.dx;
    final startY = spawnPos.dy;
    final targetHeading = atan2(bounds.height / 2 - startY, bounds.width / 2 - startX) +
        (_random.nextDouble() - 0.5) * 0.30;
    final viewportWidth = bounds.width;

    // Trigger occasional 30s emergency fuel plane in Chapter 5 & 10
    final triggerEmergency = category != AircraftCategory.helicopter &&
        gameMode == GameMode.level &&
        (levelData?.hasEmergencyFuel ?? false) &&
        _emergencySpawnCooldown <= 0.0;
    if (triggerEmergency) {
      _emergencySpawnCooldown = 18.0;
    }

    RunwayData pickRunwayFor(double minLen) {
      final list = airport.compatibleRunwaysFor(category, minLen);
      if (list.isNotEmpty) {
        return list[_random.nextInt(list.length)];
      }
      return airport.runways.firstWhere(
        (r) => !r.isTakeoffOnly,
        orElse: () => airport.runways.first,
      );
    }

    switch (category) {
      case AircraftCategory.helicopter:
        final pad = airport.helipads.isNotEmpty
            ? airport.helipads[_random.nextInt(airport.helipads.length)]
            : const HelipadData(id: 'H1', offset: Offset.zero);
        final specSpeed = AircraftModel.defaultSpecSpeedForCategory(AircraftCategory.helicopter);
        final scaledSpeed = AircraftModel.scaleSpeedForWidth(specSpeed, viewportWidth);
        return AircraftModel(
          id: 'AH64-$_flightCounter',
          callsign: 'Apache AH-64',
          flightNumber: 'AH-$_flightCounter',
          airlineName: 'Apache',
          aircraftType: 'Apache AH-64',
          category: AircraftCategory.helicopter,
          position: spawnPos,
          heading: targetHeading,
          speed: scaledSpeed,
          specSpeed: specSpeed,
          maxSpeed: scaledSpeed,
          maxTurnRate: 4.2,
          wingspan: 17.0,
          primaryColor: pad.helipadColor,
          secondaryColor: pad.helipadColor,
          assignedRunway: pad.id,
          rolloutTotalDistance: 12.0,
          maxFuel: 180.0,
          currentFuel: 180.0,
          status: AircraftStatus.flying,
        );

      case AircraftCategory.turboprop:
        final rwy = pickRunwayFor(120.0);
        final specSpeed = AircraftModel.defaultSpecSpeedForCategory(AircraftCategory.turboprop);
        final scaledSpeed = AircraftModel.scaleSpeedForWidth(specSpeed, viewportWidth);
        return AircraftModel(
          id: 'ZERO-$_flightCounter',
          callsign: 'A6M Zero',
          flightNumber: 'A6M-$_flightCounter',
          airlineName: 'A6M Zero',
          aircraftType: 'A6M Zero',
          category: AircraftCategory.turboprop,
          position: spawnPos,
          heading: targetHeading,
          speed: scaledSpeed,
          specSpeed: specSpeed,
          maxSpeed: scaledSpeed,
          maxTurnRate: 2.1,
          wingspan: 19.0,
          primaryColor: rwy.runwayColor,
          secondaryColor: rwy.runwayColor,
          assignedRunway: rwy.activeThresholdId,
          rolloutTotalDistance: 120.0,
          rolloutSpeed: scaledSpeed,
          maxFuel: 180.0,
          currentFuel: 180.0,
          isEmergencyFuel: triggerEmergency,
          emergencyTimer: 30.0,
          minRunwayLength: 120.0,
          status: triggerEmergency ? AircraftStatus.emergency : AircraftStatus.flying,
        );

      case AircraftCategory.wideBodyHeavy:
        final rwy = pickRunwayFor(210.0);
        final specSpeed = AircraftModel.defaultSpecSpeedForCategory(AircraftCategory.wideBodyHeavy);
        final scaledSpeed = AircraftModel.scaleSpeedForWidth(specSpeed, viewportWidth);
        return AircraftModel(
          id: 'AN225-$_flightCounter',
          callsign: 'Antonov 225',
          flightNumber: 'AN-$_flightCounter',
          airlineName: 'Antonov',
          aircraftType: 'Antonov 225',
          category: AircraftCategory.wideBodyHeavy,
          position: spawnPos,
          heading: targetHeading,
          speed: scaledSpeed,
          specSpeed: specSpeed,
          maxSpeed: scaledSpeed,
          maxTurnRate: 1.2,
          wingspan: 27.0,
          primaryColor: rwy.runwayColor,
          secondaryColor: rwy.runwayColor,
          assignedRunway: rwy.activeThresholdId,
          rolloutTotalDistance: 180.0,
          rolloutSpeed: scaledSpeed,
          maxFuel: 200.0,
          currentFuel: 200.0,
          isEmergencyFuel: triggerEmergency,
          emergencyTimer: 30.0,
          minRunwayLength: 210.0,
          status: triggerEmergency ? AircraftStatus.emergency : AircraftStatus.flying,
        );

      case AircraftCategory.militaryFighter:
        final rwy = pickRunwayFor(120.0);
        final specSpeed = AircraftModel.defaultSpecSpeedForCategory(AircraftCategory.militaryFighter);
        final scaledSpeed = AircraftModel.scaleSpeedForWidth(specSpeed, viewportWidth);
        return AircraftModel(
          id: 'F14-$_flightCounter',
          callsign: 'F-14 Tomcat',
          flightNumber: 'F14-$_flightCounter',
          airlineName: 'Tomcat',
          aircraftType: 'F-14 Tomcat',
          category: AircraftCategory.militaryFighter,
          position: spawnPos,
          heading: targetHeading,
          speed: scaledSpeed,
          specSpeed: specSpeed,
          maxSpeed: scaledSpeed,
          maxTurnRate: 2.6,
          wingspan: 20.0,
          primaryColor: rwy.runwayColor,
          secondaryColor: rwy.runwayColor,
          assignedRunway: rwy.activeThresholdId,
          rolloutTotalDistance: 140.0,
          rolloutSpeed: scaledSpeed,
          maxFuel: 180.0,
          currentFuel: 180.0,
          isEmergencyFuel: triggerEmergency,
          emergencyTimer: 30.0,
          minRunwayLength: 120.0,
          status: triggerEmergency ? AircraftStatus.emergency : AircraftStatus.flying,
        );

      case AircraftCategory.narrowBody:
        final rwy = pickRunwayFor(180.0);
        final specSpeed = AircraftModel.defaultSpecSpeedForCategory(AircraftCategory.narrowBody);
        final scaledSpeed = AircraftModel.scaleSpeedForWidth(specSpeed, viewportWidth);
        return AircraftModel(
          id: 'SR71-$_flightCounter',
          callsign: 'SR-71',
          flightNumber: 'SR-$_flightCounter',
          airlineName: 'Blackbird',
          aircraftType: 'SR-71',
          category: AircraftCategory.narrowBody,
          position: spawnPos,
          heading: targetHeading,
          speed: scaledSpeed,
          specSpeed: specSpeed,
          maxSpeed: scaledSpeed,
          maxTurnRate: 1.9,
          wingspan: 21.0,
          primaryColor: rwy.runwayColor,
          secondaryColor: rwy.runwayColor,
          assignedRunway: rwy.activeThresholdId,
          rolloutTotalDistance: 150.0,
          rolloutSpeed: scaledSpeed,
          maxFuel: 180.0,
          currentFuel: 180.0,
          isEmergencyFuel: triggerEmergency,
          emergencyTimer: 30.0,
          minRunwayLength: 180.0,
          status: triggerEmergency ? AircraftStatus.emergency : AircraftStatus.flying,
        );
    }
  }
}
