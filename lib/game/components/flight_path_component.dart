import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../../core/math/catmull_rom.dart';
import '../../core/theme/radar_theme.dart';
import '../../data/models/aircraft.dart';
import '../controllers/wave_spawner.dart';

class StormCloud {
  Offset position;
  Offset velocity;
  final double radius;

  StormCloud({
    required this.position,
    required this.velocity,
    this.radius = 48.0,
  });
}

/// Renders confirmed flight paths, live touch trajectories, storm clouds,
/// and incoming edge warning arrows.
class FlightPathComponent extends Component {
  final List<AircraftModel> Function() getAircraftList;
  final AircraftModel? Function() getSelectedAircraft;
  final List<Offset> Function() getActiveDrawingPath;
  final bool Function() isCurrentPathLandingMatch;
  final bool Function()? getIsActivelyDrawing;
  final Offset? Function()? getLiveMatchedTargetPos;
  final double? Function()? getLiveMatchedTargetHeading;
  final List<IncomingSpawnAlert> Function()? getPendingAlerts;
  final List<StormCloud> Function()? getStormClouds;
  RadarTheme theme;

  FlightPathComponent({
    required this.getAircraftList,
    required this.getSelectedAircraft,
    required this.getActiveDrawingPath,
    required this.isCurrentPathLandingMatch,
    this.getIsActivelyDrawing,
    this.getLiveMatchedTargetPos,
    this.getLiveMatchedTargetHeading,
    this.getPendingAlerts,
    this.getStormClouds,
    required this.theme,
  });

  void updateTheme(RadarTheme newTheme) {
    theme = newTheme;
  }

  Path _buildSmoothSplinePath(Offset startPos, List<Offset> points) {
    return CatmullRomSplineUtil.buildSmoothSplinePath(startPos, points);
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    final selected = getSelectedAircraft();
    final aircraftList = getAircraftList();
    final isActivelyDrawing = getIsActivelyDrawing?.call() ?? false;
    final liveTargetPos = getLiveMatchedTargetPos?.call();
    final liveTargetHeading = getLiveMatchedTargetHeading?.call();

    // Render all flight paths directly from each aircraft's live position through its smooth curve
    // so dragging and releasing are 100% visually identical with zero jump or trailing loops.
    for (final aircraft in aircraftList) {
      // Never render route lines once landing begins, after touchdown, or after a crash.
      if (aircraft.state == AircraftFlightState.helicopterLanding ||
          aircraft.state == AircraftFlightState.landingRollout ||
          aircraft.state == AircraftFlightState.landed ||
          aircraft.state == AircraftFlightState.crashed ||
          aircraft.status == AircraftStatus.landing ||
          aircraft.status == AircraftStatus.landed ||
          aircraft.status == AircraftStatus.crashed) {
        continue;
      }

      final isLiveEdited = isActivelyDrawing && aircraft == selected;
      final List<Offset> rawPoints = isLiveEdited
          ? (aircraft.path.isNotEmpty ? aircraft.path : getActiveDrawingPath())
          : aircraft.path;

      if (rawPoints.isEmpty) continue;

      final bool isMatchedLanding = isLiveEdited
          ? isCurrentPathLandingMatch()
          : aircraft.isLandingRoute;

      final List<Offset> renderPoints = (isLiveEdited &&
              isMatchedLanding &&
              liveTargetPos != null &&
              liveTargetHeading != null)
          ? CatmullRomSplineUtil.finalizeLandingTail(
              drawnPoints: rawPoints,
              targetPos: liveTargetPos,
              targetHeading: liveTargetHeading,
              isHelicopter: aircraft.isHelicopter,
            )
          : rawPoints;

      final Color routeColor = isMatchedLanding
          ? aircraft.primaryColor
          : (aircraft.isDeparture
              ? const Color(0xFFFBBF24)
              : (isLiveEdited && theme.isLightMode
                  ? const Color(0xFF0284C7)
                  : (theme.isLightMode ? const Color(0xFF0F172A) : Colors.white)));

      final smoothPath = _buildSmoothSplinePath(aircraft.position, renderPoints);

      // Ultra-thin contrast hairline + crisp delicate route line
      final casingPaint = Paint()
        ..color = const Color(0xFF020617).withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = isLiveEdited ? 2.4 : 2.1
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final pathPaint = Paint()
        ..color = routeColor.withValues(alpha: 0.96)
        ..style = PaintingStyle.stroke
        ..strokeWidth = isLiveEdited ? 1.4 : 1.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      canvas.drawPath(smoothPath, casingPaint);
      canvas.drawPath(smoothPath, pathPaint);

      final last = renderPoints.last;
      if (isLiveEdited) {
        // Magnetic lock-in halo on compatible runway/helipad during live drag
        if (isMatchedLanding && liveTargetPos != null) {
          canvas.drawCircle(
            liveTargetPos,
            9.5,
            Paint()
              ..color = routeColor.withValues(alpha: 0.45)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.3,
          );
        }
        final tipGlow = Paint()
          ..color = routeColor.withValues(alpha: 0.40)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5);
        canvas.drawCircle(last, 3.6, tipGlow);
        canvas.drawCircle(last, 2.2, Paint()..color = routeColor);
        canvas.drawCircle(last, 1.0, Paint()..color = Colors.white);
      } else if (isMatchedLanding) {
        canvas.drawCircle(
          last,
          3.2,
          Paint()..color = routeColor.withValues(alpha: 0.32),
        );
        canvas.drawCircle(
          last,
          1.8,
          Paint()..color = routeColor,
        );
      } else {
        canvas.drawCircle(
          last,
          1.6,
          Paint()..color = routeColor,
        );
      }
    }

