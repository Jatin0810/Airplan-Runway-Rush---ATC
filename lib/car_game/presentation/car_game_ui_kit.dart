import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/atc_colors.dart';
import '../data/car_models.dart';

/// Shared palette for both the Cartoon Sky Arcade screens (Hub, Car Menu,
/// Stage Select, Settings) and tactical dark gameplay HUD overlays.
class ArcadePalette {
  const ArcadePalette._();

  // Cheerful casual-game Sky Blue primary canvas (#36ADDF)
  static const Color primaryBackground = Color(0xFF36ADDF);
  static const Color skyCanvasTop = primaryBackground;
  static const Color skyCanvasMid = primaryBackground;
  static const Color skyCanvasBottom = primaryBackground;
  static const Color dialogSurface = Color(0xFF1986BA);

  // Action & accent colors
  static const Color orangeAction = Color(0xFFF97316);
  static const Color orangeDark = Color(0xFF9A3412);
  static const Color charcoalOff = Color(0xFF282E35);
  static const Color slateInactive = Color(0xFF707A86);
  static const Color greenActive = Color(0xFF22C55E);
  static const Color greenLip = Color(0xFF14532D);
  static const Color goldBright = Color(0xFFFACC15);
  static const Color inkStroke = Color(0xFF0B1628);

  // Legacy HUD dark accents (used by CarGameplayScreen top bar & dialogs)
  static const Color bgTop = Color(0xFF0A1428);
  static const Color bgMid = Color(0xFF102040);
  static const Color bgBottom = Color(0xFF070D1B);
  static const Color skyFace = Color(0xFF0284C7);
  static const Color skyLight = Color(0xFF38BDF8);
  static const Color emeraldFace = Color(0xFF16A34A);
  static const Color emeraldLight = Color(0xFF4ADE80);
  static const Color emeraldLip = Color(0xFF0F572B);
  static const Color amberFace = Color(0xFFEA580C);
  static const Color amberLight = Color(0xFFFB923C);
  static const Color amberLip = Color(0xFF8C2D04);
  static const Color cobaltFace = Color(0xFF2563EB);
  static const Color cobaltLip = Color(0xFF16378A);
  static const Color slateFace = Color(0xFF334155);
  static const Color slateLip = Color(0xFF0F172A);
}

/// Persistent lightweight user settings surfaced in [GameSettingsScreen].
class GameSettingsManager {
  static final GameSettingsManager _instance = GameSettingsManager._internal();
  factory GameSettingsManager() => _instance;
  GameSettingsManager._internal();

  static const String _musicKey = 'game_ui_music_v1';
  static const String _analyticsKey = 'game_ui_crash_analytics_v1';
  static const String _pathWarnKey = 'game_ui_path_warn_v1';
  static const String _guidesKey = 'game_ui_landing_guides_v1';

  bool musicEnabled = true;
  bool crashAnalyticsEnabled = true;
  bool showPathWarning = true;
  bool showLandingGuides = true;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      musicEnabled = prefs.getBool(_musicKey) ?? true;
      crashAnalyticsEnabled = prefs.getBool(_analyticsKey) ?? true;
      showPathWarning = prefs.getBool(_pathWarnKey) ?? true;
      showLandingGuides = prefs.getBool(_guidesKey) ?? true;
    } catch (_) {}
  }

  void setBool(String key, bool val) {
    unawaited(_persist(key, val));
  }

  Future<void> _persist(String key, bool val) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(key, val);
    } catch (_) {}
  }

  void toggleMusic() {
    musicEnabled = !musicEnabled;
    setBool(_musicKey, musicEnabled);
  }

  void toggleCrashAnalytics() {
    crashAnalyticsEnabled = !crashAnalyticsEnabled;
    setBool(_analyticsKey, crashAnalyticsEnabled);
  }

  void togglePathWarning() {
    showPathWarning = !showPathWarning;
    setBool(_pathWarnKey, showPathWarning);
  }

  void toggleLandingGuides() {
    showLandingGuides = !showLandingGuides;
    setBool(_guidesKey, showLandingGuides);
  }
}

/// Playful full-bleed sky-blue casual game canvas matching our reference theme.
class SkyArcadeBackdrop extends StatelessWidget {
  final Widget child;
  final Color topColor;
  final Color bottomColor;
  final bool showDecorations;

  const SkyArcadeBackdrop({
    super.key,
    required this.child,
    this.topColor = ArcadePalette.skyCanvasTop,
    this.bottomColor = ArcadePalette.skyCanvasBottom,
    this.showDecorations = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: showDecorations
              ? [
                  const Color(0xFF47BEEC),
                  ArcadePalette.primaryBackground,
                  const Color(0xFF2196C9),
                ]
              : [topColor, ArcadePalette.skyCanvasMid, bottomColor],
          stops: const [0.0, 0.55, 1.0],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: CustomPaint(
              painter: _SkyRaysPainter(showDecorations: showDecorations),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _SkyRaysPainter extends CustomPainter {
  final bool showDecorations;

  const _SkyRaysPainter({this.showDecorations = false});

  void _drawCloud(Canvas canvas, Offset c, double scale, double alpha) {
    final fill = Paint()..color = Colors.white.withValues(alpha: alpha);
    final shadow = Paint()..color = const Color(0xFF0E6BA0).withValues(alpha: alpha * 0.35);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(c.dx, c.dy + 5 * scale), width: 88 * scale, height: 24 * scale),
        Radius.circular(12 * scale),
      ),
      shadow,
    );
    canvas.drawCircle(Offset(c.dx - 24 * scale, c.dy + 2 * scale), 15 * scale, fill);
    canvas.drawCircle(Offset(c.dx - 4 * scale, c.dy - 8 * scale), 21 * scale, fill);
    canvas.drawCircle(Offset(c.dx + 19 * scale, c.dy - 2 * scale), 16 * scale, fill);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(c.dx, c.dy + 6 * scale), width: 84 * scale, height: 22 * scale),
        Radius.circular(11 * scale),
      ),
      fill,
    );
  }

  void _drawSparkle(Canvas canvas, Offset c, double r, double alpha) {
    final p = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(p, Paint()..color = Colors.white.withValues(alpha: alpha));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final centerGlow = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.15),
        radius: 0.78,
        colors: [
          const Color(0xFF63C3EC).withValues(alpha: showDecorations ? 0.30 : 0.22),
          Colors.transparent,
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, centerGlow);

    if (!showDecorations) return;

    // Subtle arcade diagonal speed lines
    final speedPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.11)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    for (final line in [
      (0.04, 0.14, 0.18, 0.08),
      (0.82, 0.10, 0.96, 0.04),
      (0.06, 0.50, 0.17, 0.45),
      (0.84, 0.62, 0.97, 0.56),
      (0.08, 0.80, 0.21, 0.74),
    ]) {
      canvas.drawLine(
        Offset(size.width * line.$1, size.height * line.$2),
        Offset(size.width * line.$3, size.height * line.$4),
        speedPaint,
      );
    }

    // Soft floating clouds keeping center uncluttered
    _drawCloud(canvas, Offset(size.width * 0.10, size.height * 0.16), 0.78, 0.24);
    _drawCloud(canvas, Offset(size.width * 0.91, size.height * 0.22), 0.85, 0.22);
    _drawCloud(canvas, Offset(size.width * 0.14, size.height * 0.84), 0.70, 0.16);
    _drawCloud(canvas, Offset(size.width * 0.92, size.height * 0.78), 0.75, 0.18);

    // Subtle arcade sparkles
    _drawSparkle(canvas, Offset(size.width * 0.22, size.height * 0.13), 7, 0.55);
    _drawSparkle(canvas, Offset(size.width * 0.83, size.height * 0.15), 6, 0.48);
    _drawSparkle(canvas, Offset(size.width * 0.11, size.height * 0.41), 5, 0.40);
    _drawSparkle(canvas, Offset(size.width * 0.90, size.height * 0.44), 6, 0.45);
    _drawSparkle(canvas, Offset(size.width * 0.85, size.height * 0.84), 5, 0.40);
  }

  @override
  bool shouldRepaint(covariant _SkyRaysPainter oldDelegate) =>
      oldDelegate.showDecorations != showDecorations;
}

