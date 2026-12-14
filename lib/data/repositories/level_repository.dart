import 'dart:convert';
import 'dart:io';
import 'dart:math';
import '../models/aircraft.dart';
import '../models/level_data.dart';

class LevelRepository {
  static final List<LevelData> levels = _generate100Levels();

  static LevelData getLevel(int levelNumber) {
    if (levelNumber < 1) return levels.first;
    if (levelNumber > 100) return levels.last;
    return levels[levelNumber - 1];
  }

  static List<LevelData> _generate100Levels() {
    final List<LevelData> list = [];
    // Chapters 1 uses simple 2-color / 1-runway layouts, then expands across all airports
    final earlyCodes = ['VASU', 'VAAH', 'VOBL', 'VAPO', 'VABB'];
    final allCodes = ['VASU', 'VAAH', 'VABB', 'VAPO', 'VOBL', 'VIDP'];

    for (int lvl = 1; lvl <= 100; lvl++) {
      final chapter = ((lvl - 1) ~/ 10) + 1;
      final code = lvl <= 10
          ? earlyCodes[(lvl - 1) % earlyCodes.length]
          : allCodes[(lvl - 1) % allCodes.length];

      // Target(L) = 20 + round(260 * (L - 1) / 99) -> L1 = 20, L100 = 280
      final target = 20 + ((260.0 * (lvl - 1)) / 99.0).round();

      // MaxPlanes(L) = min(10, floor(3 + L / 14)) -> 3 at L1 .. 10 at L100
      final maxPlanes = min(10, 3 + (lvl ~/ 14));

      // SpawnGap(L): 6.0s at L1 down smoothly to 2.0s at L100
      final spawnInterval = max(2.0, 6.0 - 4.0 * (lvl - 1) / 99.0);

      // Progressive Chapter Unlocks
      final categories = <AircraftCategory>[
        AircraftCategory.turboprop, // A6M Zero from Level 1
      ];
      if (lvl >= 6) {
        categories.add(AircraftCategory.helicopter); // Apache AH-64 at Level 6
      }
      if (lvl >= 11) {
        categories.add(AircraftCategory.wideBodyHeavy); // Antonov 225 at Level 11
      }
      if (lvl >= 41) {
        categories.add(AircraftCategory.militaryFighter); // F-14 Tomcat at Level 41
      }
      if (lvl >= 71) {
        categories.add(AircraftCategory.narrowBody); // SR-71 Supersonic at Level 71
      }

      // Chapter hazards (introduced cleanly one at a time, combined in Chapter 10)
      final hasWindShift = (lvl >= 21 && lvl <= 30) || (lvl >= 91 && lvl % 2 == 1);
      final hasTakeoff =
          ((lvl >= 31 && lvl <= 40) || (lvl >= 91)) && code == 'VABB';
      final hasEmergencyFuel =
          (lvl >= 41 && lvl <= 50) || (lvl >= 92 && lvl % 2 == 0);
      final hasStormClouds =
          (lvl >= 51 && lvl <= 60) || (lvl >= 93 && lvl % 3 == 0);
      final isNightOps = (lvl >= 61 && lvl <= 70) || (lvl >= 95 && lvl % 2 == 1);
      final hasRunwayClosure =
          (lvl >= 81 && lvl <= 90) || (lvl >= 96 && lvl % 2 == 0);

      final takeoffInterval = max(14.0, 24.0 - (lvl / 100.0) * 10.0);
      final windHeading = (lvl * 37) % 360;
      final windSpeed = 8.0 + (lvl * 0.18);

      final (chapterName, desc) = switch (chapter) {
        1 => ('Airport Training', 'Guide matching planes to their colored runways. Keep clear separation.'),
        2 => ('Expanding Airport', 'Multi-runway sector with Heavy Cargo Antonov 225 and dual helipads.'),
        3 => ('Wind Challenge', 'Watch for 10-second wind shifts reversing runway entry dots!'),
        4 => ('Takeoff Operations', 'Tap waiting departure planes to launch takeoffs clear of arrivals.'),
        5 => ('Emergency Airport', 'F-14 Jets enter sector. Land low-fuel emergencies before timer hits 0!'),
        6 => ('Storm Airport', 'Plan early — aircraft inside storm clouds cannot be redirected.'),
        7 => ('Night Operations', 'Navigate darkened airspace using runway beacons and shape symbols.'),
        8 => ('High-Speed Airport', 'Supersonic SR-71 arrives fast! Draw early approach routes.'),
        9 => ('Runway Maintenance', 'Handle temporary 20s runway closures safely.'),
        _ => ('Airport Master', 'All aircraft types and combined hazards. Master peak traffic!'),
      };

      final tutorialHint = switch (lvl) {
        1 => 'Draw a safe path from each plane to its matching runway entry dot.',
        6 => 'Helicopters (Apache AH-64) land only on matching helipads!',
        11 => 'Match Cargo aircraft colours & shapes to long heavy runways.',
        21 => 'Wind can reverse runway entry dots after a 10s warning.',
        31 => 'Tap a departure aircraft to clear it for takeoff.',
        41 => 'Emergency aircraft have a 30s fuel countdown — prioritize them!',
        51 => 'Aircraft inside storm clouds cannot be steered until clear.',
        61 => 'Follow aircraft lights and shape symbols in darkness.',
        71 => 'Supersonic SR-71 travels fast — draw routes early!',
        81 => 'Check runway closures before sending planes to land.',
        91 => 'Final Master Chapter: Manage combined airport hazards!',
        _ => null,
      };

      list.add(
        LevelData(
          levelNumber: lvl,
          chapterNumber: chapter,
          chapterName: chapterName,
          title: 'Lvl $lvl: $chapterName',
          description: desc,
          tutorialHint: tutorialHint,
          airportCode: code,
          targetLandings: target,
          spawnInterval: spawnInterval,
          maxSimultaneousAircraft: maxPlanes,
          hasTakeoffRunway: hasTakeoff,
          takeoffInterval: takeoffInterval,
          hasWindShift: hasWindShift,
          hasEmergencyFuel: hasEmergencyFuel,
          hasStormClouds: hasStormClouds,
          isNightOps: isNightOps,
          hasRunwayClosure: hasRunwayClosure,
          allowedCategories: categories,
          windHeadingDeg: windHeading.toDouble(),
          windSpeedKnots: windSpeed,
        ),
      );
    }
    return list;
  }
}

