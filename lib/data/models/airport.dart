import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/theme/atc_colors.dart';
import 'aircraft.dart';

class AirportObstacle {
  final String id;
  final String name;
  final Offset offset; // Offset relative to airport center
  final double radius;
  final String type; // 'tower', 'building', 'mountain', 'restricted'
  final bool allowOverflight; // When true, aircraft can safely fly above this facility

  const AirportObstacle({
    required this.id,
    required this.name,
    required this.offset,
    required this.radius,
    this.type = 'tower',
    this.allowOverflight = true,
  });
}

class RunwayData {
  final String id; // e.g. "09/27"
  final String activeThresholdId; // e.g. "27"
  final double headingDeg; // Magnetic heading, e.g. 90.0 for 09/27
  final double lengthMeters;
  final Offset centerOffset; // Normalized relative to airport center [-1 to 1]
  final double lengthPixels;
  final double widthPixels;
  final double ilsConeLength;
  final double ilsCaptureAngleDeg;
  final List<AircraftCategory> allowedCategories;
  final bool isTakeoffOnly;
  final Color runwayColor;

  const RunwayData({
    required this.id,
    required this.activeThresholdId,
    required this.headingDeg,
    required this.lengthMeters,
    this.centerOffset = Offset.zero,
    this.lengthPixels = 220.0,
    this.widthPixels = 16.0,
    this.ilsConeLength = 150.0,
    this.ilsCaptureAngleDeg = 28.0,
    this.isTakeoffOnly = false,
    this.runwayColor = AtcColors.solidRed,
    this.allowedCategories = const [
      AircraftCategory.narrowBody,
      AircraftCategory.wideBodyHeavy,
      AircraftCategory.turboprop,
      AircraftCategory.militaryFighter,
    ],
  });
}

class HelipadData {
  final String id;
  final Offset offset;
  final double radius;
  final Color helipadColor;

  const HelipadData({
    required this.id,
    required this.offset,
    this.radius = 16.0,
    this.helipadColor = AtcColors.solidYellow,
  });
}

class AirportData {
  final String code; // ICAO, e.g. "VABB"
  final String iata; // IATA, e.g. "BOM"
  final String name;
  final String city;
  final int stageNumber;
  final int targetLandings;
  final double windHeadingDeg;
  final double windSpeedKnots;
  final List<RunwayData> runways;
  final List<HelipadData> helipads;
  final List<AirportObstacle> obstacles;
  final String activeRunwayId;
  final String description;
  final bool hasTakeoffRunway;
  final int? layoutSeed;
  final String? layoutTemplateName;

  const AirportData({
    required this.code,
    required this.iata,
    required this.name,
    required this.city,
    required this.stageNumber,
    required this.targetLandings,
    required this.windHeadingDeg,
    required this.windSpeedKnots,
    required this.runways,
    this.helipads = const [],
    this.obstacles = const [],
    required this.activeRunwayId,
    required this.description,
    this.hasTakeoffRunway = false,
    this.layoutSeed,
    this.layoutTemplateName,
  });

  AirportData copyWith({
    String? code,
    String? iata,
    String? name,
    String? city,
    int? stageNumber,
    int? targetLandings,
    double? windHeadingDeg,
    double? windSpeedKnots,
    List<RunwayData>? runways,
    List<HelipadData>? helipads,
    List<AirportObstacle>? obstacles,
    String? activeRunwayId,
    String? description,
    bool? hasTakeoffRunway,
    int? layoutSeed,
    String? layoutTemplateName,
  }) {
    return AirportData(
      code: code ?? this.code,
      iata: iata ?? this.iata,
      name: name ?? this.name,
      city: city ?? this.city,
      stageNumber: stageNumber ?? this.stageNumber,
      targetLandings: targetLandings ?? this.targetLandings,
      windHeadingDeg: windHeadingDeg ?? this.windHeadingDeg,
      windSpeedKnots: windSpeedKnots ?? this.windSpeedKnots,
      runways: runways ?? this.runways,
      helipads: helipads ?? this.helipads,
      obstacles: obstacles ?? this.obstacles,
      activeRunwayId: activeRunwayId ?? this.activeRunwayId,
      description: description ?? this.description,
      hasTakeoffRunway: hasTakeoffRunway ?? this.hasTakeoffRunway,
      layoutSeed: layoutSeed ?? this.layoutSeed,
      layoutTemplateName: layoutTemplateName ?? this.layoutTemplateName,
    );
  }

  /// Returns all non-takeoff runways that accept [category] and satisfy [minRunwayLen].
  List<RunwayData> compatibleRunwaysFor(
    AircraftCategory category,
    double minRunwayLen,
  ) {
    return runways
        .where(
          (r) =>
              !r.isTakeoffOnly &&
              r.allowedCategories.contains(category) &&
              r.lengthPixels >= minRunwayLen,
        )
        .toList();
  }

