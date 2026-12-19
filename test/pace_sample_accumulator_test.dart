import 'package:flutter_test/flutter_test.dart';
import 'package:myapp/algorithms/pace_sample_accumulator.dart';

void main() {
  test('emits one pace sample after the configured distance window', () {
    final PaceSampleAccumulator accumulator = PaceSampleAccumulator();

    expect(
      accumulator.addSegment(distanceMeters: 40, elapsedSeconds: 15),
      isNull,
    );
    final double? sample = accumulator.addSegment(
      distanceMeters: 60,
      elapsedSeconds: 21,
    );

    expect(sample, closeTo(6, 0.01));
    expect(accumulator.pendingDistanceMeters, 0);
  });

  test('fixed distance window reduces individual GPS segment noise', () {
    final PaceSampleAccumulator accumulator = PaceSampleAccumulator();

    accumulator.addSegment(distanceMeters: 10, elapsedSeconds: 2);
    accumulator.addSegment(distanceMeters: 10, elapsedSeconds: 10);
    final double? sample = accumulator.addSegment(
      distanceMeters: 80,
      elapsedSeconds: 24,
    );

    expect(sample, closeTo(6, 0.01));
  });

  test('reset removes a partial pre-pause sampling window', () {
    final PaceSampleAccumulator accumulator = PaceSampleAccumulator();
    accumulator.addSegment(distanceMeters: 80, elapsedSeconds: 30);
    accumulator.reset();

    expect(
      accumulator.addSegment(distanceMeters: 30, elapsedSeconds: 12),
      isNull,
    );
    expect(accumulator.pendingDistanceMeters, 30);
  });

  test('rejects implausible completed-window pace', () {
    final PaceSampleAccumulator accumulator = PaceSampleAccumulator();

    expect(
      accumulator.addSegment(distanceMeters: 100, elapsedSeconds: 5),
      isNull,
    );
  });
}
