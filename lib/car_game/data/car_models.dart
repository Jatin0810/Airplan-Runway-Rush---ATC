import 'dart:math';
import 'dart:ui';
import '../../core/theme/atc_colors.dart';

/// Separate Car Game modes:
/// - [parkingPuzzle]: Draw routes for all stationary cars, validate, then press START.
/// - [highwayRush]: Live ongoing highway traffic + 10s entry stop-line countdown + P1/P2/P3 & exits.
/// - [highwayEndless]: Endless score-chasing on multi-entry live highway.
enum CarGameMode {
  parkingPuzzle,
  highwayRush,
  highwayEndless,
}

enum CarColorType {
  red('Red', Color(0xFFEF4444), TargetSymbol.circle),
  blue('Blue', Color(0xFF3B82F6), TargetSymbol.diamond),
  black('Black', Color(0xFF334155), TargetSymbol.triangle),
  yellow('Yellow', Color(0xFFFACC15), TargetSymbol.cross),
  green('Green', Color(0xFF22C55E), TargetSymbol.star),
  neutral('Traffic', Color(0xFFCBD5E1), TargetSymbol.square);

  final String label;
  final Color color;
  final TargetSymbol symbol;
  const CarColorType(this.label, this.color, this.symbol);
}

enum CarObjective {
  parkInSlot,
  crossToExit,
}

enum CarState {
  waitingStart, // Static Draw-then-START puzzle car waiting for player START press
  approachingStop, // Highway entry car driving up to the intersection stop bar
  atStopPoint, // Waiting at stop bar with 10s countdown before auto-launch
  followingRoute, // Driving smoothly along player-drawn spline
  stoppedOnRoad, // Highway car stopped at end of a partial/non-target drawn route
  parking, // Settling/aligning smoothly inside target parking bay
  parked, // Successfully parked (stays inside slot)
  autoLaunching, // 10s timer expired -> driving straight unguided into traffic
  exited, // Safely crossed highway out of exit lane
  crashed, // Collided with another vehicle or barrier
}

class CarModel {
  final String id;
  final CarColorType colorType;
  final CarObjective objective;
  final bool isNeutralTraffic;

  Offset position;
  double heading; // radians
  double speed; // px/sec
  final double length;
  final double width;

  List<Offset> path;
  String? assignedSlotId;
  String? assignedExitId;
  bool isRouteLocked;

  CarState state;
  double stopWaitRemaining; // Starts at 10.0s in Highway mode
  final String? entryId;
  bool isFrontOfQueue;
  final Offset? stopLinePos;
  final Offset? autoLaunchTarget;

  double parkAnimTimer;
  double parkedDwellTimer;
  double opacity;
  bool brakeLightsOn;
  double trafficResumeDelay;
  double laneProgressDist;

  CarModel({
    required this.id,
    required this.colorType,
    this.objective = CarObjective.parkInSlot,
    this.isNeutralTraffic = false,
    required this.position,
    required this.heading,
    required this.speed,
    this.length = 32.0,
    this.width = 17.0,
    List<Offset>? path,
    this.assignedSlotId,
    this.assignedExitId,
    this.isRouteLocked = false,
    this.state = CarState.waitingStart,
    this.stopWaitRemaining = 10.0,
    this.entryId,
    this.isFrontOfQueue = true,
    this.stopLinePos,
    this.autoLaunchTarget,
    this.parkAnimTimer = 0.0,
    this.parkedDwellTimer = 0.0,
    this.opacity = 1.0,
    this.brakeLightsOn = false,
    this.trafficResumeDelay = 0.0,
    this.laneProgressDist = 0.0,
  }) : path = path ?? [];

  Color get color => colorType.color;
  TargetSymbol get symbol => colorType.symbol;

  bool get isActiveCollisionTarget =>
      state != CarState.parked &&
      state != CarState.exited &&
      state != CarState.crashed &&
      opacity > 0.25;

  bool get isInEntryQueue =>
      !isNeutralTraffic &&
      entryId != null &&
      (state == CarState.approachingStop || state == CarState.atStopPoint);

  bool get isEditable =>
      !isNeutralTraffic &&
      (state == CarState.waitingStart ||
          state == CarState.atStopPoint ||
          state == CarState.approachingStop ||
          state == CarState.followingRoute ||
          state == CarState.stoppedOnRoad);
}

enum BarrierKind {
  concrete,
  river,
  tree,
  stoneWall,
}

class RoadRect {
  final Rect rect;
  final bool isHighway;
  final double? laneDividerX;
  final double? laneDividerY;
  final bool isBridge;
  final bool? bridgeVertical;
  final List<Offset>? curveSpine;
  final double halfWidth;

  const RoadRect({
    required this.rect,
    this.isHighway = false,
    this.laneDividerX,
    this.laneDividerY,
    this.isBridge = false,
    this.bridgeVertical,
    this.curveSpine,
    this.halfWidth = 46.0,
  });
}

