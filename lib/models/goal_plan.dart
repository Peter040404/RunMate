class GoalPlan {
  final double weeklyDistanceGoal;
  final double weeklyCaloriesGoal;
  final int weeklyRunTarget;

  GoalPlan({
    required this.weeklyDistanceGoal,
    required this.weeklyCaloriesGoal,
    required this.weeklyRunTarget,
  });

  factory GoalPlan.initial() {
    return GoalPlan(
      weeklyDistanceGoal: 10,
      weeklyCaloriesGoal: 1500,
      weeklyRunTarget: 3,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'weeklyDistanceGoal': weeklyDistanceGoal,
      'weeklyCaloriesGoal': weeklyCaloriesGoal,
      'weeklyRunTarget': weeklyRunTarget,
    };
  }

  factory GoalPlan.fromMap(Map<String, dynamic> map) {
    return GoalPlan(
      weeklyDistanceGoal: (map['weeklyDistanceGoal'] as num?)?.toDouble() ?? 10,
      weeklyCaloriesGoal:
          (map['weeklyCaloriesGoal'] as num?)?.toDouble() ?? 1500,
      weeklyRunTarget: map['weeklyRunTarget'] ?? 3,
    );
  }
}