/// Bold cartoon game font effect: solid ink-black outline stroke painted behind
/// a single real [Text] child so semantic/widget finders (`find.text`) always
/// match exactly one widget while keeping crisp comic outlines over any surface.
class ComicOutlineText extends StatelessWidget {
  final String text;
  final double fontSize;
  final Color fillColor;
  final Color outlineColor;
  final double strokeWidth;
  final TextAlign textAlign;
  final int maxLines;
  final double letterSpacing;

  const ComicOutlineText(
    this.text, {
    super.key,
    this.fontSize = 16,
    this.fillColor = Colors.white,
    this.outlineColor = ArcadePalette.inkStroke,
    this.strokeWidth = 3.6,
    this.textAlign = TextAlign.center,
    this.maxLines = 2,
    this.letterSpacing = 0.6,
  });

  @override
  Widget build(BuildContext context) {
    final fontFamily = DefaultTextStyle.of(context).style.fontFamily;
    final baseStyle = TextStyle(
      fontFamily: fontFamily,
      fontSize: fontSize,
      fontWeight: FontWeight.w900,
      letterSpacing: letterSpacing,
      height: 1.06,
    );

    return CustomPaint(
      painter: _ComicTextStrokePainter(
        text: text,
        style: baseStyle.copyWith(
          foreground: Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeWidth
            ..strokeJoin = StrokeJoin.round
            ..color = outlineColor,
        ),
        textAlign: textAlign,
        maxLines: maxLines,
        textScaler: MediaQuery.textScalerOf(context),
      ),
      child: Text(
        text,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
        style: baseStyle.copyWith(
          color: fillColor,
          shadows: [
            Shadow(
              color: outlineColor.withValues(alpha: 0.85),
              offset: const Offset(0, 2.2),
              blurRadius: 0,
            ),
          ],
        ),
      ),
    );
  }
}

class _ComicTextStrokePainter extends CustomPainter {
  final String text;
  final TextStyle style;
  final TextAlign textAlign;
  final int maxLines;
  final TextScaler textScaler;

  const _ComicTextStrokePainter({
    required this.text,
    required this.style,
    required this.textAlign,
    required this.maxLines,
    required this.textScaler,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textAlign: textAlign,
      maxLines: maxLines,
      ellipsis: '…',
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
    )..layout(minWidth: size.width, maxWidth: size.width);
    tp.paint(canvas, Offset(0, (size.height - tp.height) * 0.5));
  }

  @override
  bool shouldRepaint(covariant _ComicTextStrokePainter oldDelegate) =>
      oldDelegate.text != text ||
      oldDelegate.style != style ||
      oldDelegate.textAlign != textAlign ||
      oldDelegate.maxLines != maxLines;
}

