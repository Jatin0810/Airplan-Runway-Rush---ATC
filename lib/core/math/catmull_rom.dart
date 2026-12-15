import 'dart:math';
import 'package:flutter/material.dart';

/// Pure math utilities for path interpolation, spline smoothing, and angular kinematics.
class CatmullRomSplineUtil {
  /// Downsamples points so they maintain a minimum distance, eliminating finger jitter
  static List<Offset> decimatePoints(List<Offset> points, {double minDistance = 14.0}) {
    if (points.length < 3) return List<Offset>.from(points);
    final List<Offset> result = [points.first];
    for (int i = 1; i < points.length - 1; i++) {
      if ((points[i] - result.last).distance >= minDistance) {
        result.add(points[i]);
      }
    }
    result.add(points.last);
    return result;
  }

  /// Evaluates Catmull-Rom spline points between control points.
  /// Converts a rough list of touch points into a silky smooth curve.
  static List<Offset> smoothPoints(List<Offset> rawPoints, {int subdivisions = 6, double minDistance = 12.0}) {
    if (rawPoints.length < 3) return rawPoints;

    final filtered = decimatePoints(rawPoints, minDistance: minDistance);
    if (filtered.length < 3) return filtered;

    final List<Offset> smoothed = [];

    // Duplicate end points for boundary condition
    final List<Offset> pts = [
      filtered.first,
      ...filtered,
      filtered.last,
    ];

    for (int i = 0; i < pts.length - 3; i++) {
      final p0 = pts[i];
      final p1 = pts[i + 1];
      final p2 = pts[i + 2];
      final p3 = pts[i + 3];

      for (int step = 0; step < subdivisions; step++) {
        final t = step / subdivisions;
        final t2 = t * t;
        final t3 = t2 * t;

        // Centripetal / Uniform Catmull-Rom matrix coefficients
        final x = 0.5 *
            ((2 * p1.dx) +
                (-p0.dx + p2.dx) * t +
                (2 * p0.dx - 5 * p1.dx + 4 * p2.dx - p3.dx) * t2 +
                (-p0.dx + 3 * p1.dx - 3 * p2.dx + p3.dx) * t3);

        final y = 0.5 *
            ((2 * p1.dy) +
                (-p0.dy + p2.dy) * t +
                (2 * p0.dy - 5 * p1.dy + 4 * p2.dy - p3.dy) * t2 +
                (-p0.dy + 3 * p1.dy - 3 * p2.dy + p3.dy) * t3);

        smoothed.add(Offset(x, y));
      }
    }

    smoothed.add(filtered.last);
    return smoothed;
  }

  /// Appends a raw touch sample onto [path] while filtering sub-5px pixel tremor,
  /// rejecting tiny accidental backtrack spikes, softly fairing staircase noise,
  /// and cleanly subdividing fast finger swipes into even curve points.
  static void appendFilteredTouchPoint(
    List<Offset> path,
    Offset planePos,
    Offset newPoint, {
    double minStep = 5.2,
    double maxChord = 14.0,
  }) {
    if (path.isEmpty) {
      path.add(newPoint);
      return;
    }

    final pLast = path.last;
    final stepVec = newPoint - pLast;
    final stepDist = stepVec.distance;
    if (stepDist < minStep) return;

    // Reject tiny <12px jitter spikes that jerk sharply backward (>123 deg)
    if (path.length >= 2 && stepDist < 12.0) {
      final pPrev = path[path.length - 2];
      final prevVec = pLast - pPrev;
      final prevDist = prevVec.distance;
      if (prevDist > 0.5) {
        final cosTheta =
            (prevVec.dx * stepVec.dx + prevVec.dy * stepVec.dy) / (prevDist * stepDist);
        if (cosTheta < -0.55) {
          return;
        }
      }
    }

    // Subdivide long fast-swipe jumps into smooth evenly spaced waypoints
    if (stepDist > maxChord) {
      final segments = (stepDist / 11.0).ceil();
      for (int s = 1; s < segments; s++) {
        final t = s / segments;
        path.add(Offset(pLast.dx + stepVec.dx * t, pLast.dy + stepVec.dy * t));
      }
      path.add(newPoint);
      return;
    }

    // Subtle real-time Laplacian fairing on previous interior vertex removes
    // 1-3px screen-pixel staircase jitter while keeping curves faithful.
    if (path.length >= 2) {
      final pPrev = path[path.length - 2];
      final prevDist = (pLast - pPrev).distance;
      if (prevDist < 20.0) {
        final midX = (pPrev.dx + newPoint.dx) * 0.5;
        final midY = (pPrev.dy + newPoint.dy) * 0.5;
        path[path.length - 1] = Offset(
          pLast.dx + (midX - pLast.dx) * 0.24,
          pLast.dy + (midY - pLast.dy) * 0.24,
        );
      }
    }

    path.add(newPoint);
  }