  /// Returns true if any non-takeoff runway at this airport accepts [category]
  /// and satisfies [minRunwayLen].
  bool canAcceptCategory(AircraftCategory category, double minRunwayLen) {
    if (category == AircraftCategory.helicopter) {
      return helipads.isNotEmpty;
    }
    return compatibleRunwaysFor(category, minRunwayLen).isNotEmpty;
  }

  /// Returns the threshold ID of a compatible arrival runway or helipad, if any.
  String compatibleTargetIdFor(AircraftCategory category, double minRunwayLen) {
    if (category == AircraftCategory.helicopter) {
      return helipads.isNotEmpty ? helipads.first.id : '';
    }
    for (final r in runways) {
      if (!r.isTakeoffOnly &&
          r.allowedCategories.contains(category) &&
          r.lengthPixels >= minRunwayLen) {
        return r.activeThresholdId;
      }
    }
    return activeRunwayId;
  }
}

extension RunwayDataExt on RunwayData {
  /// Checks whether the active threshold is at the positive local X coordinate (+halfLen).
  bool get isThresholdAtPositiveEnd {
    final ids = id.split('/');
    if (ids.length >= 2) {
      return activeThresholdId == ids[1];
    }
    return true;
  }

  double thresholdLocalXFor({bool reversed = false}) {
    final atPos = reversed ? !isThresholdAtPositiveEnd : isThresholdAtPositiveEnd;
    return atPos ? lengthPixels / 2 : -lengthPixels / 2;
  }

  double stopLocalXFor({bool reversed = false}) => -thresholdLocalXFor(reversed: reversed);

  double get thresholdLocalX => thresholdLocalXFor();
  double get stopLocalX => stopLocalXFor();

  Offset getThresholdWorldPoint(Offset airportCenter, {bool reversed = false}) {
    final halfLen = lengthPixels / 2;
    final rad = headingDeg * (pi / 180.0);
    final atPos = reversed ? !isThresholdAtPositiveEnd : isThresholdAtPositiveEnd;
    final sign = atPos ? 1.0 : -1.0;
    return airportCenter +
        centerOffset +
        Offset(cos(rad) * halfLen * sign, sin(rad) * halfLen * sign);
  }

  double getLandingHeading({bool reversed = false}) {
    final rad = headingDeg * (pi / 180.0);
    final atPos = reversed ? !isThresholdAtPositiveEnd : isThresholdAtPositiveEnd;
    final raw = atPos ? (rad + pi) : rad;
    var norm = raw % (2 * pi);
    if (norm < 0) norm += 2 * pi;
    return norm;
  }

  double get landingHeading => getLandingHeading();

  Offset getStopWorldPoint(Offset airportCenter, {bool reversed = false}) {
    final halfLen = lengthPixels / 2;
    final rad = headingDeg * (pi / 180.0);
    final atPos = reversed ? !isThresholdAtPositiveEnd : isThresholdAtPositiveEnd;
    final sign = atPos ? -1.0 : 1.0;
    return airportCenter +
        centerOffset +
        Offset(cos(rad) * halfLen * sign, sin(rad) * halfLen * sign);
  }

  /// Target rollout stopping point along the runway centerline.
  Offset getLandingRolloutEndPoint(
    Offset airportCenter, {
    double ratio = 0.72,
    bool reversed = false,
  }) {
    final start = getThresholdWorldPoint(airportCenter, reversed: reversed);
    final stop = getStopWorldPoint(airportCenter, reversed: reversed);
    return Offset.lerp(start, stop, ratio.clamp(0.2, 0.9))!;
  }

  /// Returns (t along threshold->stop in [0,1], shortest distance from point to segment).
  (double t, double dist) projectionOnRunway(
    Offset point,
    Offset airportCenter, {
    bool reversed = false,
  }) {
    final start = getThresholdWorldPoint(airportCenter, reversed: reversed);
    final end = getStopWorldPoint(airportCenter, reversed: reversed);
    final dx = end.dx - start.dx;
    final dy = end.dy - start.dy;
    final lenSq = dx * dx + dy * dy;
    if (lenSq == 0) return (0.0, (point - start).distance);
    final t = (((point.dx - start.dx) * dx + (point.dy - start.dy) * dy) / lenSq)
        .clamp(0.0, 1.0);
    final proj = Offset(start.dx + t * dx, start.dy + t * dy);
    return (t, (point - proj).distance);
  }

  /// Calculates the shortest distance from a world point to the runway centerline segment.
  double distanceToRunway(Offset point, Offset airportCenter) {
    return projectionOnRunway(point, airportCenter).$2;
  }
}
