import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:indian_atc/car_game/presentation/car_main_menu_screen.dart';
import 'package:indian_atc/car_game/presentation/game_hub_screen.dart';
import 'package:indian_atc/core/constants/app_strings.dart';
import 'package:indian_atc/main.dart';
import 'package:indian_atc/presentation/screens/main_menu_screen.dart';
import 'package:indian_atc/presentation/screens/splash_screen.dart';
import 'package:indian_atc/presentation/widgets/app_logo_badge.dart';

void main() {
  testWidgets('Figma Home Screen launches both independent Airplane & Car games cleanly',
      (WidgetTester tester) async {
    final errors = <String>[];
    final prevOnError = FlutterError.onError;
    FlutterError.onError = (details) => errors.add(details.exceptionAsString());

    try {
      tester.view.physicalSize = const Size(412, 860);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const IndianAtcApp());
      expect(find.byType(SplashScreen), findsOneWidget);
      expect(find.byType(AppLogoBadge), findsOneWidget);

      await tester.pumpAndSettle();

      // Home Screen matches Figma layout: logo, two-tone header, 01/02 cards, PLAY NOW CTAs, 4-tab dock
      expect(find.byType(GameHubScreen), findsOneWidget);
      expect(find.byType(AppLogoBadge), findsOneWidget);
      expect(find.text(AppStrings.appNameUpper), findsOneWidget);
      expect(find.text(AppStrings.hubSubtitle), findsOneWidget);
      expect(find.text(AppStrings.chooseArena), findsOneWidget);
      expect(find.text('SKY CONTROL'), findsOneWidget);
      expect(find.text('STREET PUZZLE'), findsOneWidget);
      expect(find.text('01'), findsOneWidget);
      expect(find.text('02'), findsOneWidget);
      expect(find.text('AIRPLANE\nGAME'), findsOneWidget);
      expect(find.text('CAR PARKING\nGAME'), findsOneWidget);
      expect(find.text(AppStrings.playNow), findsNWidgets(2));
      expect(find.text('RECORDS'), findsOneWidget);
      expect(find.text('STAGES'), findsOneWidget);
      expect(find.text('THEMES'), findsNothing);
      expect(find.text('SETTINGS'), findsOneWidget);

      // Tapping Car card opens Figma SELECT GAME MODE CarMainMenuScreen cleanly
      await tester.tap(find.text('CAR PARKING\nGAME'));
      await tester.pumpAndSettle();
      expect(find.byType(CarMainMenuScreen), findsOneWidget);
      expect(find.text('SELECT GAME MODE'), findsOneWidget);
      expect(find.text('HIGHWAY RUSH'), findsOneWidget);
      expect(find.text('PARKING PUZZLE'), findsOneWidget);
      expect(find.text('ENDLESS HIGHWAY'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
      expect(find.byType(GameHubScreen), findsOneWidget);

      // Tapping Airplane card opens Figma SELECT GAME MODE MainMenuScreen cleanly
      await tester.tap(find.text('AIRPLANE\nGAME'));
      await tester.pumpAndSettle();
      expect(find.byType(MainMenuScreen), findsOneWidget);
      expect(find.text('SELECT GAME MODE'), findsOneWidget);
      expect(find.text('Choose your challenge.'), findsOneWidget);
      expect(find.text('CLASSIC MODE'), findsOneWidget);
      expect(find.text('LEVEL CHALLENGE'), findsOneWidget);
      expect(find.text('AIRPORT SELECT'), findsOneWidget);

      // Verify compact portrait (360x780) and landscape (800x420) render without overflow
      for (final size in const [Size(360, 780), Size(800, 420)]) {
        tester.view.physicalSize = size;
        await tester.pumpWidget(IndianAtcApp(key: ValueKey('hub_${size.width}')));
        await tester.pumpAndSettle();
        expect(find.text('AIRPLANE\nGAME'), findsOneWidget);
        expect(find.text('CAR PARKING\nGAME'), findsOneWidget);
        expect(find.text('LVL 1'), findsOneWidget);
        expect(find.text('BEST 0'), findsOneWidget);
        expect(find.text('PUZZLE 1'), findsOneWidget);
        expect(find.text('HWY 1'), findsOneWidget);
      }

      // Bottom navigation RECORDS dialog opens & closes cleanly
      await tester.tap(find.text('RECORDS'));
      await tester.pumpAndSettle();
      expect(find.text('CAREER RECORDS'), findsOneWidget);
      await tester.tap(find.text('CLOSE'));
      await tester.pumpAndSettle();
      expect(find.text('CAREER RECORDS'), findsNothing);

      expect(errors, isEmpty, reason: 'UI layout errors: $errors');
    } finally {
      FlutterError.onError = prevOnError;
    }
  });
}
