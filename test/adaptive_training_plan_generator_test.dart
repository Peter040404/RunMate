import 'package:flutter_test/flutter_test.dart';
import 'package:myapp/algorithms/adaptive_training_plan_generator.dart';
import 'package:myapp/models/goal_plan.dart';
import 'package:myapp/models/run_record.dart';
import 'package:myapp/models/user_profile.dart';
import 'package:myapp/models/recovery_check_in.dart';
import 'package:myapp/models/run_type.dart';

void main() {
  test('beginner plan avoids quality sessions and respects run target', () {
    const generator = AdaptiveTrainingPlanGenerator();
    final plan = generator.generate(
      runs: <RunRecord>[],
      goal: GoalPlan.initial(),
      profile: UserProfile.initial(),
      now: DateTime(2026, 8, 24),
    );
    expect(plan.workouts, hasLength(3));
    expect(plan.targetDistanceKm, 10);
    expect(plan.workouts.last.title, contains('Long Slow'));
  });

  test('recent low readiness reduces target and removes quality sessions', () {
    const generator = AdaptiveTrainingPlanGenerator();
    final plan = generator.generate(
      runs: <RunRecord>[],
      goal: GoalPlan.initial(),
      profile: UserProfile.initial().copyWith(level: 'Advanced'),
      now: DateTime(2026, 8, 24, 10),
      recovery: RecoveryCheckIn(
        date: DateTime(2026, 8, 24, 8),
        sleepHours: 3,
        fatigue: 5,
        soreness: 5,
        mood: 1,
      ),
    );
    expect(plan.readinessMultiplier, 0.65);
    expect(plan.targetDistanceKm, lessThan(10));
    expect(
      plan.workouts.map((item) => item.sessionPlan.runType),
      isNot(contains(RunType.interval)),
    );
    expect(plan.explanation, contains('65% readiness adjustment'));
  });
}
