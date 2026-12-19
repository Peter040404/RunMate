import '../models/adaptive_training_plan.dart';
import '../models/goal_plan.dart';
import '../models/run_record.dart';
import '../models/run_session_plan.dart';
import '../models/run_type.dart';
import '../models/user_profile.dart';
import '../models/recovery_check_in.dart';

class AdaptiveTrainingPlanGenerator {
  const AdaptiveTrainingPlanGenerator();

  AdaptiveTrainingPlan generate({
    required List<RunRecord> runs,
    required GoalPlan goal,
    required UserProfile profile,
    required DateTime now,
    RecoveryCheckIn? recovery,
  }) {
    final DateTime weekStart = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: now.weekday - 1));
    final DateTime fourWeeksAgo = weekStart.subtract(const Duration(days: 28));
    final recentRuns = runs
        .where((run) => !run.date.isBefore(fourWeeksAgo) && run.distanceKm > 0)
        .toList();
    final double recentDistance = recentRuns
        .fold(0, (sum, run) => sum + run.distanceKm);
    final double weeklyBaseline = recentDistance / 4;
    final double progressiveTarget = weeklyBaseline > 0
        ? weeklyBaseline * 1.05
        : goal.weeklyDistanceGoal;
    final double goalLimitedTarget = _clamp(
      progressiveTarget < goal.weeklyDistanceGoal
          ? progressiveTarget
          : goal.weeklyDistanceGoal,
      5,
      profile.level == 'Beginner' ? 30 : 60,
    );
    final bool recentRecovery = recovery != null &&
        now.difference(recovery.date).abs().inHours <= 48;
    final double readinessMultiplier = !recentRecovery
        ? 1
        : recovery.readinessScore < 50
        ? 0.65
        : recovery.readinessScore < 75
        ? 0.85
        : 1;
    final double target = _clamp(
      goalLimitedTarget * readinessMultiplier,
      readinessMultiplier < 1 ? 3 : 5,
      profile.level == 'Beginner' ? 30 : 60,
    );
    final int requestedCount = goal.weeklyRunTarget.clamp(2, 5);
    final int count = readinessMultiplier <= 0.65
        ? requestedCount.clamp(2, 3)
        : requestedCount;
    final List<RunType> types = readinessMultiplier < 1
        ? _recoveryTypes(count)
        : _types(profile.level, count);
    final List<int> dayOffsets = _dayOffsets(count);
    final double easyShare = target / count;

    final List<PlannedWorkout> workouts = List.generate(count, (index) {
      final RunType type = types[index];
      final double distance = type == RunType.longSlowDistance
          ? easyShare * 1.4
          : easyShare * (type == RunType.easy ? 0.9 : 0.8);
      return PlannedWorkout(
        date: weekStart.add(Duration(days: dayOffsets[index])),
        title: type.label,
        sessionPlan: _session(type, distance),
        reason: _reason(type),
      );
    });

    return AdaptiveTrainingPlan(
      weekStart: weekStart,
      targetDistanceKm: target,
      workouts: workouts,
      explanation:
          '${recentRuns.length} valid run(s) covered ${recentDistance.toStringAsFixed(1)} km '
          'in the previous four weeks (${weeklyBaseline.toStringAsFixed(1)} km/week). '
          'RunMate applies at most 5% progression, limits it by the '
          '${goal.weeklyDistanceGoal.toStringAsFixed(1)} km weekly goal and level safety cap'
          '${readinessMultiplier < 1 ? ', then applies a ${(readinessMultiplier * 100).toStringAsFixed(0)}% readiness adjustment' : ''}.',
      recentRunCount: recentRuns.length,
      recentFourWeekDistanceKm: recentDistance,
      weeklyBaselineKm: weeklyBaseline,
      goalLimitedTargetKm: goalLimitedTarget,
      readinessMultiplier: readinessMultiplier,
    );
  }

  List<RunType> _recoveryTypes(int count) {
    final result = List<RunType>.filled(count, RunType.easy);
    if (count >= 3) result[count - 1] = RunType.longSlowDistance;
    return result;
  }

  List<RunType> _types(String level, int count) {
    final List<RunType> result = List.filled(count, RunType.easy);
    result[count - 1] = RunType.longSlowDistance;
    if (level != 'Beginner' && count >= 3) result[1] = RunType.tempo;
    if (level == 'Advanced' && count >= 4) result[2] = RunType.interval;
    return result;
  }

  List<int> _dayOffsets(int count) => switch (count) {
    2 => [1, 5],
    3 => [0, 2, 5],
    4 => [0, 2, 4, 6],
    _ => [0, 1, 3, 5, 6],
  };

  RunSessionPlan _session(RunType type, double distance) => switch (type) {
    RunType.easy => RunSessionPlan(
      runType: type,
      targetDurationMinutes: 30,
      targetDistanceKm: distance,
    ),
    RunType.longSlowDistance => RunSessionPlan(
      runType: type,
      targetDurationMinutes: 60,
      targetDistanceKm: distance,
    ),
    RunType.tempo => RunSessionPlan(
      runType: type,
      targetDurationMinutes: 20,
      targetDistanceKm: distance,
    ),
    RunType.interval => RunSessionPlan(
      runType: type,
      workSeconds: 120,
      recoverySeconds: 60,
      repetitions: 6,
    ),
  };

  String _reason(RunType type) => switch (type) {
    RunType.easy => 'Build aerobic consistency at conversational effort.',
    RunType.longSlowDistance => 'Develop endurance without excessive speed.',
    RunType.tempo => 'Practise sustained controlled effort.',
    RunType.interval => 'Develop speed with structured recovery.',
  };

  double _clamp(double value, double minimum, double maximum) =>
      value.clamp(minimum, maximum).toDouble();
}
