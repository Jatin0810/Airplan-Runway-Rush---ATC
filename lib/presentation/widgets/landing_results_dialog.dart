import 'package:flutter/material.dart';
import '../../core/theme/atc_colors.dart';
import '../../core/theme/radar_theme.dart';
import '../../data/models/level_data.dart';

class LandingResultsDialog extends StatelessWidget {
  final RadarTheme theme;
  final GameMode gameMode;
  final bool isVictory;
  final int stars;
  final int landings;
  final int score;
  final int helicoptersLanded;
  final int warnings;
  final int previousBest;
  final int? layoutSeed;
  final String statusReason;
  final VoidCallback onRetry;
  final VoidCallback onNextStage;
  final VoidCallback? onMainMenu;

  const LandingResultsDialog({
    super.key,
    required this.theme,
    this.gameMode = GameMode.classic,
    required this.isVictory,
    this.stars = 3,
    required this.landings,
    required this.score,
    this.helicoptersLanded = 0,
    this.warnings = 0,
    this.previousBest = 0,
    this.layoutSeed,
    required this.statusReason,
    required this.onRetry,
    required this.onNextStage,
    this.onMainMenu,
  });

  @override
  Widget build(BuildContext context) {
    final isLevelMode = gameMode == GameMode.level;
    final improvedBy = score - previousBest;
    final starLabel = stars >= 3 ? 'Perfect!' : (stars == 2 ? 'Good!' : 'Completed!');

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: theme.hudSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isVictory ? theme.ilsConeColor : AtcColors.tcasCriticalRed,
            width: 1.8,
          ),
          boxShadow: [
            BoxShadow(
              color: (isVictory ? theme.ilsConeColor : AtcColors.tcasCriticalRed)
                  .withValues(alpha: 0.25),
              blurRadius: 24,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isVictory && isLevelMode) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(3, (idx) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Icon(
                      idx < stars ? Icons.star_rounded : Icons.star_outline_rounded,
                      size: 36,
                      color: idx < stars
                          ? AtcColors.starGold
                          : theme.textSecondary.withValues(alpha: 0.4),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 6),
              Text(
                starLabel,
                style: TextStyle(
                  color: AtcColors.starGold,
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 4),
            ] else ...[
              Icon(
                isVictory ? Icons.emoji_events : Icons.warning_amber_rounded,
                size: 46,
                color: isVictory ? AtcColors.starGold : AtcColors.tcasCriticalRed,
              ),
              const SizedBox(height: 10),
            ],
            Text(
              isVictory
                  ? (isLevelMode ? 'LEVEL CLEARED!' : 'SECTOR CLEARED!')
                  : 'GAME OVER',
              style: TextStyle(
                color: isVictory ? theme.ilsConeColor : AtcColors.tcasCriticalRed,
                fontFamily: 'monospace',
                fontWeight: FontWeight.bold,
                fontSize: 18,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              statusReason,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: theme.textSecondary,
                fontSize: 12,
                fontFamily: 'monospace',
              ),
            ),
            if (!isLevelMode && layoutSeed != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: theme.accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: theme.accentColor.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  'Airport Layout #$layoutSeed',
                  style: TextStyle(
                    color: theme.accentColor,
                    fontSize: 11,
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            if (!isVictory && !isLevelMode && improvedBy > 0) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AtcColors.starGold.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Personal best! Improved by +$improvedBy landings',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AtcColors.starGold,
                    fontSize: 11,
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
              decoration: BoxDecoration(
                color: theme.airspaceBackground,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: theme.hudBorder),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              isVictory ? 'PLANES LANDED' : 'CURRENT SCORE',
                              style: TextStyle(
                                color: theme.textSecondary,
                                fontSize: 9.5,
                                fontFamily: 'monospace',
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${isVictory ? landings : score}',
                              style: TextStyle(
                                color: theme.textPrimary,
                                fontSize: 20,
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(width: 1, height: 32, color: theme.hudBorder),
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              isVictory ? 'WARNINGS' : (isLevelMode ? 'PLANES LANDED' : 'PREVIOUS BEST'),
                              style: TextStyle(
                                color: theme.textSecondary,
                                fontSize: 9.5,
                                fontFamily: 'monospace',
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${isVictory ? warnings : (isLevelMode ? landings : maxScore(score, previousBest))}',
                              style: TextStyle(
                                color: theme.accentColor,
                                fontSize: 20,
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (helicoptersLanded > 0) ...[
                    const SizedBox(height: 8),
                    Divider(color: theme.hudBorder, height: 1),
                    const SizedBox(height: 6),
                    Text(
                      'Helicopters landed: $helicoptersLanded (not counted)',
                      style: TextStyle(
                        color: theme.textSecondary,
                        fontSize: 10,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: theme.textPrimary,
                      side: BorderSide(color: theme.hudBorder),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: onRetry,
                    child: Text(
                      isVictory ? 'REPLAY' : 'PLAY AGAIN',
                      style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                    ),
                  ),
                ),
                if (isVictory || onMainMenu != null) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.accentColor,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: isVictory ? onNextStage : onMainMenu,
                      child: Text(
                        isVictory
                            ? (isLevelMode ? 'NEXT LEVEL' : 'NEXT STAGE')
                            : 'MAIN MENU',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontFamily: 'monospace',
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  static int maxScore(int current, int prevBest) => prevBest;
}
