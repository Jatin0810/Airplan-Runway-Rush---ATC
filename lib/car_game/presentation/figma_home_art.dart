import 'dart:math';
import 'package:flutter/material.dart';

/// Paints the cheerful sky-blue Figma home backdrop clouds, dashed flight loops,
/// and 4-point star sparkles behind [GameHubScreen].
class FigmaSkyDecorPainter extends CustomPainter {
  const FigmaSkyDecorPainter();

  void _drawStarSparkle(Canvas canvas, Offset c, double r, Paint paint) {
    final p = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(p, paint);
  }

  void _drawDashedCurve(Canvas canvas, Path path, Paint paint) {
    for (final metric in path.computeMetrics()) {
      for (double d = 0; d < metric.length; d += 14) {
        final seg = metric.extractPath(d, min(d + 5.5, metric.length));
        canvas.drawPath(seg, paint);
      }
    }
  }

  void _drawFluffyCloud(Canvas canvas, Offset center, double scale, Paint paint) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(scale);
    final p = Path()
      ..moveTo(-72, 18)
      ..lineTo(74, 18)
      ..cubicTo(82, 18, 86, 6, 76, 0)
      ..cubicTo(68, -10, 50, -10, 42, -4)
      ..cubicTo(36, -24, 14, -30, 0, -18)
      ..cubicTo(-12, -32, -38, -28, -46, -10)
      ..cubicTo(-58, -16, -74, -6, -72, 18)
      ..close();
    canvas.drawPath(p, paint);
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Soft radial center sky spotlight matching Figma radial-gradient(50% 29%)
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -0.42),
          radius: 0.78,
          colors: [
            const Color(0xFFC5FAFF).withValues(alpha: 0.27),
            Colors.transparent,
          ],
        ).createShader(Offset.zero & size),
    );

    // Translucent clouds tucked toward outer edges
    final cloudPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFFE4FBFF).withValues(alpha: 0.48),
          const Color(0xFFA5ECFF).withValues(alpha: 0.17),
        ],
      ).createShader(Offset.zero & size);

    _drawFluffyCloud(canvas, Offset(w * 0.08, h * 0.21), 0.76, cloudPaint);
    _drawFluffyCloud(canvas, Offset(w * 0.94, h * 0.26), 0.82, cloudPaint);
    _drawFluffyCloud(canvas, Offset(w * 0.06, h * 0.76), 0.80, cloudPaint);
    _drawFluffyCloud(canvas, Offset(w * 0.94, h * 0.80), 0.74, cloudPaint);

    // Subtle dashed loop trails on side margins
    final trailPaint = Paint()
      ..color = const Color(0xFFE2FAFF).withValues(alpha: 0.50)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final leftTrail = Path()
      ..moveTo(-10, h * 0.54)
      ..cubicTo(w * 0.14, h * 0.45, w * 0.25, h * 0.44, w * 0.18, h * 0.37);
    final rightTrail = Path()
      ..moveTo(w * 0.82, h * 0.62)
      ..cubicTo(w * 0.90, h * 0.66, w * 0.98, h * 0.60, w + 10, h * 0.54);
    _drawDashedCurve(canvas, leftTrail, trailPaint);
    _drawDashedCurve(canvas, rightTrail, trailPaint);

    // Sparkle 4-point stars & soft dots
    final starPaint = Paint()..color = const Color(0xFFE1FAFF).withValues(alpha: 0.78);
    _drawStarSparkle(canvas, Offset(w * 0.06, h * 0.14), 7.5, starPaint);
    _drawStarSparkle(canvas, Offset(w * 0.94, h * 0.10), 6.0, starPaint);
    _drawStarSparkle(canvas, Offset(w * 0.16, h * 0.63), 5.5, starPaint);
    _drawStarSparkle(canvas, Offset(w * 0.88, h * 0.82), 5.5, starPaint);
    canvas.drawCircle(Offset(w * 0.25, h * 0.27), 2.5, starPaint);
    canvas.drawCircle(Offset(w * 0.11, h * 0.56), 3.0, starPaint);
    canvas.drawCircle(Offset(w * 0.91, h * 0.43), 3.0, starPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Faithful Flutter CustomPainter translation of Figma `AirArt` (viewBox 430x224):
/// layered blue sky, clouds, mountain ridges, angled runway, curved dashed path,
/// left legibility fade mask, and detailed commercial jetliner rotated 38 deg.
class FigmaAirCardPainter extends CustomPainter {
  const FigmaAirCardPainter();

  void _drawStarSparkle(Canvas canvas, Offset c, double r, Color color) {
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
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // Sky diagonal gradient
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment(0.95, 0.35),
          colors: [Color(0xFF103983), Color(0xFF1967BB), Color(0xFF38C6FC)],
          stops: [0.0, 0.52, 1.0],
        ).createShader(rect),
    );

    // Map 430x224 Figma viewBox onto right-anchored cover transform (preserveAspectRatio="xMaxYMid slice")
    const vw = 430.0;
    const vh = 224.0;
    final scale = max(size.width / vw, size.height / vh);
    final dx = size.width - vw * scale;
    final dy = (size.height - vh * scale) * 0.5;

    canvas.save();
    canvas.translate(dx, dy);
    canvas.scale(scale);

    // Sun halo circles
    canvas.drawCircle(
      const Offset(359, 65),
      68,
      Paint()..color = const Color(0xFFA7F1FF).withValues(alpha: 0.17),
    );
    canvas.drawCircle(
      const Offset(359, 65),
      53,
      Paint()..color = const Color(0xFFC8F8FF).withValues(alpha: 0.14),
    );

    // Horizon cloud bank
    final cloud = Path()
      ..moveTo(192, 87)
      ..lineTo(430, 87)
      ..lineTo(430, 122)
      ..lineTo(169, 122)
      ..cubicTo(159, 111, 175, 100, 190, 101)
      ..cubicTo(190, 96, 190, 93, 192, 87)
      ..close();
    canvas.drawPath(cloud, Paint()..color = const Color(0xFFC9F6FF).withValues(alpha: 0.54));
    canvas.drawOval(
      const Rect.fromLTWH(222, 34, 68, 24),
      Paint()..color = const Color(0xFFC9F6FF).withValues(alpha: 0.42),
    );
    canvas.drawOval(
      const Rect.fromLTWH(332, 36, 94, 34),
      Paint()..color = const Color(0xFFC9F6FF).withValues(alpha: 0.52),
    );

    // Mountain silhouettes
    final mtnBack = Path()
      ..moveTo(157, 154)
      ..lineTo(193, 128)
      ..lineTo(222, 137)
      ..lineTo(261, 107)
      ..lineTo(292, 127)
      ..lineTo(316, 115)
      ..lineTo(365, 137)
      ..lineTo(430, 112)
      ..lineTo(430, 224)
      ..lineTo(150, 224)
      ..close();
    canvas.drawPath(mtnBack, Paint()..color = const Color(0xFF267DC1));

    final mtnFront = Path()
      ..moveTo(132, 185)
      ..lineTo(203, 151)
      ..lineTo(232, 159)
      ..lineTo(264, 142)
      ..lineTo(305, 152)
      ..lineTo(345, 135)
      ..lineTo(385, 142)
      ..lineTo(430, 132)
      ..lineTo(430, 224)
      ..lineTo(140, 224)
      ..close();
    canvas.drawPath(mtnFront, Paint()..color = const Color(0xFF3D9ECB));

    // Perspective runway strip
    final rwyShoulder = Path()
      ..moveTo(184, 224)
      ..lineTo(379, 131)
      ..lineTo(405, 130)
      ..lineTo(323, 224)
      ..close();
    canvas.drawPath(rwyShoulder, Paint()..color = const Color(0xFF93D6E2));

    final rwyAsphalt = Path()
      ..moveTo(196, 224)
      ..lineTo(382, 133)
      ..lineTo(401, 132)
      ..lineTo(312, 224)
      ..close();
    canvas.drawPath(rwyAsphalt, Paint()..color = const Color(0xFF41678B));

    // Runway centerline dashes
    final dashFill = Paint()..color = const Color(0xFFD9F5FA);
    for (final poly in [
      [const Offset(255, 224), const Offset(288, 202), const Offset(300, 201), const Offset(271, 224)],
      [const Offset(307, 188), const Offset(331, 174), const Offset(338, 173), const Offset(317, 188)],
      [const Offset(347, 165), const Offset(363, 155), const Offset(368, 154.5), const Offset(354, 165)],
    ]) {
      final p = Path()..moveTo(poly[0].dx, poly[0].dy);
      for (int i = 1; i < poly.length; i++) {
        p.lineTo(poly[i].dx, poly[i].dy);
      }
      p.close();
      canvas.drawPath(p, dashFill);
    }

    // Dashed curved flight arc
    final arc = Path()
      ..moveTo(243, 126)
      ..arcToPoint(const Offset(353, 63), radius: const Radius.circular(75));
    final arcPaint = Paint()
      ..color = const Color(0xFFD0F7FF).withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    for (final m in arc.computeMetrics()) {
      for (double d = 0; d < m.length; d += 10) {
        canvas.drawPath(m.extractPath(d, min(d + 4, m.length)), arcPaint);
      }
    }

    // Left text legibility mask
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 248, 224),
      Paint()
        ..shader = LinearGradient(
          colors: [const Color(0xFF0D337A), const Color(0xFF103983).withValues(alpha: 0.0)],
        ).createShader(const Rect.fromLTWH(0, 0, 248, 224)),
    );

    // Commercial Jetliner at (327, 110) rotated 38 deg, scale 0.91
    canvas.save();
    canvas.translate(327, 110);
    canvas.rotate(38 * pi / 180);
    canvas.scale(0.91);

    final jetOutline = Paint()
      ..color = const Color(0xFF18477F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.8
      ..strokeJoin = StrokeJoin.round;

    Path planeSilhouette() => Path()
      ..moveTo(0, -85)
      ..cubicTo(11, -85, 18, -59, 19, -36)
      ..lineTo(84, 18)
      ..lineTo(83, 31)
      ..lineTo(15, 19)
      ..lineTo(9, 56)
      ..lineTo(29, 70)
      ..lineTo(28, 80)
      ..lineTo(0, 70)
      ..lineTo(-28, 80)
      ..lineTo(-29, 70)
      ..lineTo(-9, 56)
      ..lineTo(-15, 19)
      ..lineTo(-83, 31)
      ..lineTo(-84, 18)
      ..lineTo(-19, -36)
      ..cubicTo(-18, -59, -11, -85, 0, -85)
      ..close();

    // Ground drop shadow
    canvas.save();
    canvas.translate(9, 17);
    canvas.drawPath(
      planeSilhouette(),
      Paint()..color = const Color(0xFF113C70).withValues(alpha: 0.46),
    );
    canvas.restore();

    // Wings & tailplane
    final wings = Path()
      ..moveTo(-18, -27)
      ..lineTo(-82, 18)
      ..lineTo(-83, 31)
      ..lineTo(-18, 21)
      ..lineTo(-12, 55)
      ..lineTo(-35, 70)
      ..lineTo(-34, 80)
      ..lineTo(0, 71)
      ..lineTo(34, 80)
      ..lineTo(35, 70)
      ..lineTo(12, 55)
      ..lineTo(18, 21)
      ..lineTo(83, 31)
      ..lineTo(82, 18)
      ..lineTo(18, -27)
      ..close();
    canvas.drawPath(
      wings,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment(0.2, 1.0),
          colors: [Color(0xFFFFFFFF), Color(0xFFB7EDFC), Color(0xFF5B98D8)],
          stops: [0.0, 0.64, 1.0],
        ).createShader(const Rect.fromLTWH(-85, -30, 170, 115)),
    );
    canvas.drawPath(wings, jetOutline);

    // Orange wingtips & tail accents
    final tipPaint = Paint()..color = const Color(0xFFFFAC35);
    canvas.drawPath(
      Path()
        ..moveTo(-68, 9)
        ..lineTo(-82, 18)
        ..lineTo(-83, 31)
        ..lineTo(-68, 29)
        ..close(),
      tipPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(68, 9)
        ..lineTo(82, 18)
        ..lineTo(83, 31)
        ..lineTo(68, 29)
        ..close(),
      tipPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(-26, 64)
        ..lineTo(-35, 70)
        ..lineTo(-34, 80)
        ..lineTo(-24, 77)
        ..close(),
      tipPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(26, 64)
        ..lineTo(35, 70)
        ..lineTo(34, 80)
        ..lineTo(24, 77)
        ..close(),
      tipPaint,
    );

    // Wing turbine engines
    for (final ex in [-41.0, 41.0]) {
      final nacelle = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(ex, 10), width: 18, height: 32),
        const Radius.circular(9),
      );
      canvas.drawRRect(nacelle, Paint()..color = const Color(0xFFDBF8FF));
      canvas.drawRRect(
        nacelle,
        Paint()
          ..color = const Color(0xFF174579)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(ex, 0), width: 14, height: 10),
        Paint()..color = const Color(0xFF203B63),
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(ex, 0), width: 14, height: 10),
        Paint()
          ..color = const Color(0xFF73C8F3)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );
    }

    // Fuselage
    final fuselage = Path()
      ..moveTo(0, -85)
      ..cubicTo(11, -85, 18, -59, 19, -36)
      ..cubicTo(22, -8, 15, 44, 8, 67)
      ..cubicTo(5, 80, -5, 80, -8, 67)
      ..cubicTo(-15, 44, -22, -8, -19, -36)
      ..cubicTo(-18, -59, -11, -85, 0, -85)
      ..close();
    canvas.drawPath(
      fuselage,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment(1.0, 0.2),
          colors: [Color(0xFF78B5EC), Color(0xFFEFFDFF), Color(0xFFFFFFFF), Color(0xFF6DA5DE)],
          stops: [0.0, 0.34, 0.63, 1.0],
        ).createShader(const Rect.fromLTWH(-22, -85, 44, 168)),
    );
    canvas.drawPath(fuselage, jetOutline);

    // Cockpit glass & glare
    final glass = Path()
      ..moveTo(-13, -46)
      ..quadraticBezierTo(-12, -62, 0, -66)
      ..quadraticBezierTo(12, -62, 13, -46)
      ..quadraticBezierTo(0, -52, -13, -46)
      ..close();
    canvas.drawPath(
      glass,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF66ECFF), Color(0xFF2773B0), Color(0xFF172B60)],
          stops: [0.0, 0.55, 1.0],
        ).createShader(const Rect.fromLTWH(-14, -67, 28, 24)),
    );
    canvas.drawPath(
      glass,
      Paint()
        ..color = const Color(0xFF164371)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );

    // Orange fuselage racing stripes & tail fin
    final stripePaint = Paint()
      ..color = const Color(0xFFFCA638)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(-13, -33)
        ..quadraticBezierTo(-16, 3, -8, 40),
      stripePaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(13, -33)
        ..quadraticBezierTo(16, 3, 8, 40),
      stripePaint,
    );
    final tailFin = Path()
      ..moveTo(0, 40)
      ..cubicTo(6, 44, 6, 59, 4, 71)
      ..lineTo(-4, 71)
      ..cubicTo(-6, 59, -6, 44, 0, 40)
      ..close();
    canvas.drawPath(tailFin, Paint()..color = const Color(0xFFB4E3FC));
    canvas.drawPath(
      tailFin,
      Paint()
        ..color = const Color(0xFF447BB3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    canvas.restore();

    // Sparkles
    _drawStarSparkle(canvas, const Offset(397, 70), 9.5, const Color(0xFFE7FBFF));
    _drawStarSparkle(canvas, const Offset(251, 44), 6.5, const Color(0xFFE7FBFF));

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Faithful Flutter CustomPainter translation of Figma `RoadArt` (viewBox 430x224):
/// lush green gradient & turf pattern, angled asphalt expressway, yellow bay stripes,
/// left legibility gradient mask, and red racing coupe rotated 29 deg.
class FigmaRoadCardPainter extends CustomPainter {
  const FigmaRoadCardPainter();

  void _drawStarSparkle(Canvas canvas, Offset c, double r, Color color) {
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
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // Lush emerald-to-lime backdrop
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment(1.0, 0.35),
          colors: [Color(0xFF064739), Color(0xFF118262), Color(0xFF6BCE74)],
          stops: [0.0, 0.48, 1.0],
        ).createShader(rect),
    );

    const vw = 430.0;
    const vh = 224.0;
    final scale = max(size.width / vw, size.height / vh);
    final dx = size.width - vw * scale;
    final dy = (size.height - vh * scale) * 0.5;

    canvas.save();
    canvas.translate(dx, dy);
    canvas.scale(scale);

    // Subtle turf texture dots
    final dotPaint = Paint()
      ..color = const Color(0xFFBDEDC8).withValues(alpha: 0.17)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (double x = 180; x < 425; x += 22) {
      for (double y = 12; y < 220; y += 22) {
        canvas.drawLine(Offset(x, y), Offset(x + 2, y), dotPaint);
        canvas.drawLine(Offset(x + 9, y + 11), Offset(x + 11, y + 11), dotPaint);
      }
    }

    // Highway curb shoulder + dark asphalt
    final shoulder = Path()
      ..moveTo(298, -13)
      ..lineTo(423, -13)
      ..lineTo(307, 239)
      ..lineTo(151, 239)
      ..close();
    canvas.drawPath(shoulder, Paint()..color = const Color(0xFF9DD78E));

    final asphalt = Path()
      ..moveTo(305, -13)
      ..lineTo(414, -13)
      ..lineTo(299, 239)
      ..lineTo(159, 239)
      ..close();
    canvas.drawPath(
      asphalt,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF355B65), Color(0xFF173747)],
        ).createShader(const Rect.fromLTWH(155, -13, 260, 252)),
    );

    final innerBorder = Path()
      ..moveTo(309, -13)
      ..lineTo(409, -13)
      ..lineTo(295, 235)
      ..lineTo(166, 235)
      ..close();
    canvas.drawPath(
      innerBorder,
      Paint()
        ..color = const Color(0xFFD7E5C2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Dashed highway lane divider
    final laneLine = Path()
      ..moveTo(357, -15)
      ..lineTo(226, 240);
    final dashPaint = Paint()
      ..color = const Color(0xFFE0E9BE).withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;
    for (final m in laneLine.computeMetrics()) {
      for (double d = 0; d < m.length; d += 32) {
        canvas.drawPath(m.extractPath(d, min(d + 18, m.length)), dashPaint);
      }
    }

    // Diagonal parking/shoulder stripes
    final bayStripe = Paint()
      ..color = const Color(0xFFD9F0A3).withValues(alpha: 0.8)
      ..strokeWidth = 2.4;
    for (int i = 0; i < 6; i++) {
      canvas.drawLine(
        Offset(421 - i * 11.5, 69 + i * 16.5),
        Offset(444 - i * 11.5, 79 + i * 16.5),
        bayStripe,
      );
    }

    final zebra = Paint()
      ..color = const Color(0xFFBCE4E4).withValues(alpha: 0.7)
      ..strokeWidth = 3.0;
    for (int i = 0; i < 4; i++) {
      canvas.drawLine(
        Offset(192 - i * 7.0, 170 + i * 12.0),
        Offset(211 - i * 7.0, 181 + i * 12.0),
        zebra,
      );
    }

    // Left text legibility mask
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 248, 224),
      Paint()
        ..shader = LinearGradient(
          colors: [const Color(0xFF064638), const Color(0xFF064638).withValues(alpha: 0.0)],
        ).createShader(const Rect.fromLTWH(0, 0, 248, 224)),
    );

    // Detailed Red Sport Coupe at (327, 113) rotated 29 deg, scale 0.94
    canvas.save();
    canvas.translate(327, 113);
    canvas.rotate(29 * pi / 180);
    canvas.scale(0.94);

    Path carBodyPath() => Path()
      ..moveTo(-34, -58)
      ..quadraticBezierTo(-33, -76, -12, -80)
      ..lineTo(12, -80)
      ..quadraticBezierTo(33, -76, 34, -58)
      ..lineTo(37, 41)
      ..quadraticBezierTo(36, 69, 20, 76)
      ..lineTo(-20, 76)
      ..quadraticBezierTo(-36, 69, -37, 41)
      ..close();

    // Ground shadow
    canvas.save();
    canvas.translate(10, 11);
    canvas.drawPath(
      carBodyPath(),
      Paint()..color = const Color(0xFF102D3D).withValues(alpha: 0.76),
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

    // Car chassis
    final body = carBodyPath();
    canvas.drawPath(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment(1.0, 0.4),
          colors: [
            Color(0xFFA92549),
            Color(0xFFF64644),
            Color(0xFFFF7657),
            Color(0xFFFA4744),
            Color(0xFFA32144),
          ],
          stops: [0.0, 0.22, 0.53, 0.78, 1.0],
        ).createShader(const Rect.fromLTWH(-38, -80, 76, 156)),
    );

    // Twin cream racing stripes
    final stripeFill = Paint()..color = const Color(0xFFFFF3CF);
    canvas.drawRect(const Rect.fromLTWH(-8, -77, 5, 151), stripeFill);
    canvas.drawRect(const Rect.fromLTWH(3, -77, 5, 151), stripeFill);

    canvas.drawPath(
      body,
      Paint()
        ..color = const Color(0xFF572740)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.8,
    );

    // Windshield & rear glass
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
          end: Alignment.bottomRight,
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

    // Rear window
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

    // Cabin roof + stripes
    final roof = Path()
      ..moveTo(-18, -11)
      ..quadraticBezierTo(0, -16, 18, -11)
      ..lineTo(20, 28)
      ..quadraticBezierTo(0, 35, -20, 28)
      ..close();
    canvas.drawPath(roof, Paint()..color = const Color(0xFFFF674E));
    canvas.drawRect(const Rect.fromLTWH(-8, -12, 5, 44), Paint()..color = const Color(0xFFFFF5D5));
    canvas.drawRect(const Rect.fromLTWH(3, -12, 5, 44), Paint()..color = const Color(0xFFFFF5D5));
    canvas.drawPath(
      roof,
      Paint()
        ..color = const Color(0xFFBD3544)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );

    // Headlights & glowing taillights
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

    // Sparkles
    _drawStarSparkle(canvas, const Offset(396, 59), 10.5, const Color(0xFFEAFAAF));
    _drawStarSparkle(canvas, const Offset(264, 56), 6.5, const Color(0xFFEAFAAF));

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

