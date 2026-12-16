import 'package:flutter/material.dart';
import '../../car_game/presentation/figma_home_art.dart';

/// Data model for a large illustrated mode card in [FigmaModeSelectScaffold].
class FigmaModeCardSpec {
  final String title;
  final CustomPainter artPainter;
  final Color borderColor;
  final Color gradTop;
  final Color gradBottom;
  final Color lipColor;
  final VoidCallback onTap;

  const FigmaModeCardSpec({
    required this.title,
    required this.artPainter,
    required this.borderColor,
    required this.gradTop,
    required this.gradBottom,
    required this.lipColor,
    required this.onTap,
  });
}

/// Shared sky-blue Figma `SELECT GAME MODE` scaffold used by both Airplane ATC
/// and Car Traffic mode selection screens for 1:1 visual consistency.
class FigmaModeSelectScaffold extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<Widget> rightActions;
  final List<FigmaModeCardSpec> cards;

  const FigmaModeSelectScaffold({
    super.key,
    this.title = 'SELECT GAME MODE',
    this.subtitle = 'Choose your challenge.',
    required this.rightActions,
    required this.cards,
  });

  @override
  Widget build(BuildContext context) {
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
                      // Header: Back Button + SELECT GAME MODE + Right Action Coins
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            FigmaBlueHeaderButton(
                              icon: Icons.arrow_back_rounded,
                              tooltip: 'Back',
                              size: 42,
                              onTap: () => Navigator.maybePop(context),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: FigmaHeadingStrokeText(
                                      title,
                                      fontSize: 27,
                                      strokeColor: const Color(0xFF123567),
                                      strokeWidth: 4.8,
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    subtitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Color(0xFF0A3057),
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      height: 1.1,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (rightActions.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              ...rightActions,
                            ],
                          ],
                        ),
                      ),

                      // Three Large Illustrated Mode Cards
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final cardH = ((constraints.maxHeight - 44) / 3)
                                .clamp(188.0, 256.0);

                            return SingleChildScrollView(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                              child: Column(
                                children: List.generate(cards.length, (i) {
                                  final c = cards[i];
                                  return Padding(
                                    padding: EdgeInsets.only(
                                      bottom: i == cards.length - 1 ? 0 : 16,
                                    ),
                                    child: FigmaModeSelectCard(
                                      spec: c,
                                      height: cardH,
                                    ),
                                  );
                                }),
                              ),
                            );
                          },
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
}

/// Chunky blue 3D header utility button matching the Figma Back button.
class FigmaBlueHeaderButton extends StatefulWidget {
  final IconData icon;
  final String tooltip;
  final double size;
  final VoidCallback onTap;

  const FigmaBlueHeaderButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.size = 42,
    required this.onTap,
  });

  @override
  State<FigmaBlueHeaderButton> createState() => _FigmaBlueHeaderButtonState();
}

class _FigmaBlueHeaderButtonState extends State<FigmaBlueHeaderButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: GestureDetector(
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
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF2867AD), Color(0xFF17417D)],
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF163D73), width: 2.0),
            boxShadow: _pressed
                ? null
                : const [
                    BoxShadow(color: Color(0xFF163D73), offset: Offset(0, 3)),
                  ],
          ),
          child: Container(
            margin: const EdgeInsets.all(1),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(9.5),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.30),
                width: 1.0,
              ),
            ),
            child: Icon(
              widget.icon,
              color: Colors.white,
              size: widget.size * 0.54,
            ),
          ),
        ),
      ),
    );
  }
}

/// Tactile 3D illustrated card with 77% top artwork and 23% bold stroked title bar.
class FigmaModeSelectCard extends StatefulWidget {
  final FigmaModeCardSpec spec;
  final double height;

  const FigmaModeSelectCard({
    super.key,
    required this.spec,
    required this.height,
  });

  @override
  State<FigmaModeSelectCard> createState() => _FigmaModeSelectCardState();
}

class _FigmaModeSelectCardState extends State<FigmaModeSelectCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.spec;
    final artHeight = widget.height * 0.77;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        s.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        transform: Matrix4.translationValues(0, _pressed ? 2.5 : 0.0, 0),
        height: widget.height,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [s.gradTop, s.gradBottom],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: s.borderColor, width: 2.0),
          boxShadow: [
            BoxShadow(
              color: s.lipColor,
              offset: Offset(0, _pressed ? 2.0 : 5.0),
            ),
            const BoxShadow(
              color: Color(0x3D103F78),
              offset: Offset(0, 9),
              blurRadius: 16,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: artHeight,
                    child: CustomPaint(painter: s.artPainter),
                  ),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(
                            color: Colors.white.withValues(alpha: 0.30),
                            width: 1.0,
                          ),
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.center,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: FigmaHeadingStrokeText(
                          s.title,
                          fontSize: 30,
                          strokeColor: const Color(0xFF172D56),
                          strokeWidth: 4.8,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.35),
                      width: 1.0,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bold italic stroked heading typography matching Figma mode selection cards.
class FigmaHeadingStrokeText extends StatelessWidget {
  final String text;
  final double fontSize;
  final Color strokeColor;
  final double strokeWidth;
  final double letterSpacing;

  const FigmaHeadingStrokeText(
    this.text, {
    super.key,
    required this.fontSize,
    required this.strokeColor,
    required this.strokeWidth,
    this.letterSpacing = 0.5,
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
      height: 1.0,
    );

    return CustomPaint(
      painter: _StrokeShadowTextPainter(
        text: text,
        strokeStyle: baseStyle.copyWith(
          foreground: Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeWidth
            ..strokeJoin = StrokeJoin.round
            ..color = strokeColor,
        ),
        shadowColor: strokeColor,
        textScaler: MediaQuery.textScalerOf(context),
      ),
      child: Text(
        text,
        maxLines: 1,
        textAlign: TextAlign.center,
        style: baseStyle.copyWith(
          color: Colors.white,
          shadows: [
            Shadow(color: strokeColor, offset: const Offset(0, 3), blurRadius: 0),
          ],
        ),
      ),
    );
  }
}

class _StrokeShadowTextPainter extends CustomPainter {
  final String text;
  final TextStyle strokeStyle;
  final Color shadowColor;
  final TextScaler textScaler;

  const _StrokeShadowTextPainter({
    required this.text,
    required this.strokeStyle,
    required this.shadowColor,
    required this.textScaler,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: strokeStyle),
      textAlign: TextAlign.center,
      maxLines: 1,
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
    )..layout(minWidth: size.width, maxWidth: size.width);

    final y = (size.height - tp.height) * 0.5;
    canvas.save();
    canvas.translate(0, y + 3);
    tp.paint(canvas, Offset.zero);
    canvas.restore();
    tp.paint(canvas, Offset(0, y));
  }

  @override
  bool shouldRepaint(covariant _StrokeShadowTextPainter oldDelegate) =>
      oldDelegate.text != text || oldDelegate.strokeStyle != strokeStyle;
}

