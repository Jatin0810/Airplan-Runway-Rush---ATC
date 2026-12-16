import 'package:flutter/material.dart';
import '../../car_game/presentation/car_game_ui_kit.dart';
import '../../core/constants/app_strings.dart';

/// Shared rounded cartoon badge displaying the centralized Route Blitz logo.
class AppLogoBadge extends StatelessWidget {
  final double size;
  final double borderWidth;
  final double shadowOffset;

  const AppLogoBadge({
    super.key,
    this.size = 56,
    this.borderWidth = 2.4,
    this.shadowOffset = 4.0,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * 0.22);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: ArcadePalette.skyCanvasMid,
        borderRadius: radius,
        border: Border.all(color: ArcadePalette.inkStroke, width: borderWidth),
        boxShadow: shadowOffset > 0
            ? [
                BoxShadow(
                  color: ArcadePalette.inkStroke,
                  offset: Offset(0, shadowOffset),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular((size * 0.22 - borderWidth).clamp(2.0, size)),
        child: Image.asset(
          AppStrings.appLogoAsset,
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}
