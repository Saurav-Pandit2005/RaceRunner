import 'package:flutter_test/flutter_test.dart';
import 'package:racerunner/models/run_outcome.dart';

void main() {
  test('exact or exceeded target is achieved', () {
    for (final distance in [0.4, 0.41]) {
      expect(
        classifyRun(distance: distance, targetDistance: 0.4, duration: 120),
        RunOutcome.achieved,
      );
    }
  });
  test('valid partial run is stopped and can be saved', () {
    expect(
      classifyRun(distance: 0.2, targetDistance: 0.4, duration: 100),
      RunOutcome.stopped,
    );
  });
  test('zero distance or time is cancelled', () {
    for (final distance in [0.0, 0.4]) {
      expect(
        classifyRun(distance: distance, targetDistance: 0.4, duration: 0),
        RunOutcome.cancelled,
      );
    }
    expect(
      classifyRun(distance: 0, targetDistance: 0.4, duration: 10),
      RunOutcome.cancelled,
    );
  });
  test('invalid and non-finite input cannot be achieved', () {
    expect(
      classifyRun(distance: double.nan, targetDistance: 0.4, duration: 10),
      RunOutcome.cancelled,
    );
    expect(
      classifyRun(distance: 0.1, targetDistance: 0, duration: 10),
      RunOutcome.cancelled,
    );
  });
}
