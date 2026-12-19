enum RunType { easy, longSlowDistance, tempo, interval }

extension RunTypeDetails on RunType {
  String get label => switch (this) {
    RunType.easy => 'Easy Run',
    RunType.longSlowDistance => 'Long Slow Distance (LSD)',
    RunType.tempo => 'Tempo Run',
    RunType.interval => 'Interval Run',
  };

  String get shortLabel => switch (this) {
    RunType.easy => 'Easy',
    RunType.longSlowDistance => 'LSD',
    RunType.tempo => 'Tempo',
    RunType.interval => 'Interval',
  };

  String get purpose => switch (this) {
    RunType.easy => 'Comfortable aerobic running and recovery',
    RunType.longSlowDistance => 'Comfortable endurance and time on feet',
    RunType.tempo => 'Sustained, controlled comfortably-hard effort',
    RunType.interval => 'Repeated hard efforts separated by recovery',
  };

  String get effortCue => switch (this) {
    RunType.easy => 'Keep the effort conversational and relaxed.',
    RunType.longSlowDistance =>
      'Stay conversational and save energy for the later kilometres.',
    RunType.tempo =>
      'Hold a controlled, comfortably hard effort; avoid sprinting.',
    RunType.interval =>
      'Run the work repetitions with control and respect each recovery.',
  };

  static RunType fromStorage(dynamic value) {
    return RunType.values.firstWhere(
      (item) => item.name == value?.toString(),
      orElse: () => RunType.easy,
    );
  }
}