  /// Computes a smooth runway/helipad tail without abrupt jumps on finger lift.
  static List<Offset> finalizeLandingTail({
    required List<Offset> drawnPoints,
    required Offset targetPos,
    required double targetHeading,
    required bool isHelicopter,
  }) {
    final result = List<Offset>.from(drawnPoints);
    final forward = Offset(cos(targetHeading), sin(targetHeading));

    if (!isHelicopter) {
      // Trim only points drawn notably past the runway threshold down the strip
      while (result.length > 1) {
        final pt = result.last;
        final past = (pt.dx - targetPos.dx) * forward.dx +
            (pt.dy - targetPos.dy) * forward.dy;
        if (past > 10.0) {
          result.removeLast();
        } else {
          break;
        }
      }
    }

    if (result.isEmpty) {
      result.add(targetPos);
      return result;
    }

    final last = result.last;
    final gap = (targetPos - last).distance;
    if (gap > 8.0) {
      if (!isHelicopter && gap > 14.0) {
        final preThreshold = targetPos - forward * (gap * 0.45);
        final midpoint = Offset(
          (last.dx + targetPos.dx) * 0.5,
          (last.dy + targetPos.dy) * 0.5,
        );
        final bridge = Offset.lerp(midpoint, preThreshold, 0.55)!;
        if ((bridge - last).distance >= 5.0 && (targetPos - bridge).distance >= 5.0) {
          result.add(bridge);
        }
      }
      result.add(targetPos);
    }
    return result;
  }

  /// Walks along [pos, ...path] by [lookAheadDist] px to return a smooth
  /// pure-pursuit target so aircraft steer gracefully through curves without jitter.
  static Offset computeLookAheadTarget(
    Offset pos,
    List<Offset> path,
    double lookAheadDist,
  ) {
    if (path.isEmpty) return pos;
    double remaining = lookAheadDist;
    Offset prev = pos;

    for (final pt in path) {
      final dx = pt.dx - prev.dx;
      final dy = pt.dy - prev.dy;
      final segLen = sqrt(dx * dx + dy * dy);
      if (segLen < 0.001) {
        prev = pt;
        continue;
      }
      if (segLen >= remaining) {
        final t = remaining / segLen;
        return Offset(prev.dx + dx * t, prev.dy + dy * t);
      }
      remaining -= segLen;
      prev = pt;
    }
    return path.last;
  }

  /// Builds a C1-smooth continuous midpoint quadratic Bézier Flutter Path
  /// from [startPos] through all [points] (no polygonal snaps or loops).
  static Path buildSmoothSplinePath(Offset startPos, List<Offset> points) {
    final path = Path()..moveTo(startPos.dx, startPos.dy);
    if (points.isEmpty) return path;

    if (points.length == 1) {
      path.lineTo(points[0].dx, points[0].dy);
      return path;
    }

    final allPoints = <Offset>[startPos, ...points];
    final firstMid = Offset(
      (allPoints[0].dx + allPoints[1].dx) * 0.5,
      (allPoints[0].dy + allPoints[1].dy) * 0.5,
    );
    path.lineTo(firstMid.dx, firstMid.dy);
    for (int i = 1; i < allPoints.length - 1; i++) {
      final p0 = allPoints[i];
      final p1 = allPoints[i + 1];
      final mid = Offset((p0.dx + p1.dx) * 0.5, (p0.dy + p1.dy) * 0.5);
      path.quadraticBezierTo(p0.dx, p0.dy, mid.dx, mid.dy);
    }
    path.lineTo(allPoints.last.dx, allPoints.last.dy);
    return path;
  }

