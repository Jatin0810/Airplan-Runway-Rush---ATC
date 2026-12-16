import 'package:flutter/material.dart';
import '../../core/constants/app_strings.dart';
import '../../data/repositories/level_repository.dart';
import '../../presentation/screens/main_menu_screen.dart';
import '../../presentation/widgets/app_logo_badge.dart';
import '../data/car_progress_manager.dart';
import 'car_game_ui_kit.dart';
import 'car_level_select_screen.dart';
import 'car_main_menu_screen.dart';
import 'figma_home_art.dart';
import 'game_settings_screen.dart';

/// Home Screen designed to match the uploaded Figma layout (`ROUTE BLITZ` sky
/// backdrop, stacked hero arena cards `01`/`02` with rich vector art and
/// 3D `PLAY NOW` buttons, and floating 3-tab bottom dock), preserving all
/// existing app navigation and career progress logic.
class GameHubScreen extends StatefulWidget {
  const GameHubScreen({super.key});

  @override
  State<GameHubScreen> createState() => _GameHubScreenState();
}

class _GameHubScreenState extends State<GameHubScreen> {
  int _selectedNavIndex = 0;

  void _openAirMode() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const MainMenuScreen()),
    ).then((_) {
      if (mounted) setState(() {});
    });
  }

  void _openCarMode() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CarMainMenuScreen()),
    ).then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final airProgress = GameProgressManager();
    final carProgress = CarProgressManager();

    return Scaffold(
      backgroundColor: const Color(0xFF228FDF),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment(-0.65, -1.0),
            end: Alignment(0.65, 1.0),
            colors: [
              Color(0xFF228FDF),
              Color(0xFF6ADCFA),
              Color(0xFF27A7E4),
            ],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const IgnorePointer(
              child: CustomPaint(painter: FigmaSkyDecorPainter()),
            ),
            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 458),
                  child: Column(
                    children: [
                      // 1. Figma Header Lockup (Logo + Two-Tone Italic ROUTE BLITZ + Navy Ribbon)
                      const Padding(
                        padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
                        child: _FigmaHomeHeader(),
                      ),

                      // 2. Arena Section ("CHOOSE YOUR ARENA" + Cards 01 & 02)
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final isCompactHeight = constraints.maxHeight < 460;
                            final cardHeight = isCompactHeight
                                ? 188.0
                                : (constraints.maxHeight * 0.415).clamp(184.0, 224.0);

                            return SingleChildScrollView(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minHeight: (constraints.maxHeight - 18)
                                      .clamp(0.0, double.infinity),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const _FigmaSectionHeading(
                                      title: AppStrings.chooseArena,
                                    ),
                                    const SizedBox(height: 14),
                                    _FigmaArenaCard(
                                      height: cardHeight,
                                      numberLabel: '01',
                                      tagLabel: 'SKY CONTROL',
                                      tagIcon: Icons.flight_rounded,
                                      titleLines: 'AIRPLANE\nGAME',
                                      isAir: true,
                                      stats: [
                                        ('LVL', '${airProgress.highestUnlockedLevel}'),
                                        ('BEST', '${airProgress.classicHighScore}'),
                                      ],
                                      artPainter: const FigmaAirCardPainter(),
                                      onPlay: _openAirMode,
                                    ),
                                    const SizedBox(height: 16),
                                    _FigmaArenaCard(
                                      height: cardHeight,
                                      numberLabel: '02',
                                      tagLabel: 'STREET PUZZLE',
                                      tagIcon: Icons.add_road_rounded,
                                      titleLines: 'CAR PARKING\nGAME',
                                      isAir: false,
                                      stats: [
                                        ('PUZZLE', '${carProgress.unlockedPuzzleLevel}'),
                                        ('HWY', '${carProgress.unlockedHighwayLevel}'),
                                      ],
                                      artPainter: const FigmaRoadCardPainter(),
                                      onPlay: _openCarMode,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),

                      // 3. Figma 3-Tab Bottom Navigation Dock
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                        child: _FigmaBottomNavBar(
                          selectedIndex: _selectedNavIndex,
                          items: [
                            _FigmaNavSpec(
                              label: 'RECORDS',
                              iconKind: FigmaNavIconKind.records,
                              onTap: () {
                                setState(() => _selectedNavIndex = 0);
                                _showRecordsDialog(airProgress, carProgress);
                              },
                            ),
                            _FigmaNavSpec(
                              label: 'STAGES',
                              iconKind: FigmaNavIconKind.stages,
                              onTap: () {
                                setState(() => _selectedNavIndex = 1);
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
                            _FigmaNavSpec(
                              label: 'SETTINGS',
                              iconKind: FigmaNavIconKind.settings,
                              onTap: () {
                                setState(() => _selectedNavIndex = 2);
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const GameSettingsScreen(),
                                  ),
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
            ),
          ],
        ),
      ),
    );
  }

  void _showRecordsDialog(GameProgressManager air, CarProgressManager car) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 380, maxHeight: 500),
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
              const _FigmaStrokedLabel(
                'CAREER RECORDS',
                fontSize: 22,
                strokeColor: Color(0xFF0B234B),
                strokeWidth: 4.0,
              ),
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _recordLine('Airplane Stage Unlocked', 'LVL ${air.highestUnlockedLevel}'),
                      _recordLine('Airplane Classic Best', '${air.classicHighScore}'),
                      _recordLine('Car Highway Stage', 'LVL ${car.unlockedHighwayLevel}'),
                      _recordLine('Car Puzzle Stage', 'LVL ${car.unlockedPuzzleLevel}'),
                      _recordLine('Car Endless Best', '${car.endlessBestScore}'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              SkewArcadeButton(
                label: 'CLOSE',
                backgroundColor: const Color(0xFFFFAE32),
                textColor: Colors.white,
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

/// Top Figma Header: 68px AppLogoBadge + Two-Tone Italic `ROUTE BLITZ` + dark navy pill.
class _FigmaHomeHeader extends StatelessWidget {
  const _FigmaHomeHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [
              BoxShadow(color: Color(0xFF093D80), offset: Offset(0, 4)),
            ],
          ),
          child: const AppLogoBadge(
            size: 66,
            borderWidth: 2.4,
            shadowOffset: 0,
          ),
        ),
        const SizedBox(width: 14),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: _FigmaTwoToneWordmark(),
              ),
              const SizedBox(height: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF113A73),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    AppStrings.hubSubtitle,
                    maxLines: 1,
                    style: TextStyle(
                      color: Color(0xFFFFEFAB),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                      height: 1.0,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FigmaTwoToneWordmark extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final fontFamily = DefaultTextStyle.of(context).style.fontFamily;
    final baseStyle = TextStyle(
      fontFamily: fontFamily,
      fontSize: 35,
      fontWeight: FontWeight.w900,
      fontStyle: FontStyle.italic,
      letterSpacing: -0.4,
      height: 0.96,
    );

    const spanContent = [
      TextSpan(text: 'ROUTE ', style: TextStyle(color: Colors.white)),
      TextSpan(text: 'BLITZ', style: TextStyle(color: Color(0xFFFFE16B))),
    ];

    return CustomPaint(
      painter: _RichStrokePainter(
        span: TextSpan(
          style: baseStyle.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 7.2
              ..strokeJoin = StrokeJoin.round
              ..color = const Color(0xFF123567),
          ),
          children: const [
            TextSpan(text: 'ROUTE '),
            TextSpan(text: 'BLITZ'),
          ],
        ),
        shadowOffset: const Offset(0, 4.5),
        shadowColor: const Color(0xFF123567),
        textScaler: MediaQuery.textScalerOf(context),
      ),
      child: Text.rich(
        TextSpan(style: baseStyle, children: spanContent),
        maxLines: 1,
      ),
    );
  }
}

