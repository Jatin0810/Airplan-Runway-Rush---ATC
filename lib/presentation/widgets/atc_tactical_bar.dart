import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/theme/atc_colors.dart';
import '../../core/theme/radar_theme.dart';
import '../../data/models/airport.dart';
import '../../data/models/level_data.dart';

/// Reusable Top Tactical HUD Bar displaying airport, wind, score, landing progress,
/// speed indicator, and instant Light/Dark mode toggle.
class AtcTacticalBar extends StatelessWidget {
  final AirportData airport;
  final RadarTheme theme;
  final GameMode gameMode;
  final bool isStageChallenge;
  final int? levelNumber;
  final int targetLandings;
  final int currentLandings;
  final int currentScore;
  final double gameSpeed;
  final bool showWind;
  final bool isWindReversed;
  final VoidCallback onThemePressed;
  final VoidCallback? onToggleLightDark;
  final VoidCallback? onPausePressed;
  final VoidCallback? onSpeedPressed;
  final bool isPaused;

  const AtcTacticalBar({
    super.key,
    required this.airport,
    required this.theme,
    this.gameMode = GameMode.classic,
    this.isStageChallenge = false,
    this.levelNumber,
    required this.targetLandings,
    required this.currentLandings,
    required this.currentScore,
    this.gameSpeed = 1.0,
    this.showWind = false,
    this.isWindReversed = false,
    required this.onThemePressed,
    this.onToggleLightDark,
    this.onPausePressed,
    this.onSpeedPressed,
    this.isPaused = false,
  });

  @override
  Widget build(BuildContext context) {
    final isClassicEndless = gameMode == GameMode.classic && !isStageChallenge;
    final cityLabel = airport.city.split(',').first.trim().toUpperCase();
    final headerText = gameMode == GameMode.level && levelNumber != null
        ? 'LEVEL $levelNumber • $cityLabel'
        : cityLabel;

    return Container(
      decoration: BoxDecoration(
        color: theme.hudSurface,
        border: Border(
          bottom: BorderSide(color: theme.hudBorder, width: 1.2),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: theme.isLightMode ? 0.08 : 0.35),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: SafeArea(
        bottom: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Left: Plain airport/level title and simple landing count
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: AtcColors.ilsActiveGreen,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          headerText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: theme.accentColor,
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isClassicEndless
                        ? 'Landed: $currentLandings'
                        : 'Goal: $currentLandings of $targetLandings',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: theme.textSecondary,
                      fontFamily: 'monospace',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            if (showWind) ...[
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Transform.rotate(
                    angle: (airport.windHeadingDeg + (isWindReversed ? 180 : 0)) * (pi / 180.0),
                    child: Icon(
                      Icons.navigation_rounded,
                      size: 13,
                      color: theme.accentColor,
                    ),
                  ),
                  const SizedBox(width: 3),
                  Text(
                    'Wind',
                    style: TextStyle(
                      color: theme.textSecondary,
                      fontFamily: 'monospace',
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(width: 10),

            // Center-Right: Prominent large score counter
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'SCORE',
                    style: TextStyle(
                      color: theme.textSecondary,
                      fontFamily: 'monospace',
                      fontSize: 8.5,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.0,
                    ),
                  ),
                  Text(
                    '$currentScore',
                    style: TextStyle(
                      color: theme.textPrimary,
                      fontFamily: 'monospace',
                      fontSize: 22,
                      height: 1.05,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),

            // Right: Single Settings button (houses Moon Dark/Light, Map Theme & Sound)
            InkWell(
              onTap: onThemePressed,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: theme.hudBorder.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: theme.accentColor.withValues(alpha: 0.35),
                  ),
                ),
                child: Icon(
                  Icons.settings_rounded,
                  size: 18,
                  color: theme.accentColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
