import 'package:flutter_test/flutter_test.dart';
import 'package:racerunner/main.dart';

void main() {
  testWidgets('RaceRunner home screen test', (tester) async {
    await tester.pumpWidget(const RaceRunnerApp());

    expect(find.text('Ready to run?'), findsOneWidget);
    expect(find.text('Start Running'), findsOneWidget);
  });
}