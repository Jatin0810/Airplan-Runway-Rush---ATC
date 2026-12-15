import 'dart:math';
import 'dart:ui';
import 'car_models.dart';

class CarLevelRepository {
  static final List<CarLevelData> puzzleLevels = _buildPuzzleLevels();
  static final List<CarLevelData> highwayLevels = _buildHighwayLevels();

  static CarLevelData getPuzzleLevel(int level) {
    final idx = (level - 1).clamp(0, puzzleLevels.length - 1);
    return puzzleLevels[idx];
  }

  static CarLevelData getHighwayLevel(int level) {
    final idx = (level - 1).clamp(0, highwayLevels.length - 1);
    return highwayLevels[idx];
  }

  static CarLevelData getEndlessHighwayConfig() {
    final variant = Random().nextInt(7);
    final names = [
      'Endless: Crossroads',
      'Endless: Canal Bridge',
      'Endless: S-Curve Express',
      'Endless: Diagonal Cross',
      'Endless: River Gorge',
      'Endless: Reverse C-Bend',
      'Endless: 4-Lane Overpass',
    ];
    return CarLevelData(
      levelNumber: 0,
      mode: CarGameMode.highwayEndless,
      chapterTitle: 'Endless Express',
      title: names[variant],
      description:
          'Unique highway layout every run! Manage traffic gaps, 10s timers, color bays & Green EXITs.',
      hint: 'Match car colors to bays; Green arrow cars go to Green EXIT!',
      allowRouteCrossing: true,
      hasOngoingHighway: true,
      stopWaitSeconds: 10.0,
      targetCarsCount: 9999,
      spawnIntervalSeconds: 4.0,
      carSpeed: 96.0,
      vacateParkedAfterSec: 2.6,
      includeCrossExitCars: true,
      buildLayout: (s) => switch (variant) {
        0 => _buildSketchTwoLaneHighwayLayout(s),
        1 => _buildHorizontalHighwayBridgeLayout(s),
        2 => _buildCurvedHighwayLayout(s),
        3 => _buildDiagonalHighwayLayout(s),
        4 => _buildRiverGorgeHighwayLayout(s),
        5 => _buildInvertedCBendRightEntryLayout(s),
        _ => _buildDualEntryFourLaneLayout(s),
      },
    );
  }

