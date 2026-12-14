import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/theme/atc_colors.dart';
import '../models/aircraft.dart';
import '../models/airport.dart';

/// The 10 handcrafted base templates randomized procedurally for Classic Mode.
enum ClassicAirportTemplate {
  twoHorizontal('Two Horizontal Runways', 'Easy'),
  twoVertical('Two Vertical Runways', 'Easy'),
  twoDiagonal('Two Diagonal Runways', 'Easy'),
  parallelDiagonal('Parallel Diagonal Runways', 'Medium'),
  crossRunways('Cross-Shaped Runways', 'Medium'),
  threeMixedAngles('Three Runways (Mixed Angles)', 'Medium'),
  triangleLayout('Triangle Arrangement', 'Hard'),
  threeIntersecting('Three Intersecting Runways', 'Hard'),
  fourAroundAirport('Four Runways Around Airport', 'Expert'),
  randomMixed('Random Mixed-Angle Runways', 'Expert');

  final String title;
  final String difficulty;
  const ClassicAirportTemplate(this.title, this.difficulty);
}

/// Procedural Airport Generator for Classic Mode.
/// Produces a new seeded airport layout on every Classic session while enforcing
/// strict geometric & playability validation so no runway covers another entry dot.
class ClassicAirportGenerator {
  static final Random _seedRng = Random();

  static const List<Color> _runwayPalette = [
    AtcColors.solidRed,
    AtcColors.solidBlue,
    AtcColors.solidGreen,
    AtcColors.solidOrange,
  ];

  static const List<Color> _helipadPalette = [
    AtcColors.solidYellow,
    AtcColors.solidPurple,
  ];

  /// Generates a fresh validated Classic Mode airport.
  /// Pass [seed] to replay an exact layout (`Airport Layout #seed`),
  /// and [forceTemplate] for deterministic template testing.
  static AirportData generate({
    int? seed,
    ClassicAirportTemplate? forceTemplate,
  }) {
    final baseSeed = seed ?? (1000 + _seedRng.nextInt(9000));

    for (int attempt = 0; attempt < 48; attempt++) {
      final attemptSeed = baseSeed + attempt * 7919;
      final rng = Random(attemptSeed);
      final template = forceTemplate ??
          ClassicAirportTemplate.values[
              rng.nextInt(ClassicAirportTemplate.values.length)];

      final candidate = _buildFromTemplate(
        displaySeed: baseSeed,
        template: template,
        rng: rng,
      );

      if (validateAirportLayout(candidate)) {
        return candidate;
      }
    }

    // Guaranteed verified fallback layout using requested seed
    return _buildGuaranteedFallback(
      displaySeed: baseSeed,
      template: forceTemplate ?? ClassicAirportTemplate.crossRunways,
    );
  }