class RoadBarrier {
  final Rect rect;
  final String label;
  final BarrierKind kind;

  const RoadBarrier({
    required this.rect,
    this.label = '',
    this.kind = BarrierKind.concrete,
  });
}

/// Specific tarmac area in Puzzle stages that assigned routes must pass through before parking.
class RouteCheckpointZone {
  final String id;
  final Rect rect;
  final String label;
  final CarColorType? requiredColor;

  const RouteCheckpointZone({
    required this.id,
    required this.rect,
    this.label = 'GATE',
    this.requiredColor,
  });
}

class ParkingSlotData {
  final String id; // e.g. 'P1', 'P2', 'P3'
  final CarColorType colorType;
  final Rect rect;
  final Offset center;
  final double parkHeading;
  final Offset entryPoint;

  String? occupiedByCarId;
  String? reservedByCarId;
  double occupiedDwell;

  ParkingSlotData({
    required this.id,
    required this.colorType,
    required this.rect,
    required this.parkHeading,
    required this.entryPoint,
    this.occupiedByCarId,
    this.reservedByCarId,
    this.occupiedDwell = 0.0,
  }) : center = rect.center;

  bool get isOccupied => occupiedByCarId != null;
  Color get color => colorType.color;
  TargetSymbol get symbol => colorType.symbol;
}

class RoadExitZone {
  final String id;
  final Rect rect;
  final Offset center;
  final double heading;
  final String label;

  RoadExitZone({
    required this.id,
    required this.rect,
    required this.heading,
    this.label = 'EXIT',
  }) : center = rect.center;
}

class CarEntryPoint {
  final String id;
  final Offset spawnPos;
  final Offset stopLinePos;
  final Offset autoLaunchTarget;
  final double heading;

  const CarEntryPoint({
    required this.id,
    required this.spawnPos,
    required this.stopLinePos,
    required this.autoLaunchTarget,
    required this.heading,
  });
}

class HighwayLaneSpec {
  final String id;
  final List<Offset> waypoints;
  final double speed;
  final double minGapSeconds;
  final double maxGapSeconds;

  const HighwayLaneSpec({
    required this.id,
    required this.waypoints,
    required this.speed,
    this.minGapSeconds = 1.9,
    this.maxGapSeconds = 3.4,
  });

  HighwayLaneSpec.straight({
    required this.id,
    required Offset start,
    required Offset end,
    required this.speed,
    this.minGapSeconds = 1.9,
    this.maxGapSeconds = 3.4,
  }) : waypoints = [start, end];

  Offset get spawnPos => waypoints.first;
  Offset get endPos => waypoints.last;
  double get x => waypoints.first.dx;
  double get startY => waypoints.first.dy;
  double get endY => waypoints.last.dy;

  double get heading => waypoints.length >= 2
      ? atan2(waypoints[1].dy - waypoints[0].dy, waypoints[1].dx - waypoints[0].dx)
      : pi / 2;

  double get totalLength {
    double total = 0.0;
    for (int i = 0; i < waypoints.length - 1; i++) {
      total += (waypoints[i + 1] - waypoints[i]).distance;
    }
    return total;
  }

  ({Offset position, double heading}) sampleAtDistance(double dist) {
    if (waypoints.isEmpty) {
      return (position: Offset.zero, heading: pi / 2);
    }
    if (waypoints.length == 1) {
      return (position: waypoints.first, heading: pi / 2);
    }
    var remaining = dist.clamp(0.0, totalLength);
    for (int i = 0; i < waypoints.length - 1; i++) {
      final a = waypoints[i];
      final b = waypoints[i + 1];
      final segLen = (b - a).distance;
      if (segLen < 0.001) continue;
      final segHeading = atan2(b.dy - a.dy, b.dx - a.dx);
      if (remaining <= segLen || i == waypoints.length - 2) {
        final t = (remaining / segLen).clamp(0.0, 1.0);
        return (position: Offset.lerp(a, b, t)!, heading: segHeading);
      }
      remaining -= segLen;
    }
    final a = waypoints[waypoints.length - 2];
    final b = waypoints.last;
    return (position: b, heading: atan2(b.dy - a.dy, b.dx - a.dx));
  }

  ({double progressDist, double perpDist, double heading}) projectPoint(Offset pt) {
    if (waypoints.length < 2) {
      return (progressDist: 0.0, perpDist: (pt - waypoints.first).distance, heading: heading);
    }
    var bestPerp = double.infinity;
    var bestProg = 0.0;
    var bestHeading = heading;
    var accum = 0.0;

    for (int i = 0; i < waypoints.length - 1; i++) {
      final a = waypoints[i];
      final b = waypoints[i + 1];
      final ab = b - a;
      final segLen = ab.distance;
      if (segLen < 0.001) continue;
      final t = (((pt.dx - a.dx) * ab.dx + (pt.dy - a.dy) * ab.dy) / (segLen * segLen))
          .clamp(0.0, 1.0);
      final proj = Offset(a.dx + ab.dx * t, a.dy + ab.dy * t);
      final d = (pt - proj).distance;
      if (d < bestPerp) {
        bestPerp = d;
        bestProg = accum + segLen * t;
        bestHeading = atan2(ab.dy, ab.dx);
      }
      accum += segLen;
    }
    return (progressDist: bestProg, perpDist: bestPerp, heading: bestHeading);
  }
}

