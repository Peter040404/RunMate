import '../models/goal_plan.dart';
import '../models/run_record.dart';

class WeeklyGoalProgress {
  final double distanceKm;
  final double calories;
  final int runCount;
  final double distanceProgress;
  final double caloriesProgress;
  final double runProgress;

  const WeeklyGoalProgress({
    required this.distanceKm,
    required this.calories,
    required this.runCount,
    required this.distanceProgress,
    required this.caloriesProgress,
    required this.runProgress,
  });
}

class WeeklyGoalProgressCalculator {
  const WeeklyGoalProgressCalculator();

  WeeklyGoalProgress calculate({
    required Iterable<RunRecord> runs,
    required GoalPlan goal,
    required DateTime now,
    double pendingDistanceKm = 0,
    double pendingCalories = 0,
    int pendingRunCount = 0,
  }) {
    final DateTime day = DateTime(now.year, now.month, now.day);
    final DateTime start = day.subtract(Duration(days: day.weekday - 1));
    final DateTime endExclusive = start.add(const Duration(days: 7));
    final List<RunRecord> weekRuns = runs
        .where(
          (run) => !run.date.isBefore(start) && run.date.isBefore(endExclusive),
        )
        .toList();

    final double distance =
        weekRuns.fold<double>(0, (sum, run) => sum + run.distanceKm) +
        pendingDistanceKm.clamp(0, double.infinity).toDouble();
    final double calories =
        weekRuns.fold<double>(0, (sum, run) => sum + run.calories) +
        pendingCalories.clamp(0, double.infinity).toDouble();
    final int runCount =
        weekRuns.length + (pendingRunCount < 0 ? 0 : pendingRunCount);

    return WeeklyGoalProgress(
      distanceKm: distance,
      calories: calories,
      runCount: runCount,
      distanceProgress: _progress(distance, goal.weeklyDistanceGoal),
      caloriesProgress: _progress(calories, goal.weeklyCaloriesGoal),
      runProgress: _progress(
        runCount.toDouble(),
        goal.weeklyRunTarget.toDouble(),
      ),
    );
  }

  double _progress(double completed, double target) {
    if (target <= 0) return -1;
    return completed / target;
  }
}