  // ===========================================================================
  // PART 1: STATIC DRAW-THEN-START PUZZLE LEVELS (1 - 12)
  // Starting levels tuned to engaging Medium difficulty with swaps & obstacles!
  // ===========================================================================
  static List<CarLevelData> _buildPuzzleLevels() {
    return [
      CarLevelData(
        levelNumber: 1,
        mode: CarGameMode.parkingPuzzle,
        chapterTitle: 'Chicane Basics',
        title: 'Level 1: Swapped Detour',
        description:
            'Every bay is swapped! Steer non-crossing paths around the tree and wall before START.',
        hint: 'Loop cars cleanly around the center wall and tree without paths intersecting.',
        allowRouteCrossing: false,
        targetCarsCount: 3,
        buildLayout: (s) => _puzzleLot(
          s,
          slots: [
            (id: 'P1', color: CarColorType.red, fx: 0.78, fy: 0.23),
            (id: 'P2', color: CarColorType.blue, fx: 0.22, fy: 0.23),
            (id: 'P3', color: CarColorType.black, fx: 0.50, fy: 0.23),
          ],
          cars: [
            (id: 'C1', color: CarColorType.black, fx: 0.22, fy: 0.75, h: -pi / 2, spd: 90.0),
            (id: 'C2', color: CarColorType.red, fx: 0.50, fy: 0.75, h: -pi / 2, spd: 90.0),
            (id: 'C3', color: CarColorType.blue, fx: 0.78, fy: 0.75, h: -pi / 2, spd: 90.0),
          ],
          barriers: [
            RoadBarrier(
              rect: Rect.fromCenter(
                center: Offset(s.width * 0.42, s.height * 0.49),
                width: s.width * 0.34,
                height: 22,
              ),
            ),
            RoadBarrier(
              rect: Rect.fromCenter(
                center: Offset(s.width * 0.74, s.height * 0.46),
                width: 32,
                height: 32,
              ),
              kind: BarrierKind.tree,
            ),
          ],
        ),
      ),
      CarLevelData(
        levelNumber: 2,
        mode: CarGameMode.parkingPuzzle,
        chapterTitle: 'Chicane Basics',
        title: 'Level 2: Forest Chicanes',
        description: 'Three swapped cars weave past concrete dividers and pine trees without crossing.',
        hint: 'Plan clean outer corridors past the trees so no drawn paths overlap.',
        allowRouteCrossing: false,
        targetCarsCount: 3,
        buildLayout: (s) => _puzzleLot(
          s,
          slots: [
            (id: 'P1', color: CarColorType.red, fx: 0.22, fy: 0.23),
            (id: 'P2', color: CarColorType.blue, fx: 0.78, fy: 0.23),
            (id: 'P3', color: CarColorType.black, fx: 0.50, fy: 0.23),
          ],
          cars: [
            (id: 'C1', color: CarColorType.blue, fx: 0.22, fy: 0.74, h: -pi / 2, spd: 92.0),
            (id: 'C2', color: CarColorType.black, fx: 0.50, fy: 0.74, h: -pi / 2, spd: 92.0),
            (id: 'C3', color: CarColorType.red, fx: 0.78, fy: 0.74, h: -pi / 2, spd: 92.0),
          ],
          barriers: [
            RoadBarrier(
              rect: Rect.fromLTWH(s.width * 0.14, s.height * 0.40, s.width * 0.26, 20),
            ),
            RoadBarrier(
              rect: Rect.fromLTWH(s.width * 0.60, s.height * 0.56, s.width * 0.26, 20),
            ),
            RoadBarrier(
              rect: Rect.fromCenter(
                center: Offset(s.width * 0.50, s.height * 0.48),
                width: 32,
                height: 32,
              ),
              kind: BarrierKind.tree,
            ),
          ],
        ),
      ),
      CarLevelData(
        levelNumber: 3,
        mode: CarGameMode.parkingPuzzle,
        chapterTitle: 'Detour Logic',
        title: 'Level 3: Side Swap',
        description: 'Red and Blue swapped bays! Loop neatly so paths never intersect.',
        hint: 'Route one car high around the top island and the other underneath without crossing.',
        allowRouteCrossing: false,
        targetCarsCount: 2,
        buildLayout: (s) => _puzzleLot(
          s,
          slots: [
            (id: 'P1', color: CarColorType.red, fx: 0.76, fy: 0.28),
            (id: 'P2', color: CarColorType.blue, fx: 0.24, fy: 0.28),
          ],
          cars: [
            (id: 'C1', color: CarColorType.red, fx: 0.24, fy: 0.75, h: -pi / 2, spd: 92.0),
            (id: 'C2', color: CarColorType.blue, fx: 0.76, fy: 0.75, h: -pi / 2, spd: 92.0),
          ],
          barriers: [
            RoadBarrier(rect: Rect.fromLTWH(s.width * 0.42, s.height * 0.44, s.width * 0.16, 48)),
          ],
        ),
      ),
      CarLevelData(
        levelNumber: 4,
        mode: CarGameMode.parkingPuzzle,
        chapterTitle: 'Detour Logic',
        title: 'Level 4: Twin Bridge Detour',
        description: 'Cross the river over twin bridges into swapped bays without intersecting lines!',
        hint: 'Route smoothly under & around the trees across Left or Right bridges cleanly.',
        allowRouteCrossing: false,
        targetCarsCount: 3,
        buildLayout: (s) => _puzzleLot(
          s,
          slots: [
            (id: 'P1', color: CarColorType.black, fx: 0.22, fy: 0.23),
            (id: 'P2', color: CarColorType.blue, fx: 0.50, fy: 0.23),
            (id: 'P3', color: CarColorType.red, fx: 0.78, fy: 0.23),
          ],
          cars: [
            (id: 'C1', color: CarColorType.blue, fx: 0.22, fy: 0.73, h: -pi / 2, spd: 92.0),
            (id: 'C2', color: CarColorType.black, fx: 0.50, fy: 0.73, h: -pi / 2, spd: 92.0),
            (id: 'C3', color: CarColorType.red, fx: 0.78, fy: 0.73, h: -pi / 2, spd: 92.0),
          ],
          barriers: [
            RoadBarrier(
              rect: Rect.fromCenter(
                center: Offset(s.width * 0.50, s.height * 0.50),
                width: s.width - 32,
                height: 46,
              ),
              kind: BarrierKind.river,
            ),
            RoadBarrier(
              rect: Rect.fromCenter(
                center: Offset(s.width * 0.50, s.height * 0.36),
                width: 30,
                height: 30,
              ),
              kind: BarrierKind.tree,
            ),
          ],
          bridges: [
            Rect.fromCenter(
              center: Offset(s.width * 0.27, s.height * 0.50),
              width: 58,
              height: 70,
            ),
            Rect.fromCenter(
              center: Offset(s.width * 0.73, s.height * 0.50),
              width: 58,
              height: 70,
            ),
          ],
        ),
      ),
      CarLevelData(
        levelNumber: 5,
        mode: CarGameMode.parkingPuzzle,
        chapterTitle: 'Park & Forest',
        title: 'Level 5: Garden Trees',
        description: 'Weave non-crossing paths around landscaped trees and the central roundabout.',
        hint: 'Steer smoothly around green trees and stone divider without crossing lines.',
        allowRouteCrossing: false,
        targetCarsCount: 3,
        buildLayout: (s) => _puzzleLot(
          s,
          slots: [
            (id: 'P1', color: CarColorType.red, fx: 0.22, fy: 0.23),
            (id: 'P2', color: CarColorType.blue, fx: 0.78, fy: 0.23),
            (id: 'P3', color: CarColorType.yellow, fx: 0.50, fy: 0.23),
          ],
          cars: [
            (id: 'C1', color: CarColorType.yellow, fx: 0.22, fy: 0.76, h: -pi / 2, spd: 92.0),
            (id: 'C2', color: CarColorType.red, fx: 0.50, fy: 0.76, h: -pi / 2, spd: 92.0),
            (id: 'C3', color: CarColorType.blue, fx: 0.78, fy: 0.76, h: -pi / 2, spd: 92.0),
          ],
          barriers: [
            RoadBarrier(
              rect: Rect.fromCenter(
                center: Offset(s.width * 0.50, s.height * 0.50),
                width: s.width * 0.22,
                height: 36,
              ),
              kind: BarrierKind.stoneWall,
            ),
            RoadBarrier(
              rect: Rect.fromCenter(
                center: Offset(s.width * 0.27, s.height * 0.42),
                width: 34,
                height: 34,
              ),
              kind: BarrierKind.tree,
            ),
            RoadBarrier(
              rect: Rect.fromCenter(
                center: Offset(s.width * 0.73, s.height * 0.58),
                width: 34,
                height: 34,
              ),
              kind: BarrierKind.tree,
            ),
          ],
        ),
      ),
      CarLevelData(
        levelNumber: 6,
        mode: CarGameMode.parkingPuzzle,
        chapterTitle: 'River Bridges',
        title: 'Level 6: Twin Bridges',
        description: 'A wide river blocks the lot! Time crossings safely over the twin bridges.',
        hint: 'Routes may cross now—cross the river ONLY over the bridges!',
        allowRouteCrossing: true,
        targetCarsCount: 3,
        buildLayout: (s) => _puzzleLot(
          s,
          slots: [
            (id: 'P1', color: CarColorType.red, fx: 0.76, fy: 0.23),
            (id: 'P2', color: CarColorType.blue, fx: 0.24, fy: 0.23),
            (id: 'P3', color: CarColorType.black, fx: 0.50, fy: 0.23),
          ],
          cars: [
            (id: 'C1', color: CarColorType.red, fx: 0.24, fy: 0.77, h: -pi / 2, spd: 96.0),
            (id: 'C2', color: CarColorType.blue, fx: 0.76, fy: 0.77, h: -pi / 2, spd: 96.0),
            (id: 'C3', color: CarColorType.black, fx: 0.50, fy: 0.77, h: -pi / 2, spd: 86.0),
          ],
          barriers: [
            RoadBarrier(
              rect: Rect.fromCenter(
                center: Offset(s.width * 0.50, s.height * 0.50),
                width: s.width - 32,
                height: 48,
              ),
              kind: BarrierKind.river,
            ),
          ],
          bridges: [
            Rect.fromCenter(
              center: Offset(s.width * 0.27, s.height * 0.50),
              width: 58,
              height: 72,
            ),
            Rect.fromCenter(
              center: Offset(s.width * 0.73, s.height * 0.50),
              width: 58,
              height: 72,
            ),
          ],
        ),
      ),
      CarLevelData(
        levelNumber: 7,
        mode: CarGameMode.parkingPuzzle,
        chapterTitle: 'Checkpoint Gates',
        title: 'Level 7: Toll Pass Zone',
        description: 'Every car must pass through the central TOLL zone between the trees before parking!',
        hint: 'Guide all 4 cars through the yellow TOLL pad while dodging flanking trees.',
        allowRouteCrossing: true,
        targetCarsCount: 4,
        buildLayout: (s) => _puzzleLot(
          s,
          slots: [
            (id: 'P1', color: CarColorType.red, fx: 0.20, fy: 0.22),
            (id: 'P2', color: CarColorType.blue, fx: 0.40, fy: 0.22),
            (id: 'P3', color: CarColorType.black, fx: 0.60, fy: 0.22),
            (id: 'P4', color: CarColorType.yellow, fx: 0.80, fy: 0.22),
          ],
          cars: [
            (id: 'C1', color: CarColorType.yellow, fx: 0.20, fy: 0.78, h: -pi / 2, spd: 94.0),
            (id: 'C2', color: CarColorType.red, fx: 0.40, fy: 0.78, h: -pi / 2, spd: 102.0),
            (id: 'C3', color: CarColorType.blue, fx: 0.60, fy: 0.78, h: -pi / 2, spd: 88.0),
            (id: 'C4', color: CarColorType.black, fx: 0.80, fy: 0.78, h: -pi / 2, spd: 96.0),
          ],
          barriers: [
            RoadBarrier(
              rect: Rect.fromCenter(
                center: Offset(s.width * 0.24, s.height * 0.50),
                width: 34,
                height: 34,
              ),
              kind: BarrierKind.tree,
            ),
            RoadBarrier(
              rect: Rect.fromCenter(
                center: Offset(s.width * 0.76, s.height * 0.50),
                width: 34,
                height: 34,
              ),
              kind: BarrierKind.tree,
            ),
          ],
          checkpoints: [
            RouteCheckpointZone(
              id: 'CP-TOLL',
              rect: Rect.fromCenter(
                center: Offset(s.width * 0.50, s.height * 0.50),
                width: 72,
                height: 42,
              ),
              label: 'TOLL',
            ),
          ],
        ),
      ),
      CarLevelData(
        levelNumber: 8,
        mode: CarGameMode.parkingPuzzle,
        chapterTitle: 'Timed Crossings',
        title: 'Level 8: Courtyard Trees',
        description: 'Opposing cars weave tightly around park trees across the central plaza!',
        hint: 'Curve cleanly around top and bottom courtyard trees with staggered timing.',
        allowRouteCrossing: true,
        targetCarsCount: 4,
        buildLayout: (s) => _puzzleLot(
          s,
          slots: [
            (id: 'P1', color: CarColorType.red, fx: 0.78, fy: 0.23),
            (id: 'P2', color: CarColorType.blue, fx: 0.22, fy: 0.75),
            (id: 'P3', color: CarColorType.black, fx: 0.22, fy: 0.23),
            (id: 'P4', color: CarColorType.green, fx: 0.78, fy: 0.75),
          ],
          cars: [
            (id: 'C1', color: CarColorType.red, fx: 0.22, fy: 0.56, h: 0.0, spd: 92.0),
            (id: 'C2', color: CarColorType.blue, fx: 0.78, fy: 0.43, h: pi, spd: 92.0),
            (id: 'C3', color: CarColorType.black, fx: 0.78, fy: 0.56, h: pi, spd: 84.0),
            (id: 'C4', color: CarColorType.green, fx: 0.22, fy: 0.43, h: 0.0, spd: 100.0),
          ],
          barriers: [
            RoadBarrier(
              rect: Rect.fromCenter(
                center: Offset(s.width * 0.50, s.height * 0.34),
                width: 34,
                height: 34,
              ),
              kind: BarrierKind.tree,
            ),
            RoadBarrier(
              rect: Rect.fromCenter(
                center: Offset(s.width * 0.50, s.height * 0.65),
                width: 34,
                height: 34,
              ),
              kind: BarrierKind.tree,
            ),
          ],
        ),
      ),
      CarLevelData(
        levelNumber: 9,
        mode: CarGameMode.parkingPuzzle,
        chapterTitle: 'River Bridges',
        title: 'Level 9: Single Bridge Choke',
        description: 'All four cars share ONE narrow river bridge surrounded by shoreline trees!',
        hint: 'Draw longer outer loops on south banks so cars cross the single bridge one at a time.',
        allowRouteCrossing: true,
        targetCarsCount: 4,
        buildLayout: (s) => _puzzleLot(
          s,
          slots: [
            (id: 'P1', color: CarColorType.red, fx: 0.21, fy: 0.22),
            (id: 'P2', color: CarColorType.blue, fx: 0.40, fy: 0.22),
            (id: 'P3', color: CarColorType.black, fx: 0.60, fy: 0.22),
            (id: 'P4', color: CarColorType.yellow, fx: 0.79, fy: 0.22),
          ],
          cars: [
            (id: 'C1', color: CarColorType.black, fx: 0.21, fy: 0.78, h: -pi / 2, spd: 96.0),
            (id: 'C2', color: CarColorType.yellow, fx: 0.40, fy: 0.78, h: -pi / 2, spd: 90.0),
            (id: 'C3', color: CarColorType.red, fx: 0.60, fy: 0.78, h: -pi / 2, spd: 98.0),
            (id: 'C4', color: CarColorType.blue, fx: 0.79, fy: 0.78, h: -pi / 2, spd: 84.0),
          ],
          barriers: [
            RoadBarrier(
              rect: Rect.fromCenter(
                center: Offset(s.width * 0.50, s.height * 0.50),
                width: s.width - 32,
                height: 48,
              ),
              kind: BarrierKind.river,
            ),
            RoadBarrier(
              rect: Rect.fromCenter(
                center: Offset(s.width * 0.24, s.height * 0.35),
                width: 34,
                height: 34,
              ),
              kind: BarrierKind.tree,
            ),
            RoadBarrier(
              rect: Rect.fromCenter(
                center: Offset(s.width * 0.76, s.height * 0.65),
                width: 34,
                height: 34,
              ),
              kind: BarrierKind.tree,
            ),
          ],
          bridges: [
            Rect.fromCenter(
              center: Offset(s.width * 0.50, s.height * 0.50),
              width: 64,
              height: 72,
            ),
          ],
        ),
      ),
      CarLevelData(
        levelNumber: 10,
        mode: CarGameMode.parkingPuzzle,
        chapterTitle: 'Checkpoint Gates',
        title: 'Level 10: Dual Color Gates',
        description: 'Red must pass through RED GATE and Blue through BLUE GATE around forest obstacles!',
        hint: 'Visit each matching color checkpoint before parking; thread carefully past trees.',
        allowRouteCrossing: true,
        targetCarsCount: 4,
        buildLayout: (s) => _puzzleLot(
          s,
          slots: [
            (id: 'P1', color: CarColorType.red, fx: 0.78, fy: 0.22),
            (id: 'P2', color: CarColorType.blue, fx: 0.59, fy: 0.22),
            (id: 'P3', color: CarColorType.black, fx: 0.41, fy: 0.22),
            (id: 'P4', color: CarColorType.green, fx: 0.22, fy: 0.22),
          ],
          cars: [
            (id: 'C1', color: CarColorType.red, fx: 0.22, fy: 0.78, h: -pi / 2, spd: 95.0),
            (id: 'C2', color: CarColorType.blue, fx: 0.41, fy: 0.78, h: -pi / 2, spd: 104.0),
            (id: 'C3', color: CarColorType.black, fx: 0.59, fy: 0.78, h: -pi / 2, spd: 88.0),
            (id: 'C4', color: CarColorType.green, fx: 0.78, fy: 0.78, h: -pi / 2, spd: 95.0),
          ],
          barriers: [
            RoadBarrier(
              rect: Rect.fromCenter(
                center: Offset(s.width * 0.50, s.height * 0.50),
                width: 34,
                height: 34,
              ),
              kind: BarrierKind.tree,
            ),
            RoadBarrier(
              rect: Rect.fromCenter(
                center: Offset(s.width * 0.20, s.height * 0.36),
                width: 32,
                height: 32,
              ),
              kind: BarrierKind.tree,
            ),
            RoadBarrier(
              rect: Rect.fromCenter(
                center: Offset(s.width * 0.80, s.height * 0.64),
                width: 32,
                height: 32,
              ),
              kind: BarrierKind.tree,
            ),
          ],
          checkpoints: [
            RouteCheckpointZone(
              id: 'CP-RED',
              rect: Rect.fromCenter(
                center: Offset(s.width * 0.25, s.height * 0.51),
                width: 58,
                height: 38,
              ),
              label: 'RED GATE',
              requiredColor: CarColorType.red,
            ),
            RouteCheckpointZone(
              id: 'CP-BLUE',
              rect: Rect.fromCenter(
                center: Offset(s.width * 0.75, s.height * 0.49),
                width: 58,
                height: 38,
              ),
              label: 'BLUE GATE',
              requiredColor: CarColorType.blue,
            ),
          ],
        ),
      ),
      CarLevelData(
        levelNumber: 11,
        mode: CarGameMode.parkingPuzzle,
        chapterTitle: 'Master Obstacles',
        title: 'Level 11: Offset Bridge & Wash',
        description: 'Cross the west bridge over the river, pass the WASH gate, and avoid trees!',
        hint: 'All cars funnel over the left bridge then loop cleanly through the right WASH zone.',
        allowRouteCrossing: true,
        targetCarsCount: 4,
        buildLayout: (s) => _puzzleLot(
          s,
          slots: [
            (id: 'P1', color: CarColorType.red, fx: 0.22, fy: 0.21),
            (id: 'P2', color: CarColorType.blue, fx: 0.41, fy: 0.21),
            (id: 'P3', color: CarColorType.black, fx: 0.59, fy: 0.21),
            (id: 'P4', color: CarColorType.yellow, fx: 0.78, fy: 0.21),
          ],
          cars: [
            (id: 'C1', color: CarColorType.yellow, fx: 0.22, fy: 0.79, h: -pi / 2, spd: 96.0),
            (id: 'C2', color: CarColorType.black, fx: 0.41, fy: 0.79, h: -pi / 2, spd: 86.0),
            (id: 'C3', color: CarColorType.blue, fx: 0.59, fy: 0.79, h: -pi / 2, spd: 100.0),
            (id: 'C4', color: CarColorType.red, fx: 0.78, fy: 0.79, h: -pi / 2, spd: 92.0),
          ],
          barriers: [
            RoadBarrier(
              rect: Rect.fromCenter(
                center: Offset(s.width * 0.50, s.height * 0.54),
                width: s.width - 32,
                height: 46,
              ),
              kind: BarrierKind.river,
            ),
            RoadBarrier(
              rect: Rect.fromCenter(
                center: Offset(s.width * 0.76, s.height * 0.66),
                width: 34,
                height: 34,
              ),
              kind: BarrierKind.tree,
            ),
            RoadBarrier(
              rect: Rect.fromCenter(
                center: Offset(s.width * 0.26, s.height * 0.36),
                width: 32,
                height: 32,
              ),
              kind: BarrierKind.tree,
            ),
          ],
          bridges: [
            Rect.fromCenter(
              center: Offset(s.width * 0.30, s.height * 0.54),
              width: 64,
              height: 70,
            ),
          ],
          checkpoints: [
            RouteCheckpointZone(
              id: 'CP-WASH',
              rect: Rect.fromCenter(
                center: Offset(s.width * 0.70, s.height * 0.36),
                width: 66,
                height: 38,
              ),
              label: 'WASH',
            ),
          ],
        ),
      ),
      CarLevelData(
        levelNumber: 12,
        mode: CarGameMode.parkingPuzzle,
        chapterTitle: 'Master Obstacles',
        title: 'Level 12: Grand VIP Finale',
        description: 'Twin river bridges, forest chicanes, and the mandatory VIP GATE before final bays!',
        hint: 'Cross either bridge, thread past trees into VIP GATE, and time your entry smoothly.',
        allowRouteCrossing: true,
        targetCarsCount: 4,
        buildLayout: (s) => _puzzleLot(
          s,
          slots: [
            (id: 'P1', color: CarColorType.red, fx: 0.78, fy: 0.20),
            (id: 'P2', color: CarColorType.blue, fx: 0.59, fy: 0.20),
            (id: 'P3', color: CarColorType.black, fx: 0.41, fy: 0.20),
            (id: 'P4', color: CarColorType.green, fx: 0.22, fy: 0.20),
          ],
          cars: [
            (id: 'C1', color: CarColorType.red, fx: 0.22, fy: 0.79, h: -pi / 2, spd: 95.0),
            (id: 'C2', color: CarColorType.blue, fx: 0.41, fy: 0.79, h: -pi / 2, spd: 104.0),
            (id: 'C3', color: CarColorType.black, fx: 0.59, fy: 0.79, h: -pi / 2, spd: 88.0),
            (id: 'C4', color: CarColorType.green, fx: 0.78, fy: 0.79, h: -pi / 2, spd: 98.0),
          ],
          barriers: [
            RoadBarrier(
              rect: Rect.fromCenter(
                center: Offset(s.width * 0.50, s.height * 0.55),
                width: s.width - 32,
                height: 46,
              ),
              kind: BarrierKind.river,
            ),
            RoadBarrier(
              rect: Rect.fromCenter(
                center: Offset(s.width * 0.50, s.height * 0.70),
                width: 32,
                height: 32,
              ),
              kind: BarrierKind.tree,
            ),
            RoadBarrier(
              rect: Rect.fromCenter(
                center: Offset(s.width * 0.28, s.height * 0.37),
                width: 30,
                height: 30,
              ),
              kind: BarrierKind.tree,
            ),
            RoadBarrier(
              rect: Rect.fromCenter(
                center: Offset(s.width * 0.72, s.height * 0.37),
                width: 30,
                height: 30,
              ),
              kind: BarrierKind.tree,
            ),
          ],
          bridges: [
            Rect.fromCenter(
              center: Offset(s.width * 0.25, s.height * 0.55),
              width: 58,
              height: 70,
            ),
            Rect.fromCenter(
              center: Offset(s.width * 0.75, s.height * 0.55),
              width: 58,
              height: 70,
            ),
          ],
          checkpoints: [
            RouteCheckpointZone(
              id: 'CP-VIP',
              rect: Rect.fromCenter(
                center: Offset(s.width * 0.50, s.height * 0.37),
                width: 66,
                height: 38,
              ),
              label: 'VIP GATE',
            ),
          ],
        ),
      ),
    ];
  }

