import 'package:flutter/material.dart';
import '../../data/repositories/level_repository.dart';
import '../../presentation/screens/main_menu_screen.dart';
import '../../presentation/widgets/radar_theme_dialog.dart';
import '../data/car_progress_manager.dart';
import 'car_game_ui_kit.dart';
import 'car_level_select_screen.dart';
import 'car_main_menu_screen.dart';
import 'game_settings_screen.dart';

/// Top-level Arcade Game Hub styled with playful cartoon sky-blue visuals,
/// floating illustrated hero vehicles, and the 4-icon bottom arcade dock.
class GameHubScreen extends StatefulWidget {
  const GameHubScreen({super.key});

  @override
  State<GameHubScreen> createState() => _GameHubScreenState();
}

class _GameHubScreenState extends State<GameHubScreen> {
  @override
  Widget build(BuildContext context) {
    final airProgress = GameProgressManager();
    final carProgress = CarProgressManager();

    return Scaffold(
      backgroundColor: ArcadePalette.skyCanvasTop,
      body: SkyArcadeBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              // Playful Angled Game Title Header (Ref Screen 1 vibe)
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 4),
                child: Column(
                  children: [
                    Transform.rotate(
                      angle: -0.04,
                      child: const Column(
                        children: [
                          ComicOutlineText(
                            'ROUTE',
                            fontSize: 38,
                            strokeWidth: 6.5,
                            letterSpacing: 1.5,
                          ),
                          ComicOutlineText(
                            'COMMAND ARCADE',
                            fontSize: 16,
                            fillColor: ArcadePalette.goldBright,
                            strokeWidth: 4.0,
                            letterSpacing: 1.6,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Two Center Floating Hero Game Showcases
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: (constraints.maxHeight - 20).clamp(0.0, double.infinity),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const ComicOutlineText(
                              'CHOOSE YOUR ARENA',
                              fontSize: 14,
                              strokeWidth: 3.2,
                              letterSpacing: 1.0,
                            ),
                            const SizedBox(height: 16),
                            _HeroGameShowcase(
                              title: 'Airplane Game',
                              statText:
                                  'LVL ${airProgress.highestUnlockedLevel} • BEST ${airProgress.classicHighScore}',
                              accentColor: const Color(0xFF0284C7),
                              bannerTint: const Color(0xFF0E68A6),
                              buttonColor: ArcadePalette.orangeAction,
                              vehiclePainter: const HeroAirplaneArtPainter(),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const MainMenuScreen()),
                                ).then((_) {
                                  if (mounted) setState(() {});
                                });
                              },
                            ),
                            const SizedBox(height: 22),
                            _HeroGameShowcase(
                              title: 'Car Parking Game',
                              statText:
                                  'PUZZLE ${carProgress.unlockedPuzzleLevel} • HWY ${carProgress.unlockedHighwayLevel}',
                              accentColor: const Color(0xFF16A34A),
                              bannerTint: const Color(0xFF1A7A3A),
                              buttonColor: ArcadePalette.greenActive,
                              vehiclePainter: const HeroCarArtPainter(
                                bodyColor: Color(0xFFEF4444),
                                accentColor: Colors.white,
                              ),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const CarMainMenuScreen()),
                                ).then((_) {
                                  if (mounted) setState(() {});
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              // Bottom 4-Icon Cartoon Arcade Bar (RECORDS, STAGES, THEMES, SETTINGS)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                child: Row(
                  children: [
                    CartoonDockItem(
                      label: 'RECORDS',
                      painter: const CartoonIconPainter(CartoonIconType.podium),
                      onTap: () => _showRecordsDialog(airProgress, carProgress),
                    ),
                    CartoonDockItem(
                      label: 'STAGES',
                      painter: const CartoonIconPainter(CartoonIconType.trophy),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const CarLevelSelectScreen()),
                        ).then((_) {
                          if (mounted) setState(() {});
                        });
                      },
                    ),
                    CartoonDockItem(
                      label: 'THEMES',
                      painter: const CartoonIconPainter(CartoonIconType.store),
                      badgeCount: '4',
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
                    CartoonDockItem(
                      label: 'SETTINGS',
                      painter: const CartoonIconPainter(CartoonIconType.gear),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const GameSettingsScreen()),
                        ).then((_) {
                          if (mounted) setState(() {});
                        });
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showRecordsDialog(GameProgressManager air, CarProgressManager car) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: ArcadePalette.skyCanvasMid,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: ArcadePalette.inkStroke, width: 2.2),
            boxShadow: const [BoxShadow(color: ArcadePalette.inkStroke, offset: Offset(0, 6))],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ComicOutlineText('CAREER RECORDS', fontSize: 21, strokeWidth: 4.0),
              const SizedBox(height: 12),
              _recordLine('Airplane Stage Unlocked', 'LVL ${air.highestUnlockedLevel}'),
              _recordLine('Airplane Classic Best', '${air.classicHighScore}'),
              _recordLine('Car Highway Stage', 'LVL ${car.unlockedHighwayLevel}'),
              _recordLine('Car Puzzle Stage', 'LVL ${car.unlockedPuzzleLevel}'),
              _recordLine('Car Endless Best', '${car.endlessBestScore}'),
              const SizedBox(height: 16),
              SkewArcadeButton(
                label: 'CLOSE',
                backgroundColor: ArcadePalette.orangeAction,
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 9),
                onTap: () => Navigator.pop(ctx),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _recordLine(String label, String val) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: ComicOutlineText(
              label,
              fontSize: 12.5,
              strokeWidth: 2.5,
              textAlign: TextAlign.left,
            ),
          ),
          ComicOutlineText(
            val,
            fontSize: 13.5,
            fillColor: ArcadePalette.goldBright,
            strokeWidth: 2.8,
          ),
        ],
      ),
    );
  }
}

class _HeroGameShowcase extends StatelessWidget {
  final String title;
  final String statText;
  final Color accentColor;
  final Color bannerTint;
  final Color buttonColor;
  final CustomPainter vehiclePainter;
  final VoidCallback onTap;

  const _HeroGameShowcase({
    required this.title,
    required this.statText,
    required this.accentColor,
    required this.bannerTint,
    required this.buttonColor,
    required this.vehiclePainter,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.skewX(-0.04),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [bannerTint, Color.lerp(bannerTint, Colors.black, 0.28)!],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: ArcadePalette.inkStroke, width: 2.4),
            boxShadow: const [
              BoxShadow(color: ArcadePalette.inkStroke, offset: Offset(0, 6)),
            ],
          ),
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.skewX(0.025),
            child: Row(
              children: [
                // Floating Hero Top-Down Sprite Artwork (Ref Screen 1 hero plane/car style)
                SizedBox(
                  width: 96,
                  height: 96,
                  child: CustomPaint(painter: vehiclePainter),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ComicOutlineText(
                        title,
                        fontSize: 20,
                        strokeWidth: 4.2,
                        textAlign: TextAlign.left,
                        maxLines: 2,
                      ),
                      const SizedBox(height: 5),
                      ComicOutlineText(
                        statText,
                        fontSize: 11.5,
                        fillColor: ArcadePalette.goldBright,
                        strokeWidth: 2.8,
                        textAlign: TextAlign.left,
                        maxLines: 1,
                      ),
                      const SizedBox(height: 10),
                      SkewArcadeButton(
                        label: 'PLAY',
                        icon: Icons.play_arrow_rounded,
                        backgroundColor: buttonColor,
                        fontSize: 13.5,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 7),
                        onTap: onTap,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
