import 'package:flutter_test/flutter_test.dart';
import 'package:myapp/algorithms/weekly_goal_progress_calculator.dart';
import 'package:myapp/models/goal_plan.dart';
import 'package:myapp/models/run_record.dart';

void main() {
  final GoalPlan goal = GoalPlan(
    weeklyDistanceGoal: 10,
    weeklyCaloriesGoal: 1000,
    weeklyRunTarget: 3,
  );

  RunRecord run(DateTime date, double distance, double calories) => RunRecord(
    id: date.toIso8601String(),
    date: date,
    durationSeconds: 600,
    distanceKm: distance,
    calories: calories,
    avgPaceMinPerKm: 6,
    avgCadence: 160,
    routePoints: const [],
  );

  test('uses Monday inclusive and next Monday exclusive', () {
    final DateTime wednesday = DateTime(2026, 8, 19, 12);
    final progress = const WeeklyGoalProgressCalculator().calculate(
      runs: [
        run(DateTime(2026, 8, 16, 23), 20, 2000),
        run(DateTime(2026, 8, 17, 8), 3, 300),
        run(DateTime(2026, 8, 23, 20), 2, 200),
        run(DateTime(2026, 8, 24), 30, 3000),
      ],
      goal: goal,
      now: wednesday,
    );

    expect(progress.distanceKm, 5);
    expect(progress.runCount, 2);
  });

  test('includes the pending run exactly once before it is saved', () {
    final progress = const WeeklyGoalProgressCalculator().calculate(
      runs: [run(DateTime(2026, 8, 18), 4, 400)],
      goal: goal,
      now: DateTime(2026, 8, 21),
      pendingDistanceKm: 6,
      pendingCalories: 600,
      pendingRunCount: 1,
    );

    expect(progress.distanceProgress, 1);
    expect(progress.caloriesProgress, 1);
    expect(progress.runProgress, closeTo(2 / 3, 0.001));
  });
}
