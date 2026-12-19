import 'run_type.dart';

class RunSessionPlan {
  final RunType runType;
  final int targetDurationMinutes;
  final double targetDistanceKm;
  final double? targetPaceMinPerKm;
  final int workSeconds;
  final int recoverySeconds;
  final int repetitions;

  const RunSessionPlan({
    required this.runType,
    this.targetDurationMinutes = 0,
    this.targetDistanceKm = 0,
    this.targetPaceMinPerKm,
    this.workSeconds = 0,
    this.recoverySeconds = 0,
    this.repetitions = 0,
  });

  factory RunSessionPlan.defaults(RunType type) => switch (type) {
    RunType.easy => const RunSessionPlan(
      runType: RunType.easy,
      targetDurationMinutes: 30,
    ),
    RunType.longSlowDistance => const RunSessionPlan(
      runType: RunType.longSlowDistance,
      targetDurationMinutes: 60,
      targetDistanceKm: 10,
    ),
    RunType.tempo => const RunSessionPlan(
      runType: RunType.tempo,
      targetDurationMinutes: 20,
      targetPaceMinPerKm: 6,
    ),
    RunType.interval => const RunSessionPlan(
      runType: RunType.interval,
      workSeconds: 120,
      recoverySeconds: 60,
      repetitions: 6,
    ),
  };

  bool get hasDurationTarget => targetDurationMinutes > 0;
  bool get hasDistanceTarget => targetDistanceKm > 0;
  bool get hasPaceTarget => targetPaceMinPerKm != null;
  bool get hasIntervals =>
      runType == RunType.interval &&
      workSeconds > 0 &&
      recoverySeconds > 0 &&
      repetitions > 0;

  Map<String, dynamic> toMap() => {
    'runType': runType.name,
    'targetDurationMinutes': targetDurationMinutes,
    'targetDistanceKm': targetDistanceKm,
    'targetPaceMinPerKm': targetPaceMinPerKm,
    'workSeconds': workSeconds,
    'recoverySeconds': recoverySeconds,
    'repetitions': repetitions,
  };

  factory RunSessionPlan.fromMap(Map<String, dynamic> map) => RunSessionPlan(
    runType: RunTypeDetails.fromStorage(map['runType']),
    targetDurationMinutes: (map['targetDurationMinutes'] as num?)?.toInt() ?? 0,
    targetDistanceKm: (map['targetDistanceKm'] as num?)?.toDouble() ?? 0,
    targetPaceMinPerKm: (map['targetPaceMinPerKm'] as num?)?.toDouble(),
    workSeconds: (map['workSeconds'] as num?)?.toInt() ?? 0,
    recoverySeconds: (map['recoverySeconds'] as num?)?.toInt() ?? 0,
    repetitions: (map['repetitions'] as num?)?.toInt() ?? 0,
  );
}