/// Slanted 3D skewed pill button matching Screens 2 & 3 (orange active / grey inactive / dark off).
class SkewArcadeButton extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color textColor;
  final double fontSize;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final double skew;
  final IconData? icon;

  const SkewArcadeButton({
    super.key,
    required this.label,
    required this.backgroundColor,
    this.textColor = Colors.white,
    this.fontSize = 13,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
    this.onTap,
    this.skew = -0.14,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.skewX(skew),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: Colors.black.withValues(alpha: 0.25),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.36),
                offset: const Offset(0, 4),
                blurRadius: 4,
              ),
            ],
          ),
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.skewX(-skew * 0.6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, color: textColor, size: fontSize + 3),
                  const SizedBox(width: 5),
                ],
                Flexible(
                  child: ComicOutlineText(
                    label,
                    fontSize: fontSize,
                    fillColor: textColor,
                    strokeWidth: 2.6,
                    maxLines: 1,
                    letterSpacing: 0.6,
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

/// Glossy 3D cartoon CTA button with tactile press compression and top sheen.
class GlossyPlayButton extends StatefulWidget {
  final String label;
  final List<Color> gradientColors;
  final Color lipColor;
  final Color textColor;
  final VoidCallback? onTap;
  final IconData icon;
  final double fontSize;
  final EdgeInsetsGeometry padding;

  const GlossyPlayButton({
    super.key,
    required this.label,
    required this.gradientColors,
    required this.lipColor,
    this.textColor = Colors.white,
    required this.onTap,
    this.icon = Icons.play_arrow_rounded,
    this.fontSize = 13.5,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
  });

  @override
  State<GlossyPlayButton> createState() => _GlossyPlayButtonState();
}

class _GlossyPlayButtonState extends State<GlossyPlayButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final lipDepth = _pressed ? 1.5 : 4.5;
    final topPush = 4.5 - lipDepth;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap?.call();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 70),
        padding: EdgeInsets.only(top: topPush),
        child: Container(
          decoration: BoxDecoration(
            color: widget.lipColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: ArcadePalette.inkStroke, width: 2.0),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.32),
                offset: const Offset(0, 4),
                blurRadius: 6,
              ),
            ],
          ),
          padding: EdgeInsets.only(bottom: lipDepth),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(11.5),
            child: Stack(
              children: [
                Container(
                  padding: widget.padding,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: widget.gradientColors,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.22),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          widget.icon,
                          color: widget.textColor,
                          size: 16,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Flexible(
                        child: ComicOutlineText(
                          widget.label,
                          fontSize: widget.fontSize,
                          fillColor: widget.textColor,
                          strokeWidth: 3.0,
                          maxLines: 1,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ),
                // Top glossy arcade highlight
                Positioned(
                  top: 2,
                  left: 6,
                  right: 6,
                  height: 10,
                  child: IgnorePointer(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white.withValues(alpha: 0.48),
                            Colors.white.withValues(alpha: 0.04),
                          ],
                        ),
                      ),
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

/// Chunky comic back chevron button matching top-left of Screens 2 & 3.
class CartoonBackButton extends StatelessWidget {
  final VoidCallback onTap;

  const CartoonBackButton({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: const Padding(
        padding: EdgeInsets.all(6),
        child: ComicOutlineText(
          '<',
          fontSize: 28,
          strokeWidth: 5.5,
          letterSpacing: 0,
        ),
      ),
    );
  }
}

/// Tactile 3D extruded icon/button used inside active HUD overlay & puzzle bottom bar.
class ArcadeDepthButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color faceColor;
  final Color? faceGradientEnd;
  final Color lipColor;
  final Color borderColor;
  final double borderRadius;
  final double depth;
  final EdgeInsetsGeometry padding;

  const ArcadeDepthButton({
    super.key,
    required this.child,
    required this.onTap,
    required this.faceColor,
    this.faceGradientEnd,
    required this.lipColor,
    Color? borderColor,
    this.borderRadius = 16,
    this.depth = 5,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
  }) : borderColor = borderColor ?? const Color(0x40FFFFFF);

  @override
  State<ArcadeDepthButton> createState() => _ArcadeDepthButtonState();
}

class _ArcadeDepthButtonState extends State<ArcadeDepthButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final activeDepth = (_pressed && enabled) ? 1.5 : widget.depth;
    final topPush = widget.depth - activeDepth;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: enabled
          ? (_) {
              setState(() => _pressed = false);
              widget.onTap?.call();
            }
          : null,
      onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 70),
        padding: EdgeInsets.only(top: topPush),
        child: Container(
          decoration: BoxDecoration(
            color: widget.lipColor,
            borderRadius: BorderRadius.circular(widget.borderRadius),
            boxShadow: enabled
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.42),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ]
                : null,
          ),
          padding: EdgeInsets.only(bottom: activeDepth),
          child: Container(
            padding: widget.padding,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  widget.faceColor,
                  widget.faceGradientEnd ?? widget.faceColor,
                ],
              ),
              borderRadius: BorderRadius.circular(widget.borderRadius),
              border: Border.all(color: widget.borderColor, width: 1.4),
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Square-rounded 3D HUD coin button for Speed & Pause in active gameplay.
class ArcadeIconCoin extends StatelessWidget {
  final IconData? icon;
  final String? label;
  final VoidCallback onTap;
  final Color faceColor;
  final Color lipColor;
  final Color iconColor;
  final double size;

  const ArcadeIconCoin({
    super.key,
    this.icon,
    this.label,
    required this.onTap,
    this.faceColor = const Color(0xFF1E325B),
    this.lipColor = const Color(0xFF0C152B),
    this.iconColor = Colors.white,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: label != null ? size + 8 : size,
      height: size + 4,
      child: ArcadeDepthButton(
        onTap: onTap,
        faceColor: faceColor,
        faceGradientEnd: Color.lerp(faceColor, Colors.black, 0.22),
        lipColor: lipColor,
        borderColor: Colors.white.withValues(alpha: 0.26),
        borderRadius: 12,
        depth: 4,
        padding: EdgeInsets.zero,
        child: Center(
          child: label != null
              ? Text(
                  label!,
                  style: TextStyle(
                    color: iconColor,
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                  ),
                )
              : Icon(icon, color: iconColor, size: size * 0.52),
        ),
      ),
    );
  }
}

/// 3-star rating widget with bright comic outlined gold stars.
class ArcadeStarRow extends StatelessWidget {
  final int stars;
  final int maxStars;
  final double size;

  const ArcadeStarRow({
    super.key,
    required this.stars,
    this.maxStars = 3,
    this.size = 18,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(maxStars, (i) {
        final earned = i < stars;
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: size * 0.05),
          child: Icon(
            Icons.star_rounded,
            size: size,
            color: earned ? AtcColors.starGold : const Color(0x660B1628),
            shadows: earned
                ? const [
                    Shadow(color: Color(0xCC0B1628), offset: Offset(0, 1.5), blurRadius: 0),
                  ]
                : null,
          ),
        );
      }),
    );
  }
}

/// Shared Cartoon Footer Action Item (Screen 1 & Screen 3 bottom icon dock).
class CartoonDockItem extends StatelessWidget {
  final String label;
  final CustomPainter painter;
  final String? badgeCount;
  final VoidCallback onTap;

