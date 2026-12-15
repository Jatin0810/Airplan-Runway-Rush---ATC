import 'package:flutter/material.dart';
import '../../core/audio/atc_sound_manager.dart';
import '../../core/theme/theme_provider.dart';
import 'how_to_play_dialog.dart';

/// Settings modal sheet housing the Light/Dark toggle, Radar Themes, and Audio switch.
class RadarThemeDialog extends StatefulWidget {
  const RadarThemeDialog({super.key});

  @override
  State<RadarThemeDialog> createState() => _RadarThemeDialogState();
}

class _RadarThemeDialogState extends State<RadarThemeDialog> {
  @override
  Widget build(BuildContext context) {
    final themeController = RadarThemeScope.controllerOf(context);
    final activeTheme = themeController.theme;
    final sound = AtcSoundManager();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: activeTheme.hudSurface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border.all(color: activeTheme.hudBorder),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'SETTINGS',
                  style: TextStyle(
                    color: activeTheme.accentColor,
                    fontSize: 15,
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.1,
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close, size: 18, color: activeTheme.textSecondary),
                  onPressed: () => Navigator.pop(context),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Quick Light / Dark (Moon) & Audio switches inside Settings
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: activeTheme.airspaceBackground.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: activeTheme.hudBorder),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () {
                        themeController.toggleLightDarkMode();
                        setState(() {});
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Icon(
                              activeTheme.isLightMode
                                  ? Icons.light_mode_rounded
                                  : Icons.dark_mode_rounded,
                              size: 18,
                              color: activeTheme.accentColor,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                activeTheme.isLightMode ? 'Light Mode' : 'Dark Mode',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: activeTheme.textPrimary,
                                  fontFamily: 'monospace',
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Container(width: 1, height: 24, color: activeTheme.hudBorder),
                  const SizedBox(width: 10),
                  InkWell(
                    onTap: () {
                      setState(() {
                        sound.setMuted(!sound.isMuted);
                      });
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            sound.isMuted
                                ? Icons.volume_off_rounded
                                : Icons.volume_up_rounded,
                            size: 18,
                            color: activeTheme.accentColor,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            sound.isMuted ? 'Muted' : 'Sound On',
                            style: TextStyle(
                              color: activeTheme.textPrimary,
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // Voice Language & Help / Privacy Row
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        sound.toggleLanguage();
                      });
                    },
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: activeTheme.airspaceBackground.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: activeTheme.hudBorder),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.record_voice_over_rounded, size: 16, color: activeTheme.accentColor),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              sound.isHindiVoice ? 'Voice: HI-IN' : 'Voice: EN-IN',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: activeTheme.textPrimary,
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: InkWell(
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (_) => HowToPlayDialog(theme: activeTheme),
                      );
                    },
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: activeTheme.airspaceBackground.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: activeTheme.hudBorder),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.help_outline_rounded, size: 16, color: activeTheme.accentColor),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'Rules & Privacy',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: activeTheme.textPrimary,
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            Text(
              'MAP & RADAR STYLE',
              style: TextStyle(
                color: activeTheme.textSecondary,
                fontSize: 10,
                fontFamily: 'monospace',
                fontWeight: FontWeight.bold,
                letterSpacing: 0.9,
              ),
            ),
            const SizedBox(height: 8),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: themeController.availableThemes.map((themeOption) {
                    final isSelected = activeTheme.name == themeOption.name;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color: isSelected
                            ? themeOption.accentColor.withValues(alpha: 0.15)
                            : themeOption.airspaceBackground,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                          side: BorderSide(
                            color: isSelected
                                ? themeOption.accentColor
                                : themeOption.hudBorder,
                            width: isSelected ? 1.8 : 1.0,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: ListTile(
                          dense: true,
                          leading: Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: themeOption.airspaceBackground,
                              shape: BoxShape.circle,
                              border: Border.all(color: themeOption.accentColor, width: 2),
                            ),
                          ),
                          title: Text(
                            themeOption.name,
                            style: TextStyle(
                              color: themeOption.textPrimary,
                              fontWeight: FontWeight.bold,
                              fontSize: 12.5,
                              fontFamily: 'monospace',
                            ),
                          ),
                          subtitle: Text(
                            themeOption.description,
                            style: TextStyle(
                              color: themeOption.textSecondary,
                              fontSize: 10.5,
                            ),
                          ),
                          trailing: isSelected
                              ? Icon(Icons.check_circle, color: themeOption.accentColor, size: 18)
                              : null,
                          onTap: () {
                            themeController.setTheme(themeOption);
                            Navigator.pop(context);
                          },
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
