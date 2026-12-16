import 'dart:math';
import 'package:flutter/material.dart';

enum FigmaCarModeKind { highway, parking, endless }

/// Faithful 2D cartoon vector scene painter (`420x218` viewBox) matching the
/// Figma `AirModeArt` aesthetic for Highway Rush, Parking Puzzle, and Endless Highway.
class FigmaCarModeArtPainter extends CustomPainter {
  final FigmaCarModeKind mode;

  const FigmaCarModeArtPainter(this.mode);

  static const _sceneColors = {
    FigmaCarModeKind.highway: [
      Color(0xFFC2410C),
      Color(0xFFFB923C),
      Color(0xFFFDE68A),
    ],
    FigmaCarModeKind.parking: [
      Color(0xFF147F8D),
      Color(0xFF55D3CA),
      Color(0xFFD9F99D),
    ],
    FigmaCarModeKind.endless: [
      Color(0xFF2865CA),
      Color(0xFF51C8FC),
      Color(0xFFBBF5FF),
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

  void _drawDashed(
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
    for (final m in path.computeMetrics()) {
      for (double d = 0; d < m.length; d += dash + gap) {
        canvas.drawPath(m.extractPath(d, min(d + dash, m.length)), paint);
      }
    }
  }

  void _drawClouds(Canvas canvas, Color fill) {
    final p1 = Path()
      ..moveTo(-20, 62)
      ..lineTo(106, 62)
      ..quadraticBezierTo(105, 48, 83, 46)
      ..quadraticBezierTo(81, 32, 64, 31)
      ..quadraticBezierTo(51, 31, 45, 43)
      ..quadraticBezierTo(29, 36, 19, 48)
      ..quadraticBezierTo(-3, 45, -20, 62)
      ..close();
    final p2 = Path()
      ..moveTo(309, 44)
      ..lineTo(440, 44)
      ..lineTo(440, 24)
      ..quadraticBezierTo(421, 12, 404, 24)
      ..quadraticBezierTo(390, 13, 375, 25)
      ..quadraticBezierTo(357, 8, 341, 31)
      ..quadraticBezierTo(322, 28, 309, 44)
      ..close();
    final paintMain = Paint()..color = fill.withValues(alpha: 0.62);
    canvas.drawPath(p1, paintMain);
    canvas.drawPath(p2, paintMain);
  }

  /// Detailed Figma-style top-down sport coupe with shadow, wheels, stripes, glass & lights.
  void _drawSportCar(
    Canvas canvas, {
    required Offset pos,
    required double angleDeg,
    required double scale,
    required Color bodyDark,
    required Color bodyMid,
    required Color bodyHighlight,
    Color stripeColor = const Color(0xFFFFF3CF),
    bool withHeadlightCone = false,
  }) {
    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    canvas.rotate(angleDeg * pi / 180.0);
    canvas.scale(scale);

    if (withHeadlightCone) {
      final cone = Path()
        ..moveTo(-22, -68)
        ..lineTo(-56, -155)
        ..lineTo(56, -155)
        ..lineTo(22, -68)
        ..close();
      canvas.drawPath(
        cone,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [
              const Color(0xFFFFF6AE).withValues(alpha: 0.42),
              const Color(0xFFFFF6AE).withValues(alpha: 0.0),
            ],
          ).createShader(const Rect.fromLTWH(-60, -160, 120, 100)),
      );
    }

    Path bodySilhouette() => Path()
      ..moveTo(-34, -58)
      ..quadraticBezierTo(-33, -76, -12, -80)
      ..lineTo(12, -80)
      ..quadraticBezierTo(33, -76, 34, -58)
      ..lineTo(37, 41)
      ..quadraticBezierTo(36, 69, 20, 76)
      ..lineTo(-20, 76)
      ..quadraticBezierTo(-36, 69, -37, 41)
      ..close();

    // Ground drop shadow
    canvas.save();
    canvas.translate(8, 10);
    canvas.drawPath(
      bodySilhouette(),
      Paint()..color = const Color(0xFF102D3D).withValues(alpha: 0.52),
    );
    canvas.restore();

    // Tires
    final tireFill = Paint()..color = const Color(0xFF14283A);
    final tireStroke = Paint()
      ..color = const Color(0xFF0E2734)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;
    for (final r in const [
      Rect.fromLTWH(-39, -52, 12, 34),
      Rect.fromLTWH(27, -52, 12, 34),
      Rect.fromLTWH(-39, 25, 12, 36),
      Rect.fromLTWH(27, 25, 12, 36),
    ]) {
      final rr = RRect.fromRectAndRadius(r, const Radius.circular(4));
      canvas.drawRRect(rr, tireFill);
      canvas.drawRRect(rr, tireStroke);
    }

    // Body shell
    final body = bodySilhouette();
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: const Alignment(1.0, 0.4),
          colors: [bodyDark, bodyMid, bodyHighlight, bodyMid, bodyDark],
          stops: const [0.0, 0.22, 0.53, 0.78, 1.0],
        ).createShader(const Rect.fromLTWH(-38, -80, 76, 156)),
    );