class PuzzleCarSpawn {
  final String id;
  final CarColorType colorType;
  final Offset position;
  final double heading;
  final double speed;

  const PuzzleCarSpawn({
    required this.id,
    required this.colorType,
    required this.position,
    required this.heading,
    this.speed = 92.0,
  });
}

class CarMapLayout {
  final List<RoadRect> roads;
  final List<RoadBarrier> barriers;
  final List<ParkingSlotData> parkingSlots;
  final List<RoadExitZone> exitZones;
  final List<CarEntryPoint> entryPoints;
  final List<HighwayLaneSpec> highwayLanes;
  final List<PuzzleCarSpawn> initialPuzzleCars;
  final List<RouteCheckpointZone> checkpoints;

  const CarMapLayout({
    required this.roads,
    this.barriers = const [],
    required this.parkingSlots,
    this.exitZones = const [],
    this.entryPoints = const [],
    this.highwayLanes = const [],
    this.initialPuzzleCars = const [],
    this.checkpoints = const [],
  });

  bool isPointOnBridge(Offset pt, {double padding = 0.0}) {
    for (final r in roads) {
      if (r.isBridge && r.rect.inflate(padding).contains(pt)) return true;
    }
    return false;
  }

  bool isPointOnDrivableSurface(Offset pt, {double edgeTolerance = 8.0}) {
    if (isPointInsideBarrier(pt, padding: 0.0)) return false;
    for (final r in roads) {
      if (r.isBridge && r.rect.inflate(edgeTolerance).contains(pt)) return true;
    }
    for (final slot in parkingSlots) {
      if (slot.rect.inflate(edgeTolerance).contains(pt)) return true;
    }
    for (final exit in exitZones) {
      if (exit.rect.inflate(edgeTolerance).contains(pt)) return true;
    }
    for (final r in roads) {
      if (r.curveSpine != null && r.curveSpine!.length >= 2) {
        if (_distanceToPolyline(pt, r.curveSpine!) <= r.halfWidth + edgeTolerance) {
          return true;
        }
      } else if (r.rect.inflate(edgeTolerance).contains(pt)) {
        return true;
      }
    }
    return false;
  }

  static double _distanceToPolyline(Offset pt, List<Offset> pts) {
    var best = double.infinity;
    for (int i = 0; i < pts.length - 1; i++) {
      final a = pts[i];
      final b = pts[i + 1];
      final ab = b - a;
      final len2 = ab.dx * ab.dx + ab.dy * ab.dy;
      final t = len2 < 0.001
          ? 0.0
          : (((pt.dx - a.dx) * ab.dx + (pt.dy - a.dy) * ab.dy) / len2).clamp(0.0, 1.0);
      final proj = Offset(a.dx + ab.dx * t, a.dy + ab.dy * t);
      final d = (pt - proj).distance;
      if (d < best) best = d;
    }
    return best;
  }

  RoadBarrier? findBarrierAtPoint(Offset pt, {double padding = 2.0}) {
    for (final b in barriers) {
      if (b.kind == BarrierKind.river && isPointOnBridge(pt, padding: -padding * 0.5)) {
        continue;
      }
      if (b.kind == BarrierKind.tree) {
        final radius = (min(b.rect.width, b.rect.height) * 0.5) + padding;
        if ((pt - b.rect.center).distance <= radius) return b;
        continue;
      }
      if (b.rect.inflate(padding).contains(pt)) return b;
    }
    return null;
  }

  bool isPointInsideBarrier(Offset pt, {double padding = 2.0}) =>
      findBarrierAtPoint(pt, padding: padding) != null;
}

class CarLevelData {
  final int levelNumber;
  final CarGameMode mode;
  final String chapterTitle;
  final String title;
  final String description;
  final String hint;
  final bool allowRouteCrossing;
  final bool hasOngoingHighway;
  final double stopWaitSeconds;
  final int targetCarsCount;
  final double spawnIntervalSeconds;
  final double carSpeed;
  final double? vacateParkedAfterSec;
  final bool includeCrossExitCars;
  final CarMapLayout Function(Size viewport) buildLayout;

  const CarLevelData({
    required this.levelNumber,
    required this.mode,
    required this.chapterTitle,
    required this.title,
    required this.description,
    required this.hint,
    this.allowRouteCrossing = false,
    this.hasOngoingHighway = false,
    this.stopWaitSeconds = 10.0,
    required this.targetCarsCount,
    this.spawnIntervalSeconds = 4.2,
    this.carSpeed = 88.0,
    this.vacateParkedAfterSec,
    this.includeCrossExitCars = false,
    required this.buildLayout,
  });
}