class _FigmaStrokedLabel extends StatelessWidget {
  final String text;
  final double fontSize;
  final Color strokeColor;
  final double strokeWidth;
  final double letterSpacing;
  final double lineHeight;
  final Offset shadowOffset;
  final TextAlign textAlign;
  final int maxLines;

  const _FigmaStrokedLabel(
    this.text, {
    required this.fontSize,
    required this.strokeColor,
    this.strokeWidth = 4.0,
    this.letterSpacing = 0.4,
    this.lineHeight = 1.0,
    this.shadowOffset = const Offset(0, 3),
    this.textAlign = TextAlign.center,
    this.maxLines = 2,
  });

  @override
  Widget build(BuildContext context) {
    final fontFamily = DefaultTextStyle.of(context).style.fontFamily;
    final baseStyle = TextStyle(
      fontFamily: fontFamily,
      fontSize: fontSize,
      fontWeight: FontWeight.w900,
      fontStyle: FontStyle.italic,
      letterSpacing: letterSpacing,
      height: lineHeight,
    );

    return CustomPaint(
      painter: _RichStrokePainter(
        span: TextSpan(
          text: text,
          style: baseStyle.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = strokeWidth
              ..strokeJoin = StrokeJoin.round
              ..color = strokeColor,
          ),
        ),
        shadowOffset: shadowOffset,
        shadowColor: strokeColor,
        textAlign: textAlign,
        maxLines: maxLines,
        textScaler: MediaQuery.textScalerOf(context),
      ),
      child: Text(
        text,
        textAlign: textAlign,
        maxLines: maxLines,
        style: baseStyle.copyWith(
          color: Colors.white,
          shadows: [
            Shadow(color: strokeColor, offset: shadowOffset, blurRadius: 0),
          ],
        ),
      ),
    );
  }
}

