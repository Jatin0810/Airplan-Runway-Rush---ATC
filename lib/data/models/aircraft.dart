import 'package:flutter/material.dart';

/// 5 Aircraft Types calibrated on a 1000-unit screen width (scaled by 0.7x = 30% slower):
/// - Apache AH-64 (Helicopter): 21.0 units/sec (Start)
/// - A6M Zero (Propeller): 31.5 units/sec (Start)
/// - Antonov 225 (Heavy cargo): 42.0 units/sec (10 landings)
/// - F-14 Tomcat (Jet): 59.5 units/sec (25 landings)
/// - SR-71 (Supersonic): 77.0 units/sec (50 landings)
enum AircraftCategory {
  narrowBody, // SR-71 Supersonic Jet
  wideBodyHeavy, // Antonov 225 Heavy Cargo
  turboprop, // A6M Zero Propeller
  helicopter, // Apache AH-64 Helicopter
  militaryFighter, // F-14 Tomcat Jet
}

/// Core Aircraft Statuses per specification:
/// - SPAWNING
/// - FLYING
/// - PATH_ASSIGNED
/// - APPROACHING
/// - LANDING
/// - LANDED
/// - EMERGENCY
/// - CRASHED
enum AircraftStatus {
  spawning,
  flying,
  pathAssigned,
  approaching,
  landing,
  landed,
  emergency,
  crashed,
}

/// Backward compatibility alias for Flame components
enum AircraftFlightState {
  airborne,
  followingPath,
  ilsLocalizerCapture,
  landingRollout,
  helicopterLanding,
  landed,
  takingOff,
  departing,
  crashed,
}

class AircraftModel {
  final String id;
  final String callsign;
  final String flightNumber;
  final String airlineName;
  final String aircraftType;
  final AircraftCategory category;

  Offset position;
  double heading; // In radians
  double speed; // In px per second (scaled from specSpeed to current screen width)
  final double specSpeed; // Invented base speed for a 1000-unit wide screen
  final double maxSpeed; // In px per second
  final double maxTurnRate; // Max angular change per second in radians
  final double wingspan; // In px for realistic proportions
  final Color primaryColor;
  final Color secondaryColor;

  String assignedRunway;
  List<Offset> path;
  
  // Status tracking
  AircraftStatus status;
  AircraftFlightState state;

  // Fuel Management (Limited fuel / Emergency 30s countdown)
  double maxFuel; // In seconds
  double currentFuel; // In seconds
  bool fuelWarningBroadcasted;
  bool isEmergencyFuel;
  double emergencyTimer;
  bool isInStormCloud;
  bool isWaitingTakeoff;

  // Collision and Proximity Warning Layers
  bool warningProximity; // 50-80 px warning distance
  bool tcasAlert; // 25-50 px critical distance

  // Runway requirement
  final double minRunwayLength;

  /// True if the assigned route matches a valid landing approach (colored green).
  bool isLandingRoute;

  /// True while the user's live finger drag currently aligns with a valid runway.
  bool isLivePreviewLanding;

  /// True when the drawn path has reached and locked onto the runway threshold.
  bool isLockedToRunway;

  /// True if this is an outbound departure aircraft taking off from the 3rd runway
  final bool isDeparture;

  /// Rollout physics parameters
  double rolloutTraveled;
  double rolloutTotalDistance;
  double rolloutSpeed;
  double opacity;

  // Spawning edge transition timer
  double spawnTimer;

  // Airplane Landing Flare & Rollout Animation Parameters (1.5–3.0s configurable by type)
  double landingDuration;
  double landingTimer;
  Offset? landingStartPos;
  Offset? landingRunwayStart;
  Offset? landingRunwayEnd;
  double? landingStartHeading;
  double? targetRunwayHeading;
  double aircraftScale;

  // Helicopter Landing Animation Parameters
  Offset? helipadCenter;
  Offset? helipadLandingStart;
  double heloLandingTimer;
  double heloLandingDuration;
  double heloScale;
  double heloRotorSpeed;
  double heloLandedDwellTimer;