  /// Validates that all runways, entry dots, and helipads fit on a narrow mobile
  /// portrait screen, maintain unique colors, and never overlap another entry dot.
  static bool validateAirportLayout(AirportData airport) {
    if (airport.runways.length < 2 || airport.runways.length > 4) return false;
    if (airport.helipads.isEmpty || airport.helipads.length > 2) return false;

    const double maxSafeX = 148.0;
    const double maxSafeY = 195.0;

    final seenColors = <int>{};
    bool hasHeavyCapable = false;

    final thresholds = <Offset>[];
    for (final rwy in airport.runways) {
      if (!seenColors.add(rwy.runwayColor.toARGB32())) {
        return false; // Duplicate runway colors disallowed
      }
      if (!rwy.isTakeoffOnly &&
          rwy.allowedCategories.contains(AircraftCategory.wideBodyHeavy) &&
          rwy.lengthPixels >= 210.0) {
        hasHeavyCapable = true;
      }

      final tPt = rwy.getThresholdWorldPoint(Offset.zero);
      final sPt = rwy.getStopWorldPoint(Offset.zero);
      if (tPt.dx.abs() > maxSafeX ||
          tPt.dy.abs() > maxSafeY ||
          sPt.dx.abs() > maxSafeX ||
          sPt.dy.abs() > maxSafeY) {
        return false; // Extends outside playable mobile portrait bounds
      }
      thresholds.add(tPt);
    }

    if (!hasHeavyCapable) return false;

    // Entry dot clearance: no runway may cover/cross close to another's entry dot,
    // and nearly-parallel runways must have clean perpendicular separation.
    for (int i = 0; i < airport.runways.length; i++) {
      final ri = airport.runways[i];
      final ti = thresholds[i];
      for (int j = 0; j < airport.runways.length; j++) {
        if (i == j) continue;
        final rj = airport.runways[j];
        final tj = thresholds[j];

        if ((ti - tj).distance < 46.0) return false;
        if (rj.distanceToRunway(ti, Offset.zero) < 32.0) return false;

        final angleDiff = _acuteAngleDegDiff(ri.headingDeg, rj.headingDeg);
        if (angleDiff < 24.0) {
          final centerGap = rj.distanceToRunway(ri.centerOffset, Offset.zero);
          if (centerGap < 46.0) return false;
        }
      }
    }

    // Helipad uniqueness & runway/entry separation
    for (int i = 0; i < airport.helipads.length; i++) {
      final pad = airport.helipads[i];
      if (!seenColors.add(pad.helipadColor.toARGB32())) return false;
      if (pad.offset.dx.abs() > 138.0 || pad.offset.dy.abs() > 180.0) {
        return false;
      }

      for (final rwy in airport.runways) {
        if (rwy.distanceToRunway(pad.offset, Offset.zero) < 34.0) return false;
        final tPt = rwy.getThresholdWorldPoint(Offset.zero);
        if ((pad.offset - tPt).distance < 42.0) return false;
      }
      for (int k = i + 1; k < airport.helipads.length; k++) {
        if ((pad.offset - airport.helipads[k].offset).distance < 52.0) {
          return false;
        }
      }
    }

    return true;
  }

  static double _acuteAngleDegDiff(double aDeg, double bDeg) {
    var diff = ((aDeg - bDeg) % 180.0).abs();
    if (diff > 90.0) diff = 180.0 - diff;
    return diff;
  }

