import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../../core/math/catmull_rom.dart';
import '../../core/theme/atc_colors.dart';
import '../../core/theme/radar_theme.dart';
import '../../data/models/aircraft.dart';

/// Top-down vector aircraft component with authentic aeronautical blueprints,
/// realistic cockpit glass, wing navigation strobes, engine cowlings, spinning turboprops,
/// and Indian Air Force (IAF) fighter jets.
class AircraftComponent extends PositionComponent {
  final AircraftModel model;
  final void Function(AircraftModel plane)? onRolloutCompleted;
  final void Function(AircraftModel plane)? onHelicopterParkedCompleted;
  RadarTheme theme;
  bool isSelected = false;
  double _rotorAngle = 0.0;
  double _strobeTimer = 0.0;
  bool _strobeOn = false;
  double _crashTimer = 0.0;

  AircraftComponent({
    required this.model,
    required this.theme,
    this.onRolloutCompleted,
    this.onHelicopterParkedCompleted,
  }) : super(
          position: Vector2(model.position.dx, model.position.dy),
          anchor: Anchor.center,
        );

  void updateTheme(RadarTheme newTheme) {
    theme = newTheme;
  }

  @override
  void update(double dt) {
    super.update(dt);

    // Post-Landing state (Aircraft or Helicopter settled on ground)
    if (model.state == AircraftFlightState.landed) {
      if (model.isHelicopter) {
        // Requirement 6: The helicopter remains positioned at the center of the helipad after landing
        if (model.helipadCenter != null) {
          position.x = model.helipadCenter!.dx;
          position.y = model.helipadCenter!.dy;
          model.position = model.helipadCenter!;
        }
        model.heloScale = 0.76;

        // Rotor gently slows down to stop on the helipad
        model.heloLandedDwellTimer += dt;
        final rotorCoast = max(0.0, 5.0 * (1.0 - model.heloLandedDwellTimer / 2.0));
        _rotorAngle += dt * rotorCoast;

        // Ground dwell: Parked at full opacity for 3.0 seconds, then gentle fade out
        if (model.heloLandedDwellTimer > 3.0) {
          final fadeProgress = ((model.heloLandedDwellTimer - 3.0) / 1.2).clamp(0.0, 1.0);
          model.opacity = 1.0 - fadeProgress;
          if (fadeProgress >= 1.0) {
            onHelicopterParkedCompleted?.call(model);
          }
        }
      }
      return;
    }

    // Crashed: Rapid dramatic blinking & shockwave animation
    if (model.state == AircraftFlightState.crashed) {
      _crashTimer += dt * 6.5;
      return;
    }

    _rotorAngle += dt * (model.isHelicopter ? model.heloRotorSpeed : 32.0);
    _strobeTimer += dt;
    if (_strobeTimer >= 0.8) {
      _strobeTimer = 0.0;
      _strobeOn = !_strobeOn;
    }

    // 1. Airplane Runway Landing Flare, Shrink & Dwell/Hide Animation (maintains flight speed, decelerates smoothly)
    if (model.state == AircraftFlightState.landingRollout) {
      model.landingTimer += dt;
      final t = (model.landingTimer / model.landingDuration).clamp(0.0, 1.0);
      const rollPhaseEnd = 0.74;
      final rollT = (t / rollPhaseEnd).clamp(0.0, 1.0);

      // Smooth rotation interpolation from approach heading to runway heading
      if (model.landingStartHeading != null && model.targetRunwayHeading != null) {
        if (t < 0.35) {
          final rotT = Curves.easeInOutCubic.transform(t / 0.35);
          model.heading = CatmullRomSplineUtil.lerpAngle(
            model.landingStartHeading!,
            model.targetRunwayHeading!,
            rotT,
          );
        } else {
          model.heading = model.targetRunwayHeading!;
        }
      }

      // Smooth perspective size reduction while descending and rolling out on the runway (1.0 -> 0.58)
      final shrinkEase = Curves.easeInOutCubic.transform(rollT);
      model.aircraftScale = 1.0 - (1.0 - 0.58) * shrinkEase;

      // Smooth speed continuity from approach speed (never speeds up!) with gradual braking
      if (t <= rollPhaseEnd) {
        final decelFactor = 1.0 - Curves.easeOutQuad.transform(rollT) * 0.65;
        final currentRollSpeed = model.speed * decelFactor;
        final forwardAngle = model.landingRunwayStart != null
            ? (model.targetRunwayHeading ?? model.heading)
            : model.heading;
        final forward = Offset(cos(forwardAngle), sin(forwardAngle));
        final forwardStep = currentRollSpeed * dt;

        var nextX = position.x + forward.dx * forwardStep;
        var nextY = position.y + forward.dy * forwardStep;

        if (model.landingRunwayStart != null) {
          final start = model.landingRunwayStart!;
          final relX = nextX - start.dx;
          final relY = nextY - start.dy;
          final along = relX * forward.dx + relY * forward.dy;
          final projX = start.dx + forward.dx * along;
          final projY = start.dy + forward.dy * along;
          final latX = projX - nextX;
          final latY = projY - nextY;
          final latDist = hypot(latX, latY);
          if (latDist > 0.01) {
            final maxLatStep = min(latDist, max(4.0, model.speed * 0.65) * dt);
            nextX += (latX / latDist) * maxLatStep;
            nextY += (latY / latDist) * maxLatStep;
          }
        }

        model.rolloutTraveled += hypot(nextX - position.x, nextY - position.y);
        position.x = nextX;
        position.y = nextY;
        model.position = Offset(position.x, position.y);
      }

      // Settled dwell on runway (0.74 .. 0.84), then smooth hide/fade (0.84 .. 1.0)
      if (t >= 0.84) {
        model.opacity = (1.0 - (t - 0.84) / 0.16).clamp(0.0, 1.0);
      } else {
        model.opacity = 1.0;
      }

      // Complete landing animation
      if (model.landingTimer >= model.landingDuration) {
        model.path.clear();
        model.isLivePreviewLanding = false;
        model.state = AircraftFlightState.landed;
        model.status = AircraftStatus.landed;
        model.aircraftScale = 0.58;
        model.opacity = 0.0;
        onRolloutCompleted?.call(model);
        return;
      }
      return;
    }

    // 1b. Helicopter Helipad Landing Physics & Animation
    // Requirements:
    // 1. Move gradually toward exact center of helipad with smooth ease-in-out
    // 2. Decrease scale (perspective descent effect: 1.0 -> 0.76)
    // 3. Smoothly align with the center
    // 4. Reduce rotor blade speed gradually
    // 5. Complete landing animation with subtle settling bounce on skids
    // 6. Remain positioned at center of helipad
    if (model.state == AircraftFlightState.helicopterLanding) {
      model.heloLandingTimer += dt;
      final t = (model.heloLandingTimer / model.heloLandingDuration).clamp(0.0, 1.0);

      // Requirements 1 & 3: Smooth ease-in-out interpolation
      final easeProgress = Curves.easeInOutCubic.transform(t);

      final startPos = model.helipadLandingStart ?? model.position;
      final centerPos = model.helipadCenter ?? model.position;

      position.x = startPos.dx + (centerPos.dx - startPos.dx) * easeProgress;
      position.y = startPos.dy + (centerPos.dy - startPos.dy) * easeProgress;
      model.position = Offset(position.x, position.y);

      // Requirements 2 & 5: Perspective descent scale with subtle settling effect at touchdown
      if (t < 0.85) {
        // Continuous smooth descent
        final descentT = Curves.easeOutCubic.transform(t / 0.85);
        model.heloScale = 1.0 - (1.0 - 0.76) * descentT;
      } else {
        // Subtle settling effect at touchdown:
        // Skid compression and settling dampening
        final settleT = (t - 0.85) / 0.15;
        final bounce = sin(settleT * pi) * 0.035;
        model.heloScale = 0.76 - bounce;
      }

      // Requirement 4: Reduce rotor blade speed gradually as the helicopter lands
      final rotorDecel = Curves.easeOutQuad.transform(t);
      model.heloRotorSpeed = 32.0 * (1.0 - rotorDecel * 0.82); // Smoothly drops from 32 down to 5.8 rad/s idle
      _rotorAngle += dt * model.heloRotorSpeed;

      // Requirement 5 & 6: Reaches center, completes landing animation, settles at center
      if (model.heloLandingTimer >= model.heloLandingDuration) {
        model.path.clear();
        model.isLivePreviewLanding = false;
        position.x = centerPos.dx;
        position.y = centerPos.dy;
        model.position = centerPos;
        model.heloScale = 0.76;
        model.heloRotorSpeed = 5.0;
        model.state = AircraftFlightState.landed;
        model.status = AircraftStatus.landed;
        model.heloLandedDwellTimer = 0.0;
        onRolloutCompleted?.call(model);
      }
      return;
    }

    // 1b. Runway Take-Off Physics (Tap-to-launch in Level Ops or accelerating down departure runway)
    if (model.state == AircraftFlightState.takingOff) {
      if (model.isWaitingTakeoff) {
        model.position = Offset(position.x, position.y);
        return;
      }
      model.rolloutSpeed = min(model.speed, model.rolloutSpeed + dt * 28.0);
      final moveDist = model.rolloutSpeed * dt;
      model.rolloutTraveled += moveDist;

      position.x += cos(model.heading) * moveDist;
      position.y += sin(model.heading) * moveDist;

      if (model.rolloutTraveled >= model.rolloutTotalDistance) {
        model.state = AircraftFlightState.departing;
      }
      model.position = Offset(position.x, position.y);
      return;
    }

    // 2. Smooth Pure-Pursuit Forward Flight Following (Planes Control style)
    if (model.path.isNotEmpty) {
      double remainingDt = dt;
      const maxSubStep = 0.03;

      while (remainingDt > 0.0001) {
        final subDt = remainingDt > maxSubStep ? maxSubStep : remainingDt;
        remainingDt -= subDt;
        final stepDist = model.speed * subDt;

        if (model.path.isEmpty) {
          position.x += cos(model.heading) * stepDist;
          position.y += sin(model.heading) * stepDist;
          continue;
        }

        final captureRadius = (stepDist * 2.0 + 4.5).clamp(5.0, 8.0);

        // Consume reached waypoints or corners cleanly passed laterally
        while (model.path.isNotEmpty) {
          final wp = model.path.first;
          final dx = wp.dx - position.x;
          final dy = wp.dy - position.y;
          final dist = hypot(dx, dy);

          final isFinalLandingTarget =
              model.isLandingRoute && model.path.length == 1;
          final popRadius = isFinalLandingTarget ? 4.5 : captureRadius;

          if (dist <= popRadius) {
            model.path.removeAt(0);
            continue;
          }

          if (model.path.length >= 2 && dist <= 16.0) {
            final next = model.path[1];
            final segX = next.dx - wp.dx;
            final segY = next.dy - wp.dy;
            final dotPast =
                segX * (position.x - wp.dx) + segY * (position.y - wp.dy);
            if (dotPast > 0) {
              model.path.removeAt(0);
              continue;
            }
          }
          break;
        }

        if (model.path.isNotEmpty) {
          final lookAheadDist = (model.speed * 0.42).clamp(12.0, 20.0);
          final aimTarget = CatmullRomSplineUtil.computeLookAheadTarget(
            Offset(position.x, position.y),
            model.path,
            lookAheadDist,
          );

          final desiredHeading = atan2(
            aimTarget.dy - position.y,
            aimTarget.dx - position.x,
          );
          final angleDiff = CatmullRomSplineUtil.normalizeAngle(
            desiredHeading - model.heading,
          );

          model.heading = CatmullRomSplineUtil.steerTowards(
            currentHeading: model.heading,
            targetHeading: desiredHeading,
            maxTurnRate: model.maxTurnRate * subDt * 3.2,
          );

          // Prevent endless orbiting on a non-landing free endpoint behind wingtip
          if (model.path.length == 1 &&
              !model.isLandingRoute &&
              hypot(model.path.first.dx - position.x,
                      model.path.first.dy - position.y) <
                  15.0 &&
              angleDiff.abs() > pi * 0.48) {
            model.path.clear();
          }
        }

        // Fly continuously forward along current nose heading (no lateral crabbing)
        position.x += cos(model.heading) * stepDist;
        position.y += sin(model.heading) * stepDist;
      }

      if (model.path.isEmpty &&
          model.state == AircraftFlightState.followingPath &&
          !isSelected) {
        if (!model.isLandingRoute) {
          model.state = model.isDeparture
              ? AircraftFlightState.departing
              : AircraftFlightState.airborne;
          model.isLockedToRunway = false;
        }
      }
    } else if (model.isHelicopter &&
        model.isLandingRoute &&
        model.state == AircraftFlightState.ilsLocalizerCapture) {
      // Helicopter holding pattern over an occupied helipad until pad clears
      model.heading = CatmullRomSplineUtil.normalizeAngle(model.heading + dt * 2.2);
      position.x += cos(model.heading) * (model.speed * 0.75) * dt;
      position.y += sin(model.heading) * (model.speed * 0.75) * dt;
    } else {
      // Free straight flight along current heading
      position.x += cos(model.heading) * model.speed * dt;
      position.y += sin(model.heading) * model.speed * dt;
    }

    model.position = Offset(position.x, position.y);
  }

