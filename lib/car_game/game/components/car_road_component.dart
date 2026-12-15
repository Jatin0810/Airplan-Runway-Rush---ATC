import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../../../core/math/catmull_rom.dart';
import '../../../core/theme/atc_colors.dart';
import '../../data/car_models.dart';

/// Pure 90-degree flat overhead 2D road, highway, parking slot, curb, barrier & exit renderer.
class CarRoadComponent extends PositionComponent {
  CarMapLayout layout;
  Size viewportSize;

  CarRoadComponent({
    required this.layout,
    required this.viewportSize,
  });

  void updateLayout(CarMapLayout newLayout, Size newSize) {
    layout = newLayout;
    viewportSize = newSize;
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final w = viewportSize.width;
    final h = viewportSize.height;
    if (w <= 0 || h <= 0) return;

    // 1. Clean 2D overhead grass background
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()..color = const Color(0xFF8CC152),
    );

    // Subtle lawn checkerboard/mow stripes for crisp top-down contrast
    final lawnStripePaint = Paint()..color = const Color(0xFF82B749).withValues(alpha: 0.45);
    for (double y = 0; y < h; y += 44) {
      canvas.drawRect(Rect.fromLTWH(0, y, w, 22), lawnStripePaint);
    }

    // 2. Sidewalk / concrete curbs around every drivable road & bay
    final curbPaint = Paint()..color = const Color(0xFFE2E8F0);
    final curbBorderPaint = Paint()
      ..color = const Color(0xFF94A3B8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    for (final road in layout.roads) {
      if (road.isBridge) continue;
      if (road.curveSpine != null && road.curveSpine!.length >= 2) {
        final p = CatmullRomSplineUtil.buildSmoothSplinePath(
          road.curveSpine!.first,
          road.curveSpine!.sublist(1),
        );
        canvas.drawPath(
          p,
          Paint()
            ..color = const Color(0xFF94A3B8)
            ..style = PaintingStyle.stroke
            ..strokeWidth = road.halfWidth * 2 + 22.0
            ..strokeCap = StrokeCap.butt
            ..strokeJoin = StrokeJoin.round,
        );
        canvas.drawPath(
          p,
          Paint()
            ..color = const Color(0xFFE2E8F0)
            ..style = PaintingStyle.stroke
            ..strokeWidth = road.halfWidth * 2 + 19.0
            ..strokeCap = StrokeCap.butt
            ..strokeJoin = StrokeJoin.round,
        );
      } else {
        final inflated = road.rect.inflate(10.0);
        canvas.drawRect(inflated, curbPaint);
        canvas.drawRect(inflated, curbBorderPaint);
      }
    }
    for (final slot in layout.parkingSlots) {
      final bayOuter = RRect.fromRectAndRadius(
        slot.rect.inflate(6.0),
        const Radius.circular(6.0),
      );
      canvas.drawRRect(bayOuter, curbPaint);
      canvas.drawRRect(bayOuter, curbBorderPaint);
    }

    // 3. Base asphalt surfaces (side streets first, then continuous highways on top)
    final asphaltPaint = Paint()..color = const Color(0xFF334155);
    final highwayAsphalt = Paint()..color = const Color(0xFF283548);
    for (final highwayPass in const [false, true]) {
      for (final road in layout.roads) {
        if (road.isBridge || road.isHighway != highwayPass) continue;
        if (road.curveSpine != null && road.curveSpine!.length >= 2) {
          final p = CatmullRomSplineUtil.buildSmoothSplinePath(
            road.curveSpine!.first,
            road.curveSpine!.sublist(1),
          );
          canvas.drawPath(
            p,
            Paint()
              ..color = road.isHighway ? const Color(0xFF283548) : const Color(0xFF334155)
              ..style = PaintingStyle.stroke
              ..strokeWidth = road.halfWidth * 2
              ..strokeCap = StrokeCap.butt
              ..strokeJoin = StrokeJoin.round,
          );
        } else {
          canvas.drawRect(
            road.rect,
            road.isHighway ? highwayAsphalt : asphaltPaint,
          );
        }
      }
    }

    // 3b. River barriers flow over base terrain BEFORE bridge decks are layered on top
    for (final barrier in layout.barriers) {
      if (barrier.kind == BarrierKind.river) {
        _renderRiver(canvas, barrier.rect);
      }
    }

    // 3c. Bridge decks span cleanly over rivers with guardrails & expansion joints
    for (final road in layout.roads) {
      if (road.isBridge) {
        _renderBridgeDeck(canvas, road);
      }
    }

    // 3d. Mandatory Checkpoint / Gate pass-through tarmac pads
    for (final cp in layout.checkpoints) {
      _renderCheckpointZone(canvas, cp);
    }

    // 4. Highway lane stripes, yellow center median & directional arrows
    final whiteDashPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.72)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final yellowLinePaint = Paint()
      ..color = const Color(0xFFFACC15)
      ..strokeWidth = 2.2;

