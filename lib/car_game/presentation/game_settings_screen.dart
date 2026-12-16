import 'package:flutter/material.dart';
import '../../core/audio/atc_sound_manager.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/theme_provider.dart';
import '../../presentation/widgets/app_logo_badge.dart';
import '../../presentation/widgets/how_to_play_dialog.dart';
import 'car_game_ui_kit.dart';

/// Cartoon arcade Settings screen inspired by casual aviation/traffic UI:
/// bold comic outlined labels, slanted ON/OFF/mode toggles, and bottom info/guide dock.
class GameSettingsScreen extends StatefulWidget {
  const GameSettingsScreen({super.key});

  @override
  State<GameSettingsScreen> createState() => _GameSettingsScreenState();
}

class _GameSettingsScreenState extends State<GameSettingsScreen> {
  final _settings = GameSettingsManager();
  final _sound = AtcSoundManager();

  @override
  void initState() {
    super.initState();
    _settings.load().then((_) {
      if (mounted) setState(() {});
    });
  }

  void _cycleRadarTheme(RadarThemeController controller) {
    final themes = controller.availableThemes;
    final idx = themes.indexWhere((t) => t.name == controller.theme.name);
    final next = themes[(idx + 1) % themes.length];
    controller.setTheme(next);
    setState(() {});
  }

  String _shortThemeName(String name) {
    final upper = name.toUpperCase();
    if (upper.contains('LIGHT') || upper.contains('SAT')) return 'LIGHT';
    if (upper.contains('NIGHT')) return 'NIGHT';
    if (upper.contains('GREEN') || upper.contains('PHOSPHOR')) return 'GREEN';
    if (upper.contains('AMBER')) return 'AMBER';
    return upper.split(' ').first;
  }

