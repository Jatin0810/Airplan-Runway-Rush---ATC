import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'car_models.dart';

/// Completely separate progress persistence for the Car Parking & Highway Game.
/// Never reads or modifies Airplane ATC progress (`indian_atc_progress_v1`).
class CarProgressManager {
  static final CarProgressManager _instance = CarProgressManager._internal();
  factory CarProgressManager() => _instance;
  CarProgressManager._internal();

  static const String _storageKey = 'car_game_progress_v1';
  SharedPreferences? _prefs;

  int _unlockedPuzzleLevel = 1;
  int _unlockedHighwayLevel = 1;
  final Map<int, int> _puzzleStars = {};
  final Map<int, int> _highwayStars = {};
  int _endlessBestScore = 0;
  int _totalCarsParkedOrExited = 0;

  static Future<void> init() async {
    await _instance._loadFromPrefs();
  }

  Future<void> _loadFromPrefs() async {
    try {
      _prefs ??= await SharedPreferences.getInstance();
      final raw = _prefs?.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        _applyJson(raw);
      } else {
        _resetInMemory();
      }
    } catch (_) {}
  }

  void _resetInMemory() {
    _unlockedPuzzleLevel = 1;
    _unlockedHighwayLevel = 1;
    _puzzleStars.clear();
    _highwayStars.clear();
    _endlessBestScore = 0;
    _totalCarsParkedOrExited = 0;
  }

  void _applyJson(String raw) {
    final data = jsonDecode(raw) as Map<String, dynamic>;
    _unlockedPuzzleLevel = (data['unlockedPuzzleLevel'] as num?)?.toInt() ?? 1;
    _unlockedHighwayLevel = (data['unlockedHighwayLevel'] as num?)?.toInt() ?? 1;
    _endlessBestScore = (data['endlessBestScore'] as num?)?.toInt() ?? 0;
    _totalCarsParkedOrExited = (data['totalCarsHandled'] as num?)?.toInt() ?? 0;

    _puzzleStars.clear();
    if (data['puzzleStars'] is Map) {
      (data['puzzleStars'] as Map).forEach((k, v) {
        final lvl = int.tryParse(k.toString());
        final stars = int.tryParse(v.toString());
        if (lvl != null && stars != null) _puzzleStars[lvl] = stars;
      });
    }

    _highwayStars.clear();
    if (data['highwayStars'] is Map) {
      (data['highwayStars'] as Map).forEach((k, v) {
        final lvl = int.tryParse(k.toString());
        final stars = int.tryParse(v.toString());
        if (lvl != null && stars != null) _highwayStars[lvl] = stars;
      });
    }
  }

  int get unlockedPuzzleLevel => _unlockedPuzzleLevel;
  int get unlockedHighwayLevel => _unlockedHighwayLevel;
  int get endlessBestScore => _endlessBestScore;
  int get totalCarsHandled => _totalCarsParkedOrExited;

  int getUnlockedLevel(CarGameMode mode) =>
      mode == CarGameMode.parkingPuzzle ? _unlockedPuzzleLevel : _unlockedHighwayLevel;

  bool isLevelUnlocked(CarGameMode mode, int level) =>
      level <= getUnlockedLevel(mode);

  int getStars(CarGameMode mode, int level) {
    final map = mode == CarGameMode.parkingPuzzle ? _puzzleStars : _highwayStars;
    return map[level] ?? 0;
  }

  int getTotalStars(CarGameMode mode) {
    final map = mode == CarGameMode.parkingPuzzle ? _puzzleStars : _highwayStars;
    return map.values.fold(0, (sum, s) => sum + s);
  }

  void completeLevel({
    required CarGameMode mode,
    required int levelNumber,
    required int maxLevels,
    required int stars,
    required int carsHandled,
  }) {
    if (mode == CarGameMode.parkingPuzzle) {
      final prev = _puzzleStars[levelNumber] ?? 0;
      if (stars > prev) _puzzleStars[levelNumber] = stars;
      if (levelNumber >= _unlockedPuzzleLevel && _unlockedPuzzleLevel < maxLevels) {
        _unlockedPuzzleLevel = levelNumber + 1;
      }
    } else if (mode == CarGameMode.highwayRush) {
      final prev = _highwayStars[levelNumber] ?? 0;
      if (stars > prev) _highwayStars[levelNumber] = stars;
      if (levelNumber >= _unlockedHighwayLevel && _unlockedHighwayLevel < maxLevels) {
        _unlockedHighwayLevel = levelNumber + 1;
      }
    }
    _totalCarsParkedOrExited += carsHandled;
    _save();
  }

  void recordEndlessScore(int score) {
    if (score > _endlessBestScore) {
      _endlessBestScore = score;
    }
    _totalCarsParkedOrExited += score;
    _save();
  }

  void updateEndlessBestIfHigher(int score) {
    if (score > _endlessBestScore) {
      _endlessBestScore = score;
      _save();
    }
  }

  void _save() {
    try {
      final encoded = jsonEncode({
        'unlockedPuzzleLevel': _unlockedPuzzleLevel,
        'unlockedHighwayLevel': _unlockedHighwayLevel,
        'endlessBestScore': _endlessBestScore,
        'totalCarsHandled': _totalCarsParkedOrExited,
        'puzzleStars': _puzzleStars.map((k, v) => MapEntry(k.toString(), v)),
        'highwayStars': _highwayStars.map((k, v) => MapEntry(k.toString(), v)),
      });
      unawaited(_persist(encoded));
    } catch (_) {}
  }

  Future<void> _persist(String encoded) async {
    try {
      _prefs ??= await SharedPreferences.getInstance();
      await _prefs?.setString(_storageKey, encoded);
    } catch (_) {}
  }
}