    for (final lane in layout.highwayLanes) {
      _drawLaneDirectionArrows(canvas, lane);
    }

    for (final road in layout.roads) {
      if (!road.isHighway) continue;
      if (road.curveSpine != null && road.curveSpine!.length >= 2) {
        final yellowStroke = Paint()
          ..color = const Color(0xFFFACC15)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.1;
        canvas.drawPath(_buildOffsetSpinePath(road.curveSpine!, -2.2), yellowStroke);
        canvas.drawPath(_buildOffsetSpinePath(road.curveSpine!, 2.2), yellowStroke);
        continue;
      }

      if (road.laneDividerY != null) {
        final cy = road.laneDividerY!;
        canvas.drawLine(
          Offset(road.rect.left, cy - 2.2),
          Offset(road.rect.right, cy - 2.2),
          yellowLinePaint,
        );
        canvas.drawLine(
          Offset(road.rect.left, cy + 2.2),
          Offset(road.rect.right, cy + 2.2),
          yellowLinePaint,
        );
        continue;
      }

      final cx = road.laneDividerX ?? road.rect.center.dx;
      // Double yellow center divider
      canvas.drawLine(
        Offset(cx - 2.2, road.rect.top),
        Offset(cx - 2.2, road.rect.bottom),
        yellowLinePaint,
      );
      canvas.drawLine(
        Offset(cx + 2.2, road.rect.top),
        Offset(cx + 2.2, road.rect.bottom),
        yellowLinePaint,
      );

      // Additional dashed white divider if 4-lane highway
      if (road.rect.width > 120) {
        final leftSub = road.rect.left + road.rect.width * 0.25;
        final rightSub = road.rect.right - road.rect.width * 0.25;
        _drawDashedLine(canvas, Offset(leftSub, road.rect.top), Offset(leftSub, road.rect.bottom), whiteDashPaint);
        _drawDashedLine(canvas, Offset(rightSub, road.rect.top), Offset(rightSub, road.rect.bottom), whiteDashPaint);
      }
    }

    // 5. Entry Stop Bars & Approach Dashed Lines
    for (final entry in layout.entryPoints) {
      final dir = Offset(cos(entry.heading), sin(entry.heading));
      final perp = Offset(-dir.dy, dir.dx);
      final barCenter = entry.stopLinePos + dir * 16.0;
      canvas.drawLine(
        barCenter - perp * 22.0,
        barCenter + perp * 22.0,
        Paint()
          ..color = Colors.white
          ..strokeWidth = 4.0
          ..strokeCap = StrokeCap.butt,
      );
      // Small "STOP" painted subtly behind stop bar
      _drawEntryArrow(canvas, entry.stopLinePos - dir * 18.0, entry.heading, Colors.white.withValues(alpha: 0.45));
    }

