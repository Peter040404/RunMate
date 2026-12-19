import '../models/goal_plan.dart';
import '../models/run_analysis_result.dart';
import '../models/run_record.dart';

class RunAnalysisService {
  RunAnalysisResult analyse({
    required List<RunRecord> runs,
    required GoalPlan goalPlan,
  }) {
    final List<RunRecord> validRuns = runs.where((run) {
      return run.distanceKm >= 0 &&
          run.calories >= 0 &&
          run.avgPaceMinPerKm >= 0 &&
          run.avgCadence >= 0;
    }).toList();

    if (validRuns.isEmpty) {
      return RunAnalysisResult.empty();
    }

    validRuns.sort((a, b) => a.date.compareTo(b.date));

    final RunRecord latest = validRuns.last;

    final double averageDistance = _average(
      validRuns.map((run) => run.distanceKm).toList(),
    );

    final List<double> validPaces = validRuns
        .map((run) => run.avgPaceMinPerKm)
        .where((pace) => pace > 0 && pace < 30)
        .toList();

    final double averagePace = _average(validPaces);

    final List<double> validCadences = validRuns
        .map((run) => run.avgCadence)
        .where((cadence) => cadence > 0)
        .toList();

    final double averageCadence = _average(validCadences);

    final DateTime now = DateTime.now();
    final DateTime startOfWeek = _startOfWeek(now);
    final DateTime endOfWeek = startOfWeek.add(const Duration(days: 7));

    final List<RunRecord> weekRuns = validRuns.where((run) {
      return !run.date.isBefore(startOfWeek) && run.date.isBefore(endOfWeek);
    }).toList();

    final double weeklyDistance = weekRuns.fold<double>(
      0,
      (sum, run) => sum + run.distanceKm,
    );

    final double weeklyCalories = weekRuns.fold<double>(
      0,
      (sum, run) => sum + run.calories,
    );

    final double remainingDistance = _remaining(
      completed: weeklyDistance,
      target: goalPlan.weeklyDistanceGoal,
    );

    final double remainingCalories = _remaining(
      completed: weeklyCalories,
      target: goalPlan.weeklyCaloriesGoal,
    );

    final double distanceProgress = _progress(
      completed: weeklyDistance,
      target: goalPlan.weeklyDistanceGoal,
    );

    final double caloriesProgress = _progress(
      completed: weeklyCalories,
      target: goalPlan.weeklyCaloriesGoal,
    );

    final String paceStatus = _evaluatePace(
      latestPace: latest.avgPaceMinPerKm,
      averagePace: averagePace,
    );

    final String cadenceStatus = _evaluateCadence(latest.avgCadence);

    final bool recoveryRecommended = _shouldRecommendRecovery(validRuns);

    final String recoveryStatus = recoveryRecommended
        ? 'Recovery recommended'
        : 'Ready for an easy session';

    final bool distanceGoalAchieved =
        goalPlan.weeklyDistanceGoal > 0 &&
        weeklyDistance >= goalPlan.weeklyDistanceGoal;

    final bool caloriesGoalAchieved =
        goalPlan.weeklyCaloriesGoal > 0 &&
        weeklyCalories >= goalPlan.weeklyCaloriesGoal;

    final String goalStatus = _buildGoalStatus(
      distanceGoalAchieved: distanceGoalAchieved,
      caloriesGoalAchieved: caloriesGoalAchieved,
      remainingDistance: remainingDistance,
      remainingCalories: remainingCalories,
    );

    final List<String> recommendations = _generateRecommendations(
      latest: latest,
      averagePace: averagePace,
      weeklyDistance: weeklyDistance,
      weeklyCalories: weeklyCalories,
      remainingDistance: remainingDistance,
      remainingCalories: remainingCalories,
      distanceProgress: distanceProgress,
      cadenceStatus: cadenceStatus,
      recoveryRecommended: recoveryRecommended,
      distanceGoalAchieved: distanceGoalAchieved,
      caloriesGoalAchieved: caloriesGoalAchieved,
    );

    return RunAnalysisResult(
      hasRunData: true,
      paceStatus: paceStatus,
      cadenceStatus: cadenceStatus,
      goalStatus: goalStatus,
      recoveryStatus: recoveryStatus,
      latestDistanceKm: latest.distanceKm,
      latestPaceMinPerKm: latest.avgPaceMinPerKm,
      latestCadence: latest.avgCadence,
      averageDistanceKm: averageDistance,
      averagePaceMinPerKm: averagePace,
      averageCadence: averageCadence,
      weeklyDistanceKm: weeklyDistance,
      weeklyCalories: weeklyCalories,
      remainingDistanceKm: remainingDistance,
      remainingCalories: remainingCalories,
      distanceProgress: distanceProgress,
      caloriesProgress: caloriesProgress,
      recoveryRecommended: recoveryRecommended,
      distanceGoalAchieved: distanceGoalAchieved,
      caloriesGoalAchieved: caloriesGoalAchieved,
      recommendations: recommendations,
    );
  }

  double _average(List<double> values) {
    if (values.isEmpty) return 0;

    final double total = values.fold<double>(0, (sum, value) => sum + value);

    return total / values.length;
  }

  DateTime _startOfWeek(DateTime date) {
    final DateTime normalized = DateTime(date.year, date.month, date.day);

    return normalized.subtract(Duration(days: normalized.weekday - 1));
  }

  double _remaining({required double completed, required double target}) {
    if (target <= 0) return 0;

    final double value = target - completed;
    return value > 0 ? value : 0;
  }

