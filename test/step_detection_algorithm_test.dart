import 'package:flutter_test/flutter_test.dart';
import 'package:myapp/algorithms/step_detection_algorithm.dart';

void main() {
  test('detects upward EMA threshold crossings as steps', () {
    final StepDetectionAlgorithm detector = StepDetectionAlgorithm();
    final DateTime start = DateTime(2026, 8, 21, 8);

    expect(detector.processSample(x: 8, y: 0, z: 0, timestamp: start), isTrue);
    detector.processSample(
      x: 0,
      y: 0,
      z: 0,
      timestamp: start.add(const Duration(milliseconds: 100)),
    );
    detector.processSample(
      x: 0,
      y: 0,
      z: 0,
      timestamp: start.add(const Duration(milliseconds: 200)),
    );
    detector.processSample(
      x: 0,
      y: 0,
      z: 0,
      timestamp: start.add(const Duration(milliseconds: 300)),
    );

    expect(
      detector.processSample(
        x: 8,
        y: 0,
        z: 0,
        timestamp: start.add(const Duration(milliseconds: 400)),
      ),
      isTrue,
    );
    expect(detector.totalSteps, 2);
  });

  test('rejects a second crossing inside the minimum step interval', () {
    final StepDetectionAlgorithm detector = StepDetectionAlgorithm();
    final DateTime start = DateTime(2026, 8, 21, 8);

    detector.processSample(x: 8, y: 0, z: 0, timestamp: start);
    for (int milliseconds = 50; milliseconds <= 150; milliseconds += 50) {
      detector.processSample(
        x: 0,
        y: 0,
        z: 0,
        timestamp: start.add(Duration(milliseconds: milliseconds)),
      );
    }

    expect(
      detector.processSample(
        x: 8,
        y: 0,
        z: 0,
        timestamp: start.add(const Duration(milliseconds: 200)),
      ),
      isFalse,
    );
    expect(detector.totalSteps, 1);
  });

  test('supports configurable thresholds for evaluation', () {
    final StepDetectionAlgorithm detector = StepDetectionAlgorithm(
      config: const StepDetectionConfig(threshold: 3, smoothingAlpha: 1),
    );
    final DateTime timestamp = DateTime(2026, 8, 21, 8);

    expect(
      detector.processSample(x: 2, y: 0, z: 0, timestamp: timestamp),
      isFalse,
    );
    expect(
      detector.processSample(
        x: 4,
        y: 0,
        z: 0,
        timestamp: timestamp.add(const Duration(milliseconds: 300)),
      ),
      isTrue,
    );
  });

  test('resetSignal prevents pause and resume samples from sharing state', () {
    final StepDetectionAlgorithm detector = StepDetectionAlgorithm();
    final DateTime start = DateTime(2026, 8, 21, 8);

    detector.processSample(x: 8, y: 0, z: 0, timestamp: start);
    detector.resetSignal();

    expect(
      detector.processSample(
        x: 8,
        y: 0,
        z: 0,
        timestamp: start.add(const Duration(milliseconds: 50)),
      ),
      isTrue,
    );
    expect(detector.totalSteps, 2);
  });
}