  const CartoonDockItem({
    super.key,
    required this.label,
    required this.painter,
    this.badgeCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 48,
              height: 44,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 40,
                    height: 38,
                    child: CustomPaint(painter: painter),
                  ),
                  if (badgeCount != null)
                    Positioned(
                      top: -2,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: ArcadePalette.greenActive,
                          shape: BoxShape.circle,
                          border: Border.all(color: ArcadePalette.inkStroke, width: 1.5),
                        ),
                        child: Text(
                          badgeCount!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: ComicOutlineText(
                label,
                fontSize: 10,
                strokeWidth: 2.6,
                maxLines: 1,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Crisp Cartoon Icons for bottom bars (Podium, Trophy, Medal, Store/Themes, Palette, Gear, Info, Lock, Guide, Language).
enum CartoonIconType {
  podium,
  trophy,
  medal,
  store,
  palette,
  gear,
  infoBubble,
  padlock,
  guideBook,
  languageBubbles,
}

class CartoonIconPainter extends CustomPainter {
  final CartoonIconType type;

  const CartoonIconPainter(this.type);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = ArcadePalette.inkStroke
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeJoin = StrokeJoin.round;

    switch (type) {
      case CartoonIconType.podium:
        void drawBlock(Rect r, Color c) {
          canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(3)), Paint()..color = c);
          canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(3)), stroke);
        }
        drawBlock(Rect.fromLTWH(w * 0.10, h * 0.52, w * 0.25, h * 0.38), const Color(0xFF93C5FD));
        drawBlock(Rect.fromLTWH(w * 0.65, h * 0.60, w * 0.25, h * 0.30), const Color(0xFF60A5FA));
        drawBlock(Rect.fromLTWH(w * 0.34, h * 0.36, w * 0.32, h * 0.54), const Color(0xFF3B82F6));
        // Crown
        final crown = Path()
          ..moveTo(w * 0.35, h * 0.32)
          ..lineTo(w * 0.32, h * 0.14)
          ..lineTo(w * 0.43, h * 0.22)
          ..lineTo(w * 0.50, h * 0.10)
          ..lineTo(w * 0.57, h * 0.22)
          ..lineTo(w * 0.68, h * 0.14)
          ..lineTo(w * 0.65, h * 0.32)
          ..close();
        canvas.drawPath(crown, Paint()..color = ArcadePalette.goldBright);
        canvas.drawPath(crown, stroke);
        break;

      case CartoonIconType.trophy:
        // Handle arcs
        final handlePaint = Paint()
          ..color = const Color(0xFFF59E0B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2;
        canvas.drawArc(
          Rect.fromLTWH(w * 0.14, h * 0.20, w * 0.24, h * 0.30),
          pi * 0.5,
          pi,
          false,
          handlePaint,
        );
        canvas.drawArc(
          Rect.fromLTWH(w * 0.62, h * 0.20, w * 0.24, h * 0.30),
          -pi * 0.5,
          pi,
          false,
          handlePaint,
        );
        final cup = Path()
          ..moveTo(w * 0.24, h * 0.16)
          ..lineTo(w * 0.76, h * 0.16)
          ..quadraticBezierTo(w * 0.72, h * 0.54, w * 0.56, h * 0.58)
          ..lineTo(w * 0.44, h * 0.58)
          ..quadraticBezierTo(w * 0.28, h * 0.54, w * 0.24, h * 0.16)
          ..close();
        canvas.drawPath(cup, Paint()..color = ArcadePalette.goldBright);
        // Gloss highlight
        canvas.drawLine(
          Offset(w * 0.34, h * 0.23),
          Offset(w * 0.38, h * 0.46),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.65)
            ..strokeWidth = 2.6
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawPath(cup, stroke);
        canvas.drawRect(
          Rect.fromLTWH(w * 0.43, h * 0.58, w * 0.14, h * 0.16),
          Paint()..color = const Color(0xFFEAB308),
        );
        canvas.drawRect(
          Rect.fromLTWH(w * 0.43, h * 0.58, w * 0.14, h * 0.16),
          stroke,
        );
        final baseRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.28, h * 0.74, w * 0.44, h * 0.15),
          const Radius.circular(3.5),
        );
        canvas.drawRRect(baseRect, Paint()..color = const Color(0xFF92400E));
        canvas.drawRRect(baseRect, stroke);
        break;

      case CartoonIconType.medal:
        // Blue & red V-ribbon straps
        final leftRibbon = Path()
          ..moveTo(w * 0.24, h * 0.10)
          ..lineTo(w * 0.42, h * 0.10)
          ..lineTo(w * 0.52, h * 0.42)
          ..lineTo(w * 0.36, h * 0.42)
          ..close();
        final rightRibbon = Path()
          ..moveTo(w * 0.58, h * 0.10)
          ..lineTo(w * 0.76, h * 0.10)
          ..lineTo(w * 0.64, h * 0.42)
          ..lineTo(w * 0.48, h * 0.42)
          ..close();
        canvas.drawPath(leftRibbon, Paint()..color = const Color(0xFF2563EB));
        canvas.drawPath(leftRibbon, stroke);
        canvas.drawPath(rightRibbon, Paint()..color = const Color(0xFFEF4444));
        canvas.drawPath(rightRibbon, stroke);
        // Gold medallion circle
        final mCenter = Offset(w * 0.50, h * 0.62);
        canvas.drawCircle(mCenter, w * 0.28, Paint()..color = const Color(0xFFF59E0B));
        canvas.drawCircle(mCenter, w * 0.22, Paint()..color = ArcadePalette.goldBright);
        canvas.drawCircle(mCenter, w * 0.28, stroke);
        // Star in center
        final star = Path();
        for (int i = 0; i < 10; i++) {
          final r = i.isEven ? w * 0.13 : w * 0.058;
          final a = -pi / 2 + i * pi / 5;
          final pt = Offset(mCenter.dx + cos(a) * r, mCenter.dy + sin(a) * r);
          if (i == 0) {
            star.moveTo(pt.dx, pt.dy);
          } else {
            star.lineTo(pt.dx, pt.dy);
          }
        }
        star.close();
        canvas.drawPath(star, Paint()..color = Colors.white.withValues(alpha: 0.9));
        break;

      case CartoonIconType.store:
        final body = Rect.fromLTWH(w * 0.16, h * 0.42, w * 0.68, h * 0.48);
        canvas.drawRect(body, Paint()..color = const Color(0xFF38BDF8));
        canvas.drawRect(body, stroke);
        final door = Rect.fromLTWH(w * 0.56, h * 0.58, w * 0.18, h * 0.32);
        canvas.drawRect(door, Paint()..color = const Color(0xFF1E3A8A));
        // Red & white striped awning
        final awning = Rect.fromLTWH(w * 0.10, h * 0.22, w * 0.80, h * 0.22);
        canvas.drawRRect(RRect.fromRectAndRadius(awning, const Radius.circular(4)), Paint()..color = const Color(0xFFDC2626));
        canvas.drawRect(Rect.fromLTWH(w * 0.36, h * 0.22, w * 0.14, h * 0.22), Paint()..color = Colors.white);
        canvas.drawRect(Rect.fromLTWH(w * 0.64, h * 0.22, w * 0.14, h * 0.22), Paint()..color = Colors.white);
        canvas.drawRRect(RRect.fromRectAndRadius(awning, const Radius.circular(4)), stroke);
        break;