  double _progress({required double completed, required double target}) {
    if (target <= 0) return 0;

    return (completed / target).clamp(0.0, 1.0);
  }

  String _evaluatePace({
    required double latestPace,
    required double averagePace,
  }) {
    if (latestPace <= 0 || latestPace >= 30) {
      return 'Insufficient pace data';
    }

    if (averagePace <= 0) {
      return 'First valid pace recorded';
    }

    /*
     * 配速数值越小代表速度越快。
     * 比平均值小超过10%，代表本次明显更快。
     * 比平均值大超过15%，代表本次明显更慢。
     */
    final double ratio = latestPace / averagePace;

    if (ratio < 0.90) {
      return 'Faster than recent average';
    }

    if (ratio > 1.15) {
      return 'Slower than recent average';
    }

    return 'Consistent with recent average';
  }

  String _evaluateCadence(double cadence) {
    if (cadence <= 0) {
      return 'No cadence data available';
    }

    if (cadence < 150) {
      return 'Low cadence';
    }

    if (cadence < 160) {
      return 'Slightly low cadence';
    }

    if (cadence <= 180) {
      return 'Cadence within reference range';
    }

    return 'High cadence';
  }

  bool _shouldRecommendRecovery(List<RunRecord> runs) {
    if (runs.isEmpty) return false;

    final DateTime now = DateTime.now();

    final int recentRunCount = runs.where((run) {
      final Duration difference = now.difference(run.date);

      return !difference.isNegative && difference.inHours <= 72;
    }).length;

    final RunRecord latest = runs.last;
    final Duration sinceLatest = now.difference(latest.date);

    final bool ranVeryRecently =
        !sinceLatest.isNegative && sinceLatest.inHours < 18;

    return recentRunCount >= 3 || ranVeryRecently;
  }

  String _buildGoalStatus({
    required bool distanceGoalAchieved,
    required bool caloriesGoalAchieved,
    required double remainingDistance,
    required double remainingCalories,
  }) {
    if (distanceGoalAchieved && caloriesGoalAchieved) {
      return 'Both weekly goals achieved';
    }

    if (distanceGoalAchieved) {
      return 'Distance goal achieved; '
          '${remainingCalories.toStringAsFixed(0)} kcal remaining';
    }

    if (caloriesGoalAchieved) {
      return 'Calories goal achieved; '
          '${remainingDistance.toStringAsFixed(2)} km remaining';
    }

    return '${remainingDistance.toStringAsFixed(2)} km and '
        '${remainingCalories.toStringAsFixed(0)} kcal remaining';
  }

  List<String> _generateRecommendations({
    required RunRecord latest,
    required double averagePace,
    required double weeklyDistance,
    required double weeklyCalories,
    required double remainingDistance,
    required double remainingCalories,
    required double distanceProgress,
    required String cadenceStatus,
    required bool recoveryRecommended,
    required bool distanceGoalAchieved,
    required bool caloriesGoalAchieved,
  }) {
    final List<String> recommendations = [];

    if (recoveryRecommended) {
      recommendations.add(
        'You have trained recently. Consider a recovery day, walking, or light stretching.',
      );
    }

    if (cadenceStatus == 'Low cadence') {
      recommendations.add(
        'Your cadence is low. Try slightly shorter and quicker steps without forcing the rhythm.',
      );
    } else if (cadenceStatus == 'Slightly low cadence') {
      recommendations.add(
        'Your cadence is slightly low. Increase it gradually while keeping your effort comfortable.',
      );
    } else if (cadenceStatus == 'High cadence') {
      recommendations.add(
        'Your cadence is high. Make sure your pace and breathing remain comfortable.',
      );
    }

    if (latest.avgPaceMinPerKm > 0 && averagePace > 0) {
      final double paceRatio = latest.avgPaceMinPerKm / averagePace;

      if (paceRatio > 1.15) {
        recommendations.add(
          'Your latest pace was slower than your recent average. Use an easy session and focus on steady effort.',
        );
      } else if (paceRatio < 0.90) {
        recommendations.add(
          'Your latest run was faster than your recent average. Allow enough recovery before another hard session.',
        );
      } else {
        recommendations.add(
          'Your latest pace was consistent with your recent performance.',
        );
      }
    }

    if (!distanceGoalAchieved) {
      if (remainingDistance <= 2 && remainingDistance > 0) {
        recommendations.add(
          'Only ${remainingDistance.toStringAsFixed(2)} km remains for your weekly distance goal. A short easy run may be sufficient.',
        );
      } else if (distanceProgress < 0.5) {
        recommendations.add(
          'You are below half of your weekly distance goal. Add one manageable run if recovery is sufficient.',
        );
      }
    }

    if (!caloriesGoalAchieved && remainingCalories > 0 && weeklyCalories > 0) {
      recommendations.add(
        '${remainingCalories.toStringAsFixed(0)} kcal remains for your weekly calorie goal.',
      );
    }

    if (distanceGoalAchieved && caloriesGoalAchieved) {
      recommendations.add(
        'Both weekly goals are complete. Focus on recovery instead of adding unnecessary intensity.',
      );
    }

    if (latest.distanceKm > 10) {
      recommendations.add(
        'After a longer run, rehydrate and consume carbohydrates together with protein for recovery.',
      );
    } else if (latest.distanceKm >= 5) {
      recommendations.add(
        'After this run, drink water and have a balanced carbohydrate and protein meal.',
      );
    }

    if (recommendations.isEmpty) {
      recommendations.add(
        'Your current training pattern appears stable. Continue progressing gradually.',
      );
    }

    return recommendations;
  }
}
