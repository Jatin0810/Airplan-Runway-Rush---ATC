import 'package:flutter/material.dart';
import '../../core/theme/theme_provider.dart';
import '../../data/models/level_data.dart';
import '../../data/repositories/classic_airport_generator.dart';
import '../widgets/figma_air_mode_art.dart';
import '../widgets/figma_mode_select_widgets.dart';
import '../widgets/how_to_play_dialog.dart';
import '../widgets/radar_theme_dialog.dart';
import 'airport_select_screen.dart';
import 'atc_gameplay_screen.dart';
import 'level_select_screen.dart';

/// Airplane Mode Select Screen matching the Figma `SELECT GAME MODE` layout:
/// sky-blue backdrop with clouds/sparkles, chunky blue 3D back/utility controls,
/// italic stroked header (`SELECT GAME MODE` / `Choose your challenge.`), and
/// three large illustrated 3D cards (`CLASSIC MODE`, `LEVEL CHALLENGE`, `AIRPORT SELECT`).
class MainMenuScreen extends StatefulWidget {
  const MainMenuScreen({super.key});

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

class _MainMenuScreenState extends State<MainMenuScreen> {
  void _openClassic() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AtcGameplayScreen(
          airport: ClassicAirportGenerator.generate(),
          gameMode: GameMode.classic,
        ),
      ),
    ).then((_) {
      if (mounted) setState(() {});
    });
  }

  void _openLevels() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LevelSelectScreen()),
    ).then((_) {
      if (mounted) setState(() {});
    });
  }

  void _openAirports() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AirportSelectScreen()),
    ).then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = RadarThemeScope.of(context);

    return FigmaModeSelectScaffold(
      rightActions: [
        FigmaBlueHeaderButton(
          icon: Icons.help_outline_rounded,
          tooltip: 'How to Play & Privacy',
          size: 36,
          onTap: () {
            showDialog(
              context: context,
              builder: (_) => HowToPlayDialog(theme: theme),
            );
          },
        ),
        const SizedBox(width: 6),
        FigmaBlueHeaderButton(
          icon: Icons.palette_outlined,
          tooltip: 'Themes & Voice',
          size: 36,
          onTap: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) => const RadarThemeDialog(),
            ).then((_) {
              if (mounted) setState(() {});
            });
          },
        ),
      ],
      cards: [
        FigmaModeCardSpec(
          title: 'CLASSIC MODE',
          artPainter: const FigmaAirModeArtPainter(FigmaAirModeKind.classic),
          borderColor: const Color(0xFF163B73),
          gradTop: const Color(0xFF2564BB),
          gradBottom: const Color(0xFF153D85),
          lipColor: const Color(0xFF143D75),
          onTap: _openClassic,
        ),
        FigmaModeCardSpec(
          title: 'LEVEL CHALLENGE',
          artPainter: const FigmaAirModeArtPainter(FigmaAirModeKind.levels),
          borderColor: const Color(0xFF322668),
          gradTop: const Color(0xFF6548AD),
          gradBottom: const Color(0xFF3D2B7D),
          lipColor: const Color(0xFF392969),
          onTap: _openLevels,
        ),
        FigmaModeCardSpec(
          title: 'AIRPORT SELECT',
          artPainter: const FigmaAirModeArtPainter(FigmaAirModeKind.airports),
          borderColor: const Color(0xFF124E55),
          gradTop: const Color(0xFF238B83),
          gradBottom: const Color(0xFF185953),
          lipColor: const Color(0xFF124E55),
          onTap: _openAirports,
        ),
      ],
    );
  }
}