class _RichStrokePainter extends CustomPainter {
  final TextSpan span;
  final Offset shadowOffset;
  final Color shadowColor;
  final TextAlign textAlign;
  final int maxLines;
  final TextScaler textScaler;

  const _RichStrokePainter({
    required this.span,
    required this.shadowOffset,
    required this.shadowColor,
    this.textAlign = TextAlign.center,
    this.maxLines = 2,
    required this.textScaler,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final tp = TextPainter(
      text: span,
      textAlign: textAlign,
      maxLines: maxLines,
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
    )..layout(minWidth: size.width, maxWidth: size.width);

    // Paint solid offset drop shadow stroke first, then crisp outline stroke
    final yOffset = (size.height - tp.height) * 0.5;
    canvas.save();
    canvas.translate(shadowOffset.dx, shadowOffset.dy + yOffset);
    tp.paint(canvas, Offset.zero);
    canvas.restore();

    tp.paint(canvas, Offset(0, yOffset));
  }

  @override
  bool shouldRepaint(covariant _RichStrokePainter oldDelegate) =>
      oldDelegate.span != span || oldDelegate.shadowOffset != shadowOffset;
}

class _FigmaSectionHeading extends StatelessWidget {
  final String title;

  const _FigmaSectionHeading({required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _skewedBar(leftToRight: true),
        const SizedBox(width: 8),
        const SizedBox(
          width: 12,
          height: 12,
          child: CustomPaint(painter: _FourPointStarPainter(Color(0xFFFFF1AD))),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: _FigmaStrokedLabel(
              title,
              fontSize: 21,
              strokeColor: const Color(0xFF124976),
              strokeWidth: 4.5,
              letterSpacing: 0.7,
              shadowOffset: const Offset(0, 2.8),
              maxLines: 1,
            ),
          ),
        ),
        const SizedBox(width: 8),
        const SizedBox(
          width: 12,
          height: 12,
          child: CustomPaint(painter: _FourPointStarPainter(Color(0xFFFFF1AD))),
        ),
        const SizedBox(width: 8),
        _skewedBar(leftToRight: false),
      ],
    );
  }

  Widget _skewedBar({required bool leftToRight}) {
    return Transform(
      alignment: Alignment.center,
      transform: Matrix4.skewX(-0.48),
      child: Container(
        width: 32,
        height: 3,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(3),
          gradient: LinearGradient(
            colors: leftToRight
                ? [Colors.transparent, const Color(0xFFE0F8FF)]
                : [const Color(0xFFE0F8FF), Colors.transparent],
          ),
        ),
      ),
    );
  }
}

