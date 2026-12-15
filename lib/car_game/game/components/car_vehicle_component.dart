import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/atc_colors.dart';
import '../../data/car_models.dart';

/// Strict 90-degree flat top-down 2D vehicle component with clear front/rear features,
/// brake lights, roof accessibility symbol/exit arrow, and 10s stop-line countdown ring.
class CarVehicleComponent extends PositionComponent {
  final CarModel model;
  bool isSelected = false;
  double _flashTimer = 0.0;

  CarVehicleComponent({required this.model})
      : super(
          position: Vector2(model.position.dx, model.position.dy),
          anchor: Anchor.center,
        );

  @override
  void update(double dt) {
    super.update(dt);
    _flashTimer += dt;
    position.setValues(model.position.dx, model.position.dy);
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (model.opacity <= 0.02) return;

    if (model.opacity < 1.0) {
      canvas.saveLayer(
        null,
        Paint()..color = Colors.white.withValues(alpha: model.opacity),
      );
    }

    // 1. Countdown ring when waiting at intersection front stop point (10s -> 0s)
    if (model.state == CarState.atStopPoint && model.isFrontOfQueue) {
      _renderStopCountdownBadge(canvas);
    }

    // 2. Selection outline ring while dragging route, or subtle tap indicator when stopped mid-road
    if (isSelected) {
      canvas.drawCircle(
        Offset.zero,
        model.length * 0.72,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.92)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    } else if (model.state == CarState.stoppedOnRoad) {
      final pulse = (sin(_flashTimer * 5.0) + 1.0) * 0.5;
      canvas.drawCircle(
        Offset.zero,
        model.length * 0.64 + pulse * 2.5,
        Paint()
          ..color = const Color(0xFFFACC15).withValues(alpha: 0.65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }

    // 3. Soft overhead drop shadow
    canvas.save();
    canvas.translate(2.5, 3.5);
    canvas.rotate(model.heading);
    _drawCarShell(canvas, shadowOnly: true);
    canvas.restore();

    // 4. Crisp 2D Car Body (+ front hood, windshield, roof, rear glass, headlights/taillights)
    canvas.save();
    canvas.rotate(model.heading);
    _drawCarShell(canvas, shadowOnly: false);
    canvas.restore();

    // 5. Roof accessibility indicator or straight-exit arrow
    if (!model.isNeutralTraffic && model.state != CarState.crashed) {
      if (model.objective == CarObjective.crossToExit) {
        _drawRoofExitArrow(canvas);
      } else {
        AtcColors.drawTargetSymbol(
          canvas,
          Offset.zero,
          model.symbol,
          3.1,
          Colors.white,
          outlineColor: const Color(0xFF0F172A),
          strokeWidth: 0.9,
        );
      }
    }

    // 6. Crash shock ring when crashed
    if (model.state == CarState.crashed) {
      final pulse = (sin(_flashTimer * 12) + 1.0) * 0.5;
      canvas.drawCircle(
        Offset.zero,
        18.0 + pulse * 8.0,
        Paint()
          ..color = const Color(0xFFEF4444).withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6,
      );
    }

    if (model.opacity < 1.0) {
      canvas.restore();
    }
  }

  void _drawCarShell(Canvas canvas, {required bool shadowOnly}) {
    final halfL = model.length / 2; // 16
    final halfW = model.width / 2; // 8.5

    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: model.length, height: model.width),
      const Radius.circular(5.0),
    );

    if (shadowOnly) {
      canvas.drawRRect(
        bodyRect,
        Paint()
          ..color = Colors.black.withValues(alpha: 0.34)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.2),
      );
      return;
    }

