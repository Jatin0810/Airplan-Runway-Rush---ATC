import 'package:flutter/material.dart';
import '../../presentation/widgets/radar_theme_dialog.dart';
import '../data/car_level_repository.dart';
import '../data/car_models.dart';
import '../data/car_progress_manager.dart';
import 'car_game_ui_kit.dart';
import 'car_gameplay_screen.dart';
import 'car_level_select_screen.dart';
import 'game_settings_screen.dart';

/// Playful Sky-Blue Arcade Car Game Lobby modeled on Reference Screen 1:
/// tilted cartoon logo, floating center hero car with side peeking cars,
/// clear mode launch strips, stage-map banner, and bottom 4-icon dock.
class CarMainMenuScreen extends StatefulWidget {
  const CarMainMenuScreen({super.key});

  @override
  State<CarMainMenuScreen> createState() => _CarMainMenuScreenState();
}

class _CarMainMenuScreenState extends State<CarMainMenuScreen> {
  int _featuredIndex = 0; // 0 = Highway Rush, 1 = Parking Puzzle, 2 = Endless Highway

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

    final modes = [
      (
        title: 'HIGHWAY CROSSING RUSH',
        heroTag: 'LIVE 10s RUSH • LVL ${progress.unlockedHighwayLevel}',
        badge: 'LVL ${progress.unlockedHighwayLevel}',
        color: ArcadePalette.orangeAction,
        carColor: const Color(0xFFEF4444),
      ),
      (
        title: 'PARKING PUZZLE (DRAW & START)',
        heroTag: 'DRAW & START • LVL ${progress.unlockedPuzzleLevel}',
        badge: 'LVL ${progress.unlockedPuzzleLevel}',
        color: ArcadePalette.greenActive,
        carColor: const Color(0xFF22C55E),
      ),
      (
        title: 'ENDLESS HIGHWAY',
        heroTag: 'NON-STOP • BEST ${progress.endlessBestScore}',
        badge: 'BEST ${progress.endlessBestScore}',
        color: const Color(0xFF2563EB),
        carColor: const Color(0xFF3B82F6),
      ),
    ];

    final prevIdx = (_featuredIndex - 1 + modes.length) % modes.length;
    final nextIdx = (_featuredIndex + 1) % modes.length;
    final activeMode = modes[_featuredIndex];

