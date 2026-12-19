import 'dart:math';

class StepDetectionConfig {
  final double threshold;
  final double smoothingAlpha;
  final Duration minimumStepInterval;

  const StepDetectionConfig({
    this.threshold = 1.35,
    this.smoothingAlpha = 0.25,
    this.minimumStepInterval = const Duration(milliseconds: 260),
  }) : assert(threshold > 0),
       assert(smoothingAlpha > 0 && smoothingAlpha <= 1);
}

class StepDetectionAlgorithm {
  final StepDetectionConfig config;

  double _smoothedMagnitude = 0;
  double _previousSmoothedMagnitude = 0;
  DateTime? _lastStepTime;
  int _totalSteps = 0;

  StepDetectionAlgorithm({this.config = const StepDetectionConfig()});

  int get totalSteps => _totalSteps;
  double get smoothedMagnitude => _smoothedMagnitude;

  bool processSample({
    required double x,
    required double y,
    required double z,
    required DateTime timestamp,
  }) {
    if (!x.isFinite || !y.isFinite || !z.isFinite) return false;

    final double magnitude = sqrt((x * x) + (y * y) + (z * z));
    _smoothedMagnitude =
        (config.smoothingAlpha * magnitude) +
        ((1 - config.smoothingAlpha) * _smoothedMagnitude);

    final bool crossedThreshold =
        _smoothedMagnitude >= config.threshold &&
        _previousSmoothedMagnitude < config.threshold;
    final bool enoughTimePassed =
        _lastStepTime == null ||
        timestamp.difference(_lastStepTime!) >= config.minimumStepInterval;
    final bool detected = crossedThreshold && enoughTimePassed;

    if (detected) {
      _lastStepTime = timestamp;
      _totalSteps++;
    }

    _previousSmoothedMagnitude = _smoothedMagnitude;
    return detected;
  }

  void resetSignal() {
    _smoothedMagnitude = 0;
    _previousSmoothedMagnitude = 0;
    _lastStepTime = null;
  }

  void reset() {
    resetSignal();
    _totalSteps = 0;
  }
}