    // 6. Opposite-Side Exit Arrows
    for (final exit in layout.exitZones) {
      canvas.drawRect(
        exit.rect,
        Paint()..color = const Color(0xFF10B981).withValues(alpha: 0.14),
      );
      _drawEntryArrow(
        canvas,
        exit.center - Offset(cos(exit.heading), sin(exit.heading)) * 10.0,
        exit.heading,
        const Color(0xFF34D399),
        scale: 1.35,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: exit.label,
          style: const TextStyle(
            color: Color(0xFF6EE7B7),
            fontSize: 9.0,
            fontWeight: FontWeight.bold,
            fontFamily: 'monospace',
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, exit.center + Offset(-tp.width / 2, 10));
    }

    // 7. Color-coded Parking Slots (P1, P2, P3, P4 + stripes + accessibility symbols)
    for (final slot in layout.parkingSlots) {
      _renderParkingSlot(canvas, slot);
    }

    // 8. Obstacles (Concrete Barriers, Stone Walls, Trees; Rivers already rendered beneath bridges)
    for (final barrier in layout.barriers) {
      switch (barrier.kind) {
        case BarrierKind.concrete:
          _renderBarrier(canvas, barrier.rect);
        case BarrierKind.stoneWall:
          _renderStoneWall(canvas, barrier.rect);
        case BarrierKind.tree:
          _renderTreeObstacle(canvas, barrier.rect);
        case BarrierKind.river:
          break;
      }
    }

    // 9. Decorative flat top-down bushes/trees placed outside roads, bays & obstacles
    _renderDecorGreenery(canvas, w, h);
  }

