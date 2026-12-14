import 'dart:math';
import 'package:flutter/material.dart';
import '../../data/models/aircraft.dart';

/// Accurate physical hitbox collision detection utility.
/// Collisions only trigger when the actual physical geometry (fuselage & wings)
/// of two aircraft physically overlap/intersect.
class HitboxUtil {
  /// Checks whether two aircraft have an ACTUAL physical hitbox overlap.
  static bool hasActualHitboxOverlap(AircraftModel a, AircraftModel b) {
    // 1. Broad-phase bounding circle check
    final scaleA = a.isHelicopter ? a.heloScale : a.aircraftScale;
    final scaleB = b.isHelicopter ? b.heloScale : b.aircraftScale;

    final spanA = a.wingspan * scaleA;
    final spanB = b.wingspan * scaleB;

    final centerDist = (a.position - b.position).distance;
    final maxContactThreshold = (spanA + spanB) * 0.52;

    if (centerDist > maxContactThreshold) {
      return false; // Far apart, impossible to overlap
    }

    // 2. Narrow-phase geometry extraction
    final geomA = _extractAircraftGeometry(a, spanA);
    final geomB = _extractAircraftGeometry(b, spanB);

    // 3. Physical capsule & segment distance checks
    // Fuselage to Fuselage
    if (_segmentsOverlap(
      geomA.fuselageStart,
      geomA.fuselageEnd,
      geomA.fuselageRadius,
      geomB.fuselageStart,
      geomB.fuselageEnd,
      geomB.fuselageRadius,
    )) {
      return true;
    }

    // Fuselage A to Wings B
    if (_segmentsOverlap(
      geomA.fuselageStart,
      geomA.fuselageEnd,
      geomA.fuselageRadius,
      geomB.wingLeft,
      geomB.wingRight,
      geomB.wingRadius,
    )) {
      return true;
    }

    // Wings A to Fuselage B
    if (_segmentsOverlap(
      geomA.wingLeft,
      geomA.wingRight,
      geomA.wingRadius,
      geomB.fuselageStart,
      geomB.fuselageEnd,
      geomB.fuselageRadius,
    )) {
      return true;
    }

    // Wings A to Wings B
    if (_segmentsOverlap(
      geomA.wingLeft,
      geomA.wingRight,
      geomA.wingRadius,
      geomB.wingLeft,
      geomB.wingRight,
      geomB.wingRadius,
    )) {
      return true;
    }

    return false;
  }

  static _AircraftGeometry _extractAircraftGeometry(AircraftModel plane, double wingspan) {
    final pos = plane.position;
    final hdg = plane.heading;

    final forward = Offset(cos(hdg), sin(hdg));
    final right = Offset(-sin(hdg), cos(hdg));

    final length = plane.isHelicopter ? wingspan * 0.9 : wingspan * 1.05;
    final fuselageRadius = max(3.5, wingspan * 0.12);
    final wingRadius = 2.4;

    final noseOffset = forward * (length * 0.44);
    final tailOffset = forward * (length * 0.40);

    final wingRoot = pos - forward * (length * 0.05);
    final wingHalfSpan = wingspan * (plane.isHelicopter ? 0.35 : 0.46);

    return _AircraftGeometry(
      fuselageStart: pos + noseOffset,
      fuselageEnd: pos - tailOffset,
      fuselageRadius: fuselageRadius,
      wingLeft: wingRoot + right * wingHalfSpan,
      wingRight: wingRoot - right * wingHalfSpan,
      wingRadius: wingRadius,
    );
  }

  static bool _segmentsOverlap(
    Offset p1,
    Offset q1,
    double r1,
    Offset p2,
    Offset q2,
    double r2,
  ) {
    final dist = segmentToSegmentDistance(p1, q1, p2, q2);
    return dist < (r1 + r2);
  }

  /// Calculates minimum Euclidean distance between two line segments in 2D.
  static double segmentToSegmentDistance(Offset p1, Offset q1, Offset p2, Offset q2) {
    final d1 = q1 - p1;
    final d2 = q2 - p2;
    final r = p1 - p2;

    final a = d1.dx * d1.dx + d1.dy * d1.dy; // Squared length of segment 1
    final e = d2.dx * d2.dx + d2.dy * d2.dy; // Squared length of segment 2
    final f = d2.dx * r.dx + d2.dy * r.dy;

    // Check if either or both segments degenerate into points
    if (a <= 1e-6 && e <= 1e-6) {
      return (p1 - p2).distance;
    }
    if (a <= 1e-6) {
      return pointToSegmentDistance(p1, p2, q2);
    }
    if (e <= 1e-6) {
      return pointToSegmentDistance(p2, p1, q1);
    }

    final c = d1.dx * r.dx + d1.dy * r.dy;
    final b = d1.dx * d2.dx + d1.dy * d2.dy;
    final denom = a * e - b * b;

    double s = 0.0;
    if (denom != 0.0) {
      s = ((b * f - c * e) / denom).clamp(0.0, 1.0);
    }

    double t = (b * s + f) / e;
    if (t < 0.0) {
      t = 0.0;
      s = (-c / a).clamp(0.0, 1.0);
    } else if (t > 1.0) {
      t = 1.0;
      s = ((b - c) / a).clamp(0.0, 1.0);
    }

    final closestPoint1 = p1 + d1 * s;
    final closestPoint2 = p2 + d2 * t;
    return (closestPoint1 - closestPoint2).distance;
  }

  static double pointToSegmentDistance(Offset pt, Offset segA, Offset segB) {
    final seg = segB - segA;
    final lenSq = seg.dx * seg.dx + seg.dy * seg.dy;
    if (lenSq == 0) return (pt - segA).distance;

    final t = (((pt.dx - segA.dx) * seg.dx + (pt.dy - segA.dy) * seg.dy) / lenSq).clamp(0.0, 1.0);
    final projection = segA + seg * t;
    return (pt - projection).distance;
  }
}

class _AircraftGeometry {
  final Offset fuselageStart;
  final Offset fuselageEnd;
  final double fuselageRadius;
  final Offset wingLeft;
  final Offset wingRight;
  final double wingRadius;

  _AircraftGeometry({
    required this.fuselageStart,
    required this.fuselageEnd,
    required this.fuselageRadius,
    required this.wingLeft,
    required this.wingRight,
    required this.wingRadius,
  });
}

