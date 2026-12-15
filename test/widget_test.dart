import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:indian_atc/main.dart';

void main() {
  testWidgets('App Hub launches both independent Airplane & Car games cleanly',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 860);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const IndianAtcApp());
    await tester.pumpAndSettle();

    // Two independent game cards on Home Hub
    expect(find.text('Airplane Game'), findsOneWidget);
    expect(find.text('Car Parking Game'), findsOneWidget);

    // Selecting Airplane Game opens the unchanged Indian ATC MainMenuScreen
    await tester.tap(find.text('Airplane Game'));
    await tester.pumpAndSettle();
    expect(find.text('INDIAN ATC'), findsOneWidget);
    expect(find.text('CLASSIC GAME'), findsOneWidget);
    expect(find.text('LEVEL GAME (1 - 100)'), findsOneWidget);
  });
}