    return Scaffold(
      backgroundColor: ArcadePalette.skyCanvasTop,
      body: SkyArcadeBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              // Top Back Chevron + Angled Cartoon Game Title (Ref Screen 1 feel)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 16, 4),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: CartoonBackButton(onTap: () => Navigator.pop(context)),
                    ),
                    Transform.rotate(
                      angle: -0.04,
                      child: const Column(
                        children: [
                          ComicOutlineText(
                            'CARS',
                            fontSize: 32,
                            strokeWidth: 5.8,
                            letterSpacing: 1.5,
                          ),
                          ComicOutlineText(
                            'CONTROL & PARK',
                            fontSize: 13.5,
                            fillColor: ArcadePalette.goldBright,
                            strokeWidth: 3.5,
                            letterSpacing: 1.3,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Main Scroll-Safe Showcase Body
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: (constraints.maxHeight - 12).clamp(0.0, double.infinity),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            // Horizontal Hero Car Showcase with left/right peeking vehicles (Ref Screen 1)
                            Column(
                              children: [
                                SizedBox(
                                  height: 118,
                                  child: Row(
                                    children: [
                                      GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () => setState(() => _featuredIndex = prevIdx),
                                        child: Opacity(
                                          opacity: 0.72,
                                          child: SizedBox(
                                            width: 58,
                                            height: 76,
                                            child: CustomPaint(
                                              painter: HeroCarArtPainter(
                                                bodyColor: modes[prevIdx].carColor,
                                                angle: -0.16,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: GestureDetector(
                                          behavior: HitTestBehavior.opaque,
                                          onTap: () => _launchMode(_featuredIndex, progress),
                                          child: SizedBox(
                                            height: 114,
                                            child: CustomPaint(
                                              painter: HeroCarArtPainter(
                                                bodyColor: activeMode.carColor,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () => setState(() => _featuredIndex = nextIdx),
                                        child: Opacity(
                                          opacity: 0.72,
                                          child: SizedBox(
                                            width: 58,
                                            height: 76,
                                            child: CustomPaint(
                                              painter: HeroCarArtPainter(
                                                bodyColor: modes[nextIdx].carColor,
                                                angle: 0.16,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 2),
                                ComicOutlineText(
                                  activeMode.heroTag,
                                  fontSize: 13.5,
                                  fillColor: ArcadePalette.goldBright,
                                  strokeWidth: 3.4,
                                  letterSpacing: 0.8,
                                ),
                              ],
                            ),

                            const SizedBox(height: 10),

                            // Quick-Play Skewed Mode Banners (preserves all exact required titles)
                            Column(
                              children: List.generate(modes.length, (i) {
                                final m = modes[i];
                                final selected = _featuredIndex == i;
                                return Padding(
                                  padding: EdgeInsets.only(bottom: i == modes.length - 1 ? 0 : 9),
                                  child: _ModeBannerStrip(
                                    title: m.title,
                                    badge: m.badge,
                                    color: m.color,
                                    highlighted: selected,
                                    onTap: () {
                                      setState(() => _featuredIndex = i);
                                      _launchMode(i, progress);
                                    },
                                  ),
                                );
                              }),
                            ),

                            const SizedBox(height: 10),

                            // Select Car Levels Skewed Gold-Orange Banner
                            SkewArcadeButton(
                              label: 'SELECT CAR LEVELS',
                              icon: Icons.map_rounded,
                              backgroundColor: ArcadePalette.goldBright,
                              textColor: Colors.white,
                              fontSize: 14,
                              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 11),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const CarLevelSelectScreen(),
                                  ),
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

              // Bottom 4-Icon Dock (RECORDS, LEVELS, THEMES, SETTINGS) — matches Screen 1 bottom bar
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                child: Row(
                  children: [
                    CartoonDockItem(
                      label: 'RECORDS',
                      painter: const CartoonIconPainter(CartoonIconType.podium),
                      onTap: () => _showCarStatsDialog(progress, totalStars),
                    ),
                    CartoonDockItem(
                      label: 'LEVELS',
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

  void _showCarStatsDialog(CarProgressManager progress, int totalStars) {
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
              const ComicOutlineText('CAR RECORDS', fontSize: 21, strokeWidth: 4.0),
              const SizedBox(height: 12),
              _statRow('Highway Stage', '${progress.unlockedHighwayLevel} / 8'),
              _statRow('Puzzle Stage', '${progress.unlockedPuzzleLevel} / 12'),
              _statRow('Total Stars', '$totalStars'),
              _statRow('Endless Best', '${progress.endlessBestScore}'),
              const SizedBox(height: 14),
              SkewArcadeButton(
                label: 'OK',
                backgroundColor: ArcadePalette.orangeAction,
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: ComicOutlineText(label, fontSize: 13, strokeWidth: 2.6, textAlign: TextAlign.left),
          ),
          ComicOutlineText(
            val,
            fontSize: 14,
            fillColor: ArcadePalette.goldBright,
            strokeWidth: 2.8,
          ),
        ],
      ),
    );
  }
}

class _ModeBannerStrip extends StatelessWidget {
  final String title;
  final String badge;
  final Color color;
  final bool highlighted;
  final VoidCallback onTap;

  const _ModeBannerStrip({
    required this.title,
    required this.badge,
    required this.color,
    required this.highlighted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.skewX(-0.07),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: highlighted ? Colors.white : ArcadePalette.inkStroke,
              width: highlighted ? 2.4 : 2.0,
            ),
            boxShadow: const [
              BoxShadow(color: ArcadePalette.inkStroke, offset: Offset(0, 4)),
            ],
          ),
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.skewX(0.05),
            child: Row(
              children: [
                Expanded(
                  child: ComicOutlineText(
                    title,
                    fontSize: 13.5,
                    strokeWidth: 3.0,
                    textAlign: TextAlign.left,
                    maxLines: 1,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: ArcadePalette.inkStroke.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: ComicOutlineText(
                    badge,
                    fontSize: 10.5,
                    fillColor: ArcadePalette.goldBright,
                    strokeWidth: 2.2,
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 19),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
