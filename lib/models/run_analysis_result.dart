class RunAnalysisResult {
  final bool hasRunData;

  final String paceStatus;
  final String cadenceStatus;
  final String goalStatus;
  final String recoveryStatus;

  final double latestDistanceKm;
  final double latestPaceMinPerKm;
  final double latestCadence;

  final double averageDistanceKm;
  final double averagePaceMinPerKm;
  final double averageCadence;

  final double weeklyDistanceKm;
  final double weeklyCalories;

  final double remainingDistanceKm;
  final double remainingCalories;

  final double distanceProgress;
  final double caloriesProgress;

  final bool recoveryRecommended;
  final bool distanceGoalAchieved;
  final bool caloriesGoalAchieved;

  final List<String> recommendations;

  const RunAnalysisResult({
    required this.hasRunData,
    required this.paceStatus,
    required this.cadenceStatus,
    required this.goalStatus,
    required this.recoveryStatus,
    required this.latestDistanceKm,
    required this.latestPaceMinPerKm,
    required this.latestCadence,
    required this.averageDistanceKm,
    required this.averagePaceMinPerKm,
    required this.averageCadence,
    required this.weeklyDistanceKm,
    required this.weeklyCalories,
    required this.remainingDistanceKm,
    required this.remainingCalories,
    required this.distanceProgress,
    required this.caloriesProgress,
    required this.recoveryRecommended,
    required this.distanceGoalAchieved,
    required this.caloriesGoalAchieved,
    required this.recommendations,
  });

  factory RunAnalysisResult.empty() {
    return const RunAnalysisResult(
      hasRunData: false,
      paceStatus: 'No pace data',
      cadenceStatus: 'No cadence data',
      goalStatus: 'No progress yet',
      recoveryStatus: 'Ready to begin',
      latestDistanceKm: 0,
      latestPaceMinPerKm: 0,
      latestCadence: 0,
      averageDistanceKm: 0,
      averagePaceMinPerKm: 0,
      averageCadence: 0,
      weeklyDistanceKm: 0,
      weeklyCalories: 0,
      remainingDistanceKm: 0,
      remainingCalories: 0,
      distanceProgress: 0,
      caloriesProgress: 0,
      recoveryRecommended: false,
      distanceGoalAchieved: false,
      caloriesGoalAchieved: false,
      recommendations: [
        'Complete your first run so RunMate can analyse your performance.',
      ],
    );
  }
}