/// Global Game Progress & Statistics Persistence Manager (saves immediately on record)
class GameProgressManager {
  static final GameProgressManager _instance = GameProgressManager._internal();
  factory GameProgressManager() => _instance;
  GameProgressManager._internal() {
    _loadProgress();
  }

  int _highestUnlockedLevel = 1;
  final Map<int, int> _levelStars = {};
  int _classicHighScore = 0;
  int _classicMaxLandings = 0;
  int _totalPlanesLanded = 0;
  int _totalGamesPlayed = 0;

  int get highestUnlockedLevel => _highestUnlockedLevel;
  int get classicHighScore => _classicHighScore;
  int get classicMaxLandings => _classicMaxLandings;
  int get totalPlanesLanded => _totalPlanesLanded;
  int get totalGamesPlayed => _totalGamesPlayed;

  int getStarsForLevel(int level) => _levelStars[level] ?? 0;
  bool isLevelUnlocked(int level) => level <= _highestUnlockedLevel;

  void completeLevel(int level, int stars, int score) {
    final prevStars = _levelStars[level] ?? 0;
    if (stars > prevStars) {
      _levelStars[level] = stars;
    }
    if (level >= _highestUnlockedLevel && _highestUnlockedLevel < 100) {
      _highestUnlockedLevel = level + 1;
    }
    _totalPlanesLanded += score;
    _totalGamesPlayed++;
    _saveProgress();
  }

  /// Immediately persists personal best score mid-game if beaten
  void updateClassicBestIfHigher(int score) {
    bool changed = false;
    if (score > _classicHighScore) {
      _classicHighScore = score;
      changed = true;
    }
    if (score > _classicMaxLandings) {
      _classicMaxLandings = score;
      changed = true;
    }
    if (changed) {
      _saveProgress();
    }
  }

  void recordClassicScore(int score, int landings) {
    bool changed = false;
    if (score > _classicHighScore) {
      _classicHighScore = score;
      changed = true;
    }
    if (landings > _classicMaxLandings) {
      _classicMaxLandings = landings;
      changed = true;
    }
    _totalPlanesLanded += landings;
    _totalGamesPlayed++;
    changed = true;
    if (changed) {
      _saveProgress();
    }
  }

  File? _getStorageFile() {
    try {
      final dir = Directory.systemTemp;
      return File('${dir.path}/indian_atc_progress.json');
    } catch (_) {
      return null;
    }
  }

  void _loadProgress() {
    try {
      final file = _getStorageFile();
      if (file != null && file.existsSync()) {
        final content = file.readAsStringSync();
        final Map<String, dynamic> data = jsonDecode(content);
        _highestUnlockedLevel = data['highestUnlockedLevel'] ?? 1;
        _classicHighScore = data['classicHighScore'] ?? 0;
        _classicMaxLandings = data['classicMaxLandings'] ?? 0;
        _totalPlanesLanded = data['totalPlanesLanded'] ?? 0;
        _totalGamesPlayed = data['totalGamesPlayed'] ?? 0;

        if (data['levelStars'] is Map) {
          (data['levelStars'] as Map).forEach((k, v) {
            final lvl = int.tryParse(k.toString());
            final star = int.tryParse(v.toString());
            if (lvl != null && star != null) {
              _levelStars[lvl] = star;
            }
          });
        }
      }
    } catch (_) {
      // Gracefully fall back to memory
    }
  }

  void _saveProgress() {
    try {
      final file = _getStorageFile();
      if (file != null) {
        final data = {
          'highestUnlockedLevel': _highestUnlockedLevel,
          'classicHighScore': _classicHighScore,
          'classicMaxLandings': _classicMaxLandings,
          'totalPlanesLanded': _totalPlanesLanded,
          'totalGamesPlayed': _totalGamesPlayed,
          'levelStars': _levelStars.map((k, v) => MapEntry(k.toString(), v)),
        };
        file.writeAsStringSync(jsonEncode(data));
      }
    } catch (_) {}
  }
}

