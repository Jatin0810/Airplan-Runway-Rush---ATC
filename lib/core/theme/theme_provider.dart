import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'radar_theme.dart';

/// Notifier that manages the active radar theme and persists selection locally.
/// Defaults to the clean Daylight Satellite Map theme (Light Mode).
class RadarThemeController extends ChangeNotifier {
  static const String _themeIndexKey = 'indian_atc_theme_index_v1';
  RadarTheme _currentTheme = const DaylightSatelliteRadarTheme();

  RadarTheme get theme => _currentTheme;

  final List<RadarTheme> availableThemes = const [
    DaylightSatelliteRadarTheme(),
    TacticalNightRadarTheme(),
    PhosphorGreenRadarTheme(),
    AmberTacticalRadarTheme(),
  ];

  Future<void> loadSavedTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final idx = prefs.getInt(_themeIndexKey);
      if (idx != null && idx >= 0 && idx < availableThemes.length) {
        _currentTheme = availableThemes[idx];
        notifyListeners();
      }
    } catch (_) {}
  }

  void setTheme(RadarTheme newTheme) {
    if (_currentTheme == newTheme) return;
    _currentTheme = newTheme;
    notifyListeners();
    final idx = availableThemes.indexWhere((t) => t.name == newTheme.name);
    if (idx >= 0) {
      unawaited(_persistThemeIndex(idx));
    }
  }

  Future<void> _persistThemeIndex(int index) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_themeIndexKey, index);
    } catch (_) {}
  }

  void setThemeByIndex(int index) {
    if (index >= 0 && index < availableThemes.length) {
      setTheme(availableThemes[index]);
    }
  }

  /// Toggles between Daylight Satellite Map (Light Mode) and Tactical Night (Dark Mode)
  void toggleLightDarkMode() {
    if (_currentTheme.isLightMode) {
      setTheme(const TacticalNightRadarTheme());
    } else {
      setTheme(const DaylightSatelliteRadarTheme());
    }
  }
}

/// An InheritedNotifier widget providing effortless theme access down the widget tree.
class RadarThemeScope extends InheritedNotifier<RadarThemeController> {
  const RadarThemeScope({
    super.key,
    required RadarThemeController controller,
    required super.child,
  }) : super(notifier: controller);

  static RadarTheme of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<RadarThemeScope>();
    return scope?.notifier?.theme ?? const DaylightSatelliteRadarTheme();
  }

  static RadarThemeController controllerOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<RadarThemeScope>();
    assert(scope?.notifier != null, 'No RadarThemeScope found in context');
    return scope!.notifier!;
  }
}
