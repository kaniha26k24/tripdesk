import 'package:flutter_test/flutter_test.dart';

import 'package:rainwater_calculator/app.dart';

void main() {
  testWidgets('App shell renders navigation', (tester) async {
    await tester.pumpWidget(const RainWaterApp());
    expect(find.text('RainWater'), findsOneWidget);
    expect(find.text('Calculate'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Guide'), findsOneWidget);
  });

  testWidgets('Calculator validates required values', (tester) async {
    await tester.pumpWidget(const RainWaterApp());
    await tester.tap(find.text('Calculate'));
    await tester.pump();
    await tester.tap(find.text('Calculate and save'));
    await tester.pump();
    expect(find.text('Enter a valid roof area'), findsOneWidget);
  });
}