enum FigmaNavIconKind { records, stages, themes, settings }

/// Paints the 4 custom cartoon icons from the Figma bottom nav (`records`,
/// `stages`, `themes`, `settings`) with crisp `#102951` outlines.
class FigmaNavIconPainter extends CustomPainter {
  final FigmaNavIconKind kind;

  const FigmaNavIconPainter(this.kind);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = min(size.width, size.height) / 40.0;
    canvas.save();
    canvas.scale(scale);

    final stroke = Paint()
      ..color = const Color(0xFF102951)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (kind) {
      case FigmaNavIconKind.records:
        // Cup handles
        final hPaint = Paint()
          ..color = const Color(0xFFFFA92F)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(const Rect.fromLTWH(4, 11, 14, 13), pi * 0.5, pi, false, hPaint);
        canvas.drawArc(const Rect.fromLTWH(22, 11, 14, 13), -pi * 0.5, pi, false, hPaint);
        canvas.drawArc(const Rect.fromLTWH(4, 11, 14, 13), pi * 0.5, pi, false, stroke);
        canvas.drawArc(const Rect.fromLTWH(22, 11, 14, 13), -pi * 0.5, pi, false, stroke);
        // Stem
        canvas.drawRect(const Rect.fromLTWH(17, 25, 6, 8), Paint()..color = const Color(0xFFFFA92F));
        canvas.drawRect(const Rect.fromLTWH(17, 25, 6, 8), stroke);
        // Cup body
        final cup = Path()
          ..moveTo(10, 6)
          ..lineTo(30, 6)
          ..lineTo(30, 18)
          ..arcToPoint(const Offset(10, 18), radius: const Radius.circular(10))
          ..close();
        canvas.drawPath(cup, Paint()..color = const Color(0xFFFFCC46));
        canvas.drawPath(cup, stroke);
        // Base
        final base = Path()
          ..moveTo(11, 33)
          ..lineTo(29, 33)
          ..lineTo(31, 38)
          ..lineTo(9, 38)
          ..close();
        canvas.drawPath(base, Paint()..color = const Color(0xFFFFCC46));
        canvas.drawPath(base, stroke);
        // Star
        final star = Path();
        for (int i = 0; i < 10; i++) {
          final r = i.isEven ? 6.5 : 2.9;
          final a = -pi / 2 + i * pi / 5;
          final pt = Offset(20 + cos(a) * r, 15.5 + sin(a) * r);
          if (i == 0) {
            star.moveTo(pt.dx, pt.dy);
          } else {
            star.lineTo(pt.dx, pt.dy);
          }
        }
        star.close();
        canvas.drawPath(star, Paint()..color = const Color(0xFFFFF5AF));
        canvas.drawLine(
          const Offset(13, 9),
          const Offset(13, 14),
          Paint()
            ..color = const Color(0xFFFFF2C0)
            ..strokeWidth = 1.8
            ..strokeCap = StrokeCap.round,
        );
        break;

      case FigmaNavIconKind.stages:
        // Blue ribbons
        final leftR = Path()
          ..moveTo(9, 3)
          ..lineTo(13, 22)
          ..lineTo(21, 15)
          ..lineTo(16, 3)
          ..close();
        final rightR = Path()
          ..moveTo(31, 3)
          ..lineTo(27, 22)
          ..lineTo(19, 15)
          ..lineTo(24, 3)
          ..close();
        canvas.drawPath(leftR, Paint()..color = const Color(0xFF4EAFFB));
        canvas.drawPath(leftR, stroke);
        canvas.drawPath(rightR, Paint()..color = const Color(0xFF4EAFFB));
        canvas.drawPath(rightR, stroke);
        // Medal seal
        canvas.drawCircle(const Offset(20, 26), 12.5, Paint()..color = const Color(0xFFFFB43C));
        canvas.drawCircle(const Offset(20, 26), 12.5, stroke);
        canvas.drawCircle(const Offset(20, 26), 8.2, Paint()..color = const Color(0xFFFFE688));
        canvas.drawCircle(const Offset(20, 26), 8.2, stroke);
        final star = Path();
        for (int i = 0; i < 10; i++) {
          final r = i.isEven ? 6.0 : 2.7;
          final a = -pi / 2 + i * pi / 5;
          final pt = Offset(20 + cos(a) * r, 26 + sin(a) * r);
          if (i == 0) {
            star.moveTo(pt.dx, pt.dy);
          } else {
            star.lineTo(pt.dx, pt.dy);
          }
        }
        star.close();
        canvas.drawPath(star, Paint()..color = const Color(0xFFE48124));
        break;

      case FigmaNavIconKind.themes:
        final pal = Path()
          ..moveTo(32, 10)
          ..cubicTo(25, 3, 13, 3, 6, 12)
          ..cubicTo(0, 20, 2, 32, 11, 35)
          ..cubicTo(17, 37, 21, 33, 20, 29)
          ..cubicTo(19, 26, 22, 24, 25, 25)
          ..cubicTo(35, 29, 40, 18, 32, 10)
          ..close();
        canvas.drawPath(pal, Paint()..color = const Color(0xFFC29BFF));
        canvas.drawPath(pal, stroke);
        for (final d in const [
          (12.0, 16.0, Color(0xFFFFCE51)),
          (20.0, 12.0, Color(0xFFFF8F94)),
          (28.0, 15.0, Color(0xFF76ECF0)),
          (10.0, 24.0, Color(0xFF87EA91)),
        ]) {
          canvas.drawCircle(Offset(d.$1, d.$2), 3.1, Paint()..color = d.$3);
          canvas.drawCircle(Offset(d.$1, d.$2), 3.1, stroke);
        }
        break;

      case FigmaNavIconKind.settings:
        const c = Offset(20, 20);
        for (int i = 0; i < 8; i++) {
          canvas.save();
          canvas.translate(c.dx, c.dy);
          canvas.rotate(i * pi / 4);
          final tooth = RRect.fromRectAndRadius(
            Rect.fromCenter(center: const Offset(0, -13), width: 7.5, height: 8.5),
            const Radius.circular(2.5),
          );
          canvas.drawRRect(tooth, Paint()..color = const Color(0xFFA6DAF8));
          canvas.drawRRect(tooth, stroke);
          canvas.restore();
        }
        canvas.drawCircle(c, 12.5, Paint()..color = const Color(0xFFA6DAF8));
        canvas.drawCircle(c, 12.5, stroke);
        canvas.drawCircle(c, 7.2, Paint()..color = const Color(0xFF527CAE));
        canvas.drawCircle(c, 7.2, stroke);
        canvas.drawArc(
          const Rect.fromLTWH(15.5, 15.5, 9, 9),
          pi,
          pi * 0.55,
          false,
          Paint()
            ..color = const Color(0xFFCBE9FF)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0
            ..strokeCap = StrokeCap.round,
        );
        break;
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant FigmaNavIconPainter oldDelegate) => oldDelegate.kind != kind;
}

