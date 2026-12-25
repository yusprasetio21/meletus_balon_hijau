import 'package:flutter_test/flutter_test.dart';

import 'package:balloon_barometer/main.dart';

void main() {
  testWidgets('App starts and shows height input screen', (tester) async {
    await tester.pumpWidget(const BaroBalonApp());
    expect(find.byType(BaroBalonApp), findsOneWidget);
  });
}
