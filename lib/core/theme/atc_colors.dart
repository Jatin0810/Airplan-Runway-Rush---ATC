import 'dart:math';
import 'package:flutter/material.dart';

/// Geometric accessibility symbols paired 1-to-1 with landing target colors
/// for colour-blind players.
enum TargetSymbol {
  circle,
  diamond,
  cross,
  square,
  triangle,
  star,
}

/// Semantic colors used throughout the ATC radar interface.
class AtcColors {
  // Airline Livery Colors
  static const Color indigoBlue = Color(0xFF0284C7);
  static const Color indigoAccent = Color(0xFF38BDF8);
  static const Color airIndiaRed = Color(0xFFDC2626);
  static const Color airIndiaGold = Color(0xFFF59E0B);
  static const Color spiceJetOrange = Color(0xFFEA580C);
  static const Color spiceJetYellow = Color(0xFFFACC15);
  static const Color pawanHansOrange = Color(0xFFF97316);
  static const Color helicopterWhite = Color(0xFFFFFFFF);

  // High-Visibility Single-Color Aircraft & Runway Palette
  static const Color solidBlue = Color(0xFF38BDF8);    // Bright Sky Blue
  static const Color solidOrange = Color(0xFFFF8A2B);  // Bright Safety Orange
  static const Color solidRed = Color(0xFFFF4757);     // Bright Coral Red
  static const Color solidBlack = Color(0xFF334155);   // Crisp Gunmetal Slate
  static const Color solidGreen = Color(0xFF4ADE80);   // Bright Emerald Green
  static const Color solidYellow = Color(0xFFFACC15);  // Bright Canary Yellow
  static const Color solidPurple = Color(0xFFC084FC);  // Bright Violet Purple

  static const List<Color> aircraftSolidColors = [
    solidBlue,
    solidOrange,
    solidRed,
    solidBlack,
    solidGreen,
    solidYellow,
  ];

  // Status & Warning Colors
  static const Color tcasWarningYellow = Color(0xFFEAB308);
  static const Color tcasCriticalRed = Color(0xFFEF4444);
  static const Color ilsActiveGreen = Color(0xFF10B981);
  static const Color radioCyan = Color(0xFF06B6D4);
  static const Color starGold = Color(0xFFFFC107);

  static String colorName(Color color) {
    final argb = color.toARGB32();
    if (argb == solidRed.toARGB32()) return 'Red';
    if (argb == solidBlue.toARGB32()) return 'Blue';
    if (argb == solidYellow.toARGB32()) return 'Yellow';
    if (argb == solidGreen.toARGB32()) return 'Green';
    if (argb == solidPurple.toARGB32()) return 'Purple';
    if (argb == solidOrange.toARGB32()) return 'Orange';
    if (argb == solidBlack.toARGB32()) return 'Black';
    return 'Matching';
  }

  /// Deterministic symbol paired with each target color so color-blind players
  /// can match planes and landing spots purely by shape.
  static TargetSymbol symbolForColor(Color color) {
    final argb = color.toARGB32();
    if (argb == solidRed.toARGB32()) return TargetSymbol.circle;
    if (argb == solidBlue.toARGB32()) return TargetSymbol.diamond;
    if (argb == solidYellow.toARGB32()) return TargetSymbol.cross;
    if (argb == solidPurple.toARGB32()) return TargetSymbol.square;
    if (argb == solidGreen.toARGB32()) return TargetSymbol.triangle;
    if (argb == solidOrange.toARGB32()) return TargetSymbol.star;
    return TargetSymbol.circle;
  }

  /// Draws a crisp accessibility [symbol] centered at [center] with [radius].
  static void drawTargetSymbol(
    Canvas canvas,
    Offset center,
    TargetSymbol symbol,
    double radius,
    Color fillColor, {
    Color outlineColor = const Color(0xFF0F172A),
    double strokeWidth = 1.0,
  }) {
    final fill = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;
    final stroke = Paint()
      ..color = outlineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeJoin = StrokeJoin.round;

    switch (symbol) {
      case TargetSymbol.circle:
        canvas.drawCircle(center, radius * 0.85, fill);
        canvas.drawCircle(center, radius * 0.85, stroke);
        break;
      case TargetSymbol.diamond:
        final p = Path()
          ..moveTo(center.dx, center.dy - radius)
          ..lineTo(center.dx + radius, center.dy)
          ..lineTo(center.dx, center.dy + radius)
          ..lineTo(center.dx - radius, center.dy)
          ..close();
        canvas.drawPath(p, fill);
        canvas.drawPath(p, stroke);
        break;
      case TargetSymbol.cross:
        final t = radius * 0.36;
        final p = Path()
          ..moveTo(center.dx - t, center.dy - radius)
          ..lineTo(center.dx + t, center.dy - radius)
          ..lineTo(center.dx + t, center.dy - t)
          ..lineTo(center.dx + radius, center.dy - t)
          ..lineTo(center.dx + radius, center.dy + t)
          ..lineTo(center.dx + t, center.dy + t)
          ..lineTo(center.dx + t, center.dy + radius)
          ..lineTo(center.dx - t, center.dy + radius)
          ..lineTo(center.dx - t, center.dy + t)
          ..lineTo(center.dx - radius, center.dy + t)
          ..lineTo(center.dx - radius, center.dy - t)
          ..lineTo(center.dx - t, center.dy - t)
          ..close();
        canvas.drawPath(p, fill);
        canvas.drawPath(p, stroke);
        break;
      case TargetSymbol.square:
        final rect = Rect.fromCenter(
          center: center,
          width: radius * 1.55,
          height: radius * 1.55,
        );
        canvas.drawRect(rect, fill);
        canvas.drawRect(rect, stroke);
        break;
      case TargetSymbol.triangle:
        final p = Path()
          ..moveTo(center.dx, center.dy - radius)
          ..lineTo(center.dx + radius * 0.92, center.dy + radius * 0.78)
          ..lineTo(center.dx - radius * 0.92, center.dy + radius * 0.78)
          ..close();
        canvas.drawPath(p, fill);
        canvas.drawPath(p, stroke);
        break;
      case TargetSymbol.star:
        final p = Path();
        for (int i = 0; i < 10; i++) {
          final r = i.isEven ? radius : radius * 0.45;
          final a = -pi / 2 + i * pi / 5;
          final pt = Offset(center.dx + cos(a) * r, center.dy + sin(a) * r);
          if (i == 0) {
            p.moveTo(pt.dx, pt.dy);
          } else {
            p.lineTo(pt.dx, pt.dy);
          }
        }
        p.close();
        canvas.drawPath(p, fill);
        canvas.drawPath(p, stroke);
        break;
    }
  }
}