    // Twin racing stripes
    final stripePaint = Paint()..color = stripeColor;
    canvas.drawRect(const Rect.fromLTWH(-8, -77, 5, 151), stripePaint);
    canvas.drawRect(const Rect.fromLTWH(3, -77, 5, 151), stripePaint);

    canvas.drawPath(
      body,
      Paint()
        ..color = const Color(0xFF28203A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.6,
    );

    // Panoramic windshield & rear window
    final windshield = Path()
      ..moveTo(-25, -34)
      ..quadraticBezierTo(0, -44, 25, -34)
      ..lineTo(21, -14)
      ..lineTo(-21, -14)
      ..close();
    canvas.drawPath(
      windshield,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment(0.8, 1.0),
          colors: [Color(0xFF9BF3EE), Color(0xFF468DAB), Color(0xFF172E56)],
          stops: [0.0, 0.52, 1.0],
        ).createShader(const Rect.fromLTWH(-25, -42, 50, 30)),
    );
    canvas.drawPath(
      windshield,
      Paint()
        ..color = const Color(0xFF2F3150)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8,
    );

    final rearWindow = Path()
      ..moveTo(-23, 30)
      ..lineTo(23, 30)
      ..lineTo(26, 44)
      ..quadraticBezierTo(0, 55, -26, 44)
      ..close();
    canvas.drawPath(rearWindow, Paint()..color = const Color(0xFF2C4F66));
    canvas.drawPath(
      rearWindow,
      Paint()
        ..color = const Color(0xFF382E4A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );

    // Cabin roof
    final roof = Path()
      ..moveTo(-18, -11)
      ..quadraticBezierTo(0, -16, 18, -11)
      ..lineTo(20, 28)
      ..quadraticBezierTo(0, 35, -20, 28)
      ..close();
    canvas.drawPath(roof, Paint()..color = bodyHighlight);
    canvas.drawRect(const Rect.fromLTWH(-8, -12, 5, 44), stripePaint);
    canvas.drawRect(const Rect.fromLTWH(3, -12, 5, 44), stripePaint);
    canvas.drawPath(
      roof,
      Paint()
        ..color = bodyDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );

    // Headlights & taillights
    final headPaint = Paint()..color = const Color(0xFFFFF6AE);
    canvas.drawOval(const Rect.fromLTWH(-31, -72, 11, 13), headPaint);
    canvas.drawOval(const Rect.fromLTWH(20, -72, 11, 13), headPaint);
    final tailPaint = Paint()
      ..color = const Color(0xFFFFE2A1)
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(-25, 57), const Offset(-16, 57), tailPaint);
    canvas.drawLine(const Offset(16, 57), const Offset(25, 57), tailPaint);