  /// Calculates shortest angular difference wrapped into [-pi, pi].
  static double normalizeAngle(double angle) {
    while (angle < -pi) {
      angle += 2 * pi;
    }
    while (angle > pi) {
      angle -= 2 * pi;
    }
    return angle;
  }

  /// Clamps angular rotation to realistic civil aircraft bank angle turn rates.
  static double steerTowards({
    required double currentHeading,
    required double targetHeading,
    required double maxTurnRate,
  }) {
    final diff = normalizeAngle(targetHeading - currentHeading);
    if (diff.abs() <= maxTurnRate) {
      return targetHeading;
    }
    return normalizeAngle(currentHeading + diff.sign * maxTurnRate);
  }

  /// Smooth angular interpolation (slerp) between two angles with shortest path wrapping.
  static double lerpAngle(double a, double b, double t) {
    final diff = normalizeAngle(b - a);
    return normalizeAngle(a + diff * t.clamp(0.0, 1.0));
  }

  /// Trims any initial waypoints of [points] that a moving vehicle at [vehiclePos]
  /// (facing [vehicleHeading]) has already passed or covered along its drawn route,
  /// so the active/committed path starts forward from the vehicle's current position
  /// instead of turning back or looping around already-covered points.
  static List<Offset> trimCoveredRoutePrefix(
    List<Offset> points,
    Offset vehiclePos,
    double vehicleHeading, {
    bool Function(Offset nextPoint)? canAdvancePast,
  }) {
    if (points.length <= 1) return List<Offset>.from(points);

    final pts = List<Offset>.from(points);
    final fwd = Offset(cos(vehicleHeading), sin(vehicleHeading));

    // Step 1: Sequentially locate the initial contiguous corridor closest to
    // [vehiclePos] so covered waypoints behind the moving vehicle are trimmed
    // without falsely jumping to a later return curve.
    var enteredProximity = false;
    var bestDist = double.infinity;
    var bestSegIdx = -1;
    var bestT = 0.0;

    for (int i = 0; i < pts.length - 1; i++) {
      final a = pts[i];
      final b = pts[i + 1];
      final ab = b - a;
      final abLen2 = ab.dx * ab.dx + ab.dy * ab.dy;
      final rawT = abLen2 < 0.001
          ? 0.0
          : ((vehiclePos.dx - a.dx) * ab.dx + (vehiclePos.dy - a.dy) * ab.dy) / abLen2;
      final t = rawT.clamp(0.0, 1.0);
      final proj = Offset(a.dx + ab.dx * t, a.dy + ab.dy * t);
      final d = (vehiclePos - proj).distance;

      if (d <= 36.0) {
        enteredProximity = true;
      }
      if (d < bestDist) {
        bestDist = d;
        bestSegIdx = i;
        bestT = t;
      }
      if (enteredProximity && d > 54.0) {
        break;
      }
    }

    if (bestSegIdx >= 0 && bestDist <= 34.0 && (bestSegIdx > 0 || bestT > 0.08)) {
      final candidate = pts.sublist(bestSegIdx + 1);
      if (candidate.isNotEmpty && (canAdvancePast == null || canAdvancePast(candidate.first))) {
        pts
          ..clear()
          ..addAll(candidate);
      }
    }

    // Step 2: Drop tiny behind-the-bumper or right-under-center touch offsets so
    // the vehicle never loops backward at launch.
    while (pts.length > 1) {
      final first = pts.first;
      final diff = first - vehiclePos;
      final dist = diff.distance;
      final forwardDot = diff.dx * fwd.dx + diff.dy * fwd.dy;
      final shouldTrim = dist <= 12.0 || (dist <= 28.0 && forwardDot <= 4.0);
      if (!shouldTrim) break;
      if (canAdvancePast != null && !canAdvancePast(pts[1])) break;
      pts.removeAt(0);
    }

    return pts;
  }
}

