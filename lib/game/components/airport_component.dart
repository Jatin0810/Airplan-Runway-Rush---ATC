import 'dart:math';
import 'dart:ui' as ui;
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/atc_colors.dart';
import '../../core/theme/radar_theme.dart';
import '../../data/models/airport.dart';

/// Renders the airport using a real satellite photo background (Mumbai CSMIA).
/// The satellite image is drawn first, then runways are highlighted on top
/// with clean high-contrast markings, entry-point indicators, and helipads.
/// NO filled ILS gradient cone — only a thin dashed approach centerline.
class AirportComponent extends PositionComponent {
  final AirportData airport;
  RadarTheme theme;
  final Set<String> Function()? getOccupiedRunways;
  final Set<String> Function()? getReversedRunways;
  final Set<String> Function()? getClosedRunways;

  double _beaconTimer = 0.0;
  bool _beaconOn = true;
  ui.Image? _satelliteImage;
  bool _imageLoaded = false;
  Vector2 _viewportSize = Vector2(800, 800);

  AirportComponent({
    required this.airport,
    required this.theme,
    required Vector2 position,
    Vector2? viewportSize,
    this.getOccupiedRunways,
    this.getReversedRunways,
    this.getClosedRunways,
  }) : super(position: position, anchor: Anchor.center) {
    if (viewportSize != null) {
      _viewportSize = viewportSize.clone();
    } else {
      _viewportSize = position * 2;
    }
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _viewportSize = size.clone();
    position = size / 2;
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    try {
      final data = await rootBundle.load('assets/images/mumbai_satellite.webp');
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      _satelliteImage = frame.image;
      _imageLoaded = true;
    } catch (_) {
      _imageLoaded = false;
    }
  }

  void updateTheme(RadarTheme newTheme) {
    theme = newTheme;
  }

  @override
  void update(double dt) {
    super.update(dt);
    _beaconTimer += dt;
    if (_beaconTimer >= 0.9) {
      _beaconTimer = 0.0;
      _beaconOn = !_beaconOn;
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    // 1. Satellite background image (the real CSMIA photo)
    _renderSatelliteBackground(canvas);

    // 2. Subtle radar range rings on top
    _renderRadarRings(canvas);

    // 3. High-contrast clean runways with entry-point highlights (no filled ILS cone)
    _renderHighContrastRunways(canvas);

    // 4. Helipads H1 & H2
    _renderHelipads(canvas);

    // 5. Airport Obstacles & Restricted Zones
    _renderObstacles(canvas);

    // 6. ATC Tower beacon
    _renderAtcControlTower(canvas);
  }

  /// Draw the satellite image stretched to fill the full screen,
  /// with a soft Gaussian blur applied ONLY to the background image.
  /// Runways, markings, and aircraft are rendered separately on top and stay razor sharp!
  void _renderSatelliteBackground(Canvas canvas) {
    final screenW = _viewportSize.x > 0 ? _viewportSize.x : 800.0;
    final screenH = _viewportSize.y > 0 ? _viewportSize.y : 800.0;
    // Stretch to full screen with a tiny overscan buffer to avoid subpixel seams
    final dst = Rect.fromCenter(
      center: Offset.zero,
      width: screenW + 4,
      height: screenH + 4,
    );

    if (!_imageLoaded || _satelliteImage == null) {
      // Fallback: soft light airfield backdrop when image not loaded
      final fallbackPaint = Paint()
        ..color = theme.isLightMode
            ? const Color(0xFFDEE6EF)
            : const Color(0xFF283548);
      canvas.drawRect(dst, fallbackPaint);
      return;
    }

    final img = _satelliteImage!;
    final src = Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble());

    // Smooth photographic blur applied exclusively to the satellite background:
    // sigmaX: 4.5, sigmaY: 4.5 softly blurs distracting background houses/streets,
    // making clean runways and aircraft pop with high contrast.
    final imgPaint = Paint()
      ..filterQuality = FilterQuality.medium
      ..imageFilter = ui.ImageFilter.blur(
        sigmaX: 4.5,
        sigmaY: 4.5,
        tileMode: TileMode.clamp,
      );
    canvas.drawImageRect(img, src, dst, imgPaint);

    // Light pastel wash over satellite photo so dark terrain never swallows
    // single-color aircraft, helicopters, drop shadows, or thin routes.
    final lightVeilPaint = Paint()
      ..color = theme.isLightMode
          ? const Color(0xFFF1F5F9).withValues(alpha: 0.52)
          : const Color(0xFF94A3B8).withValues(alpha: 0.24);
    canvas.drawRect(dst, lightVeilPaint);
  }