  static CarMapLayout _puzzleLot(
    Size s, {
    required List<({String id, CarColorType color, double fx, double fy})> slots,
    required List<({String id, CarColorType color, double fx, double fy, double h, double spd})> cars,
    List<RoadBarrier> barriers = const [],
    List<Rect> bridges = const [],
    List<RouteCheckpointZone> checkpoints = const [],
  }) {
    final lotRect = Rect.fromLTWH(16, 108, s.width - 32, s.height - 208);
    final parkingSlots = slots.map((cfg) {
      final center = Offset(s.width * cfg.fx, s.height * cfg.fy);
      final rect = Rect.fromCenter(center: center, width: 42, height: 56);
      return ParkingSlotData(
        id: cfg.id,
        colorType: cfg.color,
        rect: rect,
        parkHeading: -pi / 2,
        entryPoint: Offset(center.dx, rect.bottom),
      );
    }).toList();

    final spawns = cars
        .map(
          (c) => PuzzleCarSpawn(
            id: c.id,
            colorType: c.color,
            position: Offset(s.width * c.fx, s.height * c.fy),
            heading: c.h,
            speed: c.spd,
          ),
        )
        .toList();

    return CarMapLayout(
      roads: [
        RoadRect(rect: lotRect),
        ...bridges.map((r) => RoadRect(rect: r, isBridge: true)),
      ],
      barriers: barriers,
      parkingSlots: parkingSlots,
      initialPuzzleCars: spawns,
      checkpoints: checkpoints,
    );
  }