      case CartoonIconType.palette:
        final pal = Path()
          ..moveTo(w * 0.50, h * 0.14)
          ..cubicTo(w * 0.82, h * 0.14, w * 0.88, h * 0.44, w * 0.78, h * 0.62)
          ..cubicTo(w * 0.72, h * 0.72, w * 0.60, h * 0.62, w * 0.58, h * 0.74)
          ..cubicTo(w * 0.56, h * 0.88, w * 0.30, h * 0.88, w * 0.20, h * 0.72)
          ..cubicTo(w * 0.08, h * 0.52, w * 0.18, h * 0.14, w * 0.50, h * 0.14)
          ..close();
        canvas.drawPath(pal, Paint()..color = const Color(0xFFFDE68A));
        canvas.drawPath(pal, stroke);
        // Vibrant color dabs
        for (final dab in [
          (0.32, 0.36, const Color(0xFFEF4444)),
          (0.52, 0.27, const Color(0xFFF97316)),
          (0.70, 0.38, const Color(0xFF22C55E)),
          (0.66, 0.56, const Color(0xFF3B82F6)),
        ]) {
          canvas.drawCircle(Offset(w * dab.$1, h * dab.$2), w * 0.075, Paint()..color = dab.$3);
        }
        // Thumb hole
        canvas.drawCircle(Offset(w * 0.34, h * 0.64), w * 0.085, Paint()..color = const Color(0xFF0C456E));
        canvas.drawCircle(Offset(w * 0.34, h * 0.64), w * 0.085, stroke);
        break;

      case CartoonIconType.gear:
        final c = Offset(w * 0.5, h * 0.5);
        for (int i = 0; i < 8; i++) {
          canvas.save();
          canvas.translate(c.dx, c.dy);
          canvas.rotate(i * pi / 4);
          final tooth = RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(0, -h * 0.34), width: w * 0.20, height: h * 0.20),
            const Radius.circular(2.5),
          );
          canvas.drawRRect(tooth, Paint()..color = Colors.white);
          canvas.drawRRect(tooth, stroke);
          canvas.restore();
        }
        canvas.drawCircle(c, w * 0.29, Paint()..color = Colors.white);
        canvas.drawCircle(c, w * 0.29, stroke);
        canvas.drawCircle(c, w * 0.12, Paint()..color = ArcadePalette.skyCanvasMid);
        canvas.drawCircle(c, w * 0.12, stroke);
        break;

      case CartoonIconType.infoBubble:
        final rect = Rect.fromLTWH(w * 0.14, h * 0.16, w * 0.72, h * 0.68);
        canvas.drawOval(rect, Paint()..color = const Color(0xFFE0F2FE));
        canvas.drawOval(rect, stroke);
        // Vector 'i' glyph so it never depends on font metrics
        canvas.drawCircle(
          Offset(w * 0.50, h * 0.34),
          w * 0.065,
          Paint()..color = const Color(0xFF0284C7),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(w * 0.50, h * 0.57), width: w * 0.12, height: h * 0.25),
            const Radius.circular(3),
          ),
          Paint()..color = const Color(0xFF0284C7),
        );
        break;

      case CartoonIconType.padlock:
        final shackle = Rect.fromLTWH(w * 0.30, h * 0.14, w * 0.40, h * 0.36);
        canvas.drawArc(
          shackle,
          pi,
          pi,
          false,
          Paint()
            ..color = const Color(0xFFCBD5E1)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 6,
        );
        final body = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.22, h * 0.38, w * 0.56, h * 0.48),
          const Radius.circular(6),
        );
        canvas.drawRRect(body, Paint()..color = ArcadePalette.goldBright);
        canvas.drawRRect(body, stroke);
        canvas.drawCircle(Offset(w * 0.5, h * 0.58), 4.0, Paint()..color = ArcadePalette.inkStroke);
        canvas.drawRect(
          Rect.fromLTWH(w * 0.46, h * 0.60, w * 0.08, h * 0.14),
          Paint()..color = ArcadePalette.inkStroke,
        );
        break;

      case CartoonIconType.guideBook:
        final cover = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.20, h * 0.14, w * 0.60, h * 0.74),
          const Radius.circular(5),
        );
        canvas.drawRRect(cover, Paint()..color = const Color(0xFF22C55E));
        canvas.drawRRect(cover, stroke);
        canvas.drawRect(Rect.fromLTWH(w * 0.20, h * 0.70, w * 0.60, h * 0.14), Paint()..color = Colors.white);
        canvas.drawRect(Rect.fromLTWH(w * 0.20, h * 0.70, w * 0.60, h * 0.14), stroke);
        // Vector '?' glyph on cover
        final qPath = Path()
          ..moveTo(w * 0.40, h * 0.34)
          ..cubicTo(w * 0.40, h * 0.23, w * 0.61, h * 0.23, w * 0.60, h * 0.36)
          ..cubicTo(w * 0.60, h * 0.44, w * 0.50, h * 0.44, w * 0.50, h * 0.51);
        canvas.drawPath(
          qPath,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.2
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawCircle(Offset(w * 0.50, h * 0.60), 2.3, Paint()..color = Colors.white);
        break;

      case CartoonIconType.languageBubbles:
        final r1 = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.08, h * 0.32, w * 0.52, h * 0.46),
          const Radius.circular(9),
        );
        final r2 = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.40, h * 0.14, w * 0.52, h * 0.46),
          const Radius.circular(9),
        );
        canvas.drawRRect(r2, Paint()..color = const Color(0xFFBAE6FD));
        canvas.drawRRect(r2, stroke);
        canvas.drawRRect(r1, Paint()..color = Colors.white);
        canvas.drawRRect(r1, stroke);
        // Vector 'A' inside right bubble
        final aPath = Path()
          ..moveTo(w * 0.57, h * 0.46)
          ..lineTo(w * 0.66, h * 0.25)
          ..lineTo(w * 0.75, h * 0.46)
          ..moveTo(w * 0.60, h * 0.40)
          ..lineTo(w * 0.72, h * 0.40);
        canvas.drawPath(
          aPath,
          Paint()
            ..color = ArcadePalette.inkStroke
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
        // Vector stylized character strokes inside left bubble
        final langLines = Paint()
          ..color = const Color(0xFF0284C7)
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(Offset(w * 0.22, h * 0.46), Offset(w * 0.46, h * 0.46), langLines);
        canvas.drawLine(Offset(w * 0.34, h * 0.42), Offset(w * 0.34, h * 0.64), langLines);
        canvas.drawLine(Offset(w * 0.25, h * 0.62), Offset(w * 0.44, h * 0.52), langLines);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant CartoonIconPainter oldDelegate) => oldDelegate.type != type;
}

