/// Centralized application branding, screen titles, and shared UI labels.
abstract final class AppStrings {
  const AppStrings._();

  static const String appName = 'Route Blitz';
  static const String appNameUpper = 'ROUTE BLITZ';
  static const String appVersion = 'v1.0.0';
  static const String appLogoAsset = 'assets/images/app_logo.png';
  static const String splashLoading = 'CLEARING RUNWAYS & LANES...';

  // Web & metadata descriptions
  static const String appDescription =
      'Route Blitz - Plane Air Traffic Control and Car Traffic Arcade Game.';

  // Home Hub
  static const String hubSubtitle = 'PLANE & CAR TRAFFIC RUSH';
  static const String chooseArena = 'CHOOSE YOUR ARENA';
  static const String airplaneModeTitle = 'AIRPLANE GAME';
  static const String carModeTitle = 'CAR PARKING GAME';
  static const String playNow = 'PLAY NOW';

  // Airplane Mode
  static const String airplaneSubtitle = 'AIRPORT RADAR & TRAFFIC CONTROLLER';
  static const String airplaneFooter =
      '$appName $appVersion • Multi-Runway Radar • Pixel-Exact Vector Control';
  static const String airportsHeader = 'AIRPORTS & SECTORS';

  // Car Mode
  static const String carSubtitle = 'CAR TRAFFIC & PARKING';

  // Settings & Credits
  static const String creditsBody =
      '$appName\n'
      '• Airplane ATC Radar Sim (100 Stages + Endless Classic)\n'
      '• Car Parking & Highway Rush (10s Multi-Entry + Puzzles)';
}

