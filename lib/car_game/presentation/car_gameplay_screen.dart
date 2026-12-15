import 'dart:async';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import '../../core/audio/atc_sound_manager.dart';
import '../../core/theme/atc_colors.dart';
import '../data/car_level_repository.dart';
import '../data/car_models.dart';
import '../game/car_traffic_game.dart';
import 'car_game_ui_kit.dart';

/// Fixed 90-degree flat top-down 2D Car Game viewport with Puzzle START button,
/// Highway 10s stop-point HUD, collision marker & Retry flow.
class CarGameplayScreen extends StatefulWidget {
  final CarLevelData levelData;

  const CarGameplayScreen({
    super.key,
    required this.levelData,
  });

  @override
  State<CarGameplayScreen> createState() => _CarGameplayScreenState();
}

class _CarGameplayScreenState extends State<CarGameplayScreen> with WidgetsBindingObserver {
  late CarTrafficGame _game;
  bool _isPaused = false;
  bool _allPuzzleRoutesReady = false;
  bool _puzzleStarted = false;
  int _handled = 0;
  int _target = 0;
  int _score = 0;
  double _speed = 1.0;

  String _bannerMessage = '';
  Timer? _bannerTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _target = widget.levelData.targetCarsCount;
    _initGame();
  }

  void _initGame() {
    _isPaused = false;
    _puzzleStarted = false;
    _allPuzzleRoutesReady = false;
    _handled = 0;
    _score = 0;
    _target = widget.levelData.targetCarsCount;

    _game = CarTrafficGame(
      levelData: widget.levelData,
      onStatsChanged: (handled, target, score) {
        if (!mounted) return;
        setState(() {
          _handled = handled;
          _target = target;
          _score = score;
        });
      },
      onStatusMessage: _showTransientMessage,
      onPuzzleReadinessChanged: (ready) {
        if (!mounted) return;
        setState(() {
          _allPuzzleRoutesReady = ready;
        });
      },
      onGameOver: (reason) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _showResultDialog(isVictory: false, reason: reason);
        });
      },
      onLevelCompleted: (stars, finalScore) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _showResultDialog(
              isVictory: true,
              stars: stars,
              reason: 'All vehicles guided safely without a scratch!',
            );
          }
        });
      },
    );
    _game.gameSpeed = _speed;
  }

  void _showTransientMessage(String msg) {
    if (!mounted) return;
    setState(() {
      _bannerMessage = msg;
    });
    _bannerTimer?.cancel();
    if (msg.trim().isNotEmpty) {
      _bannerTimer = Timer(const Duration(milliseconds: 3200), () {
        if (mounted) setState(() => _bannerMessage = '');
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      AtcSoundManager().stopAllAudio();
      if (!_game.isGameOver && !_isPaused) {
        _pauseGame();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _bannerTimer?.cancel();
    AtcSoundManager().stopAllAudio();
    super.dispose();
  }

  void _pauseGame() {
    if (_game.isGameOver) return;
    setState(() => _isPaused = true);
    _game.pauseGame();
    _showPauseDialog();
  }

  void _resumeGame() {
    setState(() => _isPaused = false);
    _game.resumeGame();
  }

  void _restartGame() {
    _bannerTimer?.cancel();
    setState(() {
      _initGame();
    });
  }

  void _toggleSpeed() {
    setState(() {
      _game.toggleGameSpeed();
      _speed = _game.gameSpeed;
    });
  }

  void _showPauseDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.65),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 22),
        child: _ArcadeGameDialogFrame(
          accentColor: ArcadePalette.skyLight,
          lipColor: const Color(0xFF061022),
          headerIcon: Icons.pause_rounded,
          title: 'GAME PAUSED',
          subtitle: widget.levelData.title,
          statText: widget.levelData.mode == CarGameMode.highwayEndless
              ? 'SCORE: $_score'
              : 'CARS GUIDED: $_handled / $_target',
          actions: [
            Expanded(
              child: ArcadeDepthButton(
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.pop(context);
                },
                faceColor: ArcadePalette.slateFace,
                lipColor: ArcadePalette.slateLip,
                depth: 4,
                padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
                child: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'EXIT',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ArcadeDepthButton(
                onTap: () {
                  Navigator.pop(ctx);
                  _restartGame();
                },
                faceColor: ArcadePalette.amberFace,
                lipColor: ArcadePalette.amberLip,
                depth: 4,
                padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
                child: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'RESTART',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ArcadeDepthButton(
                onTap: () {
                  Navigator.pop(ctx);
                  _resumeGame();
                },
                faceColor: ArcadePalette.emeraldFace,
                lipColor: ArcadePalette.emeraldLip,
                depth: 4,
                padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
                child: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'RESUME',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showResultDialog({
    required bool isVictory,
    int stars = 3,
    required String reason,
  }) {
    final isPuzzle = widget.levelData.mode == CarGameMode.parkingPuzzle;
    final hasNextLevel = !isPuzzle
        ? (widget.levelData.mode == CarGameMode.highwayRush &&
            widget.levelData.levelNumber < CarLevelRepository.highwayLevels.length)
        : widget.levelData.levelNumber < CarLevelRepository.puzzleLevels.length;

    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.68),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20),
        child: _ArcadeGameDialogFrame(
          accentColor: isVictory ? ArcadePalette.emeraldLight : AtcColors.tcasCriticalRed,
          lipColor: isVictory ? const Color(0xFF062916) : const Color(0xFF330A0A),
          headerIcon: isVictory ? Icons.emoji_events_rounded : Icons.car_crash_rounded,
          stars: isVictory ? stars : null,
          title: isVictory ? 'LEVEL CLEARED!' : 'COLLISION!',
          subtitle: reason,
          statText: widget.levelData.mode == CarGameMode.highwayEndless
              ? 'SCORE: $_score'
              : 'CARS GUIDED: $_handled / $_target',
          actions: [
            Expanded(
              child: ArcadeDepthButton(
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.pop(context);
                },
                faceColor: ArcadePalette.slateFace,
                lipColor: ArcadePalette.slateLip,
                depth: 4,
                padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
                child: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'MENU',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ArcadeDepthButton(
                onTap: () {
                  Navigator.pop(ctx);
                  _restartGame();
                },
                faceColor: isVictory ? ArcadePalette.cobaltFace : ArcadePalette.amberFace,
                lipColor: isVictory ? ArcadePalette.cobaltLip : ArcadePalette.amberLip,
                depth: 4,
                padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    isVictory ? 'REPLAY' : 'RETRY',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ),
            if (isVictory && hasNextLevel) ...[
              const SizedBox(width: 8),
              Expanded(
                child: ArcadeDepthButton(
                  onTap: () {
                    Navigator.pop(ctx);
                    final nextLvl = widget.levelData.levelNumber + 1;
                    final nextData = isPuzzle
                        ? CarLevelRepository.getPuzzleLevel(nextLvl)
                        : CarLevelRepository.getHighwayLevel(nextLvl);
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => CarGameplayScreen(levelData: nextData)),
                    );
                  },
                  faceColor: ArcadePalette.emeraldFace,
                  lipColor: ArcadePalette.emeraldLip,
                  depth: 4,
                  padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
                  child: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'NEXT',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isPuzzle = widget.levelData.mode == CarGameMode.parkingPuzzle;
    final isEndless = widget.levelData.mode == CarGameMode.highwayEndless;
    final accent = isPuzzle
        ? ArcadePalette.emeraldLight
        : isEndless
            ? ArcadePalette.skyLight
            : ArcadePalette.amberLight;
    final ratio = _target > 0 ? (_handled / _target).clamp(0.0, 1.0) : 0.0;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_game.isGameOver) {
          Navigator.of(context).pop();
        } else if (!_isPaused) {
          _pauseGame();
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF4E942A),
        body: Stack(
          children: [
            // 1. Fixed 90-degree Top-Down Game Canvas
            Positioned.fill(
              child: GestureDetector(
                onPanDown: (d) => _game.handlePanDown(d.localPosition),
                onPanUpdate: (d) => _game.handlePanUpdate(d.localPosition),
                onPanEnd: (_) => _game.handlePanEnd(),
                onPanCancel: () => _game.handlePanCancel(),
                child: GameWidget(game: _game),
              ),
            ),

            // 2. Sleek Tactical Arcade HUD Bar & Auto-Dismiss Status Toast
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xF0091224), Color(0xDE101F3A)],
                      ),
                      border: Border(
                        bottom: BorderSide(color: accent.withValues(alpha: 0.65), width: 1.8),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.42),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: SafeArea(
                      bottom: false,
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  widget.levelData.title.toUpperCase(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: accent,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 10.5,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Row(
                                  children: [
                                    Text(
                                      isEndless
                                          ? 'SCORE: $_score'
                                          : 'PARKED: $_handled / $_target',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 14.5,
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                                    if (!isEndless) ...[
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Container(
                                          height: 7,
                                          decoration: BoxDecoration(
                                            color: Colors.black.withValues(alpha: 0.55),
                                            borderRadius: BorderRadius.circular(4),
                                            border: Border.all(color: Colors.white12),
                                          ),
                                          child: FractionallySizedBox(
                                            alignment: Alignment.centerLeft,
                                            widthFactor: ratio,
                                            child: Container(
                                              decoration: BoxDecoration(
                                                color: accent,
                                                borderRadius: BorderRadius.circular(4),
                                              ),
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
                          const SizedBox(width: 10),
                          if (!isPuzzle)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ArcadeIconCoin(
                                label: _speed > 1.0 ? 'x2' : 'x1',
                                size: 36,
                                faceColor: _speed > 1.0
                                    ? ArcadePalette.amberFace
                                    : const Color(0xFF1E325B),
                                lipColor: _speed > 1.0
                                    ? ArcadePalette.amberLip
                                    : const Color(0xFF0A1429),
                                iconColor: Colors.white,
                                onTap: _toggleSpeed,
                              ),
                            ),
                          ArcadeIconCoin(
                            icon: Icons.pause_rounded,
                            size: 36,
                            faceColor: const Color(0xFF1E325B),
                            lipColor: const Color(0xFF0A1429),
                            onTap: _pauseGame,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_bannerMessage.isNotEmpty)
                    IgnorePointer(
                      child: Container(
                        margin: const EdgeInsets.only(top: 8, left: 16, right: 16),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xEB0B152A),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: accent.withValues(alpha: 0.65), width: 1.2),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.45),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: Text(
                          _bannerMessage,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // 3. Puzzle Mode Extruded Bottom START & RESET Command Dock
            if (isPuzzle && !_puzzleStarted)
              Positioned(
                bottom: 18,
                left: 16,
                right: 16,
                child: SafeArea(
                  top: false,
                  child: Row(
                    children: [
                      ArcadeDepthButton(
                        onTap: () => _game.resetAllPuzzleRoutes(),
                        faceColor: ArcadePalette.slateFace,
                        lipColor: ArcadePalette.slateLip,
                        borderColor: Colors.white30,
                        borderRadius: 16,
                        depth: 5,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.refresh_rounded, color: Colors.white, size: 18),
                            SizedBox(width: 6),
                            Text(
                              'RESET',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ArcadeDepthButton(
                          onTap: () {
                            if (_game.areAllPuzzleRoutesAssigned) {
                              setState(() => _puzzleStarted = true);
                            }
                            _game.startPuzzleSimulation();
                          },
                          faceColor: _allPuzzleRoutesReady
                              ? ArcadePalette.emeraldFace
                              : const Color(0xFF334155),
                          faceGradientEnd: _allPuzzleRoutesReady
                              ? const Color(0xFF15803D)
                              : const Color(0xFF1E293B),
                          lipColor: _allPuzzleRoutesReady
                              ? ArcadePalette.emeraldLip
                              : ArcadePalette.slateLip,
                          borderColor: _allPuzzleRoutesReady
                              ? Colors.white.withValues(alpha: 0.65)
                              : Colors.white24,
                          borderRadius: 16,
                          depth: 5,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.play_arrow_rounded,
                                color: _allPuzzleRoutesReady ? Colors.white : Colors.white70,
                                size: 22,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'START',
                                style: TextStyle(
                                  color: _allPuzzleRoutesReady ? Colors.white : Colors.white70,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15.5,
                                  letterSpacing: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ArcadeGameDialogFrame extends StatelessWidget {
  final Color accentColor;
  final Color lipColor;
  final IconData headerIcon;
  final int? stars;
  final String title;
  final String subtitle;
  final String statText;
  final List<Widget> actions;

  const _ArcadeGameDialogFrame({
    required this.accentColor,
    required this.lipColor,
    required this.headerIcon,
    this.stars,
    required this.title,
    required this.subtitle,
    required this.statText,
    required this.actions,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 340),
      decoration: BoxDecoration(
        color: lipColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.65),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      padding: const EdgeInsets.only(bottom: 6),
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF16294B), Color(0xFF0B152A)],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: accentColor.withValues(alpha: 0.85), width: 2.0),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (stars != null)
              ArcadeStarRow(stars: stars!, size: 34)
            else
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                  border: Border.all(color: accentColor, width: 2),
                ),
                child: Icon(headerIcon, color: accentColor, size: 30),
              ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: arcadeLogoStyle(fontSize: 21, color: accentColor, letterSpacing: 1.0),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 12.5, height: 1.3),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.42),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white12),
              ),
              child: Text(
                statText,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(children: actions),
          ],
        ),
      ),
    );
  }
}