/// Top-down floating detailed Propeller/Jet aircraft artwork with 3D shading & ground shadow.
class HeroAirplaneArtPainter extends CustomPainter {
  final Color fuselageColor;
  final Color stripeColor;
  final double angle;

  const HeroAirplaneArtPainter({
    this.fuselageColor = const Color(0xFFF8FAFC),
    this.stripeColor = const Color(0xFFF97316),
    this.angle = 0.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width * 0.5, size.height * 0.52);
    final s = min(size.width, size.height) * 0.44;
    final outline = Paint()
      ..color = ArcadePalette.inkStroke
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeJoin = StrokeJoin.round;

    Path planeOutlinePath(double scale) {
      return Path()
        ..moveTo(0, -s * 0.92 * scale)
        ..cubicTo(s * 0.13 * scale, -s * 0.72 * scale, s * 0.15 * scale, -s * 0.35 * scale, s * 0.17 * scale, -s * 0.25 * scale)
        ..lineTo(s * 1.05 * scale, -s * 0.18 * scale)
        ..lineTo(s * 1.00 * scale, s * 0.16 * scale)
        ..lineTo(s * 0.16 * scale, s * 0.18 * scale)
        ..lineTo(s * 0.10 * scale, s * 0.66 * scale)
        ..lineTo(s * 0.44 * scale, s * 0.74 * scale)
        ..lineTo(s * 0.39 * scale, s * 0.93 * scale)
        ..lineTo(0, s * 0.85 * scale)
        ..lineTo(-s * 0.39 * scale, s * 0.93 * scale)
        ..lineTo(-s * 0.44 * scale, s * 0.74 * scale)
        ..lineTo(-s * 0.10 * scale, s * 0.66 * scale)
        ..lineTo(-s * 0.16 * scale, s * 0.18 * scale)
        ..lineTo(-s * 1.00 * scale, s * 0.16 * scale)
        ..lineTo(-s * 1.05 * scale, -s * 0.18 * scale)
        ..lineTo(-s * 0.17 * scale, -s * 0.25 * scale)
        ..cubicTo(-s * 0.15 * scale, -s * 0.35 * scale, -s * 0.13 * scale, -s * 0.72 * scale, 0, -s * 0.92 * scale)
        ..close();
    }

    // Offset drop shadow
    canvas.save();
    canvas.translate(c.dx + 5, c.dy + 11);
    canvas.rotate(angle);
    canvas.drawPath(planeOutlinePath(0.95), Paint()..color = Colors.black.withValues(alpha: 0.30));
    canvas.restore();

    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(angle);

    // Subtle contrail / exhaust streaks behind wings
    final trailPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.50)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(-s * 0.48, s * 0.24), Offset(-s * 0.48, s * 0.78), trailPaint);
    canvas.drawLine(Offset(s * 0.48, s * 0.24), Offset(s * 0.48, s * 0.78), trailPaint);

    // Wing engine pods
    for (final ex in [-s * 0.48, s * 0.48]) {
      final pod = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(ex, -s * 0.16), width: s * 0.16, height: s * 0.28),
        const Radius.circular(5),
      );
      canvas.drawRRect(pod, Paint()..color = const Color(0xFF94A3B8));
      canvas.drawRRect(pod, outline);
    }

    final shape = planeOutlinePath(1.0);
    canvas.drawPath(
      shape,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            fuselageColor,
            Color.lerp(fuselageColor, const Color(0xFFCBD5E1), 0.55)!,
          ],
        ).createShader(Rect.fromCenter(center: Offset.zero, width: s * 2.1, height: s * 1.9)),
    );

    // Orange wingtip & tail accents
    canvas.drawRect(
      Rect.fromCenter(center: Offset(-s * 0.86, -s * 0.01), width: s * 0.16, height: s * 0.28),
      Paint()..color = stripeColor,
    );
    canvas.drawRect(
      Rect.fromCenter(center: Offset(s * 0.86, -s * 0.01), width: s * 0.16, height: s * 0.28),
      Paint()..color = stripeColor,
    );
    // Nose cone & fuselage racing stripe
    canvas.drawOval(
      Rect.fromCenter(center: Offset(0, -s * 0.77), width: s * 0.22, height: s * 0.24),
      Paint()..color = stripeColor,
    );
    canvas.drawRect(
      Rect.fromCenter(center: Offset(0, s * 0.45), width: s * 0.07, height: s * 0.56),
      Paint()..color = stripeColor,
    );

    // Propeller halo & blades
    canvas.drawOval(
      Rect.fromCenter(center: Offset(0, -s * 0.94), width: s * 0.76, height: s * 0.16),
      Paint()..color = const Color(0xFFFACC15).withValues(alpha: 0.35),
    );
    canvas.drawLine(
      Offset(-s * 0.38, -s * 0.93),
      Offset(s * 0.38, -s * 0.93),
      Paint()
        ..color = const Color(0xFFFACC15)
        ..strokeWidth = 3.6
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(shape, outline);

    // Glossy 3D cockpit canopy
    final canopy = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(0, -s * 0.12), width: s * 0.20, height: s * 0.34),
      const Radius.circular(8),
    );
    canvas.drawRRect(canopy, Paint()..color = const Color(0xFF0F294A));
    canvas.drawLine(
      Offset(-s * 0.04, -s * 0.22),
      Offset(-s * 0.04, -s * 0.02),
      Paint()
        ..color = const Color(0xFF7DD3FC).withValues(alpha: 0.85)
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawRRect(canopy, outline);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant HeroAirplaneArtPainter oldDelegate) =>
      oldDelegate.fuselageColor != fuselageColor ||
      oldDelegate.stripeColor != stripeColor ||
      oldDelegate.angle != angle;
}