class _FourPointStarPainter extends CustomPainter {
  final Color color;

  const _FourPointStarPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width * 0.5, size.height * 0.5);
    final r = size.shortestSide * 0.5;
    final p = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(p, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _FourPointStarPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _FigmaArenaCard extends StatefulWidget {
  final double height;
  final String numberLabel;
  final String tagLabel;
  final IconData tagIcon;
  final String titleLines;
  final bool isAir;
  final List<(String, String)> stats;
  final CustomPainter artPainter;
  final VoidCallback onPlay;

  const _FigmaArenaCard({
    required this.height,
    required this.numberLabel,
    required this.tagLabel,
    required this.tagIcon,
    required this.titleLines,
    required this.isAir,
    required this.stats,
    required this.artPainter,
    required this.onPlay,
  });

  @override
  State<_FigmaArenaCard> createState() => _FigmaArenaCardState();
}

class _FigmaArenaCardState extends State<_FigmaArenaCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final air = widget.isAir;
    final borderColor = air ? const Color(0xFF9CDEFF) : const Color(0xFFA2E8A1);
    final bgColor = air ? const Color(0xFF13468B) : const Color(0xFF115F4E);
    final lipShadow = air ? const Color(0xFF104689) : const Color(0xFF16594E);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onPlay();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        transform: Matrix4.translationValues(0, _pressed ? 2.0 : 0.0, 0),
        height: widget.height,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: borderColor, width: 2.0),
          boxShadow: [
            BoxShadow(color: lipShadow, offset: Offset(0, _pressed ? 3 : 6)),
            const BoxShadow(
              color: Color(0x5007477C),
              offset: Offset(0, 11),
              blurRadius: 16,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Right-aligned Figma SVG-derived custom artwork
              CustomPaint(painter: widget.artPainter),

              // Subtle white inner ring matching Figma `ring-1 ring-white/25 ring-inset`
              IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.22),
                      width: 1.0,
                    ),
                  ),
                ),
              ),

              // Top-right 01 / 02 number badge
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xBF122E54),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.40),
                      width: 1.2,
                    ),
                  ),
                  child: Text(
                    widget.numberLabel,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ),

              // Left content stack: Tag pill + 2-line italic title + Stat chips + PLAY NOW button
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.max,
                  children: [
                    // Tag Pill (SKY CONTROL / STREET PUZZLE)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: air ? const Color(0xFF092E69) : const Color(0xFF083C32),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            widget.tagIcon,
                            size: 13,
                            color: air
                                ? const Color(0xFFC1F1FF)
                                : const Color(0xFFDBFBB9),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            widget.tagLabel,
                            style: TextStyle(
                              color: air
                                  ? const Color(0xFFC1F1FF)
                                  : const Color(0xFFDBFBB9),
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Bold 2-line italic stacked card title
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: _FigmaStrokedLabel(
                          widget.titleLines,
                          fontSize: 30,
                          strokeColor: const Color(0xFF153A50),
                          strokeWidth: 4.4,
                          letterSpacing: -0.2,
                          lineHeight: 0.90,
                          shadowOffset: const Offset(0, 3),
                          textAlign: TextAlign.left,
                          maxLines: 2,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Stat chips (LVL / BEST & PUZZLE / HWY)
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: widget.stats.map((stat) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: air
                                ? const Color(0xFF153E78)
                                : const Color(0xFF10493A),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: air
                                  ? const Color(0xFF659DDE)
                                  : const Color(0xFF65A88A),
                              width: 1.0,
                            ),
                          ),
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: '${stat.$1} ',
                                  style: TextStyle(
                                    color: air
                                        ? const Color(0xFFE3F6FF)
                                        : const Color(0xFFEFFFD6),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                                TextSpan(
                                  text: stat.$2,
                                  style: TextStyle(
                                    color: air
                                        ? const Color(0xFFFFDA73)
                                        : const Color(0xFFDCF883),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),

                    // Glossy 3D Figma PLAY NOW button
                    _FigmaPlayNowButton(
                      isAir: air,
                      onTap: widget.onPlay,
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
}

class _FigmaPlayNowButton extends StatefulWidget {
  final bool isAir;
  final VoidCallback onTap;

  const _FigmaPlayNowButton({required this.isAir, required this.onTap});

  @override
  State<_FigmaPlayNowButton> createState() => _FigmaPlayNowButtonState();
}

class _FigmaPlayNowButtonState extends State<_FigmaPlayNowButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final air = widget.isAir;
    final gradColors = air
        ? const [Color(0xFFFFEB82), Color(0xFFFFAE32)]
        : const [Color(0xFFEDFF9C), Color(0xFF9BD946)];
    final borderColor = air ? const Color(0xFFFFE18A) : const Color(0xFFE8FF9E);
    final textColor = air ? const Color(0xFF392307) : const Color(0xFF183913);
    final lipColor = air ? const Color(0xFFAF5B21) : const Color(0xFF4E891D);
    final ambientShadow = air ? const Color(0xA1052D65) : const Color(0xB0093E38);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 70),
        transform: Matrix4.translationValues(0, _pressed ? 2.0 : 0.0, 0),
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 13),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: gradColors,
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor, width: 1.2),
          boxShadow: _pressed
              ? null
              : [
                  BoxShadow(color: lipColor, offset: const Offset(0, 4)),
                  BoxShadow(
                    color: ambientShadow,
                    offset: const Offset(0, 7),
                    blurRadius: 10,
                  ),
                ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              top: 2.5,
              left: 0,
              right: 0,
              child: Container(
                height: 1.2,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.70),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.play_arrow_rounded, color: textColor, size: 20),
                const SizedBox(width: 5),
                Text(
                  AppStrings.playNow,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    fontStyle: FontStyle.italic,
                    letterSpacing: 0.6,
                    height: 1.0,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FigmaNavSpec {
  final String label;
  final FigmaNavIconKind iconKind;
  final VoidCallback onTap;

  const _FigmaNavSpec({
    required this.label,
    required this.iconKind,
    required this.onTap,
  });
}

class _FigmaBottomNavBar extends StatelessWidget {
  final int selectedIndex;
  final List<_FigmaNavSpec> items;

  const _FigmaBottomNavBar({
    required this.selectedIndex,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF174E93), Color(0xFF112F66)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFF88D9FF), width: 2.0),
        boxShadow: const [
          BoxShadow(color: Color(0xFF133D77), offset: Offset(0, 5)),
          BoxShadow(
            color: Color(0x52083D79),
            offset: Offset(0, 9),
            blurRadius: 16,
          ),
        ],
      ),
      child: Row(
        children: List.generate(items.length, (idx) {
          final spec = items[idx];
          final active = idx == selectedIndex;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: spec.onTap,
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 1),
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
                decoration: BoxDecoration(
                  color: active ? const Color(0xFF2864A8) : Colors.transparent,
                  borderRadius: BorderRadius.circular(15),
                  border: active
                      ? Border.all(color: const Color(0xFF9BDAFF), width: 1.1)
                      : null,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 30,
                      height: 30,
                      child: CustomPaint(
                        painter: FigmaNavIconPainter(spec.iconKind),
                      ),
                    ),
                    const SizedBox(height: 3),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        spec.label,
                        maxLines: 1,
                        style: TextStyle(
                          color: active
                              ? const Color(0xFFFFEB97)
                              : const Color(0xFFF0F8FF),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
