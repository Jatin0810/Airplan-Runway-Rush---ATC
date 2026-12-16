import 'package:flutter/material.dart';
import '../../car_game/presentation/car_game_ui_kit.dart';
import '../../car_game/presentation/game_hub_screen.dart';
import '../../core/constants/app_strings.dart';
import '../widgets/app_logo_badge.dart';

/// Animated in-app splash screen continuing seamlessly from the native Android
/// launch screen before transitioning into [GameHubScreen].
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnim;
  late final Animation<double> _fadeAnim;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1150),
    );
    _scaleAnim = Tween<double>(begin: 0.72, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.55, curve: Curves.easeOutBack),
      ),
    );
    _fadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.45, curve: Curves.easeOut),
      ),
    );

    _controller.addStatusListener(_handleAnimationStatus);
    _controller.forward();
  }

  void _handleAnimationStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || _navigated || !mounted) return;
    _navigated = true;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 280),
        pageBuilder: (_, _, _) => const GameHubScreen(),
        transitionsBuilder: (_, animation, _, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_handleAnimationStatus);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ArcadePalette.skyCanvasTop,
      body: SkyArcadeBackdrop(
        child: SafeArea(
          child: Center(
            child: FadeTransition(
              opacity: _fadeAnim,
              child: ScaleTransition(
                scale: _scaleAnim,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const AppLogoBadge(
                        size: 136,
                        borderWidth: 3.4,
                        shadowOffset: 7.0,
                      ),
                      const SizedBox(height: 24),
                      Transform.rotate(
                        angle: -0.04,
                        child: const Column(
                          children: [
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: ComicOutlineText(
                                AppStrings.appNameUpper,
                                fontSize: 38,
                                strokeWidth: 6.5,
                                maxLines: 1,
                                letterSpacing: 1.5,
                              ),
                            ),
                            SizedBox(height: 4),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: ComicOutlineText(
                                AppStrings.hubSubtitle,
                                fontSize: 14,
                                fillColor: ArcadePalette.goldBright,
                                strokeWidth: 3.8,
                                maxLines: 1,
                                letterSpacing: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),
                      const ComicOutlineText(
                        AppStrings.splashLoading,
                        fontSize: 11.5,
                        strokeWidth: 2.6,
                        letterSpacing: 1.0,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