  // ===========================================================================
  // PART 2: LIVE HIGHWAY CROSSING & 10s STOP-POINT RUSH LEVELS (1 - 10)
  // Matches User's Hand-Drawn Sketch!
  // ===========================================================================
  static List<CarLevelData> _buildHighwayLevels() {
    return [
      CarLevelData(
        levelNumber: 1,
        mode: CarGameMode.highwayRush,
        chapterTitle: 'Crossroads Intro',
        title: 'Highway 1: First Crossing',
        description:
            'Guide 10 cars from the stop bar into matching Red P1, Blue P2, and Black P3 bays!',
        hint: 'Match Red, Blue & Black cars to bays before 10s expires; parked cars clear out after 2.4s.',
        allowRouteCrossing: true,
        hasOngoingHighway: true,
        stopWaitSeconds: 10.0,
        targetCarsCount: 10,
        spawnIntervalSeconds: 3.8,
        carSpeed: 90.0,
        vacateParkedAfterSec: 2.4,
        includeCrossExitCars: false,
        buildLayout: _buildSketchTwoLaneHighwayLayout,
      ),
      CarLevelData(
        levelNumber: 2,
        mode: CarGameMode.highwayRush,
        chapterTitle: 'Horizontal Canal',
        title: 'Highway 2: Canal Bridge Cross',
        description:
            'New East-West highway! Guide 14 cars across the canal bridge into P1/P2/P3 or Green arrow cars to Top EXIT.',
        hint: 'Green arrow cars -> Green EXIT. Red/Blue/Black -> matching bays!',
        allowRouteCrossing: true,
        hasOngoingHighway: true,
        stopWaitSeconds: 10.0,
        targetCarsCount: 14,
        spawnIntervalSeconds: 3.6,
        carSpeed: 93.0,
        vacateParkedAfterSec: 2.5,
        includeCrossExitCars: true,
        buildLayout: _buildHorizontalHighwayBridgeLayout,
      ),
      CarLevelData(
        levelNumber: 3,
        mode: CarGameMode.highwayRush,
        chapterTitle: 'S-Curve Express',
        title: 'Highway 3: Winding S-Curve',
        description:
            'Unique sweeping S-bend! Guide 18 cars around curved lanes into curve-pocket bays or Right EXIT.',
        hint: 'Anticipate curved lane gaps before steering into elbow bays!',
        allowRouteCrossing: true,
        hasOngoingHighway: true,
        stopWaitSeconds: 10.0,
        targetCarsCount: 18,
        spawnIntervalSeconds: 3.4,
        carSpeed: 96.0,
        vacateParkedAfterSec: 2.5,
        includeCrossExitCars: true,
        buildLayout: _buildCurvedHighwayLayout,
      ),
      CarLevelData(
        levelNumber: 4,
        mode: CarGameMode.highwayRush,
        chapterTitle: 'Diagonal Expressway',
        title: 'Highway 4: Diagonal Crossway',
        description:
            'Angled NW-to-SE expressway with 4 diagonal corner bays! Guide 22 cars cleanly across the diagonal.',
        hint: 'Yellow P4 joins diagonal quadrants—Green arrow cars cross straight to Right EXIT!',
        allowRouteCrossing: true,
        hasOngoingHighway: true,
        stopWaitSeconds: 10.0,
        targetCarsCount: 22,
        spawnIntervalSeconds: 3.2,
        carSpeed: 98.0,
        vacateParkedAfterSec: 2.5,
        includeCrossExitCars: true,
        buildLayout: _buildDiagonalHighwayLayout,
      ),
      CarLevelData(
        levelNumber: 5,
        mode: CarGameMode.highwayRush,
        chapterTitle: 'River Gorge',
        title: 'Highway 5: River Bridge Gorge',
        description:
            'N/S highway spans a scenic river bridge! Cross the bridge safely to guide 26 cars home.',
        hint: 'Time the river bridge traffic to reach upper Red P1 & Yellow P4 bays!',
        allowRouteCrossing: true,
        hasOngoingHighway: true,
        stopWaitSeconds: 10.0,
        targetCarsCount: 26,
        spawnIntervalSeconds: 3.1,
        carSpeed: 100.0,
        vacateParkedAfterSec: 2.5,
        includeCrossExitCars: true,
        buildLayout: (s) => _buildRiverGorgeHighwayLayout(s, laneSpeedScale: 1.05),
      ),
      CarLevelData(
        levelNumber: 6,
        mode: CarGameMode.highwayRush,
        chapterTitle: 'Reverse Flow',
        title: 'Highway 6: Reverse C-Curve',
        description:
            'Traffic arcs left and cars enter from the RIGHT edge heading West! Guide 30 cars across.',
        hint: 'Watch the Right-side entry countdown and route left to EXIT or into outer curve bays!',
        allowRouteCrossing: true,
        hasOngoingHighway: true,
        stopWaitSeconds: 10.0,
        targetCarsCount: 30,
        spawnIntervalSeconds: 2.9,
        carSpeed: 102.0,
        vacateParkedAfterSec: 2.4,
        includeCrossExitCars: true,
        buildLayout: (s) => _buildInvertedCBendRightEntryLayout(s, laneSpeedScale: 1.1),
      ),
      CarLevelData(
        levelNumber: 7,
        mode: CarGameMode.highwayRush,
        chapterTitle: 'Dual Bridges',
        title: 'Highway 7: Dual Canal Express',
        description:
            'Horizontal East-West expressway with BOTH top & bottom entries and 4 corner bays—handle 34 cars!',
        hint: 'Manage opposing north & south countdowns across fast East/West traffic!',
        allowRouteCrossing: true,
        hasOngoingHighway: true,
        stopWaitSeconds: 10.0,
        targetCarsCount: 34,
        spawnIntervalSeconds: 2.8,
        carSpeed: 104.0,
        vacateParkedAfterSec: 2.4,
        includeCrossExitCars: true,
        buildLayout: (s) =>
            _buildHorizontalHighwayBridgeLayout(s, dualEntries: true, laneSpeedScale: 1.15),
      ),
      CarLevelData(
        levelNumber: 8,
        mode: CarGameMode.highwayRush,
        chapterTitle: 'Express Master',
        title: 'Highway 8: 4-Lane Overpass Peak',
        description:
            'Peak 4-lane expressway with dual cross-entries & 4 stacked bays—guide 38 cars without a scratch!',
        hint: 'Prioritize tightest 10s timers across all 4 parallel highway lanes!',
        allowRouteCrossing: true,
        hasOngoingHighway: true,
        stopWaitSeconds: 10.0,
        targetCarsCount: 38,
        spawnIntervalSeconds: 2.7,
        carSpeed: 106.0,
        vacateParkedAfterSec: 2.4,
        includeCrossExitCars: true,
        buildLayout: (s) => _buildDualEntryFourLaneLayout(s, laneSpeedScale: 1.3),
      ),
    ];
  }

