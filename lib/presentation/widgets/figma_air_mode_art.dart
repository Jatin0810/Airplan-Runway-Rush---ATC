import 'dart:math';
import 'package:flutter/material.dart';

enum FigmaAirModeKind { classic, levels, airports }

/// Faithful Flutter CustomPainter translation of Figma `AirModeArt` (`AirModeArt.tsx`,
/// viewBox 420x218) for Classic Mode, Level Challenge, and Airport Select cards.
class FigmaAirModeArtPainter extends CustomPainter {
  final FigmaAirModeKind mode;

  const FigmaAirModeArtPainter(this.mode);

  static const _sceneColors = {
    FigmaAirModeKind.classic: [
      Color(0xFF2865CA),
      Color(0xFF51C8FC),
      Color(0xFFBBF5FF),
    ],
    FigmaAirModeKind.levels: [
      Color(0xFF38266F),
      Color(0xFF6251BC),
      Color(0xFFBA8EED),
    ],
    FigmaAirModeKind.airports: [
      Color(0xFF147F8D),
      Color(0xFF55D3CA),
      Color(0xFFC7F5C2),
    ],
  };

  void _drawSparkle(Canvas canvas, Offset c, double r, Color color) {
    final p = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(p, Paint()..color = color);
  }

  void _drawDashedLine(
    Canvas canvas,
    Path path,
    Color color,
    double strokeWidth,
    double dash,
    double gap,
  ) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    for (final metric in path.computeMetrics()) {
      for (double d = 0; d < metric.length; d += dash + gap) {
        canvas.drawPath(metric.extractPath(d, min(d + dash, metric.length)), paint);
      }
    }
  }

  void _drawClouds(Canvas canvas, Color fill) {
    final p1 = Path()
      ..moveTo(-20, 70)
      ..lineTo(106, 70)
      ..quadraticBezierTo(105, 56, 83, 54)
      ..quadraticBezierTo(81, 40, 64, 39)
      ..quadraticBezierTo(51, 39, 45, 51)
      ..quadraticBezierTo(29, 44, 19, 56)
      ..quadraticBezierTo(-3, 53, -20, 70)
      ..close();
    final p2 = Path()
      ..moveTo(309, 46)
      ..lineTo(443, 46)
      ..lineTo(443, 26)
      ..quadraticBezierTo(424, 14, 407, 26)
      ..quadraticBezierTo(393, 15, 378, 27)
      ..quadraticBezierTo(360, 10, 344, 33)
      ..quadraticBezierTo(325, 30, 309, 46)
      ..close();
    final paintMain = Paint()..color = fill.withValues(alpha: 0.65);
    canvas.drawPath(p1, paintMain);
    canvas.drawPath(p2, paintMain);

    final p3 = Path()
      ..moveTo(-10, 37)
      ..lineTo(91, 37)
      ..quadraticBezierTo(78, 24, 57, 27)
      ..quadraticBezierTo(43, 11, 27, 23)
      ..quadraticBezierTo(8, 19, -10, 37)
      ..close();
    final p4 = Path()
      ..moveTo(266, 77)
      ..lineTo(398, 77)
      ..quadraticBezierTo(384, 66, 367, 70)
      ..quadraticBezierTo(358, 55, 343, 61)
      ..quadraticBezierTo(332, 49, 316, 58)
      ..quadraticBezierTo(300, 56, 290, 67)
      ..quadraticBezierTo(275, 67, 266, 77)
      ..close();
    final paintSoft = Paint()..color = fill.withValues(alpha: 0.42);
    canvas.drawPath(p3, paintSoft);
    canvas.drawPath(p4, paintSoft);
  }

  void _drawJet(
    Canvas canvas, {
    required Offset pos,
    required double angleDeg,
    required double scale,
    required Color accent,
  }) {
    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    canvas.rotate(angleDeg * pi / 180.0);
    canvas.scale(scale);

    Path bodySilhouette() => Path()
      ..moveTo(0, -65)
      ..quadraticBezierTo(15, -62, 15, -21)
      ..lineTo(63, 9)
      ..lineTo(63, 21)
      ..lineTo(14, 13)
      ..lineTo(9, 37)
      ..lineTo(27, 48)
      ..lineTo(27, 57)
      ..lineTo(0, 51)
      ..lineTo(-27, 57)
      ..lineTo(-27, 48)
      ..lineTo(-9, 37)
      ..lineTo(-14, 13)
      ..lineTo(-63, 21)
      ..lineTo(-63, 9)
      ..lineTo(-15, -21)
      ..quadraticBezierTo(-15, -62, 0, -65)
      ..close();

    // Shadow
    canvas.save();
    canvas.translate(3, 8);
    canvas.drawPath(
      bodySilhouette(),
      Paint()..color = const Color(0xFF122954).withValues(alpha: 0.28),
    );
    canvas.restore();

    final outline = Paint()
      ..color = const Color(0xFF214472)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    final shellPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment(1.0, 0.2),
        colors: [
          Color(0xFF75B8ED),
          Color(0xFFF7FEFF),
          Color(0xFFFFFFFF),
          Color(0xFFA5D6FB),
        ],
        stops: [0.0, 0.35, 0.65, 1.0],
      ).createShader(const Rect.fromLTWH(-64, -67, 128, 128));

    // Wings & tail
    final wings = Path()
      ..moveTo(-13, -22)
      ..lineTo(-62, 9)
      ..lineTo(-64, 20)
      ..lineTo(-14, 12)
      ..lineTo(-8, 37)
      ..lineTo(-27, 49)
      ..lineTo(-26, 57)
      ..lineTo(0, 50)
      ..lineTo(26, 57)
      ..lineTo(27, 49)
      ..lineTo(8, 37)
      ..lineTo(14, 12)
      ..lineTo(64, 20)
      ..lineTo(62, 9)
      ..lineTo(13, -22)
      ..close();
    canvas.drawPath(wings, shellPaint);
    canvas.drawPath(wings, outline);

    // Colored wingtips & tailtips
    final tipFill = Paint()..color = accent;
    final tipStroke = Paint()
      ..color = const Color(0xFF214472)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    for (final tip in [
      [const Offset(-62, 9), const Offset(-49, 1), const Offset(-51, 18), const Offset(-64, 20)],
      [const Offset(62, 9), const Offset(49, 1), const Offset(51, 18), const Offset(64, 20)],
      [const Offset(-26, 49), const Offset(-16, 43), const Offset(-18, 55), const Offset(-26, 57)],
      [const Offset(26, 49), const Offset(16, 43), const Offset(18, 55), const Offset(26, 57)],
    ]) {
      final p = Path()
        ..moveTo(tip[0].dx, tip[0].dy)
        ..lineTo(tip[1].dx, tip[1].dy)
        ..lineTo(tip[2].dx, tip[2].dy)
        ..lineTo(tip[3].dx, tip[3].dy)
        ..close();
      canvas.drawPath(p, tipFill);
      canvas.drawPath(p, tipStroke);
    }

    // Wing leading-edge highlight
    final shine = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(-47, 8), const Offset(-18, -7), shine);
    canvas.drawLine(const Offset(47, 8), const Offset(18, -7), shine);

    // Twin engine pods
    for (final ex in [-33.5, 33.5]) {
      final nacelle = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(ex, 4.5), width: 15, height: 25),
        const Radius.circular(7.5),
      );
      canvas.drawRRect(nacelle, shellPaint);
      canvas.drawRRect(
        nacelle,
        Paint()
          ..color = const Color(0xFF345C8D)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.3,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(ex, -3), width: 10, height: 6.4),
        Paint()..color = const Color(0xFF254371),
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(ex, -3), width: 10, height: 6.4),
        Paint()
          ..color = const Color(0xFF81C7EE)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }

    // Fuselage
    final fuselage = Path()
      ..moveTo(0, -67)
      ..cubicTo(11, -66, 16, -43, 16, -24)
      ..cubicTo(17, -1, 12, 30, 6, 46)
      ..quadraticBezierTo(0, 59, -6, 46)
      ..cubicTo(-12, 30, -17, -1, -16, -24)
      ..cubicTo(-16, -43, -11, -66, 0, -67)
      ..close();
    canvas.drawPath(fuselage, shellPaint);
    canvas.drawPath(fuselage, outline);

    // Cockpit glass
    final glass = Path()
      ..moveTo(-11, -36)
      ..quadraticBezierTo(-9, -49, 0, -51)
      ..quadraticBezierTo(9, -49, 11, -36)
      ..quadraticBezierTo(0, -41, -11, -36)
      ..close();
    canvas.drawPath(
      glass,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment(0.8, 1.0),
          colors: [Color(0xFF8FFCFA), Color(0xFF479CCC), Color(0xFF234474)],
          stops: [0.0, 0.51, 1.0],
        ).createShader(const Rect.fromLTWH(-12, -52, 24, 18)),
    );
    canvas.drawPath(
      glass,
      Paint()
        ..color = const Color(0xFF234570)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.9,
    );

    // Fuselage side stripes & tail fin
    final stripe = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.7
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(-12, -25)
        ..quadraticBezierTo(-14, -5, -8, 22),
      stripe,
    );
    canvas.drawPath(
      Path()
        ..moveTo(12, -25)
        ..quadraticBezierTo(14, -5, 8, 22),
      stripe,
    );

    final tailFin = Path()
      ..moveTo(0, 28)
      ..quadraticBezierTo(5, 31, 3.5, 47)
      ..lineTo(-3.5, 47)
      ..quadraticBezierTo(-5, 31, 0, 28)
      ..close();
    canvas.drawPath(tailFin, Paint()..color = accent);
    canvas.drawPath(
      tailFin,
      Paint()
        ..color = const Color(0xFF4473A0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final colors = _sceneColors[mode]!;

    // Sky gradient (0% 100% -> 76% 0%)
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomLeft,
          end: const Alignment(0.52, -1.0),
          colors: colors,
          stops: const [0.0, 0.57, 1.0],
        ).createShader(rect),
    );

    // Cover scaling matching SVG viewBox="0 0 420 218" preserveAspectRatio="xMidYMid slice"
    const vw = 420.0;
    const vh = 218.0;
    final scale = max(size.width / vw, size.height / vh);
    final dx = (size.width - vw * scale) * 0.5;
    final dy = (size.height - vh * scale) * 0.5;

    canvas.save();
    canvas.translate(dx, dy);
    canvas.scale(scale);

    switch (mode) {
      case FigmaAirModeKind.classic:
        _paintClassicScene(canvas);
      case FigmaAirModeKind.levels:
        _paintLevelsScene(canvas);
      case FigmaAirModeKind.airports:
        _paintAirportsScene(canvas);
    }

    canvas.restore();
  }

  void _paintClassicScene(Canvas canvas) {
    canvas.drawCircle(
      const Offset(295, 57),
      62,
      Paint()..color = const Color(0xFFC3F5FF).withValues(alpha: 0.24),
    );
    _drawClouds(canvas, const Color(0xFFE2F9FF));

    // Distant & foreground coastal mountain ridges
    canvas.drawPath(
      Path()
        ..moveTo(0, 131)
        ..lineTo(70, 96)
        ..lineTo(108, 119)
        ..lineTo(158, 91)
        ..lineTo(202, 119)
        ..lineTo(238, 104)
        ..lineTo(298, 129)
        ..lineTo(343, 112)
        ..lineTo(420, 128)
        ..lineTo(420, 218)
        ..lineTo(0, 218)
        ..close(),
      Paint()..color = const Color(0xFF7ED6EC),
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, 145)
        ..lineTo(78, 125)
        ..lineTo(144, 145)
        ..lineTo(212, 122)
        ..lineTo(262, 140)
        ..lineTo(305, 130)
        ..lineTo(420, 149)
        ..lineTo(420, 218)
        ..lineTo(0, 218)
        ..close(),
      Paint()..color = const Color(0xFF50B6D6),
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, 184)
        ..lineTo(162, 143)
        ..lineTo(270, 137)
        ..lineTo(420, 171)
        ..lineTo(420, 218)
        ..lineTo(0, 218)
        ..close(),
      Paint()..color = const Color(0xFF54ABBC),
    );

    // Runway apron & intersecting asphalt runways
    canvas.drawPath(
      Path()
        ..moveTo(23, 218)
        ..lineTo(219, 138)
        ..lineTo(268, 139)
        ..lineTo(386, 218)
        ..lineTo(270, 218)
        ..lineTo(223, 149)
        ..lineTo(121, 218)
        ..close(),
      Paint()..color = const Color(0xFFB1E5DD),
    );
    final runwayPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment(0.29, 1.0),
        colors: [Color(0xFF526F9C), Color(0xFF2B435F)],
      ).createShader(const Rect.fromLTWH(32, 140, 345, 78));
    canvas.drawPath(
      Path()
        ..moveTo(32, 218)
        ..lineTo(221, 140)
        ..lineTo(238, 141)
        ..lineTo(126, 218)
        ..close(),
      runwayPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(256, 140)
        ..lineTo(267, 140)
        ..lineTo(377, 218)
        ..lineTo(310, 218)
        ..close(),
      runwayPaint,
    );

    _drawDashedLine(
      canvas,
      Path()
        ..moveTo(76, 216)
        ..lineTo(222, 144),
      const Color(0xFFD8F5FF),
      2.3,
      10,
      7,
    );
    _drawDashedLine(
      canvas,
      Path()
        ..moveTo(340, 216)
        ..lineTo(264, 144),
      const Color(0xFFD8F5FF),
      2.3,
      10,
      7,
    );

    // Arrival flight arcs
    for (final arc in [
      Path()
        ..moveTo(12, 138)
        ..cubicTo(33, 106, 52, 90, 90, 76),
      Path()
        ..moveTo(113, 165)
        ..cubicTo(138, 130, 148, 123, 176, 106),
      Path()
        ..moveTo(276, 165)
        ..cubicTo(300, 161, 322, 144, 332, 120),
    ]) {
      _drawDashedLine(
        canvas,
        arc,
        const Color(0xFFE1FBFF).withValues(alpha: 0.75),
        2.0,
        5,
        6,
      );
    }

    // Three incoming jets
    _drawJet(
      canvas,
      pos: const Offset(89, 73),
      angleDeg: 65,
      scale: 0.52,
      accent: const Color(0xFF64CFFF),
    );
    _drawJet(
      canvas,
      pos: const Offset(325, 109),
      angleDeg: 27,
      scale: 0.57,
      accent: const Color(0xFFFF7F92),
    );
    _drawJet(
      canvas,
      pos: const Offset(202, 91),
      angleDeg: 38,
      scale: 1.13,
      accent: const Color(0xFFFFAD40),
    );

    _drawSparkle(canvas, const Offset(294, 38), 9, const Color(0xFFF3FFFF));
    _drawSparkle(canvas, const Offset(132, 44), 6, const Color(0xFFF3FFFF));
  }

  void _paintLevelsScene(Canvas canvas) {
    canvas.drawCircle(
      const Offset(287, 72),
      60,
      Paint()..color = const Color(0xFFFFDBEF).withValues(alpha: 0.25),
    );
    _drawClouds(canvas, const Color(0xFFEBD9FF));

    // Purple twilight mountains
    canvas.drawPath(
      Path()
        ..moveTo(0, 133)
        ..lineTo(68, 97)
        ..lineTo(113, 109)
        ..lineTo(172, 89)
        ..lineTo(224, 111)
        ..lineTo(271, 97)
        ..lineTo(334, 115)
        ..lineTo(376, 95)
        ..lineTo(420, 113)
        ..lineTo(420, 218)
        ..lineTo(0, 218)
        ..close(),
      Paint()..color = const Color(0xFF7461B7),
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, 167)
        ..lineTo(74, 140)
        ..lineTo(140, 151)
        ..lineTo(204, 132)
        ..lineTo(278, 149)
        ..lineTo(337, 125)
        ..lineTo(420, 142)
        ..lineTo(420, 218)
        ..lineTo(0, 218)
        ..close(),
      Paint()..color = const Color(0xFF514D9C),
    );

    // 3D floating airport island base slab
    final slab = Path()
      ..moveTo(144, 24)
      ..lineTo(402, 121)
      ..lineTo(402, 132)
      ..lineTo(275, 217)
      ..lineTo(20, 120)
      ..lineTo(20, 108)
      ..close();
    canvas.drawPath(slab, Paint()..color = const Color(0xFF413579));
    canvas.drawPath(
      slab,
      Paint()
        ..color = const Color(0xFF37407B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Isometric airport deck (matrix(.86 .32 -.61 .43 144 24))
    canvas.save();
    canvas.transform(Matrix4(
      0.86, 0.32, 0, 0,
      -0.61, 0.43, 0, 0,
      0, 0, 1, 0,
      144, 24, 0, 1,
    ).storage);

    final deck = RRect.fromRectAndRadius(
      const Rect.fromLTWH(0, 0, 300, 200),
      const Radius.circular(10),
    );
    canvas.drawRRect(
      deck,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment(0.74, 0.97),
          colors: [Color(0xFFB2D5FB), Color(0xFF887AC9)],
        ).createShader(const Rect.fromLTWH(0, 0, 300, 200)),
    );
    canvas.drawRRect(
      deck,
      Paint()
        ..color = const Color(0xFF53539A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0,
    );

    // Perimeter taxiway ring
    canvas.drawRect(
      const Rect.fromLTWH(20, 23, 260, 149),
      Paint()
        ..color = const Color(0xFFA7C5EC)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7.0,
    );

    // Top & bottom parallel runways
    for (final r in const [
      Rect.fromLTWH(12, 27, 274, 31),
      Rect.fromLTWH(12, 140, 274, 33),
    ]) {
      final rr = RRect.fromRectAndRadius(r, const Radius.circular(4));
      canvas.drawRRect(rr, Paint()..color = const Color(0xFF34446C));
      canvas.drawRRect(
        rr,
        Paint()
          ..color = const Color(0xFF5F6D9E)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }
    _drawDashedLine(
      canvas,
      Path()
        ..moveTo(22, 42)
        ..lineTo(276, 42),
      const Color(0xFFFFF0FF),
      3.3,
      12,
      8,
    );
    _drawDashedLine(
      canvas,
      Path()
        ..moveTo(22, 156)
        ..lineTo(276, 156),
      const Color(0xFFFFF0FF),
      3.3,
      12,
      8,
    );

    // Central apron & 3 color-coded checkpoint circles
    canvas.drawRect(const Rect.fromLTWH(31, 82, 237, 42), Paint()..color = const Color(0xFF6977AF));
    canvas.drawRect(
      const Rect.fromLTWH(31, 82, 237, 42),
      Paint()
        ..color = const Color(0xFFC8D3FA)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0,
    );
    final padColors = [
      const Color(0xFF8BE0F7),
      const Color(0xFFF2B7FF),
      const Color(0xFFFFE292),
    ];
    final padXs = [75.0, 151.0, 226.0];
    for (int i = 0; i < 3; i++) {
      final c = Offset(padXs[i], 103);
      canvas.drawCircle(c, 16, Paint()..color = padColors[i]);
      canvas.drawCircle(
        c,
        16,
        Paint()
          ..color = const Color(0xFFEEF3FF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
      canvas.drawCircle(
        c,
        10,
        Paint()
          ..color = const Color(0xFF4E5D96)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );
    }
    canvas.restore();

    // 3D Isometric Terminal Building
    final bOutline = Paint()
      ..color = const Color(0xFF453D7B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeJoin = StrokeJoin.round;
    final roof = Path()
      ..moveTo(122, 71)
      ..lineTo(150, 59)
      ..lineTo(193, 74)
      ..lineTo(165, 89)
      ..close();
    final leftWall = Path()
      ..moveTo(122, 71)
      ..lineTo(122, 84)
      ..lineTo(165, 100)
      ..lineTo(165, 89)
      ..close();
    final rightWall = Path()
      ..moveTo(165, 89)
      ..lineTo(193, 74)
      ..lineTo(193, 87)
      ..lineTo(165, 100)
      ..close();
    final glassWin = Path()
      ..moveTo(130, 77)
      ..lineTo(157, 87)
      ..lineTo(157, 93)
      ..lineTo(130, 83)
      ..close();
    canvas.drawPath(roof, Paint()..color = const Color(0xFFD5DFFF));
    canvas.drawPath(leftWall, Paint()..color = const Color(0xFF6B8CCA));
    canvas.drawPath(rightWall, Paint()..color = const Color(0xFF967AD1));
    canvas.drawPath(glassWin, Paint()..color = const Color(0xFFB8E9FF));
    canvas.drawPath(roof, bOutline);
    canvas.drawPath(leftWall, bOutline);
    canvas.drawPath(rightWall, bOutline);

    // Three jets circling the level platform
    _drawJet(
      canvas,
      pos: const Offset(151, 113),
      angleDeg: 116,
      scale: 0.42,
      accent: const Color(0xFF9DE674),
    );
    _drawJet(
      canvas,
      pos: const Offset(256, 60),
      angleDeg: 69,
      scale: 0.56,
      accent: const Color(0xFFFFB850),
    );
    _drawJet(
      canvas,
      pos: const Offset(291, 154),
      angleDeg: 115,
      scale: 0.45,
      accent: const Color(0xFFEC8CF5),
    );
  }

  void _paintAirportsScene(Canvas canvas) {
    canvas.drawCircle(
      const Offset(324, 45),
      30,
      Paint()..color = const Color(0xFFFFF1AB).withValues(alpha: 0.90),
    );
    _drawClouds(canvas, const Color(0xFFE9FFEA));

    // Coastal teal mountains & rolling turf
    canvas.drawPath(
      Path()
        ..moveTo(0, 119)
        ..lineTo(66, 63)
        ..lineTo(93, 82)
        ..lineTo(118, 62)
        ..lineTo(187, 114)
        ..lineTo(241, 86)
        ..lineTo(278, 100)
        ..lineTo(329, 74)
        ..lineTo(420, 114)
        ..lineTo(420, 218)
        ..lineTo(0, 218)
        ..close(),
      Paint()..color = const Color(0xFF45A7A8),
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, 137)
        ..lineTo(65, 104)
        ..lineTo(110, 126)
        ..lineTo(183, 102)
        ..lineTo(226, 121)
        ..lineTo(280, 104)
        ..lineTo(331, 124)
        ..lineTo(420, 113)
        ..lineTo(420, 218)
        ..lineTo(0, 218)
        ..close(),
      Paint()..color = const Color(0xFF75C6A6),
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, 147)
        ..quadraticBezierTo(92, 122, 179, 134)
        ..quadraticBezierTo(266, 146, 420, 124)
        ..lineTo(420, 218)
        ..lineTo(0, 218)
        ..close(),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment(0.24, 1.0),
          colors: [Color(0xFFA8E68E), Color(0xFF48A87E)],
        ).createShader(const Rect.fromLTWH(0, 122, 420, 96)),
    );

    // Perspective Airport Runway
    canvas.drawPath(
      Path()
        ..moveTo(-32, 194)
        ..lineTo(285, 129)
        ..lineTo(336, 134)
        ..lineTo(199, 218)
        ..lineTo(-26, 218)
        ..close(),
      Paint()..color = const Color(0xFFBFD9B3),
    );
    canvas.drawPath(
      Path()
        ..moveTo(-17, 197)
        ..lineTo(288, 131)
        ..lineTo(326, 135)
        ..lineTo(189, 218)
        ..lineTo(-18, 218)
        ..close(),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment(0.29, 1.0),
          colors: [Color(0xFF526F9C), Color(0xFF2B435F)],
        ).createShader(const Rect.fromLTWH(-18, 131, 345, 87)),
    );
    _drawDashedLine(
      canvas,
      Path()
        ..moveTo(14, 217)
        ..lineTo(310, 134),
      const Color(0xFFFFF9D7),
      2.7,
      13,
      9,
    );

    // Runway edge lighting beacons
    final beaconPaint = Paint()..color = const Color(0xFFFFE898);
    for (final pt in const [
      Offset(263, 162),
      Offset(243, 174),
      Offset(223, 186),
      Offset(203, 198),
    ]) {
      canvas.drawCircle(pt, 2.2, beaconPaint);
    }

    // 3D Terminal Complex & ATC Control Tower
    final tOutline = Paint()
      ..color = const Color(0xFF22616C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeJoin = StrokeJoin.round;

    final glassGrad = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment(0.8, 1.0),
        colors: [Color(0xFF8FFCFA), Color(0xFF479CCC), Color(0xFF234474)],
      ).createShader(const Rect.fromLTWH(125, 45, 210, 80));

    // Terminal shadow + body + roof + glass strip
    canvas.drawPath(
      Path()
        ..moveTo(177, 113)
        ..lineTo(226, 94)
        ..lineTo(342, 105)
        ..lineTo(297, 134)
        ..lineTo(177, 130)
        ..close(),
      Paint()..color = const Color(0xFF195D63).withValues(alpha: 0.26),
    );
    final termFront = const Rect.fromLTWH(180, 96, 114, 29);
    canvas.drawRect(termFront, Paint()..color = const Color(0xFFE4F5DA));
    canvas.drawRect(termFront, tOutline);

    final termSide = Path()
      ..moveTo(294, 96)
      ..lineTo(332, 80)
      ..lineTo(332, 108)
      ..lineTo(294, 125)
      ..close();
    canvas.drawPath(termSide, Paint()..color = const Color(0xFF82BEA6));
    canvas.drawPath(termSide, tOutline);

    final termRoof = Path()
      ..moveTo(180, 96)
      ..lineTo(219, 70)
      ..lineTo(332, 80)
      ..lineTo(294, 96)
      ..close();
    canvas.drawPath(termRoof, Paint()..color = const Color(0xFFE8FFEF));
    canvas.drawPath(termRoof, tOutline);

    canvas.drawRect(const Rect.fromLTWH(187, 101, 101, 13), glassGrad);
    canvas.drawRect(const Rect.fromLTWH(187, 101, 101, 13), tOutline);

    // Tall ATC Tower
    final towerBase = Path()
      ..moveTo(133, 137)
      ..lineTo(162, 137)
      ..lineTo(169, 126)
      ..lineTo(140, 126)
      ..close();
    canvas.drawPath(towerBase, Paint()..color = const Color(0xFF337B79));
    canvas.drawPath(towerBase, tOutline);

    final shaft = Path()
      ..moveTo(137, 127)
      ..lineTo(141, 66)
      ..lineTo(159, 66)
      ..lineTo(164, 127)
      ..close();
    canvas.drawPath(shaft, Paint()..color = const Color(0xFFEAF7DB));
    canvas.drawPath(shaft, tOutline);

    final towerCab = Path()
      ..moveTo(135, 67)
      ..lineTo(165, 67)
      ..lineTo(177, 47)
      ..lineTo(125, 47)
      ..close();
    canvas.drawPath(towerCab, glassGrad);
    canvas.drawPath(towerCab, tOutline);

    final towerCap = Path()
      ..moveTo(125, 47)
      ..lineTo(134, 38)
      ..lineTo(167, 38)
      ..lineTo(177, 47)
      ..close();
    canvas.drawPath(towerCap, Paint()..color = const Color(0xFFFFCA63));
    canvas.drawPath(towerCap, tOutline);

    canvas.drawLine(const Offset(149, 38), const Offset(149, 23), tOutline);
    canvas.drawCircle(const Offset(149, 22), 3.2, Paint()..color = const Color(0xFFFF8D62));
    canvas.drawCircle(const Offset(149, 22), 3.2, tOutline);

    // Stylized green trees
    final treeFill = Paint()..color = const Color(0xFF4BA47B);
    final treeStroke = Paint()
      ..color = const Color(0xFF347E70)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    for (final tr in const [
      (Offset(100, 138), 10.0),
      (Offset(112, 141), 7.0),
      (Offset(349, 116), 8.0),
      (Offset(363, 112), 10.0),
      (Offset(376, 117), 7.0),
    ]) {
      canvas.drawCircle(tr.$1, tr.$2, treeFill);
      canvas.drawCircle(tr.$1, tr.$2, treeStroke);
    }

    // Incoming aircraft
    _drawJet(
      canvas,
      pos: const Offset(160, 177),
      angleDeg: 75,
      scale: 0.55,
      accent: const Color(0xFFFFBD52),
    );
  }

  @override
  bool shouldRepaint(covariant FigmaAirModeArtPainter oldDelegate) =>
      oldDelegate.mode != mode;
}