    // Main car body paint + dark crisp outline
    canvas.drawRRect(bodyRect, Paint()..color = model.color);
    canvas.drawRRect(
      bodyRect,
      Paint()
        ..color = const Color(0xFF0F172A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    // Side mirrors (clear visual cue for forward direction!)
    final mirrorPaint = Paint()..color = model.color;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(halfL * 0.25, -halfW - 1.3), width: 3.2, height: 2.2),
        const Radius.circular(1),
      ),
      mirrorPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(halfL * 0.25, halfW + 1.3), width: 3.2, height: 2.2),
        const Radius.circular(1),
      ),
      mirrorPaint,
    );

    // Front windshield (larger angled glass) & Rear window (narrower)
    final glassPaint = Paint()..color = const Color(0xFF0F172A).withValues(alpha: 0.85);
    final frontGlass = Path()
      ..moveTo(halfL * 0.42, -halfW * 0.72)
      ..lineTo(halfL * 0.14, -halfW * 0.78)
      ..lineTo(halfL * 0.14, halfW * 0.78)
      ..lineTo(halfL * 0.42, halfW * 0.72)
      ..close();
    canvas.drawPath(frontGlass, glassPaint);

    final rearGlass = Path()
      ..moveTo(-halfL * 0.34, -halfW * 0.68)
      ..lineTo(-halfL * 0.58, -halfW * 0.62)
      ..lineTo(-halfL * 0.58, halfW * 0.62)
      ..lineTo(-halfL * 0.34, halfW * 0.68)
      ..close();
    canvas.drawPath(rearGlass, glassPaint);

    // Bright front headlights (warm white)
    final headlightPaint = Paint()..color = const Color(0xFFFEF08A);
    canvas.drawCircle(Offset(halfL - 1.8, -halfW * 0.56), 1.8, headlightPaint);
    canvas.drawCircle(Offset(halfL - 1.8, halfW * 0.56), 1.8, headlightPaint);

    // Rear taillights / bright red brake lights when stopped or parking
    final brakeGlow = model.brakeLightsOn ? 1.0 : 0.55;
    final tailPaint = Paint()
      ..color = const Color(0xFFFF2E43).withValues(alpha: brakeGlow);
    canvas.drawRect(
      Rect.fromCenter(center: Offset(-halfL + 1.2, -halfW * 0.56), width: 2.0, height: 3.2),
      tailPaint,
    );
    canvas.drawRect(
      Rect.fromCenter(center: Offset(-halfL + 1.2, halfW * 0.56), width: 2.0, height: 3.2),
      tailPaint,
    );
  }

  void _drawRoofExitArrow(Canvas canvas) {
    canvas.save();
    canvas.rotate(model.heading);
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(const Offset(-3.5, 0), const Offset(4.0, 0), paint);
    canvas.drawPath(
      Path()
        ..moveTo(1.2, -3.0)
        ..lineTo(4.2, 0)
        ..lineTo(1.2, 3.0),
      paint,
    );
    canvas.restore();
  }

  void _renderStopCountdownBadge(Canvas canvas) {
    final secs = model.stopWaitRemaining.clamp(0.0, 10.0);
    final ratio = (secs / 10.0).clamp(0.0, 1.0);
    final isUrgent = secs <= 3.5;
    final isCritical = secs <= 2.0;

    // Position cleanly 32px behind the rear bumper regardless of entry orientation
    final badgeCenter = Offset(-cos(model.heading) * 32.0, -sin(model.heading) * 32.0);
    final ringColor = isCritical
        ? const Color(0xFFEF4444)
        : (isUrgent ? const Color(0xFFF59E0B) : Colors.white);

    canvas.drawCircle(
      badgeCenter,
      11.5,
      Paint()..color = const Color(0xFF0F172A).withValues(alpha: 0.85),
    );
    canvas.drawArc(
      Rect.fromCircle(center: badgeCenter, radius: 10.0),
      -pi / 2,
      2 * pi * ratio,
      false,
      Paint()
        ..color = ringColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );

    final tp = TextPainter(
      text: TextSpan(
        text: '${secs.ceil()}s',
        style: TextStyle(
          color: ringColor,
          fontSize: 8.5,
          fontWeight: FontWeight.w900,
          fontFamily: 'monospace',
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, badgeCenter - Offset(tp.width / 2, tp.height / 2));
  }
}
