import 'dart:collection';

class _PaceSegment {
  final double distanceMeters;
  final double elapsedSeconds;

  const _PaceSegment(this.distanceMeters, this.elapsedSeconds);
}

class RollingPaceEstimator {
  final double windowSeconds;
  final double minimumDistanceMeters;
  final double minimumElapsedSeconds;
  final double minimumPaceMinPerKm;
  final double maximumPaceMinPerKm;

  final Queue<_PaceSegment> _segments = Queue<_PaceSegment>();
  double _distanceMeters = 0;
  double _elapsedSeconds = 0;

  RollingPaceEstimator({
    this.windowSeconds = 30,
    this.minimumDistanceMeters = 20,
    this.minimumElapsedSeconds = 5,
    this.minimumPaceMinPerKm = 2,
    this.maximumPaceMinPerKm = 30,
  });

  double? addSegment({
    required double distanceMeters,
    required double elapsedSeconds,
  }) {
    if (!distanceMeters.isFinite ||
        !elapsedSeconds.isFinite ||
        distanceMeters <= 0 ||
        elapsedSeconds <= 0) {
      return currentPace;
    }

    _segments.add(_PaceSegment(distanceMeters, elapsedSeconds));
    _distanceMeters += distanceMeters;
    _elapsedSeconds += elapsedSeconds;

    while (_segments.length > 1 && _elapsedSeconds > windowSeconds) {
      final _PaceSegment removed = _segments.removeFirst();
      _distanceMeters -= removed.distanceMeters;
      _elapsedSeconds -= removed.elapsedSeconds;
    }
    return currentPace;
  }

  double? get currentPace {
    if (_distanceMeters < minimumDistanceMeters ||
        _elapsedSeconds < minimumElapsedSeconds) {
      return null;
    }
    final double pace = (_elapsedSeconds / 60) / (_distanceMeters / 1000);
    if (!pace.isFinite ||
        pace < minimumPaceMinPerKm ||
        pace > maximumPaceMinPerKm) {
      return null;
    }
    return pace;
  }

  void reset() {
    _segments.clear();
    _distanceMeters = 0;
    _elapsedSeconds = 0;
  }
}
