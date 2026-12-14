import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:indian_atc/core/audio/atc_sound_manager.dart';
import 'package:indian_atc/core/theme/theme_provider.dart';
import 'package:indian_atc/data/models/aircraft.dart';
import 'package:indian_atc/data/models/airport.dart';
import 'package:indian_atc/data/models/level_data.dart';
import 'package:indian_atc/data/repositories/classic_airport_generator.dart';
import 'package:indian_atc/presentation/screens/atc_gameplay_screen.dart';
import 'package:indian_atc/presentation/widgets/landing_results_dialog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers.global'),
      (MethodCall methodCall) async => 1,
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers'),
      (MethodCall methodCall) async => 1,
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('flutter_tts'),
      (MethodCall methodCall) async => 1,
    );
    AtcSoundManager().setMuted(true);
  });

  group('ClassicAirportGenerator (10 templates & validation)', () {
    test('All 10 Classic templates generate valid, playable, non-overlapping layouts across seeds', () {
      const seeds = [1001, 2048, 4821, 6135, 9007];

      for (final template in ClassicAirportTemplate.values) {
        for (final seed in seeds) {
          final airport = ClassicAirportGenerator.generate(
            seed: seed,
            forceTemplate: template,
          );

          expect(
            ClassicAirportGenerator.validateAirportLayout(airport),
            isTrue,
            reason: '${template.name} failed validation for seed #$seed',
          );
          expect(airport.layoutSeed, seed);
          expect(airport.layoutTemplateName, template.title);
          expect(airport.name, 'Airport Layout #$seed');
          expect(airport.city, 'Sector #$seed');
          expect(airport.runways.length, inInclusiveRange(2, 4));
          switch (template) {
            case ClassicAirportTemplate.twoHorizontal:
            case ClassicAirportTemplate.twoVertical:
            case ClassicAirportTemplate.twoDiagonal:
            case ClassicAirportTemplate.parallelDiagonal:
            case ClassicAirportTemplate.crossRunways:
              expect(
                airport.runways.length,
                2,
                reason: '${template.name} #$seed fell back unexpectedly',
              );
              break;
            case ClassicAirportTemplate.threeMixedAngles:
            case ClassicAirportTemplate.triangleLayout:
            case ClassicAirportTemplate.threeIntersecting:
              expect(
                airport.runways.length,
                3,
                reason: '${template.name} #$seed fell back unexpectedly',
              );
              break;
            case ClassicAirportTemplate.fourAroundAirport:
              expect(
                airport.runways.length,
                4,
                reason: '${template.name} #$seed fell back unexpectedly',
              );
              break;
            case ClassicAirportTemplate.randomMixed:
              expect(
                airport.runways.length,
                inInclusiveRange(3, 4),
                reason: '${template.name} #$seed fell back unexpectedly',
              );
              break;
          }
          expect(airport.helipads.length, inInclusiveRange(1, 2));

          // Unique runway & disjoint helipad colors
          final rwyColors = airport.runways.map((r) => r.runwayColor.toARGB32()).toSet();
          expect(rwyColors.length, airport.runways.length);
          final padColors = airport.helipads.map((h) => h.helipadColor.toARGB32()).toSet();
          expect(padColors.length, airport.helipads.length);
          expect(rwyColors.intersection(padColors), isEmpty);

          // At least one long runway for heavy cargo / wide-body aircraft
          expect(
            airport.runways.any(
              (r) =>
                  !r.isTakeoffOnly &&
                  r.allowedCategories.contains(AircraftCategory.wideBodyHeavy) &&
                  r.lengthPixels >= 210.0,
            ),
            isTrue,
            reason: '${template.name} #$seed missing heavy-capable runway',
          );

          // Every entry threshold dot stays clear of all other runways & entry dots
          for (int i = 0; i < airport.runways.length; i++) {
            final entryA = airport.runways[i].getThresholdWorldPoint(Offset.zero);
            expect(entryA.dx.abs(), lessThanOrEqualTo(148.0));
            expect(entryA.dy.abs(), lessThanOrEqualTo(195.0));

            for (int j = 0; j < airport.runways.length; j++) {
              if (i == j) continue;
              final entryB = airport.runways[j].getThresholdWorldPoint(Offset.zero);
              expect(
                (entryA - entryB).distance,
                greaterThanOrEqualTo(46.0),
                reason: '${template.name} #$seed entry dots $i and $j too close',
              );
              expect(
                airport.runways[j].distanceToRunway(entryA, Offset.zero),
                greaterThanOrEqualTo(32.0),
                reason: '${template.name} #$seed runway $j covers entry dot $i',
              );
            }
          }
        }
      }
    });

    test('Same seed replays identically and distinct seeds vary layout', () {
      final a1 = ClassicAirportGenerator.generate(
        seed: 4821,
        forceTemplate: ClassicAirportTemplate.crossRunways,
      );
      final a2 = ClassicAirportGenerator.generate(
        seed: 4821,
        forceTemplate: ClassicAirportTemplate.crossRunways,
      );

      expect(a1.runways.length, a2.runways.length);
      for (int i = 0; i < a1.runways.length; i++) {
        expect(
          a1.runways[i].getThresholdWorldPoint(Offset.zero),
          a2.runways[i].getThresholdWorldPoint(Offset.zero),
        );
        expect(
          a1.runways[i].getStopWorldPoint(Offset.zero),
          a2.runways[i].getStopWorldPoint(Offset.zero),
        );
        expect(a1.runways[i].headingDeg, a2.runways[i].headingDeg);
        expect(a1.runways[i].lengthPixels, a2.runways[i].lengthPixels);
        expect(a1.runways[i].runwayColor.toARGB32(), a2.runways[i].runwayColor.toARGB32());
      }
      expect(a1.helipads.length, a2.helipads.length);
      for (int i = 0; i < a1.helipads.length; i++) {
        expect(a1.helipads[i].offset, a2.helipads[i].offset);
      }

      final distinct = ClassicAirportGenerator.generate(seed: 5512);
      expect(distinct.code, isNot(equals(a1.code)));

      final unseededSamples = List.generate(12, (_) => ClassicAirportGenerator.generate());
      final uniqueSeeds = unseededSamples.map((a) => a.layoutSeed).toSet();
      final uniqueTemplates = unseededSamples.map((a) => a.layoutTemplateName).toSet();
      expect(uniqueSeeds.length, greaterThanOrEqualTo(5));
      expect(uniqueTemplates.length, greaterThanOrEqualTo(3));
    });

    testWidgets('Classic gameplay HUD shows Sector #seed and Results dialog shows Airport Layout #seed',
        (tester) async {
      final controller = RadarThemeController();
      final airport = ClassicAirportGenerator.generate(
        seed: 4821,
        forceTemplate: ClassicAirportTemplate.crossRunways,
      );

      await tester.pumpWidget(
        RadarThemeScope(
          controller: controller,
          child: MaterialApp(
            home: AtcGameplayScreen(
              airport: airport,
              gameMode: GameMode.classic,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('SECTOR #4821'), findsOneWidget);
      // Let transient 3s radio timer fire before teardown
      await tester.pump(const Duration(seconds: 4));

      await tester.pumpWidget(
        RadarThemeScope(
          controller: controller,
          child: MaterialApp(
            home: LandingResultsDialog(
              theme: controller.theme,
              gameMode: GameMode.classic,
              isVictory: false,
              landings: 14,
              score: 14,
              previousBest: 20,
              layoutSeed: 4821,
              statusReason: 'Mid-air collision between IC 101 and AI 202.',
              onRetry: () {},
              onNextStage: () {},
              onMainMenu: () {},
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Airport Layout #4821'), findsOneWidget);
    });
  });
}
