import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../../../core/math/catmull_rom.dart';
import '../../data/car_models.dart';

/// Renders smooth colored car routes, chevron direction hints, magnetic target halos,
/// urgent stop-point auto-launch warning arrows, and crash location highlights.
class CarRouteComponent extends Component {
  final List<CarModel> Function() getCars;
  final CarModel? Function() getSelectedCar;
  final List<Offset> Function() getLivePoints;
  final bool Function() isLiveDrawing;
  final bool Function() isLiveValid;
  final Offset? Function() getLiveTargetSnap;
  final Offset? Function() getCollisionPos;

  CarRouteComponent({
    required this.getCars,
    required this.getSelectedCar,
    required this.getLivePoints,
    required this.isLiveDrawing,
    required this.isLiveValid,
    required this.getLiveTargetSnap,
    required this.getCollisionPos,
  });

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final cars = getCars();
    final selected = getSelectedCar();
    final liveDrawing = isLiveDrawing();
    final liveValid = isLiveValid();
    final snapPos = getLiveTargetSnap();

    for (final car in cars) {
      if (car.isNeutralTraffic ||
          car.state == CarState.parked ||
          car.state == CarState.exited ||
          car.state == CarState.crashed) {
        continue;
      }

      // Show dashed straight warning trajectory if stop countdown <= 3.5s
      if (car.state == CarState.atStopPoint &&
          car.stopWaitRemaining <= 3.5 &&
          car.path.isEmpty) {
        final dir = Offset(cos(car.heading), sin(car.heading));
        _drawWarningArrow(canvas, car.position + dir * 20, car.heading);
      }

      final isThisLive = liveDrawing && selected?.id == car.id;
      final points = isThisLive ? getLivePoints() : car.path;
      if (points.isEmpty) continue;

      final Color lineColor = isThisLive && !liveValid
          ? const Color(0xFFEF4444)
          : (car.colorType == CarColorType.black
              ? const Color(0xFFE2E8F0)
              : car.color);

      final path = CatmullRomSplineUtil.buildSmoothSplinePath(car.position, points);

      // Dark outer casing for crisp readability over asphalt & stripes
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFF020617).withValues(alpha: 0.60)
          ..style = PaintingStyle.stroke
          ..strokeWidth = isThisLive ? 5.2 : 4.2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );

      canvas.drawPath(
        path,
        Paint()
          ..color = lineColor.withValues(alpha: 0.95)
          ..style = PaintingStyle.stroke
          ..strokeWidth = isThisLive ? 2.8 : 2.2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );

      // Subtle directional chevrons along the spline
      for (int i = 2; i < points.length; i += 4) {
        final prev = points[i - 1];
        final curr = points[i];
        final diff = curr - prev;
        if (diff.distance < 3.0) continue;
        final ang = atan2(diff.dy, diff.dx);
        _drawSmallChevron(canvas, curr, ang, lineColor);
      }

      final tip = points.last;
      if (isThisLive && liveValid && snapPos != null) {
        canvas.drawCircle(
          snapPos,
          12.0,
          Paint()
            ..color = lineColor.withValues(alpha: 0.45)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
      }
      canvas.drawCircle(tip, 3.2, Paint()..color = lineColor);
    }

    // Highlight collision location clearly on failure!
    final crashPos = getCollisionPos();
    if (crashPos != null) {
      canvas.drawCircle(
        crashPos,
        26.0,
        Paint()
          ..color = const Color(0xFFEF4444).withValues(alpha: 0.30)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6.0),
      );
      canvas.drawCircle(
        crashPos,
        20.0,
        Paint()
          ..color = const Color(0xFFEF4444)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.8,
      );
      final crossPaint = Paint()
        ..color = const Color(0xFFFACC15)
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        crashPos + const Offset(-10, -10),
        crashPos + const Offset(10, 10),
        crossPaint,
      );
      canvas.drawLine(
        crashPos + const Offset(-10, 10),
        crashPos + const Offset(10, -10),
        crossPaint,
      );
    }
  }

  void _drawSmallChevron(Canvas canvas, Offset pos, double heading, Color color) {
    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    canvas.rotate(heading);
    canvas.drawPath(
      Path()
        ..moveTo(-2.5, -3.2)
        ..lineTo(2.0, 0)
        ..lineTo(-2.5, 3.2),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  void _drawWarningArrow(Canvas canvas, Offset start, double heading) {
    final dir = Offset(cos(heading), sin(heading));
    final paint = Paint()
      ..color = const Color(0xFFEF4444).withValues(alpha: 0.85)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(start, start + dir * 24, paint);
    canvas.drawLine(start + dir * 32, start + dir * 48, paint);
    canvas.save();
    canvas.translate(start.dx + dir.dx * 50, start.dy + dir.dy * 50);
    canvas.rotate(heading);
    canvas.drawPath(
      Path()
        ..moveTo(-5, -5)
        ..lineTo(2, 0)
        ..lineTo(-5, 5),
      Paint()
        ..color = const Color(0xFFEF4444)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
    canvas.restore();
  }
}