  @override
  Widget build(BuildContext context) {
    final themeCtrl = RadarThemeScope.controllerOf(context);
    final activeTheme = themeCtrl.theme;
    final soundOn = !_sound.isMuted;

    return Scaffold(
      backgroundColor: ArcadePalette.skyCanvasTop,
      body: SkyArcadeBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              // Top Cartoon Header
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 18, 10),
                child: Row(
                  children: [
                    CartoonBackButton(onTap: () => Navigator.pop(context)),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: ComicOutlineText(
                          'SETTINGS',
                          fontSize: 27,
                          strokeWidth: 4.8,
                          textAlign: TextAlign.left,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Main Skewed Settings List
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(22, 12, 22, 12),
                  child: Column(
                    children: [
                      _SettingsToggleRow(
                        label: 'DISPLAY THEME',
                        valueLabel: _shortThemeName(activeTheme.name),
                        fillColor: activeTheme.isLightMode
                            ? const Color(0xFF38BDF8)
                            : ArcadePalette.orangeAction,
                        textColor: Colors.white,
                        onTap: () => _cycleRadarTheme(themeCtrl),
                      ),
                      const SizedBox(height: 14),
                      _SettingsToggleRow(
                        label: 'DAY / NIGHT MODE',
                        valueLabel: activeTheme.isLightMode ? 'DAY' : 'NIGHT',
                        fillColor: activeTheme.isLightMode
                            ? ArcadePalette.orangeAction
                            : ArcadePalette.charcoalOff,
                        onTap: () {
                          themeCtrl.toggleLightDarkMode();
                          setState(() {});
                        },
                      ),
                      const SizedBox(height: 14),
                      _SettingsToggleRow(
                        label: 'MUSIC',
                        valueLabel: _settings.musicEnabled ? 'ON' : 'OFF',
                        fillColor: _settings.musicEnabled
                            ? ArcadePalette.orangeAction
                            : ArcadePalette.charcoalOff,
                        onTap: () {
                          _settings.toggleMusic();
                          setState(() {});
                        },
                      ),
                      const SizedBox(height: 14),
                      _SettingsToggleRow(
                        label: 'SOUND FX',
                        valueLabel: soundOn ? 'ON' : 'OFF',
                        fillColor: soundOn ? ArcadePalette.orangeAction : ArcadePalette.charcoalOff,
                        onTap: () {
                          _sound.setMuted(soundOn);
                          setState(() {});
                        },
                      ),
                      const SizedBox(height: 14),
                      _SettingsToggleRow(
                        label: 'CRASH REPORT & ANALYTICS',
                        valueLabel: _settings.crashAnalyticsEnabled ? 'ON' : 'OFF',
                        fillColor: _settings.crashAnalyticsEnabled
                            ? ArcadePalette.orangeAction
                            : ArcadePalette.charcoalOff,
                        onTap: () {
                          _settings.toggleCrashAnalytics();
                          setState(() {});
                        },
                      ),
                      const SizedBox(height: 14),
                      _SettingsToggleRow(
                        label: 'SHOW LANDING GUIDES',
                        valueLabel: _settings.showLandingGuides ? 'ON' : 'OFF',
                        fillColor: _settings.showLandingGuides
                            ? ArcadePalette.orangeAction
                            : ArcadePalette.charcoalOff,
                        onTap: () {
                          _settings.toggleLandingGuides();
                          setState(() {});
                        },
                      ),
                      const SizedBox(height: 14),
                      _SettingsToggleRow(
                        label: 'SHOW PATH WARNING',
                        valueLabel: _settings.showPathWarning ? 'ON' : 'OFF',
                        fillColor: _settings.showPathWarning
                            ? ArcadePalette.orangeAction
                            : ArcadePalette.charcoalOff,
                        onTap: () {
                          _settings.togglePathWarning();
                          setState(() {});
                        },
                      ),
                    ],
                  ),
                ),
              ),

              // Bottom 4-Icon Dock (CREDITS, PRIVACY, TUTORIAL, LANGUAGE)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 14),
                child: Row(
                  children: [
                    CartoonDockItem(
                      label: 'CREDITS',
                      painter: const CartoonIconPainter(CartoonIconType.infoBubble),
                      onTap: () => _showInfoSheet(
                        title: 'CREDITS',
                        body: AppStrings.creditsBody,
                        showLogo: true,
                      ),
                    ),
                    CartoonDockItem(
                      label: 'PRIVACY',
                      painter: const CartoonIconPainter(CartoonIconType.padlock),
                      onTap: () {
                        showDialog(
                          context: context,
                          builder: (_) => HowToPlayDialog(theme: activeTheme),
                        );
                      },
                    ),
                    CartoonDockItem(
                      label: 'TUTORIAL',
                      painter: const CartoonIconPainter(CartoonIconType.guideBook),
                      onTap: () => _showInfoSheet(
                        title: 'QUICK HOW TO PLAY',
                        body:
                            '1. AIRPLANE GAME: Draw clean paths to matching colored runways & helipads.\n'
                            '2. HIGHWAY RUSH: Beat the 10s stop countdown—drag cars into P1/P2/P3 bays or across gaps to EXIT.\n'
                            '3. PARKING PUZZLE: Draw non-crossing routes around barriers, then press START.',
                      ),
                    ),
                    CartoonDockItem(
                      label: _sound.isHindiVoice ? 'LANGUAGE : HI' : 'LANGUAGE : EN',
                      painter: const CartoonIconPainter(CartoonIconType.languageBubbles),
                      onTap: () {
                        _sound.toggleLanguage();
                        setState(() {});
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

  void _showInfoSheet({
    required String title,
    required String body,
    bool showLogo = false,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: ArcadePalette.dialogSurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: ArcadePalette.inkStroke, width: 2.2),
            boxShadow: const [
              BoxShadow(color: ArcadePalette.inkStroke, offset: Offset(0, 6)),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showLogo) ...[
                const AppLogoBadge(
                  size: 64,
                  borderWidth: 2.6,
                  shadowOffset: 4.0,
                ),
                const SizedBox(height: 12),
              ],
              ComicOutlineText(title, fontSize: 20, strokeWidth: 3.8),
              const SizedBox(height: 10),
              Text(
                body,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              SkewArcadeButton(
                label: 'OK',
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
}

class _SettingsToggleRow extends StatelessWidget {
  final String label;
  final String valueLabel;
  final Color fillColor;
  final Color textColor;
  final VoidCallback onTap;

  const _SettingsToggleRow({
    required this.label,
    required this.valueLabel,
    required this.fillColor,
    this.textColor = Colors.white,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: ComicOutlineText(
                label,
                fontSize: 14,
                strokeWidth: 3.2,
                textAlign: TextAlign.left,
                maxLines: 1,
                letterSpacing: 0.4,
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 82,
            child: SkewArcadeButton(
              label: valueLabel,
              backgroundColor: fillColor,
              textColor: textColor,
              fontSize: 13,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              onTap: onTap,
            ),
          ),
        ],
      ),
    );
  }
}