  static double hypot(double x, double y) => sqrt(x * x + y * y);

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    // If crashed, render the dramatic blinking explosion for 2-3 seconds before dialog
    if (model.state == AircraftFlightState.crashed) {
      _renderCrashExplosionBlink(canvas);
      return;
    }

    if (model.opacity < 1.0) {
      canvas.saveLayer(null, Paint()..color = Colors.white.withValues(alpha: model.opacity));
    }

    // 1. Rollout Tire Smoke Effect (active during touchdown & rollout deceleration)
    if (model.state == AircraftFlightState.landingRollout &&
        model.landingTimer <= model.landingDuration * 0.65) {
      _renderRolloutSmoke(canvas);
    }

    // 1b. Subtle Helipad Downwash Ground Effect Ring while descending
    if (model.isHelicopter && model.state == AircraftFlightState.helicopterLanding) {
      final t = (model.heloLandingTimer / model.heloLandingDuration).clamp(0.0, 1.0);
      final downwashRadius = 14.0 + t * 14.0;
      final downwashAlpha = (0.22 * (1.0 - t)).clamp(0.0, 0.22);
      final downwashPaint = Paint()
        ..color = Colors.white.withValues(alpha: downwashAlpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;
      canvas.drawCircle(Offset.zero, downwashRadius, downwashPaint);
    }

    // 2. Selection Halo (only when aircraft is selected by player)
    if (isSelected) {
      final selectPaint = Paint()
        ..color = theme.selectionHaloColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8;
      canvas.drawCircle(Offset.zero, model.wingspan * 0.9, selectPaint);
    }

    // 2b. Subtle Warning (80u), Emergency Fuel (30s countdown) & Waiting Takeoff cues
    if (model.state != AircraftFlightState.landingRollout &&
        model.state != AircraftFlightState.helicopterLanding &&
        model.state != AircraftFlightState.landed) {
      if (model.isWaitingTakeoff) {
        final tapPaint = Paint()
          ..color = (_strobeOn ? const Color(0xFFFACC15) : Colors.white).withValues(alpha: 0.9)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6;
        canvas.drawCircle(Offset.zero, model.wingspan * 0.78, tapPaint);
      } else if (model.isEmergencyFuel) {
        final emgPaint = Paint()
          ..color = (_strobeOn ? const Color(0xFFEF4444) : const Color(0xFFF59E0B))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0;
        canvas.drawCircle(Offset.zero, model.wingspan * 0.85, emgPaint);
        final secs = model.emergencyTimer.ceil().clamp(0, 30);
        final tp = TextPainter(
          text: TextSpan(
            text: 'SOS ${secs}s',
            style: TextStyle(
              color: _strobeOn ? const Color(0xFFEF4444) : const Color(0xFFFBBF24),
              fontSize: 8.0,
              fontWeight: FontWeight.w900,
              fontFamily: 'monospace',
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(-tp.width / 2, -model.wingspan * 0.7 - 12));
      } else if (model.tcasAlert || model.warningProximity) {
        final warnColor = model.tcasAlert
            ? const Color(0xFFEF4444)
            : const Color(0xFFFACC15);
        final tcasPaint = Paint()
          ..color = warnColor.withValues(alpha: _strobeOn ? 0.92 : 0.42)
          ..style = PaintingStyle.stroke
          ..strokeWidth = model.tcasAlert ? 1.8 : 1.4;
        canvas.drawCircle(Offset.zero, model.wingspan * 0.88, tcasPaint);
      }
    }

    // 3. Soft World-Space Drop Shadow + Crisp Single-Color Aircraft (White when routed)
    final double shadowFactor;
    if (model.state == AircraftFlightState.landingRollout) {
      final t = (model.landingTimer / model.landingDuration).clamp(0.0, 1.0);
      shadowFactor = (1.0 - t * 0.85).clamp(0.15, 1.0);
    } else if (model.state == AircraftFlightState.helicopterLanding) {
      final t = (model.heloLandingTimer / model.heloLandingDuration).clamp(0.0, 1.0);
      shadowFactor = (1.0 - t * 0.85).clamp(0.15, 1.0);
    } else {
      shadowFactor = 1.0;
    }

    final scale = model.isHelicopter ? model.heloScale : model.aircraftScale;

    canvas.save();
    canvas.translate(3.8 * shadowFactor, 5.8 * shadowFactor);
    canvas.rotate(model.heading);
    if (scale != 1.0) {
      canvas.scale(scale, scale);
    }
    _renderSilhouetteByCategory(canvas, shadowOnly: true);
    canvas.restore();

    canvas.save();
    canvas.rotate(model.heading);
    if (scale != 1.0) {
      canvas.scale(scale, scale);
    }
    _renderSilhouetteByCategory(canvas, shadowOnly: false);
    canvas.restore();

    // Upright accessibility shape badge centered on aircraft (persists even when routed white)
    if (model.state != AircraftFlightState.takingOff) {
      canvas.save();
      if (scale != 1.0) {
        canvas.scale(scale, scale);
      }
      final symbol = AtcColors.symbolForColor(model.primaryColor);
      final symbolFill = _isClearedWhite ? model.primaryColor : Colors.white;
      AtcColors.drawTargetSymbol(
        canvas,
        Offset.zero,
        symbol,
        model.isHelicopter ? 2.6 : 3.0,
        symbolFill,
        outlineColor: const Color(0xFF0F172A),
        strokeWidth: 0.9,
      );
      canvas.restore();
    }

    if (model.opacity < 1.0) {
      canvas.restore();
    }
  }

  void _renderSilhouetteByCategory(Canvas canvas, {bool shadowOnly = false}) {
    if (model.isHelicopter) {
      _renderApacheHelicopter(canvas, shadowOnly: shadowOnly);
    } else if (model.isFighterJet) {
      _renderF14TomcatJet(canvas, shadowOnly: shadowOnly);
    } else if (model.isTurboprop) {
      _renderA6MZeroPropeller(canvas, shadowOnly: shadowOnly);
    } else if (model.isWideBody) {
      _renderAntonov225Heavy(canvas, shadowOnly: shadowOnly);
    } else {
      _renderSr71Supersonic(canvas, shadowOnly: shadowOnly);
    }
  }

  /// Renders a flashing/blinking crash explosion with blast shockwaves & sparks
  void _renderCrashExplosionBlink(Canvas canvas) {
    final blinkPhase = (sin(_crashTimer * 2.2) + 1.0) / 2.0;
    final isStrobe = blinkPhase > 0.45;
    final blastColor = isStrobe ? const Color(0xFFEF4444) : const Color(0xFFF97316);

    // 1. Shockwave blast radius
    final blastRadius = model.wingspan * (0.8 + blinkPhase * 0.7);
    final blastGlow = Paint()
      ..color = blastColor.withValues(alpha: 0.5)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8.0);
    canvas.drawCircle(Offset.zero, blastRadius, blastGlow);

    final shockwavePaint = Paint()
      ..color = blastColor.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;
    canvas.drawCircle(Offset.zero, blastRadius * 0.7, shockwavePaint);

    // 2. Fire core
    final corePaint = Paint()
      ..color = isStrobe ? Colors.white : const Color(0xFFFEF08A);
    canvas.drawCircle(Offset.zero, model.wingspan * 0.35, corePaint);

    // 3. Explosion sparks
    final sparkPaint = Paint()
      ..color = const Color(0xFFFEF08A)
      ..strokeWidth = 2.0;
    const sparkDist = 16.0;
    canvas.drawLine(const Offset(-sparkDist, -sparkDist), const Offset(sparkDist, sparkDist), sparkPaint);
    canvas.drawLine(const Offset(-sparkDist, sparkDist), const Offset(sparkDist, -sparkDist), sparkPaint);
    canvas.drawLine(const Offset(0, -sparkDist * 1.2), const Offset(0, sparkDist * 1.2), sparkPaint);
    canvas.drawLine(const Offset(-sparkDist * 1.2, 0), const Offset(sparkDist * 1.2, 0), sparkPaint);

    // 4. Blinking airplane silhouette in red
    if (isStrobe) {
      canvas.save();
      canvas.rotate(model.heading);
      canvas.saveLayer(null, Paint()..color = const Color(0xFFEF4444).withValues(alpha: 0.9));
      _renderSilhouetteByCategory(canvas);
      canvas.restore();
      canvas.restore();
    }

    // 5. Crash warning text
    final crashSpan = TextSpan(
      text: '💥 CRASH: ${model.flightNumber}',
      style: const TextStyle(
        color: Color(0xFFEF4444),
        fontSize: 8.5,
        fontWeight: FontWeight.w900,
        fontFamily: 'monospace',
      ),
    );
    final tp = TextPainter(text: crashSpan, textDirection: TextDirection.ltr)..layout();
    tp.paint(canvas, Offset(-tp.width / 2, -model.wingspan - 14.0));
  }

  void _renderRolloutSmoke(Canvas canvas) {
    final smokePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0);
    canvas.drawCircle(const Offset(-10, 0), 5.0, smokePaint);
    canvas.drawCircle(const Offset(-18, 0), 7.0, smokePaint);
  }