    canvas.restore();
  }

  void _drawBay(
    Canvas canvas,
    Rect rect,
    Color fill,
    Color border,
  ) {
    final rr = RRect.fromRectAndRadius(rect, const Radius.circular(6));
    canvas.drawRRect(rr, Paint()..color = fill.withValues(alpha: 0.34));
    canvas.save();
    canvas.clipRRect(rr);
    final stripe = Paint()
      ..color = border.withValues(alpha: 0.25)
      ..strokeWidth = 4;
    for (double x = rect.left - rect.height; x < rect.right + rect.height; x += 10) {
      canvas.drawLine(
        Offset(x, rect.top),
        Offset(x + rect.height, rect.bottom),
        stripe,
      );
    }
    canvas.restore();
    canvas.drawRRect(
      rr,
      Paint()
        ..color = border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final colors = _sceneColors[mode]!;

    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomLeft,
          end: const Alignment(0.55, -1.0),
          colors: colors,
          stops: const [0.0, 0.56, 1.0],
        ).createShader(rect),
    );

    const vw = 420.0;
    const vh = 218.0;
    final scale = max(size.width / vw, size.height / vh);
    final dx = (size.width - vw * scale) * 0.5;
    final dy = (size.height - vh * scale) * 0.5;

    canvas.save();
    canvas.translate(dx, dy);
    canvas.scale(scale);

    switch (mode) {
      case FigmaCarModeKind.highway:
        _paintHighwayScene(canvas);
      case FigmaCarModeKind.parking:
        _paintParkingScene(canvas);
      case FigmaCarModeKind.endless:
        _paintEndlessScene(canvas);
    }

    canvas.restore();
  }

  void _paintHighwayScene(Canvas canvas) {
    canvas.drawCircle(
      const Offset(320, 50),
      46,
      Paint()..color = const Color(0xFFFFF3B0).withValues(alpha: 0.34),
    );
    _drawClouds(canvas, const Color(0xFFFFEEDD));

    // Distant warm sunset hills & lush roadside grass
    canvas.drawPath(
      Path()
        ..moveTo(0, 128)
        ..lineTo(80, 96)
        ..lineTo(155, 114)
        ..lineTo(255, 92)
        ..lineTo(350, 116)
        ..lineTo(420, 98)
        ..lineTo(420, 218)
        ..lineTo(0, 218)
        ..close(),
      Paint()..color = const Color(0xFF9A3412).withValues(alpha: 0.42),
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, 134)
        ..quadraticBezierTo(110, 116, 220, 128)
        ..quadraticBezierTo(320, 138, 420, 118)
        ..lineTo(420, 218)
        ..lineTo(0, 218)
        ..close(),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF84CC16), Color(0xFF15803D)],
        ).createShader(const Rect.fromLTWH(0, 116, 420, 102)),
    );

    // Diagonal 4-way highway intersection
    final vShoulder = Path()
      ..moveTo(192, 0)
      ..lineTo(294, 0)
      ..lineTo(266, 218)
      ..lineTo(146, 218)
      ..close();
    canvas.drawPath(vShoulder, Paint()..color = const Color(0xFFD7E5C2));

    final vAsphalt = Path()
      ..moveTo(198, 0)
      ..lineTo(288, 0)
      ..lineTo(260, 218)
      ..lineTo(152, 218)
      ..close();
    canvas.drawPath(
      vAsphalt,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF355B65), Color(0xFF173747)],
        ).createShader(const Rect.fromLTWH(152, 0, 136, 218)),
    );

    // Cross road & exit lane
    canvas.drawRect(
      const Rect.fromLTWH(0, 114, 420, 48),
      Paint()..color = const Color(0xFF284857),
    );
    canvas.drawLine(
      const Offset(0, 114),
      const Offset(420, 114),
      Paint()
        ..color = const Color(0xFFD7E5C2)
        ..strokeWidth = 2.4,
    );
    canvas.drawLine(
      const Offset(0, 162),
      const Offset(420, 162),
      Paint()
        ..color = const Color(0xFFD7E5C2)
        ..strokeWidth = 2.4,
    );

    // Double yellow highway centerline
    for (final dx in [-2.5, 2.5]) {
      canvas.drawLine(
        Offset(243 + dx, 0),
        Offset(206 + dx, 218),
        Paint()
          ..color = const Color(0xFFFACC15)
          ..strokeWidth = 2.2,
      );
    }

    // White STOP line
    canvas.drawLine(
      const Offset(164, 118),
      const Offset(158, 158),
      Paint()
        ..color = Colors.white
        ..strokeWidth = 4.2
        ..strokeCap = StrokeCap.round,
    );

    // P1 Parking Bay + Green EXIT zone on right
    _drawBay(
      canvas,
      const Rect.fromLTWH(316, 48, 64, 38),
      const Color(0xFFEF4444),
      const Color(0xFFFCA5A5),
    );
    _drawBay(
      canvas,
      const Rect.fromLTWH(328, 121, 66, 34),
      const Color(0xFF10B981),
      const Color(0xFF6EE7B7),
    );

    // Guided yellow route from waiting car to P1 bay
    _drawDashed(
      canvas,
      Path()
        ..moveTo(116, 138)
        ..quadraticBezierTo(235, 138, 316, 68),
      const Color(0xFFFDE047),
      3.4,
      10,
      7,
    );

    // 10s countdown ring around waiting red car
    canvas.drawArc(
      Rect.fromCircle(center: const Offset(112, 138), radius: 34),
      -pi * 0.5,
      pi * 1.45,
      false,
      Paint()
        ..color = const Color(0xFFFACC15)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.8
        ..strokeCap = StrokeCap.round,
    );

    // Hero Red Car waiting at stop line + vertical highway cars
    _drawSportCar(
      canvas,
      pos: const Offset(112, 138),
      angleDeg: 90,
      scale: 0.44,
      bodyDark: const Color(0xFFA92549),
      bodyMid: const Color(0xFFF64644),
      bodyHighlight: const Color(0xFFFF7657),
      withHeadlightCone: true,
    );
    _drawSportCar(
      canvas,
      pos: const Offset(224, 54),
      angleDeg: 188,
      scale: 0.34,
      bodyDark: const Color(0xFF1D4ED8),
      bodyMid: const Color(0xFF38BDF8),
      bodyHighlight: const Color(0xFF7DD3FC),
    );
    _drawSportCar(
      canvas,
      pos: const Offset(234, 186),
      angleDeg: 8,
      scale: 0.34,
      bodyDark: const Color(0xFF475569),
      bodyMid: const Color(0xFFCBD5E1),
      bodyHighlight: const Color(0xFFF8FAFC),
      stripeColor: const Color(0xFF38BDF8),
    );

    _drawSparkle(canvas, const Offset(382, 34), 8, const Color(0xFFFFF8D6));
  }

  void _paintParkingScene(Canvas canvas) {
    canvas.drawCircle(
      const Offset(326, 44),
      32,
      Paint()..color = const Color(0xFFFFF1AB).withValues(alpha: 0.88),
    );
    _drawClouds(canvas, const Color(0xFFE9FFEA));

    // Park hills & lush green lawn
    canvas.drawPath(
      Path()
        ..moveTo(0, 118)
        ..lineTo(72, 74)
        ..lineTo(138, 96)
        ..lineTo(222, 68)
        ..lineTo(310, 98)
        ..lineTo(420, 74)
        ..lineTo(420, 218)
        ..lineTo(0, 218)
        ..close(),
      Paint()..color = const Color(0xFF45A7A8),
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, 116)
        ..quadraticBezierTo(100, 98, 210, 108)
        ..quadraticBezierTo(320, 118, 420, 100)
        ..lineTo(420, 218)
        ..lineTo(0, 218)
        ..close(),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFA8E68E), Color(0xFF48A87E)],
        ).createShader(const Rect.fromLTWH(0, 98, 420, 120)),
    );

    // Tarmac Parking Plaza pad
    final pad = RRect.fromRectAndRadius(
      const Rect.fromLTWH(52, 26, 316, 178),
      const Radius.circular(18),
    );
    canvas.drawRRect(
      pad.shift(const Offset(0, 5)),
      Paint()..color = const Color(0xFF124E55).withValues(alpha: 0.45),
    );
    canvas.drawRRect(
      pad,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF355B65), Color(0xFF1B3A4B)],
        ).createShader(const Rect.fromLTWH(52, 26, 316, 178)),
    );
    canvas.drawRRect(
      pad,
      Paint()
        ..color = const Color(0xFFD7F5DD)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0,
    );

    // Blue & Red top parking bays
    _drawBay(
      canvas,
      const Rect.fromLTWH(106, 40, 64, 38),
      const Color(0xFF38BDF8),
      const Color(0xFFBAE6FD),
    );
    _drawBay(
      canvas,
      const Rect.fromLTWH(250, 40, 64, 38),
      const Color(0xFFEF4444),
      const Color(0xFFFCA5A5),
    );

    // Yellow-black hazard barrier in center
    final barrier = RRect.fromRectAndRadius(
      const Rect.fromLTWH(142, 102, 136, 16),
      const Radius.circular(4),
    );
    canvas.drawRRect(barrier, Paint()..color = const Color(0xFFFACC15));
    canvas.save();
    canvas.clipRRect(barrier);
    final bStripe = Paint()
      ..color = const Color(0xFF0F172A)
      ..strokeWidth = 7;
    for (double x = 130; x < 292; x += 16) {
      canvas.drawLine(Offset(x, 100), Offset(x - 12, 120), bStripe);
    }
    canvas.restore();
    canvas.drawRRect(
      barrier,
      Paint()
        ..color = const Color(0xFF0F172A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Non-crossing smooth routes looping cleanly around the barrier & opposite bay
    _drawDashed(
      canvas,
      Path()
        ..moveTo(138, 160)
        ..cubicTo(62, 126, 68, 22, 282, 34),
      const Color(0xFFF87171),
      3.4,
      9,
      6,
    );
    _drawDashed(
      canvas,
      Path()
        ..moveTo(282, 160)
        ..cubicTo(346, 118, 290, 88, 154, 78),
      const Color(0xFF7DD3FC),
      3.4,
      9,
      6,
    );

    // Red & Blue cars
    _drawSportCar(
      canvas,
      pos: const Offset(138, 162),
      angleDeg: -16,
      scale: 0.42,
      bodyDark: const Color(0xFFA92549),
      bodyMid: const Color(0xFFF64644),
      bodyHighlight: const Color(0xFFFF7657),
    );
    _drawSportCar(
      canvas,
      pos: const Offset(282, 162),
      angleDeg: 18,
      scale: 0.42,
      bodyDark: const Color(0xFF1D4ED8),
      bodyMid: const Color(0xFF38BDF8),
      bodyHighlight: const Color(0xFF7DD3FC),
    );

    // Stylized park trees outside pad
    final treeFill = Paint()..color = const Color(0xFF3EA073);
    final treeStroke = Paint()
      ..color = const Color(0xFF236655)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    for (final tr in const [
      (Offset(26, 140), 12.0),
      (Offset(38, 162), 9.0),
      (Offset(394, 138), 12.0),
      (Offset(384, 162), 9.0),
    ]) {
      canvas.drawCircle(tr.$1, tr.$2, treeFill);
      canvas.drawCircle(tr.$1, tr.$2, treeStroke);
    }
  }

  void _paintEndlessScene(Canvas canvas) {
    canvas.drawCircle(
      const Offset(290, 56),
      58,
      Paint()..color = const Color(0xFFC3F5FF).withValues(alpha: 0.25),
    );
    _drawClouds(canvas, const Color(0xFFE2F9FF));

    // Coastal city/mountain skyline
    canvas.drawPath(
      Path()
        ..moveTo(0, 120)
        ..lineTo(68, 88)
        ..lineTo(122, 108)
        ..lineTo(186, 82)
        ..lineTo(244, 108)
        ..lineTo(318, 78)
        ..lineTo(420, 114)
        ..lineTo(420, 218)
        ..lineTo(0, 218)
        ..close(),
      Paint()..color = const Color(0xFF56B7DC),
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, 146)
        ..quadraticBezierTo(120, 126, 240, 136)
        ..quadraticBezierTo(330, 142, 420, 124)
        ..lineTo(420, 218)
        ..lineTo(0, 218)
        ..close(),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF7ED6B6), Color(0xFF288E8C)],
        ).createShader(const Rect.fromLTWH(0, 124, 420, 94)),
    );

    // Sweeping wide 3-lane diagonal expressway
    final shoulder = Path()
      ..moveTo(42, 218)
      ..lineTo(234, 92)
      ..lineTo(398, 92)
      ..lineTo(298, 218)
      ..close();
    canvas.drawPath(shoulder, Paint()..color = const Color(0xFFB1E5DD));

    final asphalt = Path()
      ..moveTo(56, 218)
      ..lineTo(240, 94)
      ..lineTo(388, 94)
      ..lineTo(286, 218)
      ..close();
    canvas.drawPath(
      asphalt,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [Color(0xFF26425A), Color(0xFF42678D)],
        ).createShader(const Rect.fromLTWH(56, 94, 332, 124)),
    );

    // Lane dividers
    _drawDashed(
      canvas,
      Path()
        ..moveTo(132, 218)
        ..lineTo(288, 94),
      const Color(0xFFE0F7FF),
      2.6,
      12,
      8,
    );
    _drawDashed(
      canvas,
      Path()
        ..moveTo(212, 218)
        ..lineTo(338, 94),
      const Color(0xFFFFE16B),
      2.6,
      12,
      8,
    );

    // Speed motion streaks & chevrons
    final chevPaint = Paint()
      ..color = const Color(0xFF7DD3FC).withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;
    for (final pt in const [Offset(118, 194), Offset(136, 178)]) {
      canvas.drawPath(
        Path()
          ..moveTo(pt.dx - 10, pt.dy + 5)
          ..lineTo(pt.dx + 4, pt.dy - 4)
          ..lineTo(pt.dx + 14, pt.dy + 6),
        chevPaint,
      );
    }

    // Three cars racing across the expressway
    _drawSportCar(
      canvas,
      pos: const Offset(312, 108),
      angleDeg: 38,
      scale: 0.34,
      bodyDark: const Color(0xFFD97706),
      bodyMid: const Color(0xFFFACC15),
      bodyHighlight: const Color(0xFFFEF08A),
      stripeColor: const Color(0xFF0F172A),
    );
    _drawSportCar(
      canvas,
      pos: const Offset(164, 166),
      angleDeg: 40,
      scale: 0.56,
      bodyDark: const Color(0xFFA92549),
      bodyMid: const Color(0xFFF64644),
      bodyHighlight: const Color(0xFFFF7657),
      withHeadlightCone: true,
    );
    _drawSportCar(
      canvas,
      pos: const Offset(256, 158),
      angleDeg: 40,
      scale: 0.44,
      bodyDark: const Color(0xFF1D4ED8),
      bodyMid: const Color(0xFF38BDF8),
      bodyHighlight: const Color(0xFF7DD3FC),
    );

    _drawSparkle(canvas, const Offset(112, 46), 8, const Color(0xFFF3FFFF));
    _drawSparkle(canvas, const Offset(374, 52), 6, const Color(0xFFF3FFFF));
  }

  @override
  bool shouldRepaint(covariant FigmaCarModeArtPainter oldDelegate) =>
      oldDelegate.mode != mode;
}

