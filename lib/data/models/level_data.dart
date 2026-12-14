import 'aircraft.dart';

enum GameMode {
  classic,
  level,
}

class LevelData {
  final int levelNumber; // 1 to 100
  final int chapterNumber; // 1 to 10
  final String chapterName;
  final String title;
  final String description;
  final String? tutorialHint;
  final String airportCode;
  final int targetLandings; // Airplanes required (helicopters do not count)
  final double spawnInterval;
  final int maxSimultaneousAircraft;
  final bool hasTakeoffRunway;
  final double takeoffInterval;
  final bool hasWindShift;
  final bool hasEmergencyFuel;
  final bool hasStormClouds;
  final bool isNightOps;
  final bool hasRunwayClosure;
  final List<AircraftCategory> allowedCategories;
  final double windHeadingDeg;
  final double windSpeedKnots;

  const LevelData({
    required this.levelNumber,
    this.chapterNumber = 1,
    this.chapterName = 'Airport Training',
    required this.title,
    required this.description,
    this.tutorialHint,
    required this.airportCode,
    required this.targetLandings,
    required this.spawnInterval,
    required this.maxSimultaneousAircraft,
    this.hasTakeoffRunway = false,
    this.takeoffInterval = 22.0,
    this.hasWindShift = false,
    this.hasEmergencyFuel = false,
    this.hasStormClouds = false,
    this.isNightOps = false,
    this.hasRunwayClosure = false,
    required this.allowedCategories,
    required this.windHeadingDeg,
    required this.windSpeedKnots,
  });
}