/// Top-down floating detailed Car artwork with headlights, racing stripes & drop shadow.
class HeroCarArtPainter extends CustomPainter {
  final Color bodyColor;
  final Color accentColor;
  final double angle;

  const HeroCarArtPainter({
    this.bodyColor = const Color(0xFFEF4444),
    this.accentColor = Colors.white,
    this.angle = 0.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width * 0.5, size.height * 0.52);
    final carH = min(size.width, size.height) * 0.76;
    final carW = carH * 0.52;

    final outline = Paint()
      ..color = ArcadePalette.inkStroke
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;

    canvas.save();
    canvas.translate(c.dx + 4, c.dy + 9);
    canvas.rotate(angle);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: carW, height: carH),
        const Radius.circular(14),
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.28),
    );
    canvas.restore();

    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(angle);

    // Wheels peeking out on sides
    for (final wy in [-carH * 0.28, carH * 0.28]) {
      for (final wx in [-carW * 0.52, carW * 0.52]) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(wx, wy), width: 6, height: carH * 0.20),
            const Radius.circular(2.5),
          ),
          Paint()..color = ArcadePalette.inkStroke,
        );
      }
    }

    final bodyRect = Rect.fromCenter(center: Offset.zero, width: carW, height: carH);
    final bodyRR = RRect.fromRectAndRadius(bodyRect, const Radius.circular(13));
    canvas.drawRRect(
      bodyRR,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(bodyColor, Colors.white, 0.16)!,
            bodyColor,
            Color.lerp(bodyColor, Colors.black, 0.18)!,
          ],
        ).createShader(bodyRect),
    );

    // Twin racing stripes
    canvas.drawRect(
      Rect.fromCenter(center: Offset(-carW * 0.12, 0), width: carW * 0.14, height: carH * 0.94),
      Paint()..color = accentColor.withValues(alpha: 0.92),
    );
    canvas.drawRect(
      Rect.fromCenter(center: Offset(carW * 0.12, 0), width: carW * 0.14, height: carH * 0.94),
      Paint()..color = accentColor.withValues(alpha: 0.92),
    );
    canvas.drawRRect(bodyRR, outline);

    // Rear sport spoiler wing
    final spoilerRR = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(0, carH * 0.41), width: carW * 0.96, height: carH * 0.10),
      const Radius.circular(3),
    );
    canvas.drawRRect(spoilerRR, Paint()..color = Color.lerp(bodyColor, Colors.black, 0.25)!);
    canvas.drawRRect(spoilerRR, outline);

    // Windshield & Cabin Roof with glossy highlight
    final glassRR = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(0, -carH * 0.03), width: carW * 0.72, height: carH * 0.44),
      const Radius.circular(8),
    );
    canvas.drawRRect(glassRR, Paint()..color = const Color(0xFF0F294A));
    canvas.drawLine(
      Offset(-carW * 0.20, -carH * 0.18),
      Offset(carW * 0.10, -carH * 0.12),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.45)
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawRRect(glassRR, outline);

    final roofRR = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(0, carH * 0.05), width: carW * 0.62, height: carH * 0.24),
      const Radius.circular(5),
    );
    canvas.drawRRect(roofRR, Paint()..color = Color.lerp(bodyColor, Colors.white, 0.22)!);
    canvas.drawRRect(roofRR, outline);

    // Soft headlight glow beams
    canvas.drawCircle(
      Offset(-carW * 0.30, -carH * 0.50),
      8.0,
      Paint()..color = const Color(0xFFFEF08A).withValues(alpha: 0.28),
    );
    canvas.drawCircle(
      Offset(carW * 0.30, -carH * 0.50),
      8.0,
      Paint()..color = const Color(0xFFFEF08A).withValues(alpha: 0.28),
    );

    // Headlights & Taillights
    canvas.drawCircle(Offset(-carW * 0.30, -carH * 0.44), 4.2, Paint()..color = const Color(0xFFFEF08A));
    canvas.drawCircle(Offset(carW * 0.30, -carH * 0.44), 4.2, Paint()..color = const Color(0xFFFEF08A));
    canvas.drawCircle(Offset(-carW * 0.30, carH * 0.44), 3.6, Paint()..color = const Color(0xFFDC2626));
    canvas.drawCircle(Offset(carW * 0.30, carH * 0.44), 3.6, Paint()..color = const Color(0xFFDC2626));

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant HeroCarArtPainter oldDelegate) =>
      oldDelegate.bodyColor != bodyColor || oldDelegate.angle != angle;
}

/// Renders a rich illustrated themed map inside a big skewed stage banner
/// (matching Reference Screen 2: colorful islands, sand canyons, river crossings, roads & cars!).
class StageBiomeBannerPainter extends CustomPainter {
  final CarMapLayout layout;
  final int levelNumber;
  final bool isHighway;
  final bool isLocked;