  /// Hand-drawn sketch layout:
  /// - Center 2-lane ongoing highway
  /// - Left Entry Point + Stop Bar -> Opposite Right Exit
  /// - Top-Right Red P1, Mid-Right Blue P2, Bottom-Left Black P3
  static CarMapLayout _buildSketchTwoLaneHighwayLayout(
    Size s, {
    double laneSpeedScale = 1.0,
  }) {
    final cx = s.width * 0.50;
    final cy = s.height * 0.50;
    const hwHalf = 50.0;
    const roadHalf = 28.0;

    final verticalHighway = Rect.fromLTRB(cx - hwHalf, 0, cx + hwHalf, s.height);
    final leftEntryRoad = Rect.fromLTRB(0, cy - roadHalf, cx - hwHalf + 2, cy + roadHalf);
    final rightExitRoad = Rect.fromLTRB(cx + hwHalf - 2, cy - roadHalf, s.width, cy + roadHalf);

    // Three colored parking slots matching the user's sketch:
    // Top-Right P1 (Red), Mid-Right P2 (Blue), Bottom-Left P3 (Black)
    const bayW = 74.0;
    const bayH = 52.0;
    final p1Rect = Rect.fromLTWH(cx + hwHalf, cy - 134, bayW, bayH);
    final p2Rect = Rect.fromLTWH(cx + hwHalf, cy + 56, bayW, bayH);
    final p3Rect = Rect.fromLTWH(cx - hwHalf - bayW, cy + 126, bayW, bayH);

    final exitRect = Rect.fromLTRB(cx + hwHalf + 34, cy - roadHalf, s.width, cy + roadHalf);

    final stopX = cx - hwHalf - 16.0;
    return CarMapLayout(
      roads: [
        RoadRect(rect: verticalHighway, isHighway: true, laneDividerX: cx),
        RoadRect(rect: leftEntryRoad),
        RoadRect(rect: rightExitRoad),
      ],
      parkingSlots: [
        ParkingSlotData(
          id: 'P1',
          colorType: CarColorType.red,
          rect: p1Rect,
          parkHeading: 0.0,
          entryPoint: Offset(p1Rect.left, p1Rect.center.dy),
        ),
        ParkingSlotData(
          id: 'P2',
          colorType: CarColorType.blue,
          rect: p2Rect,
          parkHeading: 0.0,
          entryPoint: Offset(p2Rect.left, p2Rect.center.dy),
        ),
        ParkingSlotData(
          id: 'P3',
          colorType: CarColorType.black,
          rect: p3Rect,
          parkHeading: pi,
          entryPoint: Offset(p3Rect.right, p3Rect.center.dy),
        ),
      ],
      exitZones: [
        RoadExitZone(
          id: 'EXIT-R',
          rect: exitRect,
          heading: 0.0,
          label: 'EXIT',
        ),
      ],
      entryPoints: [
        CarEntryPoint(
          id: 'ENTRY-L',
          spawnPos: Offset(-18, cy),
          stopLinePos: Offset(stopX, cy),
          autoLaunchTarget: Offset(s.width + 24, cy),
          heading: 0.0,
        ),
      ],
      highwayLanes: [
        // Left lane drives South (top to bottom)
        HighwayLaneSpec.straight(
          id: 'LANE-S',
          start: Offset(cx - 25.0, -36.0),
          end: Offset(cx - 25.0, s.height + 36.0),
          speed: 74.0 * laneSpeedScale,
          minGapSeconds: 2.3 / laneSpeedScale,
          maxGapSeconds: 3.8 / laneSpeedScale,
        ),
        // Right lane drives North (bottom to top)
        HighwayLaneSpec.straight(
          id: 'LANE-N',
          start: Offset(cx + 25.0, s.height + 36.0),
          end: Offset(cx + 25.0, -36.0),
          speed: 78.0 * laneSpeedScale,
          minGapSeconds: 2.2 / laneSpeedScale,
          maxGapSeconds: 3.6 / laneSpeedScale,
        ),
      ],
    );
  }

  /// Highway Design 2: Smooth S-Curve 2-Lane Express Highway with Curve-Pocket Bays
  static CarMapLayout _buildCurvedHighwayLayout(
    Size s, {
    double laneSpeedScale = 1.0,
  }) {
    final cx = s.width * 0.50;
    final cy = s.height * 0.50;
    const hwHalf = 46.0;
    const roadHalf = 28.0;

    final spine = <Offset>[];
    final laneSWaypoints = <Offset>[];
    final laneNForward = <Offset>[];
    const samples = 24;
    for (int i = 0; i <= samples; i++) {
      final t = i / samples;
      final y = -36.0 + (s.height + 72.0) * t;
      final x = cx + sin(t * 2 * pi) * 44.0;
      spine.add(Offset(x, y));
    }
    for (int i = 0; i < spine.length; i++) {
      final prev = i > 0 ? spine[i - 1] : spine[i];
      final next = i < spine.length - 1 ? spine[i + 1] : spine[i];
      final tang = next - prev;
      final len = tang.distance;
      final leftNormal = len > 0.01 ? Offset(-tang.dy / len, tang.dx / len) : const Offset(-1, 0);
      laneSWaypoints.add(spine[i] + leftNormal * 22.0);
      laneNForward.add(spine[i] - leftNormal * 22.0);
    }

    double sCurveX(double y) {
      final t = ((y + 36.0) / (s.height + 72.0)).clamp(0.0, 1.0);
      return cx + sin(t * 2 * pi) * 44.0;
    }

    final leftEntryRoad = Rect.fromLTRB(0, cy - roadHalf, cx, cy + roadHalf);
    final rightExitRoad = Rect.fromLTRB(cx, cy - roadHalf, s.width, cy + roadHalf);

    final p1 = Rect.fromLTWH(cx - 106, cy - 178, 70, 50);
    final p2 = Rect.fromLTWH(cx + 30, cy + 124, 70, 50);
    final p3 = Rect.fromLTWH(cx + 96, cy - 106, 68, 48);

    const minorHalf = 17.0;
    final p1Access = Rect.fromLTRB(
      p1.right - 6,
      p1.center.dy - minorHalf,
      sCurveX(p1.center.dy),
      p1.center.dy + minorHalf,
    );
    final p2Access = Rect.fromLTRB(
      sCurveX(p2.center.dy),
      p2.center.dy - minorHalf,
      p2.left + 6,
      p2.center.dy + minorHalf,
    );
    final p3Access = Rect.fromLTRB(
      sCurveX(p3.center.dy),
      p3.center.dy - minorHalf,
      p3.left + 6,
      p3.center.dy + minorHalf,
    );

    return CarMapLayout(
      roads: [
        RoadRect(
          rect: Rect.fromLTRB(cx - 100, 0, cx + 100, s.height),
          isHighway: true,
          curveSpine: spine,
          halfWidth: hwHalf,
        ),
        RoadRect(rect: leftEntryRoad),
        RoadRect(rect: rightExitRoad),
        RoadRect(rect: p1Access),
        RoadRect(rect: p2Access),
        RoadRect(rect: p3Access),
      ],
      parkingSlots: [
        ParkingSlotData(
          id: 'P1',
          colorType: CarColorType.red,
          rect: p1,
          parkHeading: 0.0,
          entryPoint: Offset(p1.right, p1.center.dy),
        ),
        ParkingSlotData(
          id: 'P2',
          colorType: CarColorType.blue,
          rect: p2,
          parkHeading: 0.0,
          entryPoint: Offset(p2.left, p2.center.dy),
        ),
        ParkingSlotData(
          id: 'P3',
          colorType: CarColorType.black,
          rect: p3,
          parkHeading: pi,
          entryPoint: Offset(p3.left, p3.center.dy),
        ),
      ],
      exitZones: [
        RoadExitZone(
          id: 'EXIT-R',
          rect: Rect.fromLTRB(cx + hwHalf + 26, cy - roadHalf, s.width, cy + roadHalf),
          heading: 0.0,
          label: 'EXIT',
        ),
      ],
      entryPoints: [
        CarEntryPoint(
          id: 'ENTRY-L',
          spawnPos: Offset(-18, cy),
          stopLinePos: Offset(cx - hwHalf - 16, cy),
          autoLaunchTarget: Offset(s.width + 24, cy),
          heading: 0.0,
        ),
      ],
      highwayLanes: [
        HighwayLaneSpec(
          id: 'LANE-CURVE-S',
          waypoints: laneSWaypoints,
          speed: 74.0 * laneSpeedScale,
          minGapSeconds: 2.3 / laneSpeedScale,
          maxGapSeconds: 3.8 / laneSpeedScale,
        ),
        HighwayLaneSpec(
          id: 'LANE-CURVE-N',
          waypoints: laneNForward.reversed.toList(),
          speed: 78.0 * laneSpeedScale,
          minGapSeconds: 2.2 / laneSpeedScale,
          maxGapSeconds: 3.6 / laneSpeedScale,
        ),
      ],
    );
  }

