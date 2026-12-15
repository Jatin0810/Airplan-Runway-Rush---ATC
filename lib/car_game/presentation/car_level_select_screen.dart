import 'package:flutter/material.dart';
import '../data/car_level_repository.dart';
import '../data/car_models.dart';
import '../data/car_progress_manager.dart';
import 'car_game_ui_kit.dart';
import 'car_gameplay_screen.dart';

/// Stage & Map Selection screen modeled on Reference Screen 2:
/// cheerful sky-blue canvas, slanted orange/grey filter pills, big skewed
/// biome-illustrated stage banners, and bottom gold milestone progress track.
class CarLevelSelectScreen extends StatefulWidget {
  final int initialTab; // 0 = Highway Rush, 1 = Parking Puzzle

  const CarLevelSelectScreen({super.key, this.initialTab = 0});

  @override
  State<CarLevelSelectScreen> createState() => _CarLevelSelectScreenState();
}

class _CarLevelSelectScreenState extends State<CarLevelSelectScreen> {
  late int _tabIndex;
  final Map<String, CarMapLayout> _previewLayoutCache = {};

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTab.clamp(0, 1);
  }

  @override
  void didUpdateWidget(covariant CarLevelSelectScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      _tabIndex = widget.initialTab.clamp(0, 1);
    }
  }

  CarMapLayout _layoutForPreview(CarLevelData level) {
    final key = '${level.mode.name}_${level.levelNumber}';
    return _previewLayoutCache.putIfAbsent(
      key,
      () => level.buildLayout(const Size(400, 760)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final progress = CarProgressManager();
    final isHighway = _tabIndex == 0;
    final activeMode = isHighway ? CarGameMode.highwayRush : CarGameMode.parkingPuzzle;
    final levels = isHighway ? CarLevelRepository.highwayLevels : CarLevelRepository.puzzleLevels;
    final totalStars = progress.getTotalStars(activeMode);
    final highestUnlocked = isHighway
        ? progress.unlockedHighwayLevel
        : progress.unlockedPuzzleLevel;

    return Scaffold(
      backgroundColor: ArcadePalette.skyCanvasTop,
      body: SkyArcadeBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              // Top-left Back Chevron & Centered Skewed Mode Selector Tabs (Ref Screen 2)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 16, 12),
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: CartoonBackButton(onTap: () => Navigator.pop(context)),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: SkewArcadeButton(
                            label: 'HIGHWAY RUSH (${CarLevelRepository.highwayLevels.length})',
                            backgroundColor: isHighway
                                ? ArcadePalette.orangeAction
                                : ArcadePalette.slateInactive,
                            fontSize: 12,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                            onTap: () => setState(() => _tabIndex = 0),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Flexible(
                          child: SkewArcadeButton(
                            label: 'PARKING PUZZLE (${CarLevelRepository.puzzleLevels.length})',
                            backgroundColor: !isHighway
                                ? ArcadePalette.orangeAction
                                : ArcadePalette.slateInactive,
                            fontSize: 12,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                            onTap: () => setState(() => _tabIndex = 1),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Big Illustrated Biome Banners List
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(22, 6, 22, 12),
                  itemCount: levels.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    final level = levels[index];
                    final unlocked = progress.isLevelUnlocked(activeMode, level.levelNumber);
                    final stars = progress.getStars(activeMode, level.levelNumber);
                    final isCurrentFrontier = unlocked && level.levelNumber == highestUnlocked;

                    return _BigBiomeStageBanner(
                      level: level,
                      unlocked: unlocked,
                      stars: stars,
                      isCurrentFrontier: isCurrentFrontier,
                      isHighway: isHighway,
                      layout: _layoutForPreview(level),
                      onTap: unlocked
                          ? () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => CarGameplayScreen(levelData: level),
                                ),
                              ).then((_) {
                                if (mounted) setState(() {});
                              });
                            }
                          : null,
                    );
                  },
                ),
              ),

              // Bottom Yellow Star Milestone Progress Track (exact Screen 2 footer)
              BottomMilestoneProgressBar(
                earnedCount: totalStars,
                totalCount: levels.length * 3,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BigBiomeStageBanner extends StatelessWidget {
  final CarLevelData level;
  final bool unlocked;
  final int stars;
  final bool isCurrentFrontier;
  final bool isHighway;
  final CarMapLayout layout;
  final VoidCallback? onTap;

  const _BigBiomeStageBanner({
    required this.level,
    required this.unlocked,
    required this.stars,
    required this.isCurrentFrontier,
    required this.isHighway,
    required this.layout,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.skewX(-0.055),
        child: Container(
          height: 124,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isCurrentFrontier ? ArcadePalette.goldBright : ArcadePalette.inkStroke,
              width: isCurrentFrontier ? 2.6 : 2.0,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0xCC061120),
                offset: Offset(0, 6),
                blurRadius: 4,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Stack(
              fit: StackFit.expand,
              children: [
                CustomPaint(
                  painter: StageBiomeBannerPainter(
                    layout: layout,
                    levelNumber: level.levelNumber,
                    isHighway: isHighway,
                    isLocked: !unlocked,
                  ),
                ),

                // Locked Corner Yellow Ribbon & Big Centered Cartoon Padlock (Ref Screen 2 POLAR STATION)
                if (!unlocked) ...[
                  Positioned(
                    top: 10,
                    left: -24,
                    child: Transform.rotate(
                      angle: -0.78,
                      child: Container(
                        width: 92,
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        color: ArcadePalette.goldBright,
                        alignment: Alignment.center,
                        child: const Text(
                          'LOCKED',
                          style: TextStyle(
                            color: ArcadePalette.inkStroke,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const Center(
                    child: SizedBox(
                      width: 48,
                      height: 48,
                      child: CustomPaint(
                        painter: CartoonIconPainter(CartoonIconType.padlock),
                      ),
                    ),
                  ),
                ],

                // Content Overlay: Title + Stars top-right, Record/Target bottom-right
                Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.skewX(0.035),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Top-Right Title & Stars
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 222),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: ComicOutlineText(
                                  level.title,
                                  fontSize: 16,
                                  strokeWidth: 3.6,
                                  textAlign: TextAlign.right,
                                  maxLines: 1,
                                ),
                              ),
                            ),
                            const SizedBox(height: 3),
                            ArcadeStarRow(stars: stars, size: 17),
                          ],
                        ),

                        // Bottom-Right Record / Objective Counter
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (unlocked) ...[
                              ComicOutlineText(
                                level.chapterTitle.toUpperCase(),
                                fontSize: 10,
                                fillColor: ArcadePalette.goldBright,
                                strokeWidth: 2.5,
                                textAlign: TextAlign.right,
                                maxLines: 1,
                              ),
                              ComicOutlineText(
                                'TARGET : ${level.targetCarsCount} CARS',
                                fontSize: 11.5,
                                strokeWidth: 2.8,
                                textAlign: TextAlign.right,
                                maxLines: 1,
                              ),
                            ] else
                              const ComicOutlineText(
                                'COMPLETE PREV STAGE TO UNLOCK',
                                fontSize: 10.5,
                                strokeWidth: 2.6,
                                textAlign: TextAlign.right,
                                maxLines: 1,
                              ),
                          ],
                        ),
                      ],
                    ),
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