  const StageBiomeBannerPainter({
    required this.layout,
    required this.levelNumber,
    required this.isHighway,
    required this.isLocked,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (isLocked) {
      // Cool desaturated slate for locked banners (like POLAR STATION in Ref Screen 2)
      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xFF6B7280), Color(0xFF525861)],
          ).createShader(Offset.zero & size),
      );
    } else {
      // Assign distinct lively biomes per stage so cards feel rich and varied
      final biomeIndex = (levelNumber + (isHighway ? 0 : 2)) % 4;
      late List<Color> gradient;
      late Color islandColor;
      if (biomeIndex == 0) {
        // Coastal / Tropical Island
        gradient = const [Color(0xFF67D1F5), Color(0xFF47B3DF)];
        islandColor = const Color(0xFF65A30D);
      } else if (biomeIndex == 1) {
        // Emerald Valley Meadow
        gradient = const [Color(0xFF8CC63F), Color(0xFF589C28)];
        islandColor = const Color(0xFF4D7C0F);
      } else if (biomeIndex == 2) {
        // Golden Desert Canyon (just like DESERT CANYON in Ref Screen 2)
        gradient = const [Color(0xFFD6B588), Color(0xFFC29B69)];
        islandColor = const Color(0xFF926036);
      } else {
        // Coastal Harbor Lagoon
        gradient = const [Color(0xFF5EEAD4), Color(0xFF0D9488)];
        islandColor = const Color(0xFF3F6212);
      }

      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: gradient,
          ).createShader(Offset.zero & size),
      );

      // Decorative island / canyon plateau behind road geometry on left half
      canvas.drawCircle(
        Offset(size.width * 0.28, size.height * 0.54),
        size.height * 0.42,
        Paint()..color = islandColor.withValues(alpha: 0.35),
      );
    }

    // Draw scaled miniature authentic road & bay layout cleanly in the left showcase pocket
    const refViewport = Size(400, 760);
    final previewBox = Rect.fromLTWH(6, 8, size.width * 0.42, size.height - 16);
    final uniformScale = min(
      previewBox.width / refViewport.width,
      previewBox.height / refViewport.height,
    ) * 1.38;

    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(
      previewBox.center.dx - refViewport.width * uniformScale * 0.5,
      previewBox.center.dy - refViewport.height * uniformScale * 0.5,
    );
    canvas.scale(uniformScale);

    // Draw road networks
    for (final road in layout.roads) {
      if (road.curveSpine != null && road.curveSpine!.length >= 2) {
        final path = Path()..moveTo(road.curveSpine!.first.dx, road.curveSpine!.first.dy);
        for (int i = 1; i < road.curveSpine!.length; i++) {
          path.lineTo(road.curveSpine![i].dx, road.curveSpine![i].dy);
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = Colors.black.withValues(alpha: isLocked ? 0.28 : 0.45)
            ..style = PaintingStyle.stroke
            ..strokeWidth = (road.halfWidth + 5) * 2
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
        canvas.drawPath(
          path,
          Paint()
            ..color = isLocked ? const Color(0xFF3F444B) : const Color(0xFF1E293B)
            ..style = PaintingStyle.stroke
            ..strokeWidth = road.halfWidth * 2
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      } else {
        canvas.drawRect(
          road.rect,
          Paint()..color = isLocked ? const Color(0xFF3F444B) : const Color(0xFF1E293B),
        );
        if (road.laneDividerX != null && !isLocked) {
          canvas.drawLine(
            Offset(road.laneDividerX!, road.rect.top),
            Offset(road.laneDividerX!, road.rect.bottom),
            Paint()
              ..color = const Color(0xFFFACC15)
              ..strokeWidth = 4,
          );
        }
      }
    }

    if (!isLocked) {
      for (final b in layout.barriers) {
        canvas.drawRect(
          b.rect,
          Paint()
            ..color = b.kind == BarrierKind.river
                ? const Color(0xFF0EA5E9)
                : b.kind == BarrierKind.tree
                    ? const Color(0xFF15803D)
                    : const Color(0xFFF97316),
        );
      }
      for (final slot in layout.parkingSlots) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(slot.rect.inflate(2), const Radius.circular(5)),
          Paint()..color = Colors.white,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(slot.rect, const Radius.circular(3)),
          Paint()..color = slot.colorType.color,
        );
      }
      for (final car in layout.initialPuzzleCars) {
        canvas.drawCircle(car.position, 12, Paint()..color = Colors.white);
        canvas.drawCircle(car.position, 9, Paint()..color = car.colorType.color);
      }
    }
    canvas.restore();

    // Right gradient veil so right-aligned white comic titles pop cleanly even on busy islands
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Colors.transparent,
            Colors.black.withValues(alpha: isLocked ? 0.14 : 0.36),
          ],
          stops: const [0.32, 1.0],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(covariant StageBiomeBannerPainter oldDelegate) =>
      oldDelegate.layout != layout ||
      oldDelegate.isLocked != isLocked ||
      oldDelegate.levelNumber != levelNumber;
}

/// Bottom gold milestone progress bar matching Screen 2 footer!
class BottomMilestoneProgressBar extends StatelessWidget {
  final int earnedCount;
  final int totalCount;

  const BottomMilestoneProgressBar({
    super.key,
    required this.earnedCount,
    required this.totalCount,
  });

  @override
  Widget build(BuildContext context) {
    final progress = totalCount > 0 ? (earnedCount / totalCount).clamp(0.0, 1.0) : 0.0;
    const nodeCount = 10;

    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 6, 22, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LayoutBuilder(
            builder: (context, box) {
              final usable = (box.maxWidth - 68).clamp(0.0, double.infinity);
              final indicatorLeft = usable * progress;
              return SizedBox(
                height: 22,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: indicatorLeft,
                      top: 0,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: ArcadePalette.goldBright,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: ArcadePalette.inkStroke, width: 1.4),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.star_rounded,
                                  size: 11,
                                  color: ArcadePalette.inkStroke,
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  '$earnedCount',
                                  style: const TextStyle(
                                    color: ArcadePalette.inkStroke,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.directions_car_filled_rounded,
                            size: 16,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 2),
          SizedBox(
            height: 12,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  height: 3.5,
                  decoration: BoxDecoration(
                    color: ArcadePalette.inkStroke.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: progress.clamp(0.06, 1.0),
                    child: Container(
                      height: 3.5,
                      decoration: BoxDecoration(
                        color: ArcadePalette.goldBright,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(nodeCount, (i) {
                    final threshold = i / (nodeCount - 1);
                    final reached = progress >= threshold;
                    return Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: reached ? Colors.white : const Color(0xFF94A3B8),
                        shape: BoxShape.circle,
                        border: Border.all(color: ArcadePalette.inkStroke, width: 1.5),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Bold shadowed arcade text helper used by dialog frames.
TextStyle arcadeLogoStyle({
  required double fontSize,
  Color color = Colors.white,
  Color shadowColor = const Color(0xCC040914),
  double letterSpacing = 1.0,
}) {
  return TextStyle(
    color: color,
    fontSize: fontSize,
    fontWeight: FontWeight.w900,
    letterSpacing: letterSpacing,
    height: 1.08,
    shadows: [
      Shadow(color: shadowColor, offset: const Offset(0, 2.5), blurRadius: 0),
    ],
  );
}

/// Top-down ATC Radar & Runway painter for card / preview use.
class MiniRadarHeroPainter extends CustomPainter {
  const MiniRadarHeroPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF0A396B), Color(0xFF0F6BB2)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bgPaint);

    final center = Offset(size.width * 0.5, size.height * 0.5);
    final ringPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.20)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (final r in [24.0, 44.0, 68.0]) {
      canvas.drawCircle(center, r, ringPaint);
    }

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-0.32);
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-52, -9, 104, 18), const Radius.circular(4)),
      Paint()..color = const Color(0xFF0F172A),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant MiniRadarHeroPainter oldDelegate) => false;
}