  /// Highway Design 3: Horizontal East-West Highway + Canal Bridge Crossing
  static CarMapLayout _buildHorizontalHighwayBridgeLayout(
    Size s, {
    bool dualEntries = false,
    double laneSpeedScale = 1.0,
  }) {
    final cx = s.width * 0.50;
    final hy = s.height * 0.44;
    final ry = s.height * 0.72;
    const hwHalf = 46.0;
    const roadHalf = 26.0;

    final horizontalHw = Rect.fromLTRB(0, hy - hwHalf, s.width, hy + hwHalf);
    final bottomEntryRoad = Rect.fromLTRB(cx - roadHalf, hy + hwHalf - 2, cx + roadHalf, s.height);
    final bridgeOverCanal = Rect.fromCenter(
      center: Offset(cx, ry),
      width: roadHalf * 2 + 4,
      height: 68,
    );

    final roads = <RoadRect>[
      RoadRect(rect: horizontalHw, isHighway: true, laneDividerY: hy),
      RoadRect(rect: bottomEntryRoad),
      RoadRect(rect: bridgeOverCanal, isBridge: true),
    ];

    final entries = <CarEntryPoint>[
      CarEntryPoint(
        id: 'ENTRY-B',
        spawnPos: Offset(cx, s.height + 18),
        stopLinePos: Offset(cx, hy + hwHalf + 16),
        autoLaunchTarget: Offset(cx, 80),
        heading: -pi / 2,
      ),
    ];

    final exits = <RoadExitZone>[];
    if (dualEntries) {
      final topEntryX = cx - 60;
      final topExitX = cx + 60;
      roads.add(Rect.fromLTRB(topEntryX - roadHalf, 0, topEntryX + roadHalf, hy).toRoad());
      roads.add(Rect.fromLTRB(topExitX - roadHalf, 0, topExitX + roadHalf, hy).toRoad());
      entries.add(
        CarEntryPoint(
          id: 'ENTRY-T',
          spawnPos: Offset(topEntryX, -18),
          stopLinePos: Offset(topEntryX, hy - hwHalf - 16),
          autoLaunchTarget: Offset(topEntryX, s.height + 24),
          heading: pi / 2,
        ),
      );
      exits.add(
        RoadExitZone(
          id: 'EXIT-T',
          rect: Rect.fromLTRB(topExitX - roadHalf, 104, topExitX + roadHalf, hy - hwHalf - 20),
          heading: -pi / 2,
          label: 'EXIT',
        ),
      );
    } else {
      roads.add(Rect.fromLTRB(cx - roadHalf, 0, cx + roadHalf, hy).toRoad());
      exits.add(
        RoadExitZone(
          id: 'EXIT-T',
          rect: Rect.fromLTRB(cx - roadHalf, 104, cx + roadHalf, hy - hwHalf - 20),
          heading: -pi / 2,
          label: 'EXIT',
        ),
      );
    }

    const bayW = 52.0;
    const bayH = 66.0;
    final p1 = Rect.fromLTWH(dualEntries ? cx - 144 : cx - 134, hy - hwHalf - bayH, bayW, bayH);
    final p2 = Rect.fromLTWH(dualEntries ? cx + 92 : cx + 80, hy - hwHalf - bayH, bayW, bayH);
    final p3 = Rect.fromLTWH(cx - 134, hy + hwHalf, bayW, bayH);
    final p4 = Rect.fromLTWH(cx + 80, hy + hwHalf, bayW, bayH);

    final slots = <ParkingSlotData>[
      ParkingSlotData(
        id: 'P1',
        colorType: CarColorType.red,
        rect: p1,
        parkHeading: -pi / 2,
        entryPoint: Offset(p1.center.dx, p1.bottom),
      ),
      ParkingSlotData(
        id: 'P2',
        colorType: CarColorType.blue,
        rect: p2,
        parkHeading: -pi / 2,
        entryPoint: Offset(p2.center.dx, p2.bottom),
      ),
      ParkingSlotData(
        id: 'P3',
        colorType: CarColorType.black,
        rect: p3,
        parkHeading: pi / 2,
        entryPoint: Offset(p3.center.dx, p3.top),
      ),
      if (dualEntries)
        ParkingSlotData(
          id: 'P4',
          colorType: CarColorType.yellow,
          rect: p4,
          parkHeading: pi / 2,
          entryPoint: Offset(p4.center.dx, p4.top),
        ),
    ];

    return CarMapLayout(
      roads: roads,
      barriers: [
        RoadBarrier(
          rect: Rect.fromCenter(center: Offset(cx, ry), width: s.width - 12, height: 42),
          kind: BarrierKind.river,
        ),
        RoadBarrier(
          rect: Rect.fromCenter(center: Offset(36, ry - 46), width: 32, height: 32),
          kind: BarrierKind.tree,
        ),
        RoadBarrier(
          rect: Rect.fromCenter(center: Offset(s.width - 36, ry + 48), width: 32, height: 32),
          kind: BarrierKind.tree,
        ),
      ],
      parkingSlots: slots,
      exitZones: exits,
      entryPoints: entries,
      highwayLanes: [
        HighwayLaneSpec.straight(
          id: 'LANE-E',
          start: Offset(-36.0, hy + 23.0),
          end: Offset(s.width + 36.0, hy + 23.0),
          speed: 74.0 * laneSpeedScale,
          minGapSeconds: 2.3 / laneSpeedScale,
          maxGapSeconds: 3.7 / laneSpeedScale,
        ),
        HighwayLaneSpec.straight(
          id: 'LANE-W',
          start: Offset(s.width + 36.0, hy - 23.0),
          end: Offset(-36.0, hy - 23.0),
          speed: 78.0 * laneSpeedScale,
          minGapSeconds: 2.2 / laneSpeedScale,
          maxGapSeconds: 3.6 / laneSpeedScale,
        ),
      ],
    );
  }

  /// Highway Design 4: Scenic North-South River Gorge Highway Bridge
  static CarMapLayout _buildRiverGorgeHighwayLayout(
    Size s, {
    double laneSpeedScale = 1.0,
  }) {
    final cx = s.width * 0.50;
    final ry = s.height * 0.36;
    final cy = s.height * 0.57;
    const hwHalf = 50.0;
    const roadHalf = 28.0;

    final verticalHighway = Rect.fromLTRB(cx - hwHalf, 0, cx + hwHalf, s.height);
    final highwayBridge = Rect.fromCenter(center: Offset(cx, ry), width: hwHalf * 2 + 4, height: 68);
    final leftEntryRoad = Rect.fromLTRB(0, cy - roadHalf, cx - hwHalf + 2, cy + roadHalf);
    final rightExitRoad = Rect.fromLTRB(cx + hwHalf - 2, cy - roadHalf, s.width, cy + roadHalf);

    const bayW = 70.0;
    const bayH = 48.0;
    final p1 = Rect.fromLTWH(cx + hwHalf, ry - 94, bayW, bayH);
    final p2 = Rect.fromLTWH(cx + hwHalf, cy + 56, bayW, bayH);
    final p3 = Rect.fromLTWH(cx - hwHalf - bayW, cy + 88, bayW, bayH);
    final p4 = Rect.fromLTWH(cx - hwHalf - bayW, ry - 94, bayW, bayH);

    return CarMapLayout(
      roads: [
        RoadRect(rect: verticalHighway, isHighway: true, laneDividerX: cx),
        RoadRect(
          rect: highwayBridge,
          isBridge: true,
          isHighway: true,
          bridgeVertical: true,
          laneDividerX: cx,
        ),
        RoadRect(rect: leftEntryRoad),
        RoadRect(rect: rightExitRoad),
      ],
      barriers: [
        RoadBarrier(
          rect: Rect.fromCenter(center: Offset(cx, ry), width: s.width - 12, height: 42),
          kind: BarrierKind.river,
        ),
        RoadBarrier(
          rect: Rect.fromCenter(center: Offset(44, ry + 48), width: 32, height: 32),
          kind: BarrierKind.tree,
        ),
        RoadBarrier(
          rect: Rect.fromCenter(center: Offset(s.width - 44, ry + 48), width: 32, height: 32),
          kind: BarrierKind.tree,
        ),
      ],
      parkingSlots: [
        ParkingSlotData(
          id: 'P1',
          colorType: CarColorType.red,
          rect: p1,
          parkHeading: 0.0,
          entryPoint: Offset(p1.left, p1.center.dy),
        ),
        ParkingSlotData(
          id: 'P2',
          colorType: CarColorType.blue,
          rect: p2,
          parkHeading: 0.0,
          entryPoint: Offset(p2.left, p2.center.dy),
        ),
        ParkingSlotData(
          id: 'P3',
          colorType: CarColorType.black,
          rect: p3,
          parkHeading: pi,
          entryPoint: Offset(p3.right, p3.center.dy),
        ),
        ParkingSlotData(
          id: 'P4',
          colorType: CarColorType.yellow,
          rect: p4,
          parkHeading: pi,
          entryPoint: Offset(p4.right, p4.center.dy),
        ),
      ],
      exitZones: [
        RoadExitZone(
          id: 'EXIT-R',
          rect: Rect.fromLTRB(cx + hwHalf + 34, cy - roadHalf, s.width, cy + roadHalf),
          heading: 0.0,
          label: 'EXIT',
        ),
      ],
      entryPoints: [
        CarEntryPoint(
          id: 'ENTRY-L',
          spawnPos: Offset(-18, cy),
          stopLinePos: Offset(cx - hwHalf - 16, cy),
          autoLaunchTarget: Offset(s.width + 24, cy),
          heading: 0.0,
        ),
      ],
      highwayLanes: [
        HighwayLaneSpec.straight(
          id: 'LANE-GORGE-S',
          start: Offset(cx - 25.0, -36.0),
          end: Offset(cx - 25.0, s.height + 36.0),
          speed: 74.0 * laneSpeedScale,
          minGapSeconds: 2.3 / laneSpeedScale,
          maxGapSeconds: 3.8 / laneSpeedScale,
        ),
        HighwayLaneSpec.straight(
          id: 'LANE-GORGE-N',
          start: Offset(cx + 25.0, s.height + 36.0),
          end: Offset(cx + 25.0, -36.0),
          speed: 78.0 * laneSpeedScale,
          minGapSeconds: 2.2 / laneSpeedScale,
          maxGapSeconds: 3.6 / laneSpeedScale,
        ),
      ],
    );
  }