  bool get _isClearedWhite =>
      !model.isDeparture && (model.isLandingRoute || model.isLivePreviewLanding);

  Color get _bodyColor => _isClearedWhite ? Colors.white : model.primaryColor;

  Paint get _shadowPaint => Paint()
    ..color = const Color(0xFF000000).withValues(alpha: 0.30)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.2);

  Color _outlineColor(Color fill) =>
      fill.computeLuminance() < 0.08 ? const Color(0xFFE2E8F0) : const Color(0xFF0F172A);

  Color _accentShade(Color fill) =>
      Color.lerp(fill, const Color(0xFF0F172A), 0.18) ?? fill;

  void _paintOutlinedPath(
    Canvas canvas,
    Path path,
    Color fillColor, {
    bool shadowOnly = false,
    double strokeWidth = 1.25,
  }) {
    if (shadowOnly) {
      canvas.drawPath(path, _shadowPaint);
      return;
    }
    canvas.drawPath(path, Paint()..color = fillColor);
    // Subtle inner highlight glint for crisp surface visibility on dark & satellite maps
    if (fillColor != Colors.white) {
      canvas.drawPath(
        path,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.18)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..strokeJoin = StrokeJoin.round,
      );
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = _outlineColor(fillColor)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
  }

  /// 1. SR-71 Supersonic (White when routed, else matching single color)
  void _renderSr71Supersonic(Canvas canvas, {bool shadowOnly = false}) {
    final s = model.wingspan;
    final fill = _bodyColor;
    final darkTrim = _accentShade(fill);
    final outline = _outlineColor(fill);

    // Chined supersonic fuselage + blended delta + twin mid-wing engine nacelles
    final framePath = Path()
      ..moveTo(s * 0.68, 0)
      ..lineTo(s * 0.38, s * 0.08)
      ..lineTo(s * 0.18, s * 0.16)
      ..lineTo(s * 0.14, s * 0.24)
      ..lineTo(-s * 0.06, s * 0.26)
      ..lineTo(-s * 0.32, s * 0.50)
      ..lineTo(-s * 0.44, s * 0.50)
      ..lineTo(-s * 0.42, s * 0.24)
      ..lineTo(-s * 0.46, s * 0.20)
      ..lineTo(-s * 0.40, s * 0.10)
      ..lineTo(-s * 0.50, 0)
      ..lineTo(-s * 0.40, -s * 0.10)
      ..lineTo(-s * 0.46, -s * 0.20)
      ..lineTo(-s * 0.42, -s * 0.24)
      ..lineTo(-s * 0.44, -s * 0.50)
      ..lineTo(-s * 0.32, -s * 0.50)
      ..lineTo(-s * 0.06, -s * 0.26)
      ..lineTo(s * 0.14, -s * 0.24)
      ..lineTo(s * 0.18, -s * 0.16)
      ..lineTo(s * 0.38, -s * 0.08)
      ..close();

    _paintOutlinedPath(canvas, framePath, fill, shadowOnly: shadowOnly);
    if (shadowOnly) return;

    // Twin ramjet nacelle shock-cone housings & exhaust nozzles
    for (final side in [-1.0, 1.0]) {
      final nacelle = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(-s * 0.14, side * s * 0.20), width: s * 0.56, height: s * 0.10),
        Radius.circular(s * 0.05),
      );
      canvas.drawRRect(nacelle, Paint()..color = darkTrim);
      canvas.drawRRect(
        nacelle,
        Paint()
          ..color = outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
      // Shock cone spike
      canvas.drawCircle(Offset(s * 0.16, side * s * 0.20), 1.6, Paint()..color = outline);
      // Exhaust core
      canvas.drawCircle(
        Offset(-s * 0.44, side * s * 0.20),
        2.0,
        Paint()..color = const Color(0xFF38BDF8),
      );
      // Inward canted twin rudder strip
      canvas.drawLine(
        Offset(-s * 0.28, side * s * 0.18),
        Offset(-s * 0.46, side * s * 0.15),
        Paint()
          ..color = outline
          ..strokeWidth = 1.4
          ..strokeCap = StrokeCap.round,
      );
    }

    // Centerline chine highlight & dark tandem cockpit slit
    canvas.drawLine(
      Offset(s * 0.46, 0),
      Offset(-s * 0.42, 0),
      Paint()
        ..color = outline.withValues(alpha: 0.28)
        ..strokeWidth = 0.8,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(s * 0.26, 0), width: s * 0.22, height: s * 0.07),
      Paint()..color = const Color(0xFF0F172A),
    );
  }

  /// 2. Antonov 225 Heavy Cargo (6 engines + twin endplate tail fins from reference sheet)
  void _renderAntonov225Heavy(Canvas canvas, {bool shadowOnly = false}) {
    final s = model.wingspan;
    final fill = _bodyColor;
    final darkTrim = _accentShade(fill);
    final outline = _outlineColor(fill);

    // Swept high wing silhouette
    final wingPath = Path()
      ..moveTo(s * 0.18, -s * 0.12)
      ..lineTo(-s * 0.12, -s * 0.56)
      ..lineTo(-s * 0.24, -s * 0.53)
      ..lineTo(-s * 0.05, -s * 0.08)
      ..lineTo(-s * 0.05, s * 0.08)
      ..lineTo(-s * 0.24, s * 0.53)
      ..lineTo(-s * 0.12, s * 0.56)
      ..lineTo(s * 0.18, s * 0.12)
      ..close();
    _paintOutlinedPath(canvas, wingPath, fill, shadowOnly: shadowOnly);

    // H-tail horizontal stabilizer + twin endplate fins
    final tailPath = Path()
      ..moveTo(-s * 0.34, 0)
      ..lineTo(-s * 0.42, -s * 0.30)
      ..lineTo(-s * 0.54, -s * 0.28)
      ..lineTo(-s * 0.48, 0)
      ..lineTo(-s * 0.54, s * 0.28)
      ..lineTo(-s * 0.42, s * 0.30)
      ..close();
    _paintOutlinedPath(canvas, tailPath, fill, shadowOnly: shadowOnly);

    // Long wide cargo fuselage
    final fuselageRRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(s * 0.02, 0), width: s * 1.12, height: s * 0.23),
      Radius.circular(s * 0.115),
    );
    if (shadowOnly) {
      canvas.drawRRect(fuselageRRect, _shadowPaint);
      return;
    }

    // 6 underwing turbofan engines (3 per side)
    final engineOffsets = [
      (s * 0.06, 0.18),
      (-s * 0.01, 0.31),
      (-s * 0.08, 0.43),
    ];
    for (final side in [-1.0, 1.0]) {
      for (final (ex, eyFrac) in engineOffsets) {
        final rect = Rect.fromCenter(
          center: Offset(ex, side * s * eyFrac),
          width: s * 0.14,
          height: s * 0.065,
        );
        canvas.drawOval(rect, Paint()..color = darkTrim);
        canvas.drawOval(
          rect,
          Paint()
            ..color = outline
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.9,
        );
      }
      // Twin tail vertical fin caps
      final finRect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(-s * 0.47, side * s * 0.29), width: s * 0.14, height: s * 0.05),
        const Radius.circular(2),
      );
      canvas.drawRRect(finRect, Paint()..color = fill);
      canvas.drawRRect(
        finRect,
        Paint()
          ..color = outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1,
      );
    }

    canvas.drawRRect(fuselageRRect, Paint()..color = fill);
    canvas.drawRRect(
      fuselageRRect,
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.35,
    );

    // Subtle dorsal spine & dark cockpit brow windshield
    canvas.drawLine(
      Offset(s * 0.34, 0),
      Offset(-s * 0.40, 0),
      Paint()
        ..color = outline.withValues(alpha: 0.24)
        ..strokeWidth = 0.9,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(s * 0.44, 0), width: s * 0.08, height: s * 0.13),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFF0F172A),
    );
  }

  /// 3. A6M Zero Propeller (Single-engine warbird with spinning nose prop)
  void _renderA6MZeroPropeller(Canvas canvas, {bool shadowOnly = false}) {
    final s = model.wingspan;
    final fill = _bodyColor;
    final outline = _outlineColor(fill);

    // Classic tapered WWII straight wings with elliptical rounded tips
    final wingPath = Path()
      ..moveTo(s * 0.15, -s * 0.10)
      ..lineTo(s * 0.08, -s * 0.50)
      ..quadraticBezierTo(0, -s * 0.56, -s * 0.09, -s * 0.50)
      ..lineTo(-s * 0.12, -s * 0.10)
      ..lineTo(-s * 0.12, s * 0.10)
      ..lineTo(-s * 0.09, s * 0.50)
      ..quadraticBezierTo(0, s * 0.56, s * 0.08, s * 0.50)
      ..lineTo(s * 0.15, s * 0.10)
      ..close();
    _paintOutlinedPath(canvas, wingPath, fill, shadowOnly: shadowOnly);

    // Rounded horizontal tailplane
    final tailPath = Path()
      ..moveTo(-s * 0.30, 0)
      ..lineTo(-s * 0.35, -s * 0.21)
      ..quadraticBezierTo(-s * 0.43, -s * 0.23, -s * 0.47, -s * 0.16)
      ..lineTo(-s * 0.46, 0)
      ..lineTo(-s * 0.47, s * 0.16)
      ..quadraticBezierTo(-s * 0.43, s * 0.23, -s * 0.35, s * 0.21)
      ..close();
    _paintOutlinedPath(canvas, tailPath, fill, shadowOnly: shadowOnly);

    // Slender tapered fuselage with blunt radial cowling
    final bodyPath = Path()
      ..moveTo(s * 0.44, -s * 0.09)
      ..lineTo(s * 0.47, 0)
      ..lineTo(s * 0.44, s * 0.09)
      ..lineTo(s * 0.14, s * 0.11)
      ..lineTo(-s * 0.46, s * 0.04)
      ..lineTo(-s * 0.48, 0)
      ..lineTo(-s * 0.46, -s * 0.04)
      ..lineTo(s * 0.14, -s * 0.11)
      ..close();
    _paintOutlinedPath(canvas, bodyPath, fill, shadowOnly: shadowOnly);

    if (shadowOnly) return;

    // Glass greenhouse canopy & dorsal tail fin strip
    canvas.drawOval(
      Rect.fromCenter(center: Offset(s * 0.05, 0), width: s * 0.22, height: s * 0.09),
      Paint()..color = const Color(0xFF0F172A),
    );
    canvas.drawLine(
      Offset(-s * 0.24, 0),
      Offset(-s * 0.46, 0),
      Paint()
        ..color = outline
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round,
    );

    // Front radial cowling ring & single spinning nose propeller
    canvas.drawLine(
      Offset(s * 0.38, -s * 0.09),
      Offset(s * 0.38, s * 0.09),
      Paint()
        ..color = outline
        ..strokeWidth = 1.2,
    );
    _renderSpinningPropeller(canvas, Offset(s * 0.49, 0), s * 0.16);
  }

  void _renderSpinningPropeller(Canvas canvas, Offset center, double radius) {
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.24)
        ..style = PaintingStyle.fill,
    );
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(_rotorAngle * 1.5);
    canvas.drawLine(
      Offset(0, -radius),
      Offset(0, radius),
      Paint()
        ..color = const Color(0xFF0F172A).withValues(alpha: 0.85)
        ..strokeWidth = 1.5,
    );
    canvas.drawCircle(Offset.zero, 2.0, Paint()..color = const Color(0xFF0F172A));
    canvas.restore();
  }

  /// 4. F-14 Tomcat Fighter Jet (Twin-engine swept wing + twin tail fins)
  void _renderF14TomcatJet(Canvas canvas, {bool shadowOnly = false}) {
    final s = model.wingspan;
    final fill = _bodyColor;
    final darkTrim = _accentShade(fill);
    final outline = _outlineColor(fill);

    // Swept variable-geometry wings + twin horizontal tailplanes + twin engine tunnel
    final jetPath = Path()
      ..moveTo(s * 0.60, 0)
      ..lineTo(s * 0.36, s * 0.08)
      ..lineTo(s * 0.20, s * 0.17)
      ..lineTo(s * 0.10, s * 0.18)
      ..lineTo(-s * 0.16, s * 0.54)
      ..lineTo(-s * 0.26, s * 0.50)
      ..lineTo(-s * 0.14, s * 0.17)
      ..lineTo(-s * 0.26, s * 0.17)
      ..lineTo(-s * 0.38, s * 0.32)
      ..lineTo(-s * 0.48, s * 0.28)
      ..lineTo(-s * 0.44, s * 0.15)
      ..lineTo(-s * 0.46, s * 0.06)
      ..lineTo(-s * 0.36, 0)
      ..lineTo(-s * 0.46, -s * 0.06)
      ..lineTo(-s * 0.44, -s * 0.15)
      ..lineTo(-s * 0.48, -s * 0.28)
      ..lineTo(-s * 0.38, -s * 0.32)
      ..lineTo(-s * 0.26, -s * 0.17)
      ..lineTo(-s * 0.14, -s * 0.17)
      ..lineTo(-s * 0.26, -s * 0.50)
      ..lineTo(-s * 0.16, -s * 0.54)
      ..lineTo(s * 0.10, -s * 0.18)
      ..lineTo(s * 0.20, -s * 0.17)
      ..lineTo(s * 0.36, -s * 0.08)
      ..close();
    _paintOutlinedPath(canvas, jetPath, fill, shadowOnly: shadowOnly);

    if (shadowOnly) return;

    // Twin engine pods, exhaust nozzles & twin vertical tail fins
    for (final side in [-1.0, 1.0]) {
      canvas.drawRect(
        Rect.fromLTWH(-s * 0.47, side * s * 0.10 - 2.0, s * 0.08, 4.0),
        Paint()..color = darkTrim,
      );
      canvas.drawCircle(
        Offset(-s * 0.47, side * s * 0.10),
        1.7,
        Paint()..color = const Color(0xFF38BDF8),
      );
      canvas.drawLine(
        Offset(-s * 0.22, side * s * 0.14),
        Offset(-s * 0.42, side * s * 0.16),
        Paint()
          ..color = outline
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round,
      );
    }

    // Tandem dark fighter canopy
    canvas.drawOval(
      Rect.fromCenter(center: Offset(s * 0.22, 0), width: s * 0.26, height: s * 0.085),
      Paint()..color = const Color(0xFF0F172A),
    );
  }

  /// 5. Apache AH-64 Gunship Helicopter (Reference tandem silhouette + spinning rotor disc)
  void _renderApacheHelicopter(Canvas canvas, {bool shadowOnly = false}) {
    final s = model.wingspan;
    final fill = _bodyColor;
    final outline = _outlineColor(fill);

    // Tandem attack gunship fuselage + stub wings + tail boom & tailplanes
    final heloPath = Path()
      ..moveTo(s * 0.56, 0)
      ..lineTo(s * 0.42, s * 0.11)
      ..lineTo(s * 0.14, s * 0.14)
      ..lineTo(s * 0.08, s * 0.34)
      ..lineTo(-s * 0.04, s * 0.34)
      ..lineTo(-s * 0.08, s * 0.12)
      ..lineTo(-s * 0.22, s * 0.08)
      ..lineTo(-s * 0.62, s * 0.05)
      ..lineTo(-s * 0.66, s * 0.20)
      ..lineTo(-s * 0.72, s * 0.18)
      ..lineTo(-s * 0.70, 0)
      ..lineTo(-s * 0.72, -s * 0.18)
      ..lineTo(-s * 0.66, -s * 0.20)
      ..lineTo(-s * 0.62, -s * 0.05)
      ..lineTo(-s * 0.22, -s * 0.08)
      ..lineTo(-s * 0.08, -s * 0.12)
      ..lineTo(-s * 0.04, -s * 0.34)
      ..lineTo(s * 0.08, -s * 0.34)
      ..lineTo(s * 0.14, -s * 0.14)
      ..lineTo(s * 0.42, -s * 0.11)
      ..close();
    _paintOutlinedPath(canvas, heloPath, fill, shadowOnly: shadowOnly);

    if (shadowOnly) return;

    // Stepped tandem Apache canopy
    canvas.drawOval(
      Rect.fromCenter(center: Offset(s * 0.25, 0), width: s * 0.26, height: s * 0.11),
      Paint()..color = const Color(0xFF0F172A),
    );

    // Subtle tail rotor bar
    canvas.drawLine(
      Offset(-s * 0.66, -s * 0.14),
      Offset(-s * 0.66, s * 0.14),
      Paint()
        ..color = outline
        ..strokeWidth = 1.2,
    );

    // Main rotor motion-blur disk + 4 spinning blades scaled proportionally to helicopter size
    final rotorRadius = s * 0.62;
    canvas.save();
    canvas.rotate(_rotorAngle);
    final blurIntensity = (model.heloRotorSpeed / 32.0).clamp(0.0, 1.0);
    if (blurIntensity > 0.12) {
      canvas.drawCircle(
        Offset.zero,
        rotorRadius,
        Paint()
          ..color = const Color(0xFF0F172A).withValues(alpha: 0.16 * blurIntensity)
          ..style = PaintingStyle.fill,
      );
      canvas.drawCircle(
        Offset.zero,
        rotorRadius,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.22 * blurIntensity)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8,
      );
    }
    final bladeRadius = s * 0.58;
    final bladePaint = Paint()
      ..color = const Color(0xFF0F172A).withValues(alpha: 0.78)
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(-bladeRadius, 0), Offset(bladeRadius, 0), bladePaint);
    canvas.drawLine(Offset(0, -bladeRadius), Offset(0, bladeRadius), bladePaint);
    canvas.drawCircle(Offset.zero, 2.0, Paint()..color = outline);
    canvas.restore();
  }
}
