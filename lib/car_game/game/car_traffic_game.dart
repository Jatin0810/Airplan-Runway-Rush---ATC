import 'dart:math';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import '../../core/audio/atc_sound_manager.dart';
import '../../core/math/catmull_rom.dart';
import '../data/car_level_repository.dart';
import '../data/car_models.dart';
import '../data/car_progress_manager.dart';
import 'components/car_road_component.dart';
import 'components/car_route_component.dart';
import 'components/car_vehicle_component.dart';

/// Pure 90-degree flat overhead 2D Car Game Flame engine supporting both:
/// - [CarGameMode.parkingPuzzle]: Draw all routes cleanly, validate, then press START.
/// - [CarGameMode.highwayRush] & [CarGameMode.highwayEndless]: Live ongoing highway
///   traffic with 10s intersection stop-point countdowns and color-bay / exit routing.
class CarTrafficGame extends FlameGame {
  final CarLevelData levelData;
  final void Function(int handled, int target, int score) onStatsChanged;
  final void Function(String message) onStatusMessage;
  final void Function(bool allAssigned) onPuzzleReadinessChanged;
  final void Function(String reason) onGameOver;
  final void Function(int stars, int score) onLevelCompleted;

  CarTrafficGame({
    required this.levelData,
    required this.onStatsChanged,
    required this.onStatusMessage,
    required this.onPuzzleReadinessChanged,
    required this.onGameOver,
    required this.onLevelCompleted,
  });

  final Random _rng = Random();
  late CarMapLayout layout;
  late CarRoadComponent roadComponent;
  late CarRouteComponent routeComponent;

  final List<CarModel> cars = [];
  final Map<String, CarVehicleComponent> carComponents = {};

  final Map<String, double> _laneNextSpawn = {};
  final Map<String, int> _laneBurstLeft = {};
  double _playerSpawnTimer = 0.4;
  int _spawnedPlayerCars = 0;
  int _carCounter = 0;

  int carsHandled = 0;
  int score = 0;
  bool isPuzzleStarted = false;
  bool isPaused = false;
  bool isGameOver = false;
  bool isCrashPending = false;
  double _crashDelayTimer = 0.0;
  String _pendingCrashReason = '';
  Offset? collisionWorldPos;
  double gameSpeed = 1.0;

  // Route drawing session state
  CarModel? selectedCar;
  bool isDrawing = false;
  final List<Offset> activePoints = [];
  bool isLiveValid = true;
  Offset? liveSnapPos;
  String? _liveRejectReason;

  // Backup in case route draw is cancelled / invalid
  List<Offset> _backupPath = [];
  String? _backupSlotId;
  String? _backupExitId;
  bool _backupLocked = false;
  CarState _backupState = CarState.waitingStart;
  bool _hasMovedPastSlop = false;
  Offset? _panDownPos;

  Size _builtSize = Size.zero;

  @override
  Color backgroundColor() => const Color(0xFF8CC152);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    final viewSize = (size.x > 0 && size.y > 0) ? Size(size.x, size.y) : const Size(400, 760);
    _builtSize = viewSize;
    layout = levelData.buildLayout(viewSize);

    roadComponent = CarRoadComponent(layout: layout, viewportSize: viewSize);
    add(roadComponent);

    routeComponent = CarRouteComponent(
      getCars: () => cars,
      getSelectedCar: () => selectedCar,
      getLivePoints: () => activePoints,
      isLiveDrawing: () => isDrawing && _hasMovedPastSlop,
      isLiveValid: () => isLiveValid,
      getLiveTargetSnap: () => liveSnapPos,
      getCollisionPos: () => collisionWorldPos,
    );
    add(routeComponent);