  static AirportData _buildFromTemplate({
    required int displaySeed,
    required ClassicAirportTemplate template,
    required Random rng,
  }) {
    final colors = List<Color>.from(_runwayPalette)..shuffle(rng);
    final padColors = List<Color>.from(_helipadPalette)..shuffle(rng);

    double jit(double range) => (rng.nextDouble() * 2.0 - 1.0) * range;
    bool flip() => rng.nextBool();

    final specs = <({Offset pos, double deg, double len, bool heavy, bool positiveEnd})>[];
    int helipadCount = 1;

    switch (template) {
      case ClassicAirportTemplate.twoHorizontal:
        specs.add((
          pos: Offset(jit(14), -58 + jit(12)),
          deg: jit(8),
          len: 212 + rng.nextDouble() * 14,
          heavy: true,
          positiveEnd: flip(),
        ));
        specs.add((
          pos: Offset(jit(18), 64 + jit(12)),
          deg: jit(9),
          len: 170 + rng.nextDouble() * 28,
          heavy: false,
          positiveEnd: flip(),
        ));
        helipadCount = rng.nextBool() ? 1 : 2;
        break;

      case ClassicAirportTemplate.twoVertical:
        specs.add((
          pos: Offset(-68 + jit(10), jit(20)),
          deg: 90 + jit(8),
          len: 212 + rng.nextDouble() * 16,
          heavy: true,
          positiveEnd: flip(),
        ));
        specs.add((
          pos: Offset(68 + jit(10), jit(22)),
          deg: 90 + jit(8),
          len: 170 + rng.nextDouble() * 26,
          heavy: false,
          positiveEnd: flip(),
        ));
        helipadCount = 1;
        break;

      case ClassicAirportTemplate.twoDiagonal:
        final baseDeg = flip() ? (35 + jit(12)) : (-35 + jit(12));
        final perpRad = (baseDeg + 90) * pi / 180.0;
        final sep = 56.0 + rng.nextDouble() * 16.0;
        specs.add((
          pos: Offset(cos(perpRad) * sep, sin(perpRad) * sep) + Offset(jit(10), jit(10)),
          deg: baseDeg + jit(4),
          len: 212 + rng.nextDouble() * 12,
          heavy: true,
          positiveEnd: flip(),
        ));
        specs.add((
          pos: Offset(-cos(perpRad) * sep, -sin(perpRad) * sep) + Offset(jit(10), jit(10)),
          deg: baseDeg + jit(8),
          len: 165 + rng.nextDouble() * 28,
          heavy: false,
          positiveEnd: flip(),
        ));
        helipadCount = rng.nextBool() ? 1 : 2;
        break;

      case ClassicAirportTemplate.parallelDiagonal:
        final baseDeg = 22.0 + rng.nextDouble() * 135.0;
        final perpRad = (baseDeg + 90) * pi / 180.0;
        final sep = 54.0 + rng.nextDouble() * 14.0;
        specs.add((
          pos: Offset(cos(perpRad) * sep, sin(perpRad) * sep),
          deg: baseDeg,
          len: 212 + rng.nextDouble() * 10,
          heavy: true,
          positiveEnd: flip(),
        ));
        specs.add((
          pos: Offset(-cos(perpRad) * sep, -sin(perpRad) * sep),
          deg: baseDeg,
          len: 180 + rng.nextDouble() * 20,
          heavy: false,
          positiveEnd: flip(),
        ));
        helipadCount = 2;
        break;

      case ClassicAirportTemplate.crossRunways:
        final angle1 = jit(25);
        final angle2 = angle1 + (flip() ? 70 : -70) + jit(16);
        specs.add((
          pos: Offset(jit(12), jit(16)),
          deg: angle1,
          len: 214 + rng.nextDouble() * 14,
          heavy: true,
          positiveEnd: flip(),
        ));
        specs.add((
          pos: Offset(jit(14), jit(18)),
          deg: angle2,
          len: 185 + rng.nextDouble() * 25,
          heavy: false,
          positiveEnd: flip(),
        ));
        helipadCount = 2;
        break;

      case ClassicAirportTemplate.threeMixedAngles:
        specs.add((
          pos: Offset(jit(10), -78 + jit(8)),
          deg: jit(10),
          len: 212 + rng.nextDouble() * 10,
          heavy: true,
          positiveEnd: flip(),
        ));
        specs.add((
          pos: Offset(-62 + jit(10), 56 + jit(10)),
          deg: 55 + jit(16),
          len: 162 + rng.nextDouble() * 18,
          heavy: false,
          positiveEnd: flip(),
        ));
        specs.add((
          pos: Offset(62 + jit(10), 56 + jit(10)),
          deg: -45 + jit(16),
          len: 158 + rng.nextDouble() * 18,
          heavy: false,
          positiveEnd: flip(),
        ));
        helipadCount = 2;
        break;

      case ClassicAirportTemplate.triangleLayout:
        final rot = rng.nextDouble() * 360.0;
        const rCenter = 66.0;
        for (int i = 0; i < 3; i++) {
          final theta = (rot + i * 120.0) * pi / 180.0;
          final rwyDeg = rot + i * 120.0 + 90.0 + jit(6);
          specs.add((
            pos: Offset(cos(theta) * rCenter, sin(theta) * rCenter * 1.15),
            deg: rwyDeg,
            len: i == 0 ? 210.0 : (152.0 + rng.nextDouble() * 18.0),
            heavy: i == 0,
            positiveEnd: flip(),
          ));
        }
        helipadCount = 2;
        break;

      case ClassicAirportTemplate.threeIntersecting:
        final base = jit(25);
        specs.add((
          pos: Offset(jit(8), jit(8)),
          deg: base,
          len: 215 + rng.nextDouble() * 12,
          heavy: true,
          positiveEnd: flip(),
        ));
        specs.add((
          pos: Offset(jit(10), jit(10)),
          deg: base + 58 + jit(8),
          len: 185 + rng.nextDouble() * 20,
          heavy: false,
          positiveEnd: flip(),
        ));
        specs.add((
          pos: Offset(jit(10), jit(10)),
          deg: base - 58 + jit(8),
          len: 175 + rng.nextDouble() * 20,
          heavy: false,
          positiveEnd: flip(),
        ));
        helipadCount = 2;
        break;

      case ClassicAirportTemplate.fourAroundAirport:
        specs.add((
          pos: Offset(jit(8), -134 + jit(6)),
          deg: jit(6),
          len: 212 + rng.nextDouble() * 10,
          heavy: true,
          positiveEnd: flip(),
        ));
        specs.add((
          pos: Offset(jit(8), 134 + jit(6)),
          deg: jit(6),
          len: 174 + rng.nextDouble() * 14,
          heavy: false,
          positiveEnd: flip(),
        ));
        specs.add((
          pos: Offset(-98 + jit(6), jit(8)),
          deg: 90 + jit(6),
          len: 148 + rng.nextDouble() * 10,
          heavy: false,
          positiveEnd: flip(),
        ));
        specs.add((
          pos: Offset(98 + jit(6), jit(8)),
          deg: 90 + jit(6),
          len: 148 + rng.nextDouble() * 10,
          heavy: false,
          positiveEnd: flip(),
        ));
        helipadCount = 2;
        break;

      case ClassicAirportTemplate.randomMixed:
        final count = 3 + rng.nextInt(2); // 3 or 4 runways
        for (int i = 0; i < count; i++) {
          final sectorY = -95.0 + (190.0 / (count - 1)) * i + jit(14);
          final deg = rng.nextDouble() * 180.0;
          specs.add((
            pos: Offset(jit(34), sectorY),
            deg: deg,
            len: i == 0 ? 212.0 : (152.0 + rng.nextDouble() * 34.0),
            heavy: i == 0,
            positiveEnd: flip(),
          ));
        }
        helipadCount = 1 + rng.nextInt(2);
        break;
    }

    final runways = <RunwayData>[];
    for (int i = 0; i < specs.length; i++) {
      final s = specs[i];
      final (id, negId, posId) = _formatRunwayNumbers(s.deg);
      final thresh = s.positiveEnd ? posId : negId;
      runways.add(
        RunwayData(
          id: id,
          activeThresholdId: thresh,
          headingDeg: s.deg,
          lengthMeters: s.heavy ? 3600 : 2650,
          centerOffset: s.pos,
          lengthPixels: s.len,
          widthPixels: s.heavy ? 16 : 13,
          runwayColor: colors[i],
          allowedCategories: s.heavy
              ? const [
                  AircraftCategory.wideBodyHeavy,
                  AircraftCategory.narrowBody,
                  AircraftCategory.turboprop,
                  AircraftCategory.militaryFighter,
                ]
              : const [
                  AircraftCategory.narrowBody,
                  AircraftCategory.turboprop,
                  AircraftCategory.militaryFighter,
                ],
        ),
      );
    }

    // Place helipads cleanly in clear pockets away from runways and entry dots
    final helipads = <HelipadData>[];
    final candidatePads = [
      const Offset(-102, -98),
      const Offset(102, -98),
      const Offset(-102, 98),
      const Offset(102, 98),
      const Offset(-36, -42),
      const Offset(36, 42),
      const Offset(-36, 42),
      const Offset(36, -42),
      const Offset(0, -138),
      const Offset(0, 138),
      const Offset(-112, 0),
      const Offset(112, 0),
      const Offset(0, 0),
    ]..shuffle(rng);

    for (final pt in candidatePads) {
      final jittered = Offset(
        (pt.dx + jit(14)).clamp(-126.0, 126.0),
        (pt.dy + jit(14)).clamp(-162.0, 162.0),
      );
      bool clear = true;
      for (final rwy in runways) {
        if (rwy.distanceToRunway(jittered, Offset.zero) < 38.0) {
          clear = false;
          break;
        }
        if ((jittered - rwy.getThresholdWorldPoint(Offset.zero)).distance < 46.0) {
          clear = false;
          break;
        }
      }
      for (final existing in helipads) {
        if ((jittered - existing.offset).distance < 56.0) {
          clear = false;
          break;
        }
      }
      if (clear) {
        helipads.add(
          HelipadData(
            id: 'H${helipads.length + 1}',
            offset: jittered,
            radius: 15,
            helipadColor: padColors[helipads.length],
          ),
        );
        if (helipads.length >= helipadCount) break;
      }
    }

    return AirportData(
      code: 'CLS-$displaySeed',
      iata: '#$displaySeed',
      name: 'Airport Layout #$displaySeed',
      city: 'Sector #$displaySeed',
      stageNumber: 0,
      targetLandings: 999,
      windHeadingDeg: 270,
      windSpeedKnots: 10,
      activeRunwayId: runways.first.activeThresholdId,
      description: '${template.title} (${template.difficulty})',
      runways: runways,
      helipads: helipads,
      obstacles: const [
        AirportObstacle(
          id: 'TWR-CLS',
          name: 'ATC Control Tower',
          offset: Offset(-14, -36),
          radius: 12.0,
          type: 'tower',
          allowOverflight: true,
        ),
      ],
      layoutSeed: displaySeed,
      layoutTemplateName: template.title,
    );
  }

