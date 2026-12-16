import 'package:flutter/material.dart';
import '../../presentation/widgets/figma_mode_select_widgets.dart';
import '../data/car_level_repository.dart';
import '../data/car_models.dart';
import '../data/car_progress_manager.dart';
import 'car_game_ui_kit.dart';
import 'car_gameplay_screen.dart';
import 'car_level_select_screen.dart';
import 'figma_car_mode_art.dart';

/// Car Traffic Mode Select Screen matching the Figma `SELECT GAME MODE` layout:
/// sky-blue backdrop with clouds/sparkles, chunky blue 3D back/utility controls,
/// italic stroked header (`SELECT GAME MODE` / `Choose your challenge.`), and
/// three large illustrated 3D cards (`HIGHWAY RUSH`, `PARKING PUZZLE`, `ENDLESS HIGHWAY`).
class CarMainMenuScreen extends StatefulWidget {
  const CarMainMenuScreen({super.key});

  @override
  State<CarMainMenuScreen> createState() => _CarMainMenuScreenState();
}

class _CarMainMenuScreenState extends State<CarMainMenuScreen> {
  void _launchMode(int index, CarProgressManager progress) {
    late final CarLevelData lvl;
    if (index == 0) {
      lvl = CarLevelRepository.getHighwayLevel(progress.unlockedHighwayLevel);
    } else if (index == 1) {
      lvl = CarLevelRepository.getPuzzleLevel(progress.unlockedPuzzleLevel);
    } else {
      lvl = CarLevelRepository.getEndlessHighwayConfig();
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CarGameplayScreen(levelData: lvl)),
    ).then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final progress = CarProgressManager();
    final totalStars = progress.getTotalStars(CarGameMode.highwayRush) +
        progress.getTotalStars(CarGameMode.parkingPuzzle);

    return FigmaModeSelectScaffold(
      rightActions: [
        FigmaBlueHeaderButton(
          icon: Icons.map_rounded,
          tooltip: 'Select Car Levels',
          size: 36,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CarLevelSelectScreen()),
            ).then((_) {
              if (mounted) setState(() {});
            });
          },
        ),
        const SizedBox(width: 6),
        FigmaBlueHeaderButton(
          icon: Icons.emoji_events_rounded,
          tooltip: 'Car Records',
          size: 36,
          onTap: () => _showCarStatsDialog(progress, totalStars),
        ),
      ],
      cards: [
        FigmaModeCardSpec(
          title: 'HIGHWAY RUSH',
          artPainter: const FigmaCarModeArtPainter(FigmaCarModeKind.highway),
          borderColor: const Color(0xFF7C2D12),
          gradTop: const Color(0xFFEA580C),
          gradBottom: const Color(0xFF9A3412),
          lipColor: const Color(0xFF6B270B),
          onTap: () => _launchMode(0, progress),
        ),
        FigmaModeCardSpec(
          title: 'PARKING PUZZLE',
          artPainter: const FigmaCarModeArtPainter(FigmaCarModeKind.parking),
          borderColor: const Color(0xFF124E55),
          gradTop: const Color(0xFF238B83),
          gradBottom: const Color(0xFF185953),
          lipColor: const Color(0xFF124E55),
          onTap: () => _launchMode(1, progress),
        ),
        FigmaModeCardSpec(
          title: 'ENDLESS HIGHWAY',
          artPainter: const FigmaCarModeArtPainter(FigmaCarModeKind.endless),
          borderColor: const Color(0xFF163B73),
          gradTop: const Color(0xFF2564BB),
          gradBottom: const Color(0xFF153D85),
          lipColor: const Color(0xFF143D75),
          onTap: () => _launchMode(2, progress),
        ),
      ],
    );
  }

  void _showCarStatsDialog(CarProgressManager progress, int totalStars) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 380, maxHeight: 460),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF173B72),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFF9DDEFF), width: 2.2),
            boxShadow: const [
              BoxShadow(color: Color(0xFF0B234B), offset: Offset(0, 6)),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const FigmaHeadingStrokeText(
                'CAR RECORDS',
                fontSize: 22,
                strokeColor: Color(0xFF0B234B),
                strokeWidth: 4.0,
              ),
              const SizedBox(height: 12),
              _statRow('Highway Stage', '${progress.unlockedHighwayLevel} / 8'),
              _statRow('Puzzle Stage', '${progress.unlockedPuzzleLevel} / 12'),
              _statRow('Total Stars', '$totalStars'),
              _statRow('Endless Best', '${progress.endlessBestScore}'),
              const SizedBox(height: 14),
              SkewArcadeButton(
                label: 'OK',
                backgroundColor: const Color(0xFFFFAE32),
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 8),
                onTap: () => Navigator.pop(ctx),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statRow(String label, String val) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF224B85),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFFE0F2FF),
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(
            val,
            style: const TextStyle(
              color: Color(0xFFFFE290),
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