  void _renderRadarRings(Canvas canvas) {
    final ringPaint = Paint()
      ..color = (theme.isLightMode ? const Color(0xFF0F172A) : Colors.white)
          .withValues(alpha: theme.isLightMode ? 0.10 : 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    for (final radius in [70.0, 140.0, 210.0]) {
      canvas.drawCircle(Offset.zero, radius, ringPaint);
    }
  }

  /// HIGH-CONTRAST CLEAN RUNWAYS:
  /// Rendered on top of the satellite image so users clearly see them.
  /// Entry-point (threshold) is highlighted with a glowing pulsing marker.
  /// ILS approach is shown ONLY as a thin dashed centerline extension — no filled cone.
  void _renderHighContrastRunways(Canvas canvas) {
    for (final rwy in airport.runways) {
      canvas.save();
      canvas.translate(rwy.centerOffset.dx, rwy.centerOffset.dy);
      final rad = rwy.headingDeg * (pi / 180.0);
      canvas.rotate(rad);

      final halfLen = rwy.lengthPixels / 2;
      final halfWidth = rwy.widthPixels / 2;

      // 1. Bright asphalt shoulder — high contrast against satellite image
      final shoulderPaint = Paint()..color = const Color(0xFF1E293B).withValues(alpha: 0.85);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(-halfLen - 5, -halfWidth - 2.5, halfLen + 5, halfWidth + 2.5),
          const Radius.circular(2),
        ),
        shoulderPaint,
      );

      // 2. Dark charcoal runway surface
      final asphaltPaint = Paint()..color = const Color(0xFF1A2232).withValues(alpha: 0.92);
      canvas.drawRect(Rect.fromLTRB(-halfLen, -halfWidth, halfLen, halfWidth), asphaltPaint);

      // 3. Matching Runway Color border (clear neutral slate on departure-only strip)
      final borderPaint = Paint()
        ..color = (rwy.isTakeoffOnly ? const Color(0xFFCBD5E1) : rwy.runwayColor)
            .withValues(alpha: 0.92)
        ..style = PaintingStyle.stroke
        ..strokeWidth = rwy.isTakeoffOnly ? 1.5 : 2.2;
      canvas.drawRect(Rect.fromLTRB(-halfLen, -halfWidth, halfLen, halfWidth), borderPaint);

      // 4. ICAO Piano Keys (Threshold zebra stripes) — bright white
      final zebraPaint = Paint()..color = Colors.white.withValues(alpha: 0.95);
      const int stripeCount = 6;
      final stripeSpacing = (halfWidth * 2 - 4) / stripeCount;
      for (int i = 0; i < stripeCount; i++) {
        final sy = -halfWidth + 2 + i * stripeSpacing;
        canvas.drawRect(Rect.fromLTWH(-halfLen + 2.5, sy, 9, stripeSpacing * 0.55), zebraPaint);
        canvas.drawRect(Rect.fromLTWH(halfLen - 11.5, sy, 9, stripeSpacing * 0.55), zebraPaint);
      }

      // 5. Touchdown aiming blocks (500 ft marks)
      final aimPaint = Paint()..color = Colors.white.withValues(alpha: 0.9);
      canvas.drawRect(Rect.fromLTWH(-halfLen + 26, -halfWidth + 2, 14, 2.6), aimPaint);
      canvas.drawRect(Rect.fromLTWH(-halfLen + 26, halfWidth - 4.6, 14, 2.6), aimPaint);
      canvas.drawRect(Rect.fromLTWH(halfLen - 40, -halfWidth + 2, 14, 2.6), aimPaint);
      canvas.drawRect(Rect.fromLTWH(halfLen - 40, halfWidth - 4.6, 14, 2.6), aimPaint);

      // 6. White centerline dashes
      final dashPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3;
      for (double x = -halfLen + 18; x <= halfLen - 18; x += 12) {
        canvas.drawLine(Offset(x, 0), Offset(x + 6, 0), dashPaint);
      }

      // 7. ENTRY & TAKEOFF MARKINGS
      if (rwy.isTakeoffOnly) {
        // Dedicated Departure Strip: Neutral white/silver directional chevrons only
        // (No glowing entry dot or opposite-side dashes to confuse with arrival targets)
        final takeoffStartX = -halfLen;
        final depBar = Paint()
          ..color = const Color(0xFF94A3B8).withValues(alpha: 0.9)
          ..strokeWidth = 3.0
          ..strokeCap = StrokeCap.square;
        canvas.drawLine(
          Offset(takeoffStartX, -halfWidth),
          Offset(takeoffStartX, halfWidth),
          depBar,
        );

        final chevronPaint = Paint()
          ..color = const Color(0xFFE2E8F0).withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round;

        for (double cx = -halfLen + 26; cx <= halfLen - 22; cx += 28) {
          final cPath = Path()
            ..moveTo(cx - 4, -halfWidth * 0.45)
            ..lineTo(cx + 4, 0)
            ..lineTo(cx - 4, halfWidth * 0.45);
          canvas.drawPath(cPath, chevronPaint);
        }
      } else {
        // Standard Arrival Runway: Matching Runway Color at Entry Threshold + Accessibility Symbol
        final isOccupied = getOccupiedRunways?.call().contains(rwy.id) ?? false;
        final isReversed = getReversedRunways?.call().contains(rwy.id) ?? false;
        final isClosed = getClosedRunways?.call().contains(rwy.id) ?? false;
        final baseColor = rwy.runwayColor;
        final statusColor =
            (isOccupied || isClosed) ? AtcColors.tcasCriticalRed : baseColor;
        final targetSymbol = AtcColors.symbolForColor(baseColor);

        final thresholdX = rwy.thresholdLocalXFor(reversed: isReversed);
        final entryBar = Paint()
          ..color = statusColor.withValues(alpha: 0.96)
          ..strokeWidth = 3.8
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(
          Offset(thresholdX, -halfWidth - 1.5),
          Offset(thresholdX, halfWidth + 1.5),
          entryBar,
        );

        if (isClosed) {
          // Hazard cross-stripes & CLOSED label over maintenance runway
          final closedPaint = Paint()
            ..color = const Color(0xFFEF4444).withValues(alpha: 0.85)
            ..strokeWidth = 2.0;
          for (double x = -halfLen + 14; x < halfLen - 14; x += 22) {
            canvas.drawLine(Offset(x - 6, -halfWidth), Offset(x + 6, halfWidth), closedPaint);
            canvas.drawLine(Offset(x + 6, -halfWidth), Offset(x - 6, halfWidth), closedPaint);
          }
          final closedTp = TextPainter(
            text: const TextSpan(
              text: 'CLOSED',
              style: TextStyle(
                color: Color(0xFFEF4444),
                fontSize: 7.5,
                fontWeight: FontWeight.w900,
                fontFamily: 'monospace',
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          closedTp.paint(canvas, Offset(-closedTp.width / 2, -halfWidth - 11));
        } else {
          // Glowing entry-point dot at threshold centre + upright accessibility symbol
          final entryGlow = Paint()
            ..color = statusColor.withValues(alpha: _beaconOn ? 0.65 : 0.25)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6.0);
          canvas.drawCircle(Offset(thresholdX, 0), 10.5, entryGlow);
          canvas.drawCircle(
            Offset(thresholdX, 0),
            7.2,
            Paint()..color = statusColor,
          );
          canvas.drawCircle(
            Offset(thresholdX, 0),
            7.2,
            Paint()
              ..color = Colors.white.withValues(alpha: 0.9)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.2,
          );
          canvas.save();
          canvas.translate(thresholdX, 0);
          canvas.rotate(-rad);
          AtcColors.drawTargetSymbol(
            canvas,
            Offset.zero,
            targetSymbol,
            3.4,
            Colors.white,
            outlineColor: const Color(0xFF0F172A),
            strokeWidth: 0.9,
          );
          canvas.restore();
        }

        if (isOccupied && !isClosed) {
          // Warning stencil tag for occupied runway
          final occLabel = TextPainter(
            text: const TextSpan(
              text: 'OCCUPIED',
              style: TextStyle(
                color: Color(0xFFEF4444),
                fontSize: 6.5,
                fontWeight: FontWeight.w900,
                fontFamily: 'monospace',
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          occLabel.paint(
            canvas,
            Offset(thresholdX + (thresholdX > 0 ? -45 : 10), -halfWidth - 10),
          );
        }

        // 8. Rollout end: Red stop bar
        final stopX = rwy.stopLocalXFor(reversed: isReversed);
        final redBar = Paint()
          ..color = AtcColors.tcasCriticalRed.withValues(alpha: 0.9)
          ..strokeWidth = 3.0
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(
          Offset(stopX, -halfWidth - 1),
          Offset(stopX, halfWidth + 1),
          redBar,
        );

        // 10. Color-matched dashed approach centerline + chevrons pointing into threshold dot
        _renderIlsDashedCenterline(canvas, thresholdX, baseColor);
      }

      // Runway ID stencil numbers (auto-keep upright inside rotated runway canvas)
      final ids = rwy.id.split('/');
      if (ids.length == 2) {
        _drawRunwayId(canvas, ids[0], Offset(-halfLen + 16, 0), rad);
        _drawRunwayId(canvas, ids[1], Offset(halfLen - 16, 0), rad);
      }

      canvas.restore();
    }
  }

  void _drawRunwayId(Canvas canvas, String id, Offset pos, double runwayRad) {
    final tp = TextPainter(
      text: TextSpan(
        text: id,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 9.0,
          fontWeight: FontWeight.w900,
          fontFamily: 'monospace',
          letterSpacing: 0.5,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    // Cancel runway rotation so runway numbers stay readable upright
    canvas.rotate(-runwayRad);
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
  }

  /// Thin dashed approach centerline + directional chevron cues leading into threshold dot.
  void _renderIlsDashedCenterline(Canvas canvas, double thresholdX, Color runwayColor) {
    const ilsLength = 68.0;
    final directionSign = thresholdX > 0 ? 1 : -1;

    final ilsLinePaint = Paint()
      ..color = runwayColor.withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    for (double x = 8; x < ilsLength; x += 9) {
      canvas.drawLine(
        Offset(thresholdX + x * directionSign, 0),
        Offset(thresholdX + (x + 5) * directionSign, 0),
        ilsLinePaint,
      );
    }

    // Approach direction chevrons guiding the player cleanly into the colored threshold dot
    final chevronPaint = Paint()
      ..color = runwayColor.withValues(alpha: 0.88)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    for (final dist in [24.0, 50.0]) {
      final cx = thresholdX + dist * directionSign;
      final tipX = cx - 4.0 * directionSign;
      final tailX = cx + 2.5 * directionSign;
      final path = Path()
        ..moveTo(tailX, -4.0)
        ..lineTo(tipX, 0)
        ..lineTo(tailX, 4.0);
      canvas.drawPath(path, chevronPaint);
    }
  }

  /// Central ATC Control Tower with flashing beacon
  void _renderAtcControlTower(Canvas canvas) {
    const towerPos = Offset(-14, -36);
    canvas.save();
    canvas.translate(towerPos.dx, towerPos.dy);

    canvas.drawCircle(Offset.zero, 7.0, Paint()..color = const Color(0xFF1E293B).withValues(alpha: 0.85));
    canvas.drawCircle(Offset.zero, 5.0, Paint()..color = const Color(0xFF64748B));
    canvas.drawCircle(Offset.zero, 3.0, Paint()..color = const Color(0xFF38BDF8));
    canvas.drawCircle(Offset.zero, 1.8, Paint()..color = Colors.white);

    if (_beaconOn) {
      canvas.drawCircle(
        Offset.zero,
        4.0,
        Paint()..color = const Color(0xFFEF4444).withValues(alpha: 0.85),
      );
      canvas.drawCircle(Offset.zero, 1.0, Paint()..color = Colors.white);
    } else {
      canvas.drawCircle(Offset.zero, 1.3, Paint()..color = const Color(0xFF7F1D1D));
    }

    final towerLabel = TextPainter(
      text: const TextSpan(
        text: 'ATC',
        style: TextStyle(
          color: Colors.white,
          fontSize: 5.5,
          fontWeight: FontWeight.bold,
          fontFamily: 'monospace',
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    towerLabel.paint(canvas, Offset(-towerLabel.width / 2, 7));

    canvas.restore();
  }

  void _renderHelipads(Canvas canvas) {
    for (final pad in airport.helipads) {
      final padColor = pad.helipadColor;
      final symbol = AtcColors.symbolForColor(padColor);
      canvas.save();
      canvas.translate(pad.offset.dx, pad.offset.dy);

      // Dark pad with matching helipad color ring
      canvas.drawCircle(Offset.zero, pad.radius, Paint()..color = const Color(0xFF1E293B).withValues(alpha: 0.90));
      canvas.drawCircle(
        Offset.zero,
        pad.radius,
        Paint()
          ..color = padColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6,
      );

      // Pulsing entry glow in matching helipad color
      canvas.drawCircle(
        Offset.zero,
        pad.radius + 3,
        Paint()
          ..color = padColor.withValues(alpha: _beaconOn ? 0.45 : 0.18)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0),
      );

      final tp = TextPainter(
        text: TextSpan(
          text: 'H',
          style: TextStyle(
            color: padColor,
            fontSize: 10.5,
            fontWeight: FontWeight.bold,
            fontFamily: 'monospace',
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2 - 2.0));

      // Color-blind accessibility symbol badge inside bottom of helipad ring
      AtcColors.drawTargetSymbol(
        canvas,
        Offset(0, pad.radius * 0.48),
        symbol,
        3.2,
        padColor,
        outlineColor: const Color(0xFF0F172A),
        strokeWidth: 0.9,
      );

      canvas.restore();
    }
  }

  /// Renders Obstacles: Buildings, control towers, mountains, and restricted airspace
  void _renderObstacles(Canvas canvas) {
    for (final obs in airport.obstacles) {
      if (obs.allowOverflight || obs.type == 'tower') {
        // ATC Control Tower is rendered as a clean airport landmark without collision borders
        continue;
      }

      canvas.save();
      canvas.translate(obs.offset.dx, obs.offset.dy); if (obs.type == 'mountain') {
        // Mountain contour hazard zone
        final mtnPaint = Paint()
          ..color = const Color(0xFF78350F).withValues(alpha: 0.45)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(Offset.zero, obs.radius, mtnPaint);

        final mtnBorder = Paint()
          ..color = const Color(0xFFB45309)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5;
        canvas.drawCircle(Offset.zero, obs.radius, mtnBorder);

        // Warning triangle peak
        final p = Path()
          ..moveTo(0, -obs.radius * 0.7)
          ..lineTo(-obs.radius * 0.6, obs.radius * 0.6)
          ..lineTo(obs.radius * 0.6, obs.radius * 0.6)
          ..close();
        canvas.drawPath(p, Paint()..color = const Color(0xFF92400E));
      } else if (obs.type == 'restricted') {
        // Red dashed restricted airspace perimeter
        final zonePaint = Paint()
          ..color = const Color(0xFFEF4444).withValues(alpha: 0.18)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(Offset.zero, obs.radius, zonePaint);

        final border = Paint()
          ..color = const Color(0xFFEF4444).withValues(alpha: 0.75)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2;

        for (double a = 0; a < 2 * pi; a += 0.4) {
          canvas.drawArc(
            Rect.fromCircle(center: Offset.zero, radius: obs.radius),
            a,
            0.2,
            false,
            border,
          );
        }
      } else {
        // General building/structure
        final bldgPaint = Paint()..color = const Color(0xFF1E293B).withValues(alpha: 0.8);
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: obs.radius * 1.8,
            height: obs.radius * 1.8,
          ),
          bldgPaint,
        );
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: obs.radius * 1.8,
            height: obs.radius * 1.8,
          ),
          Paint()
            ..color = const Color(0xFF64748B)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
      }

      // Stencil label for obstacle
      final lbl = TextPainter(
        text: TextSpan(
          text: obs.name,
          style: const TextStyle(
            color: Color(0xFFCBD5E1),
            fontSize: 5.5,
            fontWeight: FontWeight.bold,
            fontFamily: 'monospace',
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      lbl.paint(canvas, Offset(-lbl.width / 2, obs.radius + 2));

      canvas.restore();
    }
  }
}
