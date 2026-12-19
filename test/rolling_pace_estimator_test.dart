import 'package:flutter_test/flutter_test.dart';
import 'package:myapp/algorithms/rolling_pace_estimator.dart';

void main() {
  test('returns rolling current pace after enough movement', () {
    final estimator = RollingPaceEstimator();
    expect(estimator.addSegment(distanceMeters: 10, elapsedSeconds: 3), isNull);
    final pace = estimator.addSegment(distanceMeters: 40, elapsedSeconds: 15);
    expect(pace, closeTo(6, 0.01));
  });

  test('recent window replaces old slower segments', () {
    final estimator = RollingPaceEstimator(windowSeconds: 30);
    estimator.addSegment(distanceMeters: 50, elapsedSeconds: 30);
    final pace = estimator.addSegment(distanceMeters: 100, elapsedSeconds: 30);
    expect(pace, closeTo(5, 0.01));
  });

  test('reset prevents pause and resume segments being combined', () {
    final estimator = RollingPaceEstimator();
    estimator.addSegment(distanceMeters: 15, elapsedSeconds: 6);
    estimator.reset();
    expect(estimator.addSegment(distanceMeters: 10, elapsedSeconds: 3), isNull);
  });

  test('rejects implausible pace and invalid input', () {
    final estimator = RollingPaceEstimator();
    expect(
      estimator.addSegment(distanceMeters: 100, elapsedSeconds: 5),
      isNull,
    );
    expect(
      estimator.addSegment(distanceMeters: double.nan, elapsedSeconds: 2),
      isNull,
    );
  });
}