    // 3. Render incoming edge warning arrows before planes enter the airspace
    final alerts = getPendingAlerts?.call();
    if (alerts != null && alerts.isNotEmpty) {
      for (final alert in alerts) {
        final progress = (1.0 - alert.countdown / alert.duration).clamp(0.0, 1.0);
        final pulse = (sin(progress * pi * 6) + 1.0) * 0.5;
        final alpha = 0.55 + 0.45 * pulse;
        final alertColor = alert.plane.primaryColor;

        canvas.save();
        canvas.translate(alert.indicatorPos.dx, alert.indicatorPos.dy);

        // Dark contrast halo + pulsing colored alert ring
        canvas.drawCircle(
          Offset.zero,
          13.5,
          Paint()..color = const Color(0xFF0F172A).withValues(alpha: 0.55 * alpha),
        );
        canvas.drawCircle(
          Offset.zero,
          13.5,
          Paint()
            ..color = alertColor.withValues(alpha: alpha)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );

        // Bold directional entry warning arrow pointing inward
        canvas.rotate(alert.heading);
        final arrowPath = Path()
          ..moveTo(8.0, 0)
          ..lineTo(-5.0, -5.8)
          ..lineTo(-2.0, 0)
          ..lineTo(-5.0, 5.8)
          ..close();
        canvas.drawPath(
          arrowPath,
          Paint()..color = alertColor.withValues(alpha: alpha),
        );
        canvas.drawPath(
          arrowPath,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.9 * alpha)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0,
        );
        canvas.restore();
      }
    }
    // 4. Render drifting Storm Clouds (Chapter 6 & 10 hazard)
    final clouds = getStormClouds?.call();
    if (clouds != null && clouds.isNotEmpty) {
      for (final cloud in clouds) {
        canvas.drawCircle(
          cloud.position,
          cloud.radius,
          Paint()
            ..color = const Color(0xFF475569).withValues(alpha: 0.38)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8.0),
        );
        canvas.drawCircle(
          cloud.position,
          cloud.radius * 0.72,
          Paint()..color = const Color(0xFF334155).withValues(alpha: 0.30),
        );
        canvas.drawCircle(
          cloud.position,
          cloud.radius,
          Paint()
            ..color = const Color(0xFF94A3B8).withValues(alpha: 0.45)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
      }
    }
  }
}