  static (String id, String negId, String posId) _formatRunwayNumbers(double headingDeg) {
    // Convert canvas X-axis rotation to compass runway digits (01..36)
    final compass = ((headingDeg + 90.0) % 180.0 + 180.0) % 180.0;
    int low = ((compass / 10.0).round()) % 18;
    if (low == 0) low = 18;
    final high = low + 18;
    final lowStr = low.toString().padLeft(2, '0');
    final highStr = high.toString().padLeft(2, '0');
    return ('$lowStr/$highStr', lowStr, highStr);
  }

  static AirportData _buildGuaranteedFallback({
    required int displaySeed,
    required ClassicAirportTemplate template,
  }) {
    return AirportData(
      code: 'CLS-$displaySeed',
      iata: '#$displaySeed',
      name: 'Airport Layout #$displaySeed',
      city: 'Sector #$displaySeed',
      stageNumber: 0,
      targetLandings: 999,
      windHeadingDeg: 270,
      windSpeedKnots: 10,
      activeRunwayId: '27',
      description: '${template.title} (${template.difficulty})',
      layoutSeed: displaySeed,
      layoutTemplateName: template.title,
      runways: const [
        RunwayData(
          id: '09/27',
          activeThresholdId: '27',
          headingDeg: 0.0,
          lengthMeters: 3600,
          centerOffset: Offset(0, -10),
          lengthPixels: 216,
          widthPixels: 16,
          runwayColor: AtcColors.solidRed,
        ),
        RunwayData(
          id: '14/32',
          activeThresholdId: '14',
          headingDeg: -22.0,
          lengthMeters: 2800,
          centerOffset: Offset(18, 84),
          lengthPixels: 170,
          widthPixels: 13,
          runwayColor: AtcColors.solidBlue,
          allowedCategories: [
            AircraftCategory.narrowBody,
            AircraftCategory.turboprop,
            AircraftCategory.militaryFighter,
          ],
        ),
      ],
      helipads: const [
        HelipadData(
          id: 'H1',
          offset: Offset(-102, 54),
          radius: 15,
          helipadColor: AtcColors.solidYellow,
        ),
      ],
      obstacles: const [
        AirportObstacle(
          id: 'TWR-CLS',
          name: 'ATC Control Tower',
          offset: Offset(-14, -36),
          radius: 12.0,
          type: 'tower',
          allowOverflight: true,
        ),
      ],
    );
  }
}