  void _renderParkingSlot(Canvas canvas, ParkingSlotData slot) {
    final rrect = RRect.fromRectAndRadius(slot.rect, const Radius.circular(6.0));
    canvas.drawRRect(rrect, Paint()..color = const Color(0xFF1E293B));
    canvas.drawRRect(
      rrect,
      Paint()..color = slot.color.withValues(alpha: slot.isOccupied ? 0.34 : 0.22),
    );

    // Crisp diagonal parking bay hash lines
    canvas.save();
    canvas.clipRRect(rrect);
    final stripePaint = Paint()
      ..color = slot.color.withValues(alpha: 0.24)
      ..strokeWidth = 3.0;
    for (double x = slot.rect.left - 40; x < slot.rect.right + 40; x += 12) {
      canvas.drawLine(
        Offset(x, slot.rect.bottom),
        Offset(x + 28, slot.rect.top),
        stripePaint,
      );
    }
    canvas.restore();

    canvas.drawRRect(
      rrect,
      Paint()
        ..color = slot.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = slot.isOccupied ? 2.6 : 2.0,
    );

    // Badge pill with Slot ID (P1, P2, P3) + accessibility geometric symbol
    final badgeRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: slot.center, width: 32, height: 18),
      const Radius.circular(4),
    );
    canvas.drawRRect(
      badgeRect,
      Paint()..color = slot.color.withValues(alpha: 0.92),
    );
    final labelColor = slot.colorType == CarColorType.yellow
        ? const Color(0xFF0F172A)
        : Colors.white;
    final tp = TextPainter(
      text: TextSpan(
        text: slot.id,
        style: TextStyle(
          color: labelColor,
          fontSize: 10.5,
          fontWeight: FontWeight.w900,
          fontFamily: 'monospace',
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, slot.center - Offset(tp.width / 2, tp.height / 2));

    AtcColors.drawTargetSymbol(
      canvas,
      slot.center + const Offset(0, -15),
      slot.symbol,
      3.5,
      slot.color,
      outlineColor: Colors.white,
      strokeWidth: 0.8,
    );
  }

  void _renderBarrier(Canvas canvas, Rect rect) {
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(4));
    canvas.drawRRect(rrect, Paint()..color = const Color(0xFF475569));
    canvas.save();
    canvas.clipRRect(rrect);
    final hazardPaint = Paint()
      ..color = const Color(0xFFFACC15)
      ..strokeWidth = 5.0;
    for (double x = rect.left - rect.height; x < rect.right + rect.height; x += 14) {
      canvas.drawLine(
        Offset(x, rect.bottom),
        Offset(x + rect.height, rect.top),
        hazardPaint,
      );
    }
    canvas.restore();
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = const Color(0xFF0F172A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  void _renderRiver(Canvas canvas, Rect rect) {
    // Sandy embankment border
    canvas.drawRect(rect.inflate(4.0), Paint()..color = const Color(0xFFD6B98C));
    // Deep cyan-blue flowing channel
    canvas.drawRect(rect, Paint()..color = const Color(0xFF0284C7));
    canvas.drawRect(rect.deflate(5.0), Paint()..color = const Color(0xFF0EA5E9).withValues(alpha: 0.65));

    // Crisp flat 2D water ripple streaks
    final wavePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.42)
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    for (double y = rect.top + 10; y < rect.bottom - 6; y += 14) {
      for (double x = rect.left + 12; x < rect.right - 22; x += 38) {
        final offsetX = ((y ~/ 14).isEven ? 0.0 : 16.0);
        if (x + offsetX + 18 < rect.right - 6) {
          canvas.drawLine(
            Offset(x + offsetX, y),
            Offset(x + offsetX + 18, y),
            wavePaint,
          );
        }
      }
    }
  }

  void _renderBridgeDeck(Canvas canvas, RoadRect road) {
    final rect = road.rect;
    final isVertical = road.bridgeVertical ?? (rect.height >= rect.width);
    // Water drop shadow on river under bridge
    canvas.drawRect(
      rect.translate(3, 4),
      Paint()..color = const Color(0xFF0C4A6E).withValues(alpha: 0.45),
    );
    // Bridge concrete deck
    canvas.drawRect(rect, Paint()..color = const Color(0xFF475569));
    // Subtle cross plank expansion lines
    final jointPaint = Paint()
      ..color = const Color(0xFF334155)
      ..strokeWidth = 1.4;
    if (isVertical) {
      for (double y = rect.top + 8; y < rect.bottom - 4; y += 10) {
        canvas.drawLine(Offset(rect.left + 4, y), Offset(rect.right - 4, y), jointPaint);
      }
      final railPaint = Paint()..color = const Color(0xFFE2E8F0);
      canvas.drawRect(Rect.fromLTWH(rect.left, rect.top, 4.5, rect.height), railPaint);
      canvas.drawRect(Rect.fromLTWH(rect.right - 4.5, rect.top, 4.5, rect.height), railPaint);
      _drawDashedLine(
        canvas,
        Offset(rect.center.dx, rect.top + 4),
        Offset(rect.center.dx, rect.bottom - 4),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.45)
          ..strokeWidth = 1.5,
      );
    } else {
      for (double x = rect.left + 8; x < rect.right - 4; x += 10) {
        canvas.drawLine(Offset(x, rect.top + 4), Offset(x, rect.bottom - 4), jointPaint);
      }
      final railPaint = Paint()..color = const Color(0xFFE2E8F0);
      canvas.drawRect(Rect.fromLTWH(rect.left, rect.top, rect.width, 4.5), railPaint);
      canvas.drawRect(Rect.fromLTWH(rect.left, rect.bottom - 4.5, rect.width, 4.5), railPaint);
      _drawDashedLine(
        canvas,
        Offset(rect.left + 4, rect.center.dy),
        Offset(rect.right - 4, rect.center.dy),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.45)
          ..strokeWidth = 1.5,
      );
    }
  }

  Path _buildOffsetSpinePath(List<Offset> spine, double normalOffset) {
    final offsetPts = <Offset>[];
    for (int i = 0; i < spine.length; i++) {
      final prev = i > 0 ? spine[i - 1] : spine[i];
      final next = i < spine.length - 1 ? spine[i + 1] : spine[i];
      final tang = next - prev;
      final len = tang.distance;
      final normal = len > 0.01 ? Offset(-tang.dy / len, tang.dx / len) : const Offset(1, 0);
      offsetPts.add(spine[i] + normal * normalOffset);
    }
    return CatmullRomSplineUtil.buildSmoothSplinePath(offsetPts.first, offsetPts.sublist(1));
  }

  void _renderStoneWall(Canvas canvas, Rect rect) {
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(4));
    canvas.drawRRect(rrect, Paint()..color = const Color(0xFF64748B));
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = const Color(0xFF1E293B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
  }

  void _renderTreeObstacle(Canvas canvas, Rect rect) {
    final center = rect.center;
    final r = min(rect.width, rect.height) * 0.5;
    // Soft canopy shadow on asphalt/grass
    canvas.drawCircle(
      center + const Offset(3, 4),
      r,
      Paint()..color = const Color(0xFF0F172A).withValues(alpha: 0.30),
    );
    // Outer dark foliage crown
    canvas.drawCircle(center, r, Paint()..color = const Color(0xFF15803D));
    // Secondary vibrant green canopy ring
    canvas.drawCircle(
      center + Offset(-r * 0.14, -r * 0.14),
      r * 0.72,
      Paint()..color = const Color(0xFF22C55E),
    );
    // Crisp dark forest outline so tree hitbox boundary is unmistakable
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = const Color(0xFF052E16)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  void _renderCheckpointZone(Canvas canvas, RouteCheckpointZone cp) {
    final accent = cp.requiredColor?.color ?? const Color(0xFFFACC15);
    final rrect = RRect.fromRectAndRadius(cp.rect, const Radius.circular(6));
    canvas.drawRRect(rrect, Paint()..color = accent.withValues(alpha: 0.18));
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = accent.withValues(alpha: 0.90)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Side checkpoint bollards
    canvas.drawCircle(
      Offset(cp.rect.left + 4, cp.rect.center.dy),
      3.0,
      Paint()..color = accent,
    );
    canvas.drawCircle(
      Offset(cp.rect.right - 4, cp.rect.center.dy),
      3.0,
      Paint()..color = accent,
    );

    final tp = TextPainter(
      text: TextSpan(
        text: cp.label,
        style: TextStyle(
          color: accent,
          fontSize: 9.5,
          fontWeight: FontWeight.w900,
          fontFamily: 'monospace',
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, cp.rect.center - Offset(tp.width / 2, tp.height / 2));
  }

  void _drawLaneDirectionArrows(Canvas canvas, HighwayLaneSpec lane) {
    if (lane.waypoints.length == 2 && (lane.waypoints[0].dx - lane.waypoints[1].dx).abs() < 1.0) {
      final minY = min(lane.startY, lane.endY).clamp(80.0, viewportSize.height - 80.0);
      final maxY = max(lane.startY, lane.endY).clamp(80.0, viewportSize.height - 80.0);
      for (final frac in const [0.16, 0.84]) {
        final y = minY + (maxY - minY) * frac;
        _drawEntryArrow(
          canvas,
          Offset(lane.x, y),
          lane.heading,
          Colors.white.withValues(alpha: 0.32),
        );
      }
      return;
    }

    final totalLen = lane.totalLength;
    for (final frac in const [0.22, 0.78]) {
      final sample = lane.sampleAtDistance(totalLen * frac);
      _drawEntryArrow(
        canvas,
        sample.position,
        sample.heading,
        Colors.white.withValues(alpha: 0.32),
      );
    }
  }

  void _drawEntryArrow(
    Canvas canvas,
    Offset center,
    double heading,
    Color color, {
    double scale = 1.0,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(heading);
    canvas.scale(scale);
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(const Offset(-9, 0), const Offset(8, 0), paint);
    final head = Path()
      ..moveTo(3, -5)
      ..lineTo(9, 0)
      ..lineTo(3, 5);
    canvas.drawPath(head, paint);
    canvas.restore();
  }

  void _drawDashedLine(Canvas canvas, Offset a, Offset b, Paint paint) {
    final diff = b - a;
    final len = diff.distance;
    if (len < 1) return;
    final dir = diff / len;
    const dash = 14.0;
    const gap = 12.0;
    for (double d = 0; d < len; d += dash + gap) {
      final end = min(d + dash, len);
      canvas.drawLine(a + dir * d, a + dir * end, paint);
    }
  }

  void _renderDecorGreenery(Canvas canvas, double w, double h) {
    final bushCandidates = [
      Offset(28, 126),
      Offset(w - 28, 126),
      Offset(28, h - 110),
      Offset(w - 28, h - 110),
      Offset(38, h * 0.30),
      Offset(w - 38, h * 0.78),
    ];

    for (final pt in bushCandidates) {
      if (layout.isPointOnDrivableSurface(pt, edgeTolerance: 24.0)) continue;
      if (layout.isPointInsideBarrier(pt, padding: 20.0)) continue;
      canvas.drawCircle(
        pt + const Offset(2, 3),
        13.0,
        Paint()..color = const Color(0xFF14532D).withValues(alpha: 0.25),
      );
      canvas.drawCircle(pt, 12.5, Paint()..color = const Color(0xFF4D7C0F));
      canvas.drawCircle(
        pt + const Offset(-3, -3),
        7.5,
        Paint()..color = const Color(0xFF65A30D),
      );
    }
  }
}