  /// Highway Design 6 (L4): Diagonal NW-to-SE Expressway + 4 Diagonal Corner Bays
  static CarMapLayout _buildDiagonalHighwayLayout(
    Size s, {
    double laneSpeedScale = 1.0,
  }) {
    final cx = s.width * 0.50;
    final cy = s.height * 0.50;
    const hwHalf = 44.0;
    const roadHalf = 28.0;

    final spine = <Offset>[];
    final laneSE = <Offset>[];
    final laneNWForward = <Offset>[];
    const samples = 20;
    for (int i = 0; i <= samples; i++) {
      final t = i / samples;
      final y = -36.0 + (s.height + 72.0) * t;
      final x = (cx - 125.0) + 250.0 * t;
      spine.add(Offset(x, y));
    }
    for (int i = 0; i < spine.length; i++) {
      final prev = i > 0 ? spine[i - 1] : spine[i];
      final next = i < spine.length - 1 ? spine[i + 1] : spine[i];
      final tang = next - prev;
      final len = tang.distance;
      final leftNormal = len > 0.01 ? Offset(-tang.dy / len, tang.dx / len) : const Offset(-1, 0);
      laneSE.add(spine[i] + leftNormal * 21.0);
      laneNWForward.add(spine[i] - leftNormal * 21.0);
    }

    double diagX(double y) {
      final t = ((y + 36.0) / (s.height + 72.0)).clamp(0.0, 1.0);
      return (cx - 125.0) + 250.0 * t;
    }

    final leftEntryRoad = Rect.fromLTRB(0, cy - roadHalf, cx, cy + roadHalf);
    final rightExitRoad = Rect.fromLTRB(cx, cy - roadHalf, s.width, cy + roadHalf);

    final p1 = Rect.fromLTWH(cx + 56, cy - 186, 68, 46);
    final p2 = Rect.fromLTWH(cx - 148, cy + 56, 68, 46);
    final p3 = Rect.fromLTWH(cx - 124, cy + 136, 68, 46);
    final p4 = Rect.fromLTWH(cx + 78, cy - 106, 68, 46);

    const minorHalf = 17.0;
    final p1Access = Rect.fromLTRB(
      diagX(p1.center.dy),
      p1.center.dy - minorHalf,
      p1.left + 6,
      p1.center.dy + minorHalf,
    );
    final p4Access = Rect.fromLTRB(
      diagX(p4.center.dy),
      p4.center.dy - minorHalf,
      p4.left + 6,
      p4.center.dy + minorHalf,
    );
    final p2Access = Rect.fromLTRB(
      p2.right - 6,
      p2.center.dy - minorHalf,
      diagX(p2.center.dy),
      p2.center.dy + minorHalf,
    );
    final p3Access = Rect.fromLTRB(
      p3.right - 6,
      p3.center.dy - minorHalf,
      diagX(p3.center.dy),
      p3.center.dy + minorHalf,
    );

    return CarMapLayout(
      roads: [
        RoadRect(rect: leftEntryRoad),
        RoadRect(rect: rightExitRoad),
        RoadRect(rect: p1Access),
        RoadRect(rect: p2Access),
        RoadRect(rect: p3Access),
        RoadRect(rect: p4Access),
        RoadRect(
          rect: Rect.fromLTRB(0, 0, s.width, s.height),
          isHighway: true,
          curveSpine: spine,
          halfWidth: hwHalf,
        ),
      ],
      barriers: [
        RoadBarrier(
          rect: Rect.fromCenter(center: Offset(38, cy - 92), width: 30, height: 30),
          kind: BarrierKind.tree,
        ),
        RoadBarrier(
          rect: Rect.fromCenter(center: Offset(s.width - 38, cy + 110), width: 30, height: 30),
          kind: BarrierKind.tree,
        ),
      ],
      parkingSlots: [
        ParkingSlotData(
          id: 'P1',
          colorType: CarColorType.red,
          rect: p1,
          parkHeading: 0.0,
          entryPoint: Offset(p1.left, p1.center.dy),
        ),
        ParkingSlotData(
          id: 'P2',
          colorType: CarColorType.blue,
          rect: p2,
          parkHeading: pi,
          entryPoint: Offset(p2.right, p2.center.dy),
        ),
        ParkingSlotData(
          id: 'P3',
          colorType: CarColorType.black,
          rect: p3,
          parkHeading: pi,
          entryPoint: Offset(p3.right, p3.center.dy),
        ),
        ParkingSlotData(
          id: 'P4',
          colorType: CarColorType.yellow,
          rect: p4,
          parkHeading: 0.0,
          entryPoint: Offset(p4.left, p4.center.dy),
        ),
      ],
      exitZones: [
        RoadExitZone(
          id: 'EXIT-R',
          rect: Rect.fromLTRB(cx + 68, cy - roadHalf, s.width, cy + roadHalf),
          heading: 0.0,
          label: 'EXIT',
        ),
      ],
      entryPoints: [
        CarEntryPoint(
          id: 'ENTRY-L',
          spawnPos: Offset(-18, cy),
          stopLinePos: Offset(cx - 66, cy),
          autoLaunchTarget: Offset(s.width + 24, cy),
          heading: 0.0,
        ),
      ],
      highwayLanes: [
        HighwayLaneSpec(
          id: 'LANE-DIAG-SE',
          waypoints: laneSE,
          speed: 75.0 * laneSpeedScale,
          minGapSeconds: 2.3 / laneSpeedScale,
          maxGapSeconds: 3.7 / laneSpeedScale,
        ),
        HighwayLaneSpec(
          id: 'LANE-DIAG-NW',
          waypoints: laneNWForward.reversed.toList(),
          speed: 79.0 * laneSpeedScale,
          minGapSeconds: 2.2 / laneSpeedScale,
          maxGapSeconds: 3.6 / laneSpeedScale,
        ),
      ],
    );
  }

