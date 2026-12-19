import 'run_session_plan.dart';

class PlannedWorkout {
  final DateTime date;
  final String title;
  final RunSessionPlan sessionPlan;
  final String reason;

  const PlannedWorkout({
    required this.date,
    required this.title,
    required this.sessionPlan,
    required this.reason,
  });
}

class AdaptiveTrainingPlan {
  final DateTime weekStart;
  final double targetDistanceKm;
  final List<PlannedWorkout> workouts;
  final String explanation;
  final int recentRunCount;
  final double recentFourWeekDistanceKm;
  final double weeklyBaselineKm;
  final double goalLimitedTargetKm;
  final double readinessMultiplier;

  const AdaptiveTrainingPlan({
    required this.weekStart,
    required this.targetDistanceKm,
    required this.workouts,
    required this.explanation,
    this.recentRunCount = 0,
    this.recentFourWeekDistanceKm = 0,
    this.weeklyBaselineKm = 0,
    this.goalLimitedTargetKm = 0,
    this.readinessMultiplier = 1,
  });
}