  AircraftModel({
    required this.id,
    required this.callsign,
    required this.flightNumber,
    required this.airlineName,
    required this.aircraftType,
    required this.category,
    required this.position,
    required this.heading,
    required this.speed,
    double? specSpeed,
    double? maxSpeed,
    required this.maxTurnRate,
    required this.wingspan,
    required this.primaryColor,
    required this.secondaryColor,
    required this.assignedRunway,
    List<Offset>? path,
    this.status = AircraftStatus.flying,
    this.state = AircraftFlightState.airborne,
    double? maxFuel,
    double? currentFuel,
    this.fuelWarningBroadcasted = false,
    this.isEmergencyFuel = false,
    this.emergencyTimer = 30.0,
    this.isInStormCloud = false,
    this.isWaitingTakeoff = false,
    this.warningProximity = false,
    this.tcasAlert = false,
    double? minRunwayLength,
    this.isLandingRoute = false,
    this.isLivePreviewLanding = false,
    this.isLockedToRunway = false,
    this.isDeparture = false,
    this.rolloutTraveled = 0.0,
    this.rolloutTotalDistance = 140.0,
    this.rolloutSpeed = 65.0,
    this.opacity = 1.0,
    this.spawnTimer = 0.0,
    double? landingDuration,
    this.landingTimer = 0.0,
    this.landingStartPos,
    this.landingRunwayStart,
    this.landingRunwayEnd,
    this.landingStartHeading,
    this.targetRunwayHeading,
    this.aircraftScale = 1.0,
    this.helipadCenter,
    this.helipadLandingStart,
    this.heloLandingTimer = 0.0,
    this.heloLandingDuration = 1.3,
    this.heloScale = 1.0,
    this.heloRotorSpeed = 32.0,
    this.heloLandedDwellTimer = 0.0,
  })  : specSpeed = specSpeed ?? defaultSpecSpeedForCategory(category),
        maxSpeed = maxSpeed ?? speed,
        landingDuration = landingDuration ??
            (category == AircraftCategory.militaryFighter
                ? 1.6
                : (category == AircraftCategory.turboprop
                    ? 1.8
                    : (category == AircraftCategory.narrowBody
                        ? 2.2
                        : (category == AircraftCategory.wideBodyHeavy ? 2.8 : 1.3)))),
        maxFuel = maxFuel ?? 180.0,
        currentFuel = currentFuel ?? (maxFuel ?? 180.0),
        minRunwayLength = minRunwayLength ??
            (category == AircraftCategory.wideBodyHeavy
                ? 210.0
                : (category == AircraftCategory.narrowBody ? 180.0 : 120.0)),
        path = path ?? [];

  /// Global 30% speed reduction factor (0.7 of original 1.0 baseline speed).
  static const double speedFactor = 0.7;

  static double defaultSpecSpeedForCategory(AircraftCategory category) {
    final double baseSpeed;
    switch (category) {
      case AircraftCategory.helicopter:
        baseSpeed = 30.0;
        break;
      case AircraftCategory.turboprop:
        baseSpeed = 45.0;
        break;
      case AircraftCategory.wideBodyHeavy:
        baseSpeed = 60.0;
        break;
      case AircraftCategory.militaryFighter:
        baseSpeed = 85.0;
        break;
      case AircraftCategory.narrowBody:
        baseSpeed = 110.0;
        break;
    }
    return baseSpeed * speedFactor;
  }

  /// Scales [specSpeedOn1000] proportionally to [viewportWidth] relative to 1000 logical units.
  static double scaleSpeedForWidth(double specSpeedOn1000, double viewportWidth) {
    if (viewportWidth <= 0) return specSpeedOn1000 * 0.45;
    return specSpeedOn1000 * (viewportWidth / 1000.0);
  }

  // Convenience getters
  bool get isHelicopter => category == AircraftCategory.helicopter;
  bool get isFighterJet => category == AircraftCategory.militaryFighter;
  bool get isTurboprop => category == AircraftCategory.turboprop;
  bool get isPropeller => category == AircraftCategory.turboprop;
  bool get isSmallAircraft => category == AircraftCategory.turboprop;
  bool get isWideBody => category == AircraftCategory.wideBodyHeavy;
  bool get isCargo => category == AircraftCategory.wideBodyHeavy;
  bool get isCommercial => category == AircraftCategory.narrowBody;
  bool get isSupersonic => category == AircraftCategory.narrowBody;

  // Fuel ratio: 0.0 to 1.0
  double get fuelRatio => (currentFuel / maxFuel).clamp(0.0, 1.0);
  bool get isLowFuel => currentFuel <= (maxFuel * 0.25) || currentFuel <= 20.0;
  bool get isOutofFuel => currentFuel <= 0.0;

  void updateFuel(double dt) {
    if (status == AircraftStatus.landed || status == AircraftStatus.crashed) {
      return;
    }
    currentFuel -= dt;
    if (currentFuel < 0.0) currentFuel = 0.0;

    if (isLowFuel &&
        status != AircraftStatus.landing &&
        status != AircraftStatus.landed &&
        status != AircraftStatus.crashed) {
      status = AircraftStatus.emergency;
    }
  }

  void setStatus(AircraftStatus newStatus) {
    status = newStatus;
    switch (newStatus) {
      case AircraftStatus.spawning:
      case AircraftStatus.flying:
        state = isDeparture ? AircraftFlightState.departing : AircraftFlightState.airborne;
        break;
      case AircraftStatus.pathAssigned:
        state = AircraftFlightState.followingPath;
        break;
      case AircraftStatus.approaching:
        state = AircraftFlightState.ilsLocalizerCapture;
        break;
      case AircraftStatus.landing:
        state = AircraftFlightState.landingRollout;
        break;
      case AircraftStatus.landed:
        state = AircraftFlightState.landed;
        break;
      case AircraftStatus.emergency:
        // Maintains current movement state but flagged emergency
        break;
      case AircraftStatus.crashed:
        state = AircraftFlightState.crashed;
        break;
    }
  }
}