  /// Highway Design 7 (L6): Reverse Left-Bowing C-Bend with Right-Side Entry heading West
  static CarMapLayout _buildInvertedCBendRightEntryLayout(
    Size s, {
    double laneSpeedScale = 1.0,
  }) {
    final cx = s.width * 0.50;
    final cy = s.height * 0.50;
    const hwHalf = 46.0;
    const roadHalf = 28.0;

    final spine = <Offset>[];
    final laneS = <Offset>[];
    final laneNForward = <Offset>[];
    const samples = 24;
    for (int i = 0; i <= samples; i++) {
      final t = i / samples;
      final y = -36.0 + (s.height + 72.0) * t;
      final x = cx + 72.0 - sin(t * pi) * 110.0;
      spine.add(Offset(x, y));
    }
    for (int i = 0; i < spine.length; i++) {
      final prev = i > 0 ? spine[i - 1] : spine[i];
      final next = i < spine.length - 1 ? spine[i + 1] : spine[i];
      final tang = next - prev;
      final len = tang.distance;
      final leftNormal = len > 0.01 ? Offset(-tang.dy / len, tang.dx / len) : const Offset(-1, 0);
      laneS.add(spine[i] + leftNormal * 22.0);
      laneNForward.add(spine[i] - leftNormal * 22.0);
    }

    double cSpineX(double y) {
      final t = ((y + 36.0) / (s.height + 72.0)).clamp(0.0, 1.0);
      return cx + 72.0 - sin(t * pi) * 110.0;
    }

    final rightEntryRoad = Rect.fromLTRB(cx - 24, cy - roadHalf, s.width, cy + roadHalf);
    final leftExitRoad = Rect.fromLTRB(0, cy - roadHalf, cx - 24, cy + roadHalf);

    final p1 = Rect.fromLTWH(16, cy - 172, 68, 48);
    final p2 = Rect.fromLTWH(16, cy + 122, 68, 48);
    final p3 = Rect.fromLTWH(cx + 88, cy - 122, 68, 48);
    final p4 = Rect.fromLTWH(cx + 88, cy + 72, 68, 48);

    const minorHalf = 17.0;
    final p1Access = Rect.fromLTRB(
      p1.right - 6,
      p1.center.dy - minorHalf,
      cSpineX(p1.center.dy),
      p1.center.dy + minorHalf,
    );
    final p2Access = Rect.fromLTRB(
      p2.right - 6,
      p2.center.dy - minorHalf,
      cSpineX(p2.center.dy),
      p2.center.dy + minorHalf,
    );
    final p3Access = Rect.fromLTRB(
      cSpineX(p3.center.dy),
      p3.center.dy - minorHalf,
      p3.left + 6,
      p3.center.dy + minorHalf,
    );
    final p4Access = Rect.fromLTRB(
      cSpineX(p4.center.dy),
      p4.center.dy - minorHalf,
      p4.left + 6,
      p4.center.dy + minorHalf,
    );

    return CarMapLayout(
      roads: [
        RoadRect(rect: rightEntryRoad),
        RoadRect(rect: leftExitRoad),
        RoadRect(rect: p1Access),
        RoadRect(rect: p2Access),
        RoadRect(rect: p3Access),
        RoadRect(rect: p4Access),
        RoadRect(
          rect: Rect.fromLTRB(0, 0, s.width, s.height),
          isHighway: true,
          curveSpine: spine,
          halfWidth: hwHalf,
        ),
      ],
      parkingSlots: [
        ParkingSlotData(
          id: 'P1',
          colorType: CarColorType.red,
          rect: p1,
          parkHeading: pi,
          entryPoint: Offset(p1.right, p1.center.dy),
        ),
        ParkingSlotData(
          id: 'P2',
          colorType: CarColorType.blue,
          rect: p2,
          parkHeading: pi,
          entryPoint: Offset(p2.right, p2.center.dy),
        ),
        ParkingSlotData(
          id: 'P3',
          colorType: CarColorType.black,
          rect: p3,
          parkHeading: 0.0,
          entryPoint: Offset(p3.left, p3.center.dy),
        ),
        ParkingSlotData(
          id: 'P4',
          colorType: CarColorType.yellow,
          rect: p4,
          parkHeading: 0.0,
          entryPoint: Offset(p4.left, p4.center.dy),
        ),
      ],
      exitZones: [
        RoadExitZone(
          id: 'EXIT-L',
          rect: Rect.fromLTRB(0, cy - roadHalf, cx - 102, cy + roadHalf),
          heading: pi,
          label: 'EXIT',
        ),
      ],
      entryPoints: [
        CarEntryPoint(
          id: 'ENTRY-R',
          spawnPos: Offset(s.width + 18, cy),
          stopLinePos: Offset(cx + 32, cy),
          autoLaunchTarget: Offset(-24, cy),
          heading: pi,
        ),
      ],
      highwayLanes: [
        HighwayLaneSpec(
          id: 'LANE-CBEND-S',
          waypoints: laneS,
          speed: 75.0 * laneSpeedScale,
          minGapSeconds: 2.3 / laneSpeedScale,
          maxGapSeconds: 3.7 / laneSpeedScale,
        ),
        HighwayLaneSpec(
          id: 'LANE-CBEND-N',
          waypoints: laneNForward.reversed.toList(),
          speed: 79.0 * laneSpeedScale,
          minGapSeconds: 2.2 / laneSpeedScale,
          maxGapSeconds: 3.6 / laneSpeedScale,
        ),
      ],
    );
  }

  /// Advanced 4-lane / dual-entry intersection layout (matches advanced mockup!)
  static CarMapLayout _buildDualEntryFourLaneLayout(
    Size s, {
    double laneSpeedScale = 1.0,
  }) {
    final cx = s.width * 0.50;
    final yTop = s.height * 0.44;
    final yBot = s.height * 0.67;
    const hwHalf = 68.0; // Fits 4 lanes comfortably on 360+ px portrait widths!
    const roadHalf = 26.0;

    final verticalHighway = Rect.fromLTRB(cx - hwHalf, 0, cx + hwHalf, s.height);
    final leftRoad = Rect.fromLTRB(0, yTop - roadHalf, cx - hwHalf + 2, yTop + roadHalf);
    final topRightExit = Rect.fromLTRB(cx + hwHalf - 2, yTop - roadHalf, s.width, yTop + roadHalf);
    final botRightEntry = Rect.fromLTRB(cx + hwHalf - 2, yBot - roadHalf, s.width, yBot + roadHalf);
    final botLeftExit = Rect.fromLTRB(0, yBot - roadHalf, cx - hwHalf + 2, yBot + roadHalf);

    const bayW = 68.0;
    const bayH = 44.0;
    final p1 = Rect.fromLTWH(cx - hwHalf - bayW, yTop - 134, bayW, bayH);
    final p2 = Rect.fromLTWH(cx - hwHalf - bayW, yTop - 84, bayW, bayH);
    final p3 = Rect.fromLTWH(cx + hwHalf, yTop - 122, bayW, bayH);
    final p4 = Rect.fromLTWH(cx + hwHalf, yTop - 72, bayW, bayH);

    return CarMapLayout(
      roads: [
        RoadRect(rect: verticalHighway, isHighway: true, laneDividerX: cx),
        RoadRect(rect: leftRoad),
        RoadRect(rect: topRightExit),
        RoadRect(rect: botRightEntry),
        RoadRect(rect: botLeftExit),
      ],
      parkingSlots: [
        ParkingSlotData(
          id: 'P1',
          colorType: CarColorType.red,
          rect: p1,
          parkHeading: pi,
          entryPoint: Offset(p1.right, p1.center.dy),
        ),
        ParkingSlotData(
          id: 'P2',
          colorType: CarColorType.yellow,
          rect: p2,
          parkHeading: pi,
          entryPoint: Offset(p2.right, p2.center.dy),
        ),
        ParkingSlotData(
          id: 'P3',
          colorType: CarColorType.blue,
          rect: p3,
          parkHeading: 0.0,
          entryPoint: Offset(p3.left, p3.center.dy),
        ),
        ParkingSlotData(
          id: 'P4',
          colorType: CarColorType.black,
          rect: p4,
          parkHeading: 0.0,
          entryPoint: Offset(p4.left, p4.center.dy),
        ),
      ],
      exitZones: [
        RoadExitZone(
          id: 'EXIT-TR',
          rect: Rect.fromLTRB(cx + hwHalf + 30, yTop - roadHalf, s.width, yTop + roadHalf),
          heading: 0.0,
          label: 'EXIT',
        ),
        RoadExitZone(
          id: 'EXIT-BL',
          rect: Rect.fromLTRB(0, yBot - roadHalf, cx - hwHalf - 30, yBot + roadHalf),
          heading: pi,
          label: 'EXIT',
        ),
      ],
      entryPoints: [
        CarEntryPoint(
          id: 'ENTRY-TL',
          spawnPos: Offset(-18, yTop),
          stopLinePos: Offset(cx - hwHalf - 16, yTop),
          autoLaunchTarget: Offset(s.width + 24, yTop),
          heading: 0.0,
        ),
        CarEntryPoint(
          id: 'ENTRY-BR',
          spawnPos: Offset(s.width + 18, yBot),
          stopLinePos: Offset(cx + hwHalf + 16, yBot),
          autoLaunchTarget: Offset(-24, yBot),
          heading: pi,
        ),
      ],
      highwayLanes: [
        HighwayLaneSpec.straight(
          id: 'L-OUTER-S',
          start: Offset(cx - 49.0, -36.0),
          end: Offset(cx - 49.0, s.height + 36.0),
          speed: 78.0 * laneSpeedScale,
          minGapSeconds: 2.3 / laneSpeedScale,
          maxGapSeconds: 3.7 / laneSpeedScale,
        ),
        HighwayLaneSpec.straight(
          id: 'L-INNER-S',
          start: Offset(cx - 17.0, -36.0),
          end: Offset(cx - 17.0, s.height + 36.0),
          speed: 88.0 * laneSpeedScale,
          minGapSeconds: 2.1 / laneSpeedScale,
          maxGapSeconds: 3.5 / laneSpeedScale,
        ),
        HighwayLaneSpec.straight(
          id: 'L-INNER-N',
          start: Offset(cx + 17.0, s.height + 36.0),
          end: Offset(cx + 17.0, -36.0),
          speed: 88.0 * laneSpeedScale,
          minGapSeconds: 2.1 / laneSpeedScale,
          maxGapSeconds: 3.5 / laneSpeedScale,
        ),
        HighwayLaneSpec.straight(
          id: 'L-OUTER-N',
          start: Offset(cx + 49.0, s.height + 36.0),
          end: Offset(cx + 49.0, -36.0),
          speed: 78.0 * laneSpeedScale,
          minGapSeconds: 2.3 / laneSpeedScale,
          maxGapSeconds: 3.7 / laneSpeedScale,
        ),
      ],
    );
  }
}

extension _RectRoadExt on Rect {
  RoadRect toRoad() => RoadRect(rect: this);
}
