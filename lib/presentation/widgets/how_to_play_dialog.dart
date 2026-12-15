import 'package:flutter/material.dart';
import '../../core/theme/radar_theme.dart';

/// Displays gameplay instructions, aircraft/hazard rules, and local-only privacy notice.
class HowToPlayDialog extends StatelessWidget {
  final RadarTheme theme;

  const HowToPlayDialog({
    super.key,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 440, maxHeight: 560),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: theme.hudSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.accentColor, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.45),
              blurRadius: 20,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'HOW TO PLAY & PRIVACY',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: theme.accentColor,
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.bold,
                      fontSize: 13.5,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: Icon(Icons.close, size: 18, color: theme.textSecondary),
                  onPressed: () => Navigator.pop(context),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SectionItem(
                      theme: theme,
                      icon: Icons.gesture_rounded,
                      title: '1. VECTOR AIRCRAFT TO MATCHING RUNWAYS',
                      body:
                          'Touch any plane or helicopter and drag a smooth flight path into its matching-color and matching-shape runway entry dot or helipad. Cleared aircraft turn white.',
                    ),
                    _SectionItem(
                      theme: theme,
                      icon: Icons.warning_amber_rounded,
                      title: '2. SEPARATION & RUNWAY OCCUPANCY',
                      body:
                          'Keep airborne traffic clear of each other (warning <= 80 units, crash <= 35 units). Only one operation can use a runway at a time; tap waiting departure aircraft to launch.',
                    ),
                    _SectionItem(
                      theme: theme,
                      icon: Icons.cloud_outlined,
                      title: '3. CLASSIC & 100-LEVEL CHAPTERS',
                      body:
                          'Classic generates a fresh seeded airport each game (#seed) with endless scoring. Level Mode spans 100 missions introducing Cargo, Jets, Supersonic planes, Wind Shifts, Low-Fuel SOS, Storm Clouds, Night Ops, and Runway Closures.',
                    ),
                    _SectionItem(
                      theme: theme,
                      icon: Icons.privacy_tip_outlined,
                      title: 'PRIVACY & SIMULATION NOTICE',
                      body:
                          'All high scores, level unlocks, stars, and audio/theme preferences are saved locally on your device. This app collects no personal data, location, or third-party tracking and is an unofficial radar simulation game.',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.accentColor,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  'GOT IT',
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionItem extends StatelessWidget {
  final RadarTheme theme;
  final IconData icon;
  final String title;
  final String body;

  const _SectionItem({
    required this.theme,
    required this.icon,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: theme.airspaceBackground.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: theme.hudBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 15, color: theme.accentColor),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: theme.textPrimary,
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              body,
              style: TextStyle(
                color: theme.textSecondary,
                fontSize: 11,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

