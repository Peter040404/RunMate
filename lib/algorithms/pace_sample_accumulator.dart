class PaceSampleConfig {
  final double windowDistanceMeters;
  final double minimumPaceMinPerKm;
  final double maximumPaceMinPerKm;

  const PaceSampleConfig({
    this.windowDistanceMeters = 100,
    this.minimumPaceMinPerKm = 2,
    this.maximumPaceMinPerKm = 30,
  }) : assert(windowDistanceMeters > 0),
       assert(minimumPaceMinPerKm > 0),
       assert(maximumPaceMinPerKm > minimumPaceMinPerKm);
}

class PaceSampleAccumulator {
  final PaceSampleConfig config;
  double _distanceMeters = 0;
  double _elapsedSeconds = 0;

  PaceSampleAccumulator({this.config = const PaceSampleConfig()});

  double get pendingDistanceMeters => _distanceMeters;

  double? addSegment({
    required double distanceMeters,
    required double elapsedSeconds,
  }) {
    if (!distanceMeters.isFinite ||
        !elapsedSeconds.isFinite ||
        distanceMeters <= 0 ||
        elapsedSeconds <= 0) {
      return null;
    }

    _distanceMeters += distanceMeters;
    _elapsedSeconds += elapsedSeconds;
    if (_distanceMeters < config.windowDistanceMeters) return null;

    final double pace = (_elapsedSeconds / 60) / (_distanceMeters / 1000);
    reset();

    if (!pace.isFinite ||
        pace < config.minimumPaceMinPerKm ||
        pace > config.maximumPaceMinPerKm) {
      return null;
    }
    return pace;
  }

  void reset() {
    _distanceMeters = 0;
    _elapsedSeconds = 0;
  }
}