    _setupInitialEntities(viewSize);
    onStatsChanged(carsHandled, levelData.targetCarsCount, score);
    onStatusMessage(levelData.hint);
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (size.x <= 0 || size.y <= 0 || !isLoaded) return;
    final newSize = Size(size.x, size.y);
    if ((newSize.width - _builtSize.width).abs() < 2 &&
        (newSize.height - _builtSize.height).abs() < 2) {
      return;
    }
    if (carsHandled == 0 && !isPuzzleStarted && _spawnedPlayerCars <= 1) {
      _rebuildWorldForSize(newSize);
    }
  }

  void _rebuildWorldForSize(Size newSize) {
    _builtSize = newSize;
    layout = levelData.buildLayout(newSize);
    roadComponent.updateLayout(layout, newSize);

    for (final c in List<CarModel>.from(cars)) {
      _removeCar(c);
    }
    _laneNextSpawn.clear();
    _laneBurstLeft.clear();
    _spawnedPlayerCars = 0;
    _setupInitialEntities(newSize);
  }

  void _setupInitialEntities(Size viewSize) {
    if (levelData.mode == CarGameMode.parkingPuzzle) {
      for (final spawn in layout.initialPuzzleCars) {
        final model = CarModel(
          id: spawn.id,
          colorType: spawn.colorType,
          objective: CarObjective.parkInSlot,
          position: spawn.position,
          heading: spawn.heading,
          speed: spawn.speed,
          state: CarState.waitingStart,
        );
        _addCar(model);
      }
      onPuzzleReadinessChanged(areAllPuzzleRoutesAssigned);
      return;
    }

    // Highway mode: pre-seed neutral highway traffic streams with clear crossable gaps
    for (final lane in layout.highwayLanes) {
      _laneNextSpawn[lane.id] = 0.6 + _rng.nextDouble() * 1.4;
      _laneBurstLeft[lane.id] = 1;

      final totalSpan = lane.totalLength;
      // Place 1-2 initial cars staggered away from center crossing so first gap is clear
      for (final frac in const [0.14, 0.80]) {
        final dist = totalSpan * frac;
        final sample = lane.sampleAtDistance(dist);
        _spawnNeutralHighwayCar(
          lane,
          customPos: sample.position,
          customHeading: sample.heading,
          customProgress: dist,
        );
      }
    }

    // Spawn first player car approaching stop line right away, then wait full interval
    _spawnPlayerHighwayCar();
    _playerSpawnTimer = levelData.spawnIntervalSeconds;
  }

  bool get areAllPuzzleRoutesAssigned {
    if (levelData.mode != CarGameMode.parkingPuzzle) return false;
    final playerCars = cars.where((c) => !c.isNeutralTraffic).toList();
    return playerCars.isNotEmpty && playerCars.every((c) => c.isRouteLocked && c.path.isNotEmpty);
  }

  void startPuzzleSimulation() {
    if (levelData.mode != CarGameMode.parkingPuzzle || isPuzzleStarted || isGameOver) {
      return;
    }
    if (!areAllPuzzleRoutesAssigned) {
      onStatusMessage('Assign a valid route for every car before pressing START!');
      AtcSoundManager().playTcasWarning();
      return;
    }
    isPuzzleStarted = true;
    for (final car in cars) {
      if (!car.isNeutralTraffic && car.path.isNotEmpty) {
        car.state = CarState.followingRoute;
        car.brakeLightsOn = false;
      }
    }
    AtcSoundManager().playVectorAssigned();
    onStatusMessage('Traffic released! Watch intersections cleanly.');
  }

  void resetAllPuzzleRoutes() {
    if (levelData.mode != CarGameMode.parkingPuzzle || isPuzzleStarted || isGameOver) {
      return;
    }
    for (final slot in layout.parkingSlots) {
      slot.reservedByCarId = null;
      slot.occupiedByCarId = null;
    }
    for (final car in cars) {
      car.path.clear();
      car.assignedSlotId = null;
      car.isRouteLocked = false;
      car.state = CarState.waitingStart;
    }
    onPuzzleReadinessChanged(false);
    onStatusMessage('Routes cleared. Draw paths to matching bays.');
  }

  void toggleGameSpeed() {
    gameSpeed = gameSpeed == 1.0 ? 2.0 : 1.0;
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

    if (isCrashPending) {
      _crashDelayTimer -= dt;
      super.update(dt);
      if (_crashDelayTimer <= 0.0) {
        isCrashPending = false;
        isGameOver = true;
        if (levelData.mode == CarGameMode.highwayEndless) {
          CarProgressManager().recordEndlessScore(score);
        }
        onGameOver(_pendingCrashReason);
      }
      return;
    }

    if (isGameOver) return;

    final effDt = dt * gameSpeed;
    super.update(effDt);

    if (levelData.hasOngoingHighway) {
      _updateHighwayPlayerSpawner(effDt);
      _updateOccupiedBayVacateTimers(effDt);
    }

    _updateCarsMovement(effDt);

    if (levelData.hasOngoingHighway) {
      _updateHighwayLanes(effDt);
    }

    _checkCollisions();
  }

  void _updateHighwayLanes(double dt) {
    final stoppedBlockers = cars
        .where((c) => !c.isNeutralTraffic && c.state == CarState.stoppedOnRoad)
        .toList();

    for (final lane in layout.highwayLanes) {
      final totalLen = lane.totalLength;

      // Sync laneProgressDist ONLY for cars actually positioned on this lane
      for (final c in cars) {
        if (!c.isNeutralTraffic || c.assignedSlotId != lane.id) continue;
        if (c.laneProgressDist <= 0.0 && (c.position - lane.spawnPos).distance > 5.0) {
          final proj = lane.projectPoint(c.position);
          if (proj.perpDist <= 30.0) {
            c.laneProgressDist = proj.progressDist;
          }
        }
      }

      // Remove cars that reached end of this lane
      cars.removeWhere((c) {
        if (!c.isNeutralTraffic || c.assignedSlotId != lane.id) return false;
        final proj = lane.projectPoint(c.position);
        final offLaneMovedAway = proj.perpDist > 80.0;
        if (offLaneMovedAway) return false;
        final done = c.laneProgressDist >= totalLen - 1.0 ||
            (c.position - lane.endPos).distance <= 6.0;
        if (done) {
          final comp = carComponents.remove(c.id);
          if (comp != null) remove(comp);
          return true;
        }
        return false;
      });

      final laneCars = cars
          .where((c) =>
              c.isNeutralTraffic &&
              c.assignedSlotId == lane.id &&
              lane.projectPoint(c.position).perpDist <= 80.0)
          .toList()
        ..sort((a, b) => b.laneProgressDist.compareTo(a.laneProgressDist));

      for (int i = 0; i < laneCars.length; i++) {
        final truck = laneCars[i];
        final truckProg = truck.laneProgressDist;
        var maxAllowedProg = double.infinity;

        // 1. Maintain 5-6px safe gap (5.5px) behind any truck ahead in the same lane
        for (int j = 0; j < i; j++) {
          final ahead = laneCars[j];
          final requiredCenter = (ahead.length * 0.5) + (truck.length * 0.5) + 5.5;
          maxAllowedProg = min(maxAllowedProg, ahead.laneProgressDist - requiredCenter);
        }

        // 2. Stop 5-6px safely behind any stopped player car overlapping this lane
        for (final blocker in stoppedBlockers) {
          final proj = lane.projectPoint(blocker.position);
          final diffAngle = blocker.heading - proj.heading;
          final latHalf = (blocker.length * 0.5) * sin(diffAngle).abs() +
              (blocker.width * 0.5) * cos(diffAngle).abs();
          if (proj.perpDist <= (truck.width * 0.5 + latHalf + 2.0) &&
              proj.progressDist > truckProg) {
            final alongHalf = (blocker.length * 0.5) * cos(diffAngle).abs() +
                (blocker.width * 0.5) * sin(diffAngle).abs();
            final requiredCenter = alongHalf + (truck.length * 0.5) + 5.5;
            maxAllowedProg = min(maxAllowedProg, proj.progressDist - requiredCenter);
          }
        }

        final unconstrained = truckProg + truck.speed * dt;
        final isHeldBack = unconstrained >= maxAllowedProg - 0.1;
        if (isHeldBack) {
          truck.laneProgressDist = max(truckProg, maxAllowedProg);
          truck.trafficResumeDelay = 0.5;
          truck.brakeLightsOn = true;
        } else if (truck.trafficResumeDelay > 0.0) {
          // Wait 0.5s after blocker clears so departing car never gets rear-ended!
          truck.trafficResumeDelay = max(0.0, truck.trafficResumeDelay - dt);
          truck.brakeLightsOn = truck.trafficResumeDelay > 0.0;
        } else {
          truck.laneProgressDist = unconstrained;
          truck.brakeLightsOn = false;
        }

        final sample = lane.sampleAtDistance(truck.laneProgressDist);
        truck.position = sample.position;
        truck.heading = sample.heading;
      }

      var next = (_laneNextSpawn[lane.id] ?? 1.5) - dt;
      if (next <= 0) {
        final spawnOrigin = lane.spawnPos;
        final clearAtOrigin = cars.every((c) => (c.position - spawnOrigin).distance > 58.0);
        if (clearAtOrigin) {
          _spawnNeutralHighwayCar(lane);
        }
        final burstLeft = _laneBurstLeft[lane.id] ?? 0;
        if (burstLeft > 0) {
          _laneBurstLeft[lane.id] = burstLeft - 1;
          next = 1.0 + _rng.nextDouble() * 0.55;
        } else {
          // Guaranteed reachable gap window so 10s entry timers are always solvable!
          _laneBurstLeft[lane.id] = _rng.nextInt(2); // 0 or 1 follow-up car
          next = lane.minGapSeconds +
              _rng.nextDouble() * (lane.maxGapSeconds - lane.minGapSeconds);
        }
      }
      _laneNextSpawn[lane.id] = next;
    }
  }

  void _spawnNeutralHighwayCar(
    HighwayLaneSpec lane, {
    Offset? customPos,
    double? customHeading,
    double customProgress = 0.0,
  }) {
    _carCounter++;
    final pos = customPos ?? lane.spawnPos;
    final car = CarModel(
      id: 'TRK-$_carCounter',
      colorType: CarColorType.neutral,
      isNeutralTraffic: true,
      position: pos,
      heading: customHeading ?? lane.heading,
      speed: lane.speed,
      assignedSlotId: lane.id, // Stores lane id cleanly for despawn check
      state: CarState.followingRoute,
      laneProgressDist: customProgress,
    );
    _addCar(car);
  }

  void _updateHighwayPlayerSpawner(double dt) {
    final targetCap = levelData.mode == CarGameMode.highwayEndless
        ? 999999
        : levelData.targetCarsCount;
    if (_spawnedPlayerCars >= targetCap) return;

    final activePlayerCars = cars.where(
      (c) =>
          !c.isNeutralTraffic &&
          c.state != CarState.parked &&
          c.state != CarState.exited &&
          c.state != CarState.crashed,
    ).length;
    final maxActive = max(4, layout.entryPoints.length * 3);
    if (activePlayerCars >= maxActive) return;

    _playerSpawnTimer -= dt;
    if (_playerSpawnTimer <= 0) {
      if (_spawnPlayerHighwayCar()) {
        _playerSpawnTimer = levelData.spawnIntervalSeconds;
      } else {
        _playerSpawnTimer = 0.8;
      }
    }
  }

  bool _spawnPlayerHighwayCar() {
    final freeEntries = layout.entryPoints.where((ep) {
      final distSpawnToStop = (ep.stopLinePos - ep.spawnPos).distance;
      final maxQueueSlots = max(2, min(4, ((distSpawnToStop - 22.0) / 34.0).floor() + 1));
      final queuedCount = cars.where((c) => c.entryId == ep.id && c.isInEntryQueue).length;
      if (queuedCount >= maxQueueSlots) return false;

      // Require >= 2px bumper gap (38px center clearance) at spawn so queued cars never overlap
      return cars.every((c) {
        if (c.isNeutralTraffic || c.state == CarState.crashed) return true;
        return (c.position - ep.spawnPos).distance >= c.length + 6.0;
      });
    }).toList();

    if (freeEntries.isEmpty) return false;
    final entry = freeEntries[_rng.nextInt(freeEntries.length)];

    // Find parking slots currently available & not already claimed by an active player car
    final freeSlots = layout.parkingSlots.where((slot) {
      if (slot.isOccupied || slot.reservedByCarId != null) return false;
      final activeSameColor = cars.any(
        (c) =>
            !c.isNeutralTraffic &&
            c.objective == CarObjective.parkInSlot &&
            c.colorType == slot.colorType &&
            c.state != CarState.parked &&
            c.state != CarState.crashed,
      );
      return !activeSameColor;
    }).toList();

    final activeExitCars = cars.where(
      (c) =>
          !c.isNeutralTraffic &&
          c.objective == CarObjective.crossToExit &&
          c.state != CarState.exited &&
          c.state != CarState.crashed,
    ).length;

    final bool spawnExitCar = levelData.includeCrossExitCars &&
        layout.exitZones.isNotEmpty &&
        activeExitCars < 2 &&
        (freeSlots.isEmpty || _rng.nextDouble() < 0.36);

    if (!spawnExitCar && freeSlots.isEmpty) return false;

    final CarObjective obj = spawnExitCar ? CarObjective.crossToExit : CarObjective.parkInSlot;
    // EXIT arrow cars exclusively use Green matching the green EXIT zone so they never clash with bay colors
    final CarColorType colorType =
        spawnExitCar ? CarColorType.green : freeSlots[_rng.nextInt(freeSlots.length)].colorType;

    final hasQueuedAhead = cars.any((c) => c.entryId == entry.id && c.isInEntryQueue);

    _carCounter++;
    _spawnedPlayerCars++;
    final car = CarModel(
      id: 'CAR-$_carCounter',
      colorType: colorType,
      objective: obj,
      position: entry.spawnPos,
      heading: entry.heading,
      speed: levelData.carSpeed,
      state: CarState.approachingStop,
      stopWaitRemaining: levelData.stopWaitSeconds,
      entryId: entry.id,
      isFrontOfQueue: !hasQueuedAhead,
      stopLinePos: entry.stopLinePos,
      autoLaunchTarget: entry.autoLaunchTarget,
    );
    _addCar(car);
    return true;
  }

  void _updateOccupiedBayVacateTimers(double dt) {
    final vacateAfter = levelData.vacateParkedAfterSec;
    if (vacateAfter == null) return;

    for (final slot in layout.parkingSlots) {
      final occupantId = slot.occupiedByCarId;
      if (occupantId == null) continue;
      final idx = cars.indexWhere((c) => c.id == occupantId);
      if (idx == -1) {
        slot.occupiedByCarId = null;
        continue;
      }
      final parkedCar = cars[idx];
      parkedCar.parkedDwellTimer += dt;
      if (parkedCar.parkedDwellTimer >= vacateAfter - 0.5) {
        final fade = ((parkedCar.parkedDwellTimer - (vacateAfter - 0.5)) / 0.5).clamp(0.0, 1.0);
        parkedCar.opacity = 1.0 - fade;
      }
      if (parkedCar.parkedDwellTimer >= vacateAfter) {
        slot.occupiedByCarId = null;
        _removeCar(parkedCar);
      }
    }
  }

  void _updateCarsMovement(double dt) {
    final toRemoveExited = <CarModel>[];

    // Update ordered entry queues first so 1st..4th cars maintain an exact 2px bumper gap
    _updateEntryQueues(dt);

    for (final car in cars) {
      if (car.isNeutralTraffic ||
          car.state == CarState.crashed ||
          car.state == CarState.waitingStart ||
          car.state == CarState.stoppedOnRoad ||
          car.state == CarState.parked ||
          car.state == CarState.exited) {
        continue;
      }

      // Already processed above by _updateEntryQueues
      if (car.isInEntryQueue) continue;

      // Fallback for un-tagged test/custom cars without an entryId
      if (car.state == CarState.approachingStop && car.stopLinePos != null) {
        final toStop = car.stopLinePos! - car.position;
        final dist = toStop.distance;
        if (dist <= 3.5) {
          car.position = car.stopLinePos!;
          car.state = CarState.atStopPoint;
          car.brakeLightsOn = true;
          car.isFrontOfQueue = true;
          car.stopWaitRemaining = levelData.stopWaitSeconds;
        } else {
          final step = min(dist, car.speed * 0.72 * dt);
          car.position += (toStop / dist) * step;
        }
        continue;
      }

      if (car.state == CarState.atStopPoint) {
        car.stopWaitRemaining = max(0.0, car.stopWaitRemaining - dt);
        if (car.stopWaitRemaining <= 0.0) {
          car.state = CarState.autoLaunching;
          car.isFrontOfQueue = false;
          car.brakeLightsOn = false;
          car.path = [car.autoLaunchTarget ?? (car.position + Offset(cos(car.heading), sin(car.heading)) * 300)];
          AtcSoundManager().playTcasWarning();
          onStatusMessage('10s elapsed! Unguided car entered the highway!');
        }
        continue;
      }

      // 3. Smooth parking settle inside target bay
      if (car.state == CarState.parking && car.assignedSlotId != null) {
        final slot = layout.parkingSlots.firstWhere((s) => s.id == car.assignedSlotId);
        car.parkAnimTimer += dt;
        final t = (car.parkAnimTimer / 0.35).clamp(0.0, 1.0);
        car.position = Offset.lerp(car.position, slot.center, min(1.0, dt * 10.0))!;
        car.heading = CatmullRomSplineUtil.lerpAngle(car.heading, slot.parkHeading, min(1.0, dt * 12.0));
        if (t >= 1.0 || (car.position - slot.center).distance <= 1.8) {
          car.position = slot.center;
          car.heading = slot.parkHeading;
          car.state = CarState.parked;
          car.brakeLightsOn = true;
          car.path.clear();
          slot.occupiedByCarId = car.id;
          slot.reservedByCarId = null;
          _recordCarSuccess();
        }
        continue;
      }

      // 4. Following player spline route OR auto-launching straight across road
      if (car.state == CarState.followingRoute || car.state == CarState.autoLaunching) {
        _advanceCarAlongPath(car, dt);

        // Check arrival into assigned parking slot
        if (car.state == CarState.followingRoute && car.assignedSlotId != null) {
          final slot = layout.parkingSlots.firstWhere((s) => s.id == car.assignedSlotId);
          if ((car.position - slot.center).distance <= 14.0 ||
              (car.path.isEmpty && slot.rect.inflate(4).contains(car.position))) {
            car.state = CarState.parking;
            car.parkAnimTimer = 0.0;
            car.path.clear();
            continue;
          }
        }

        // Check arrival at opposite highway exit
        if (car.state == CarState.followingRoute && car.assignedExitId != null) {
          final exit = layout.exitZones.firstWhere((e) => e.id == car.assignedExitId);
          if (exit.rect.inflate(4).contains(car.position) ||
              (car.path.isEmpty && (car.position - exit.center).distance <= 22.0)) {
            car.state = CarState.exited;
            car.path.clear();
            toRemoveExited.add(car);
            _recordCarSuccess();
            continue;
          }
        }

        // If auto-launched car ran offscreen without hitting anything, still fail cleanly!
        if (car.state == CarState.autoLaunching && car.path.isEmpty) {
          _triggerCollision(
            car.position,
            'Stop-line timeout! Car auto-launched across the highway without a route.',
            [car],
          );
          return;
        }

        // Highway route ended midway or at a non-matching spot -> stop right at endpoint!
        if (car.state == CarState.followingRoute && car.path.isEmpty) {
          car.state = CarState.stoppedOnRoad;
          car.brakeLightsOn = true;
          car.isRouteLocked = false;
          car.isFrontOfQueue = false;
          onStatusMessage('Car stopped—draw another route to guide it to its target!');
        }
      }
    }

    for (final exited in toRemoveExited) {
      _removeCar(exited);
    }

    _syncLiveRouteWithSelectedCar();
  }

  /// Maintains clean stop-slot queues per entry point so 1st..4th cars queue
  /// behind each other with an exact 2px bumper gap and zero start-point crashes.
  void _updateEntryQueues(double dt) {
    for (final ep in layout.entryPoints) {
      final dir = Offset(cos(ep.heading), sin(ep.heading));
      final perp = Offset(-dir.dy, dir.dx);

      double alongStop(Offset p) =>
          (p.dx - ep.stopLinePos.dx) * dir.dx + (p.dy - ep.stopLinePos.dy) * dir.dy;
      double crossStop(Offset p) =>
          (p.dx - ep.stopLinePos.dx) * perp.dx + (p.dy - ep.stopLinePos.dy) * perp.dy;

      final queued = cars.where((c) => c.entryId == ep.id && c.isInEntryQueue).toList()
        ..sort((a, b) => alongStop(b.position).compareTo(alongStop(a.position)));

      if (queued.isEmpty) continue;

      // Also track departing cars still physically inside the entry corridor ahead of the stop line
      final departingInCorridor = cars.where((c) {
        if (c.isNeutralTraffic || c.entryId != ep.id) return false;
        if (c.state != CarState.followingRoute && c.state != CarState.autoLaunching) {
          return false;
        }
        final s = alongStop(c.position);
        return s > -220.0 && s < 42.0 && crossStop(c.position).abs() <= c.width + 4.0;
      }).toList();

      for (int i = 0; i < queued.length; i++) {
        final car = queued[i];
        var targetS = 0.0; // Default target is Slot 0 at stopLinePos

        if (i > 0) {
          final front = queued[i - 1];
          final centerSpacing = (front.length + car.length) * 0.5 + 2.0;
          targetS = min(targetS, alongStop(front.position) - centerSpacing);
        }

        final carS = alongStop(car.position);
        for (final dep in departingInCorridor) {
          final depS = alongStop(dep.position);
          if (depS >= carS - 4.0) {
            final centerSpacing = (dep.length + car.length) * 0.5 + 2.0;
            targetS = min(targetS, depS - centerSpacing);
          }
        }

        final targetPos = ep.stopLinePos + dir * targetS;
        final diffS = targetS - carS;
        final isFrontSlot = i == 0 && targetS.abs() <= 1.5;

        if (diffS <= 2.0) {
          car.position = targetPos;
          car.heading = ep.heading;
          car.state = CarState.atStopPoint;
          car.brakeLightsOn = true;
          car.isFrontOfQueue = isFrontSlot;

          if (isFrontSlot) {
            car.stopWaitRemaining = max(0.0, car.stopWaitRemaining - dt);
            if (car.stopWaitRemaining <= 0.0) {
              car.state = CarState.autoLaunching;
              car.isFrontOfQueue = false;
              car.brakeLightsOn = false;
              car.path = [car.autoLaunchTarget ?? (car.position + dir * 300)];
              AtcSoundManager().playTcasWarning();
              onStatusMessage('10s elapsed! Unguided car entered the highway!');
            }
          } else {
            // Preserve full 10s countdown until this car reaches the front stop slot
            car.stopWaitRemaining = levelData.stopWaitSeconds;
          }
        } else {
          car.state = CarState.approachingStop;
          car.isFrontOfQueue = false;
          car.brakeLightsOn = false;
          final step = min(diffS, car.speed * 0.72 * dt);
          final nextS = carS + step;
          car.position = ep.stopLinePos + dir * nextS;
          car.heading = ep.heading;

          if (diffS - step <= 1.2) {
            car.position = targetPos;
            car.state = CarState.atStopPoint;
            car.brakeLightsOn = true;
            car.isFrontOfQueue = isFrontSlot;
          }
        }
      }
    }
  }

  void _advanceCarAlongPath(CarModel car, double dt) {
    final stepDist = car.speed * dt;
    final fwd = Offset(cos(car.heading), sin(car.heading));

    while (car.path.isNotEmpty) {
      final wp = car.path.first;
      final dist = (wp - car.position).distance;
      final popRadius = car.path.length == 1 ? 8.0 : 14.0;
      if (dist <= popRadius) {
        car.path.removeAt(0);
        continue;
      }
      if (car.path.length >= 2) {
        final next = car.path[1];
        final seg = next - wp;
        final segLen2 = seg.dx * seg.dx + seg.dy * seg.dy;
        final passedAlongSeg = segLen2 > 0.5 &&
            dist <= 36.0 &&
            (seg.dx * (car.position.dx - wp.dx) + seg.dy * (car.position.dy - wp.dy)) >
                segLen2 * 0.05;
        final wpBehindNose = dist <= 28.0 &&
            ((wp.dx - car.position.dx) * fwd.dx + (wp.dy - car.position.dy) * fwd.dy) < -2.0 &&
            ((next.dx - wp.dx) * fwd.dx + (next.dy - wp.dy) * fwd.dy) > 0;
        if (passedAlongSeg || wpBehindNose) {
          car.path.removeAt(0);
          continue;
        }
      }
      break;
    }

    if (car.path.isNotEmpty) {
      final lookAhead = CatmullRomSplineUtil.computeLookAheadTarget(
        car.position,
        car.path,
        14.0,
      );
      final targetHeading = atan2(lookAhead.dy - car.position.dy, lookAhead.dx - car.position.dx);
      car.heading = CatmullRomSplineUtil.steerTowards(
        currentHeading: car.heading,
        targetHeading: targetHeading,
        maxTurnRate: 10.5 * dt,
      );
      car.position += Offset(cos(car.heading), sin(car.heading)) * stepDist;
    } else if (car.state == CarState.autoLaunching) {
      car.position += Offset(cos(car.heading), sin(car.heading)) * stepDist;
    }
  }

  void _recordCarSuccess() {
    carsHandled++;
    score += 1;
    AtcSoundManager().playTouchdownSuccess();

    if (levelData.mode == CarGameMode.highwayEndless) {
      CarProgressManager().updateEndlessBestIfHigher(score);
    }
    onStatsChanged(carsHandled, levelData.targetCarsCount, score);

    if (levelData.mode != CarGameMode.highwayEndless &&
        carsHandled >= levelData.targetCarsCount) {
      isGameOver = true;
      CarProgressManager().completeLevel(
        mode: levelData.mode,
        levelNumber: levelData.levelNumber,
        maxLevels: levelData.mode == CarGameMode.parkingPuzzle
            ? CarLevelRepository.puzzleLevels.length
            : CarLevelRepository.highwayLevels.length,
        stars: 3,
        carsHandled: carsHandled,
      );
      onLevelCompleted(3, score);
    }
  }

  // Dual-axle capsule hitbox check: accurate rectangular car collision!
  (Offset, Offset) _axleCenters(CarModel car) {
    final forward = Offset(cos(car.heading), sin(car.heading)) * (car.length * 0.24);
    return (car.position + forward, car.position - forward);
  }

  void _checkCollisions() {
    final activeCars = cars.where((c) => c.isActiveCollisionTarget).toList();

    for (final car in activeCars) {
      if (car.isNeutralTraffic || car.state == CarState.waitingStart) continue;

      final (f1, r1) = _axleCenters(car);
      // 1. Barrier (concrete, stone wall, off-bridge river, or tree) collision check
      final hitBarrier = layout.findBarrierAtPoint(f1, padding: 5.5) ??
          layout.findBarrierAtPoint(r1, padding: 5.5);
      if (hitBarrier != null) {
        final crashPos = layout.isPointInsideBarrier(f1, padding: 5.5) ? f1 : r1;
        final reason = switch (hitBarrier.kind) {
          BarrierKind.river => 'Vehicle plunged into the river!',
          BarrierKind.tree => 'Vehicle crashed into a tree!',
          BarrierKind.concrete || BarrierKind.stoneWall => 'Vehicle struck a roadside barrier!',
        };
        _triggerCollision(crashPos, reason, [car]);
        return;
      }

      if (levelData.mode == CarGameMode.parkingPuzzle &&
          (car.state == CarState.followingRoute || car.state == CarState.autoLaunching) &&
          !layout.isPointOnDrivableSurface(car.position, edgeTolerance: 18.0)) {
        _triggerCollision(car.position, 'Vehicle drove off the road!', [car]);
        return;
      }
    }

    // 2. Car-to-Car collision check (player vs neutral highway, and player vs player)
    for (int i = 0; i < activeCars.length; i++) {
      final a = activeCars[i];
      if (a.state == CarState.waitingStart) continue;
      for (int j = i + 1; j < activeCars.length; j++) {
        final b = activeCars[j];
        if (b.state == CarState.waitingStart) continue;
        if (a.isNeutralTraffic && b.isNeutralTraffic) continue; // Guaranteed neutral separation
        // Queued cars at the same entry stop-slot maintain 2px spacing and never collide at start
        if (a.entryId != null &&
            a.entryId == b.entryId &&
            a.isInEntryQueue &&
            b.isInEntryQueue) {
          continue;
        }

        final (af, ar) = _axleCenters(a);
        final (bf, br) = _axleCenters(b);
        final minAxleDist = [
          (af - bf).distance,
          (af - br).distance,
          (ar - bf).distance,
          (ar - br).distance,
        ].reduce(min);

        if (minAxleDist <= 14.5) {
          final mid = Offset.lerp(a.position, b.position, 0.5)!;
          final msg = (a.isNeutralTraffic || b.isNeutralTraffic)
              ? 'Highway traffic accident! Wait for a wider gap.'
              : 'Vehicle collision inside intersection!';
          _triggerCollision(mid, msg, [a, b]);
          return;
        }
      }
    }
  }

  void _triggerCollision(Offset crashPos, String reason, List<CarModel> involved) {
    collisionWorldPos = crashPos;
    isCrashPending = true;
    _crashDelayTimer = 1.1;
    _pendingCrashReason = reason;
    for (final c in involved) {
      c.state = CarState.crashed;
      c.path.clear();
    }
    AtcSoundManager().playTcasWarning();
    onStatusMessage(reason);
  }

  // ===========================================================================
  // INTERACTIVE ROUTE DRAWING & VALIDATION
  // ===========================================================================
  void handlePanDown(Offset screenPos) {
    if (isGameOver || isPaused || isCrashPending) return;
    if (levelData.mode == CarGameMode.parkingPuzzle && isPuzzleStarted) return;

    CarModel? closest;
    double minDist = double.infinity;
    for (final car in cars) {
      if (!car.isEditable) continue;
      final d = (car.position - screenPos).distance;
      if (d <= 44.0 && d < minDist) {
        minDist = d;
        closest = car;
      }
    }
    if (closest == null) return;

    selectedCar = closest;
    carComponents[closest.id]?.isSelected = true;

    _backupPath = List<Offset>.from(closest.path);
    _backupSlotId = closest.assignedSlotId;
    _backupExitId = closest.assignedExitId;
    _backupLocked = closest.isRouteLocked;
    _backupState = closest.state;

    _hasMovedPastSlop = false;
    _panDownPos = screenPos;
    isDrawing = true;
    isLiveValid = true;
    liveSnapPos = null;
    _liveRejectReason = null;
    activePoints.clear();
    AtcSoundManager().playAircraftSelected();
  }

  void handlePanUpdate(Offset screenPos) {
    if (isGameOver || isPaused || isCrashPending) return;
    if (!isDrawing || selectedCar == null) return;
    final car = selectedCar!;

    if (!_hasMovedPastSlop) {
      if ((screenPos - (_panDownPos ?? car.position)).distance < 4.0) return;
      _hasMovedPastSlop = true;
      // Temporarily release slot reservation while redrawing
      if (car.assignedSlotId != null) {
        for (final s in layout.parkingSlots) {
          if (s.id == car.assignedSlotId && s.reservedByCarId == car.id) {
            s.reservedByCarId = null;
          }
        }
      }
      activePoints.clear();
    }

    CatmullRomSplineUtil.appendFilteredTouchPoint(
      activePoints,
      car.position,
      screenPos,
      minStep: 6.0,
      maxChord: 16.0,
    );

    if (activePoints.length > 1) {
      final trimmed = _trimPathForCar(car, activePoints);
      activePoints
        ..clear()
        ..addAll(trimmed);
    }

    _validateLivePath(car);
  }

  List<Offset> _trimPathForCar(CarModel car, List<Offset> points) {
    return CatmullRomSplineUtil.trimCoveredRoutePrefix(
      points,
      car.position,
      car.heading,
      canAdvancePast: (nextPt) => !_segmentHitsAnyBarrier(car.position, nextPt),
    );
  }

  void _syncLiveRouteWithSelectedCar() {
    final car = selectedCar;
    if (!isDrawing || !_hasMovedPastSlop || car == null || activePoints.length <= 1) {
      return;
    }
    final trimmed = _trimPathForCar(car, activePoints);
    if (trimmed.length != activePoints.length) {
      activePoints
        ..clear()
        ..addAll(trimmed);
      _validateLivePath(car);
    }
  }

  void _validateLivePath(CarModel car) {
    isLiveValid = true;
    liveSnapPos = null;
    _liveRejectReason = null;

    if (activePoints.isEmpty) return;

    // In Highway modes, the car always follows whatever route the user draws
    // (correct bay/exit, wrong side, or mid-highway partial route).
    if (levelData.mode != CarGameMode.parkingPuzzle) {
      final (matched, slot, exit, _) = _evaluateTargetMatch(car, activePoints.last);
      if (matched) {
        liveSnapPos = slot?.center ?? exit?.center;
      }
      return;
    }

    // Parking Puzzle strict pre-START validation:
    // 1. Barrier (wall, tree, river off-bridge) & Drivable road check across drawn points
    Offset prev = car.position;
    for (final pt in activePoints) {
      final barrier = _segmentHitBarrier(prev, pt);
      if (barrier != null) {
        isLiveValid = false;
        _liveRejectReason = switch (barrier.kind) {
          BarrierKind.river => 'Cross the river only over a bridge!',
          BarrierKind.tree => 'Steer around the trees!',
          BarrierKind.concrete || BarrierKind.stoneWall => 'Route cannot pass through walls or barriers!',
        };
        return;
      }
      if (!layout.isPointOnDrivableSurface(pt, edgeTolerance: 14.0)) {
        isLiveValid = false;
        _liveRejectReason = 'Keep the route inside drivable roads!';
        return;
      }
      prev = pt;
    }

    // 2. Non-crossing puzzle rule for early Puzzle levels
    if (!levelData.allowRouteCrossing && _wouldCrossOtherRoutes(car, activePoints)) {
      isLiveValid = false;
      _liveRejectReason = 'Routes cannot cross each other in this level!';
      return;
    }

    // 3. Target Bay & Mandatory Pass-Through Gate verification
    final (matched, slot, exit, err) = _evaluateTargetMatch(car, activePoints.last);
    if (matched) {
      final missingCp = _findMissingCheckpoint(car, [car.position, ...activePoints]);
      if (missingCp != null) {
        isLiveValid = false;
        _liveRejectReason = 'Route must pass through the ${missingCp.label} zone first!';
        return;
      }
      liveSnapPos = slot?.center ?? exit?.center;
    } else if (err != null) {
      isLiveValid = false;
      _liveRejectReason = err;
    }
  }

  void handlePanEnd() {
    if (!isDrawing || selectedCar == null) return;
    final car = selectedCar!;

    if (!_hasMovedPastSlop || activePoints.isEmpty) {
      _restoreBackup(car);
      _endSession(car);
      return;
    }

    _validateLivePath(car);
    final (matched, slot, exit, err) = _evaluateTargetMatch(car, activePoints.last);

    if (levelData.mode != CarGameMode.parkingPuzzle) {
      // Highway modes: commit drawn route unconditionally (matched bay/exit OR partial/wrong-side stop!)
      final finalPath = List<Offset>.from(activePoints);
      if (matched && slot != null) {
        final alreadyEnteredSlot = slot.rect.inflate(2.0).contains(finalPath.last) ||
            finalPath.any((p) => (p - slot.entryPoint).distance <= 14.0);
        if (!alreadyEnteredSlot && (finalPath.last - slot.entryPoint).distance > 8.0) {
          finalPath.add(slot.entryPoint);
        }
        if ((finalPath.last - slot.center).distance > 6.0) {
          finalPath.add(slot.center);
        }
        slot.reservedByCarId = car.id;
        car.assignedSlotId = slot.id;
        car.assignedExitId = null;
        car.isRouteLocked = true;
      } else if (matched && exit != null) {
        if ((finalPath.last - exit.center).distance > 8.0) {
          finalPath.add(exit.center);
        }
        car.assignedExitId = exit.id;
        car.assignedSlotId = null;
        car.isRouteLocked = true;
      } else {
        car.assignedSlotId = null;
        car.assignedExitId = null;
        car.isRouteLocked = false;
        if (err != null) {
          onStatusMessage(err);
        }
      }

      car.path = _trimPathForCar(car, finalPath);
      car.isFrontOfQueue = false;
      car.state = CarState.followingRoute;
      car.brakeLightsOn = false;
      AtcSoundManager().playVectorAssigned();
      _endSession(car);
      return;
    }

    if (isLiveValid && matched && (slot != null || exit != null)) {
      final finalPath = List<Offset>.from(activePoints);
      if (slot != null) {
        final alreadyEnteredSlot = slot.rect.inflate(2.0).contains(finalPath.last) ||
            finalPath.any((p) => (p - slot.entryPoint).distance <= 14.0);
        if (!alreadyEnteredSlot && (finalPath.last - slot.entryPoint).distance > 8.0) {
          finalPath.add(slot.entryPoint);
        }
        if ((finalPath.last - slot.center).distance > 6.0) {
          finalPath.add(slot.center);
        }
        slot.reservedByCarId = car.id;
        car.assignedSlotId = slot.id;
        car.assignedExitId = null;
      } else if (exit != null) {
        if ((finalPath.last - exit.center).distance > 8.0) {
          finalPath.add(exit.center);
        }
        car.assignedExitId = exit.id;
        car.assignedSlotId = null;
      }

      car.path = _trimPathForCar(car, finalPath);
      car.isRouteLocked = true;
      car.isFrontOfQueue = false;
      AtcSoundManager().playVectorAssigned();
      onPuzzleReadinessChanged(areAllPuzzleRoutesAssigned);
    } else {
      _restoreBackup(car);
      final msg = _liveRejectReason ??
          err ??
          'Finish route inside the matching ${car.colorType.label} parking bay!';
      onStatusMessage(msg);
      AtcSoundManager().playTcasWarning();
    }

    _endSession(car);
  }

  void handlePanCancel() {
    if (!isDrawing || selectedCar == null) return;
    final car = selectedCar!;
    _restoreBackup(car);
    _endSession(car);
  }

  void _restoreBackup(CarModel car) {
    car.path = List<Offset>.from(_backupPath);
    car.assignedSlotId = _backupSlotId;
    car.assignedExitId = _backupExitId;
    car.isRouteLocked = _backupLocked;
    if (_backupSlotId != null) {
      for (final s in layout.parkingSlots) {
        if (s.id == _backupSlotId && s.reservedByCarId == null) {
          s.reservedByCarId = car.id;
        }
      }
    }
    if (car.state != CarState.crashed &&
        car.state != CarState.parked &&
        car.state != CarState.exited) {
      car.state = _backupState;
    }
  }

  void _endSession(CarModel car) {
    carComponents[car.id]?.isSelected = false;
    isDrawing = false;
    selectedCar = null;
    activePoints.clear();
    isLiveValid = true;
    liveSnapPos = null;
    _liveRejectReason = null;
    _hasMovedPastSlop = false;
    _panDownPos = null;
  }

  (bool matched, ParkingSlotData? slot, RoadExitZone? exit, String? error) _evaluateTargetMatch(
    CarModel car,
    Offset tip,
  ) {
    if (car.objective == CarObjective.crossToExit) {
      final originHeading = car.entryId == null
          ? car.heading
          : layout.entryPoints
                  .where((ep) => ep.id == car.entryId)
                  .map((ep) => ep.heading)
                  .firstOrNull ??
              car.heading;
      for (final exit in layout.exitZones) {
        if (exit.rect.inflate(16.0).contains(tip) || (tip - exit.center).distance <= 36.0) {
          // Require opposite-side exit (dot product of exit direction and entry direction > 0.4)
          final dirMatch = cos(exit.heading - originHeading) > 0.4;
          if (!dirMatch) {
            return (false, null, null, 'Route across to the opposite green EXIT lane!');
          }
          return (true, null, exit, null);
        }
      }
      for (final slot in layout.parkingSlots) {
        if (slot.rect.inflate(8.0).contains(tip)) {
          return (false, null, null, 'Green arrow cars must drive to the green EXIT!');
        }
      }
      return (false, null, null, null);
    }

    for (final slot in layout.parkingSlots) {
      if (slot.rect.inflate(12.0).contains(tip) || (tip - slot.center).distance <= 34.0) {
        if (slot.colorType != car.colorType) {
          return (
            false,
            null,
            null,
            'Wrong slot color! Match ${car.colorType.label} car to ${car.colorType.label} bay.',
          );
        }
        if (slot.isOccupied || (slot.reservedByCarId != null && slot.reservedByCarId != car.id)) {
          return (false, null, null, 'Slot ${slot.id} is already occupied or assigned!');
        }
        return (true, slot, null, null);
      }
    }
    return (false, null, null, null);
  }

  RoadBarrier? _segmentHitBarrier(Offset a, Offset b) {
    const samples = 6;
    for (int i = 0; i <= samples; i++) {
      final pt = Offset.lerp(a, b, i / samples)!;
      final hit = layout.findBarrierAtPoint(pt, padding: 4.0);
      if (hit != null) return hit;
    }
    return null;
  }

  bool _segmentHitsAnyBarrier(Offset a, Offset b) => _segmentHitBarrier(a, b) != null;

  RouteCheckpointZone? _findMissingCheckpoint(CarModel car, List<Offset> poly) {
    for (final cp in layout.checkpoints) {
      if (cp.requiredColor != null && cp.requiredColor != car.colorType) {
        continue;
      }
      final targetRect = cp.rect.inflate(6.0);
      var visited = false;
      for (int i = 0; i < poly.length - 1 && !visited; i++) {
        const samples = 6;
        for (int s = 0; s <= samples; s++) {
          final pt = Offset.lerp(poly[i], poly[i + 1], s / samples)!;
          if (targetRect.contains(pt)) {
            visited = true;
            break;
          }
        }
      }
      if (!visited && poly.any(targetRect.contains)) {
        visited = true;
      }
      if (!visited) return cp;
    }
    return null;
  }

  bool _wouldCrossOtherRoutes(CarModel editingCar, List<Offset> candidate) {
    if (candidate.isEmpty) return false;
    final candPts = <Offset>[editingCar.position, ...candidate];

    for (final other in cars) {
      if (other.id == editingCar.id || other.isNeutralTraffic || other.path.isEmpty) {
        continue;
      }
      final otherPts = <Offset>[other.position, ...other.path];
      for (int i = 0; i < candPts.length - 1; i++) {
        for (int j = 0; j < otherPts.length - 1; j++) {
          if (_segmentsIntersect(
            candPts[i],
            candPts[i + 1],
            otherPts[j],
            otherPts[j + 1],
          )) {
            return true;
          }
        }
      }
    }
    return false;
  }

  static bool _segmentsIntersect(Offset a1, Offset a2, Offset b1, Offset b2) {
    double cross(Offset p, Offset q, Offset r) =>
        (q.dx - p.dx) * (r.dy - p.dy) - (q.dy - p.dy) * (r.dx - p.dx);

    bool onSeg(Offset p, Offset q, Offset r) =>
        q.dx <= max(p.dx, r.dx) &&
        q.dx >= min(p.dx, r.dx) &&
        q.dy <= max(p.dy, r.dy) &&
        q.dy >= min(p.dy, r.dy);

    final d1 = cross(b1, b2, a1);
    final d2 = cross(b1, b2, a2);
    final d3 = cross(a1, a2, b1);
    final d4 = cross(a1, a2, b2);

    if (((d1 > 0 && d2 < 0) || (d1 < 0 && d2 > 0)) &&
        ((d3 > 0 && d4 < 0) || (d3 < 0 && d4 > 0))) {
      return true;
    }
    if (d1 == 0 && onSeg(b1, a1, b2)) return true;
    if (d2 == 0 && onSeg(b1, a2, b2)) return true;
    if (d3 == 0 && onSeg(a1, b1, a2)) return true;
    if (d4 == 0 && onSeg(a1, b2, a2)) return true;
    return false;
  }

  void _addCar(CarModel model) {
    cars.add(model);
    final comp = CarVehicleComponent(model: model);
    carComponents[model.id] = comp;
    add(comp);
  }

  void _removeCar(CarModel model) {
    cars.remove(model);
    final comp = carComponents.remove(model.id);
    if (comp != null) remove(comp);
  }
}

