import '../models/badge.dart';
import '../models/goal_plan.dart';
import '../models/run_record.dart';

class BadgeService {
  List<Badge> calculateBadges({
    required List<RunRecord> runs,
    required GoalPlan goalPlan,
  }) {
    final List<RunRecord> validRuns =
        runs.where((run) => run.distanceKm > 0).toList()
          ..sort((a, b) => a.date.compareTo(b.date));

    final double totalDistance = validRuns.fold(
      0.0,
      (sum, run) => sum + run.distanceKm,
    );

    final double totalCalories = validRuns.fold(
      0.0,
      (sum, run) => sum + run.calories,
    );

    final double longestDistance = validRuns.isEmpty
        ? 0.0
        : validRuns
              .map((run) => run.distanceKm)
              .reduce((a, b) => a > b ? a : b);

    final double fastestPace = _calculateFastestValidPace(validRuns);

    final double bestCadence = _calculateBestCadence(validRuns);

    final int uniqueRunningDays = _calculateUniqueRunningDays(validRuns);

    final int longestStreak = _calculateLongestStreak(validRuns);

    final double weeklyDistance = _calculateCurrentWeekDistance(validRuns);

    final double weeklyCalories = _calculateCurrentWeekCalories(validRuns);

    final bool weeklyDistanceGoalCompleted =
        goalPlan.weeklyDistanceGoal > 0 &&
        weeklyDistance >= goalPlan.weeklyDistanceGoal;

    final bool weeklyCaloriesGoalCompleted =
        goalPlan.weeklyCaloriesGoal > 0 &&
        weeklyCalories >= goalPlan.weeklyCaloriesGoal;

    return [
      _createBadge(
        id: 'first_run',
        title: 'First Run',
        description: 'Complete your first running activity.',
        icon: '🥉',
        category: BadgeCategory.beginner,
        current: validRuns.length.toDouble(),
        target: 1,
        unit: 'run',
        unlockedDate: _firstRunDate(validRuns),
      ),

      _createBadge(
        id: 'total_5km',
        title: '5 KM Runner',
        description: 'Complete a total distance of 5 km.',
        icon: '🚶',
        category: BadgeCategory.beginner,
        current: totalDistance,
        target: 5,
        unit: 'km',
        unlockedDate: _dateTotalDistanceReached(validRuns, 5),
      ),

      _createBadge(
        id: 'total_10km',
        title: '10 KM Runner',
        description: 'Complete a total distance of 10 km.',
        icon: '🏃',
        category: BadgeCategory.beginner,
        current: totalDistance,
        target: 10,
        unit: 'km',
        unlockedDate: _dateTotalDistanceReached(validRuns, 10),
      ),

      _createBadge(
        id: 'total_50km',
        title: 'Explorer',
        description: 'Complete a total distance of 50 km.',
        icon: '🌍',
        category: BadgeCategory.distance,
        current: totalDistance,
        target: 50,
        unit: 'km',
        unlockedDate: _dateTotalDistanceReached(validRuns, 50),
      ),

      _createBadge(
        id: 'total_100km',
        title: '100 KM Club',
        description: 'Complete a total distance of 100 km.',
        icon: '🚀',
        category: BadgeCategory.distance,
        current: totalDistance,
        target: 100,
        unit: 'km',
        unlockedDate: _dateTotalDistanceReached(validRuns, 100),
      ),

      _createBadge(
        id: 'single_5km',
        title: '5 KM Finisher',
        description: 'Complete at least 5 km in one run.',
        icon: '🎯',
        category: BadgeCategory.distance,
        current: longestDistance,
        target: 5,
        unit: 'km',
        unlockedDate: _dateSingleDistanceReached(validRuns, 5),
      ),

      _createBadge(
        id: 'single_10km',
        title: '10 KM Finisher',
        description: 'Complete at least 10 km in one run.',
        icon: '🏅',
        category: BadgeCategory.distance,
        current: longestDistance,
        target: 10,
        unit: 'km',
        unlockedDate: _dateSingleDistanceReached(validRuns, 10),
      ),

      _createBadge(
        id: 'half_marathon',
        title: 'Half Marathon',
        description: 'Complete at least 21.1 km in one run.',
        icon: '🥈',
        category: BadgeCategory.distance,
        current: longestDistance,
        target: 21.1,
        unit: 'km',
        unlockedDate: _dateSingleDistanceReached(validRuns, 21.1),
      ),

      _createBadge(
        id: 'marathon',
        title: 'Marathon Finisher',
        description: 'Complete at least 42.195 km in one run.',
        icon: '🥇',
        category: BadgeCategory.distance,
        current: longestDistance,
        target: 42.195,
        unit: 'km',
        unlockedDate: _dateSingleDistanceReached(validRuns, 42.195),
      ),

      _createBadge(
        id: 'calories_500',
        title: 'Fire Starter',
        description: 'Burn a total of 500 calories.',
        icon: '🔥',
        category: BadgeCategory.calories,
        current: totalCalories,
        target: 500,
        unit: 'kcal',
        unlockedDate: _dateTotalCaloriesReached(validRuns, 500),
      ),

      _createBadge(
        id: 'calories_1000',
        title: 'Calorie Burner',
        description: 'Burn a total of 1,000 calories.',
        icon: '🔥',
        category: BadgeCategory.calories,
        current: totalCalories,
        target: 1000,
        unit: 'kcal',
        unlockedDate: _dateTotalCaloriesReached(validRuns, 1000),
      ),

      _createBadge(
        id: 'calories_5000',
        title: 'Heat Master',
        description: 'Burn a total of 5,000 calories.',
        icon: '🌋',
        category: BadgeCategory.calories,
        current: totalCalories,
        target: 5000,
        unit: 'kcal',
        unlockedDate: _dateTotalCaloriesReached(validRuns, 5000),
      ),

      _createPaceBadge(
        id: 'pace_under_6',
        title: 'Fast Runner',
        description: 'Complete a run with an average pace below 6:00 min/km.',
        icon: '⚡',
        targetPace: 6.0,
        fastestPace: fastestPace,
        runs: validRuns,
      ),

      _createPaceBadge(
        id: 'pace_under_5',
        title: 'Speed Runner',
        description: 'Complete a run with an average pace below 5:00 min/km.',
        icon: '💨',
        targetPace: 5.0,
        fastestPace: fastestPace,
        runs: validRuns,
      ),

      _createBadge(
        id: 'cadence_165',
        title: 'Smooth Runner',
        description: 'Reach an average cadence of at least 165 spm.',
        icon: '👟',
        category: BadgeCategory.cadence,
        current: bestCadence,
        target: 165,
        unit: 'spm',
        unlockedDate: _dateCadenceReached(validRuns, 165),
      ),

      _createBadge(
        id: 'cadence_175',
        title: 'Efficient Runner',
        description: 'Reach an average cadence of at least 175 spm.',
        icon: '🚄',
        category: BadgeCategory.cadence,
        current: bestCadence,
        target: 175,
        unit: 'spm',
        unlockedDate: _dateCadenceReached(validRuns, 175),
      ),

      Badge(
        id: 'weekly_distance_goal',
        title: 'Distance Goal Achieved',
        description: 'Complete your weekly distance goal.',
        icon: '🎯',
        category: BadgeCategory.goal,
        isUnlocked: weeklyDistanceGoalCompleted,
        unlockedDate: weeklyDistanceGoalCompleted ? DateTime.now() : null,
        currentProgress: weeklyDistance,
        targetProgress: goalPlan.weeklyDistanceGoal <= 0
            ? 1
            : goalPlan.weeklyDistanceGoal,
        progressUnit: 'km',
      ),

      Badge(
        id: 'weekly_calories_goal',
        title: 'Calories Goal Achieved',
        description: 'Complete your weekly calorie goal.',
        icon: '⭐',
        category: BadgeCategory.goal,
        isUnlocked: weeklyCaloriesGoalCompleted,
        unlockedDate: weeklyCaloriesGoalCompleted ? DateTime.now() : null,
        currentProgress: weeklyCalories,
        targetProgress: goalPlan.weeklyCaloriesGoal <= 0
            ? 1
            : goalPlan.weeklyCaloriesGoal,
        progressUnit: 'kcal',
      ),

      _createBadge(
        id: 'run_3_days',
        title: 'Active Runner',
        description: 'Record running activities on 3 different days.',
        icon: '📅',
        category: BadgeCategory.consistency,
        current: uniqueRunningDays.toDouble(),
        target: 3,
        unit: 'days',
        unlockedDate: _dateUniqueDaysReached(validRuns, 3),
      ),

      _createBadge(
        id: 'streak_7_days',
        title: '7-Day Streak',
        description: 'Run for 7 consecutive days.',
        icon: '🔥',
        category: BadgeCategory.consistency,
        current: longestStreak.toDouble(),
        target: 7,
        unit: 'days',
        unlockedDate: _dateStreakReached(validRuns, 7),
      ),
    ];
  }

  List<Badge> getUnlockedBadges({
    required List<RunRecord> runs,
    required GoalPlan goalPlan,
  }) {
    return calculateBadges(
      runs: runs,
      goalPlan: goalPlan,
    ).where((badge) => badge.isUnlocked).toList();
  }

  List<Badge> getNewlyUnlockedBadges({
    required List<RunRecord> previousRuns,
    required List<RunRecord> currentRuns,
    required GoalPlan goalPlan,
  }) {
    final Set<String> previousUnlockedIds = getUnlockedBadges(
      runs: previousRuns,
      goalPlan: goalPlan,
    ).map((badge) => badge.id).toSet();

    return getUnlockedBadges(
      runs: currentRuns,
      goalPlan: goalPlan,
    ).where((badge) => !previousUnlockedIds.contains(badge.id)).toList();
  }

  Badge? getLatestUnlockedBadge({
    required List<RunRecord> runs,
    required GoalPlan goalPlan,
  }) {
    final List<Badge> unlocked = getUnlockedBadges(
      runs: runs,
      goalPlan: goalPlan,
    );

    if (unlocked.isEmpty) return null;

    unlocked.sort((a, b) {
      final DateTime first = a.unlockedDate ?? DateTime(2000);
      final DateTime second = b.unlockedDate ?? DateTime(2000);

      return second.compareTo(first);
    });

    return unlocked.first;
  }

  Badge _createBadge({
    required String id,
    required String title,
    required String description,
    required String icon,
    required BadgeCategory category,
    required double current,
    required double target,
    required String unit,
    required DateTime? unlockedDate,
  }) {
    final bool unlocked = current >= target;

    return Badge(
      id: id,
      title: title,
      description: description,
      icon: icon,
      category: category,
      isUnlocked: unlocked,
      unlockedDate: unlocked ? unlockedDate ?? DateTime.now() : null,
      currentProgress: current,
      targetProgress: target,
      progressUnit: unit,
    );
  }

  Badge _createPaceBadge({
    required String id,
    required String title,
    required String description,
    required String icon,
    required double targetPace,
    required double fastestPace,
    required List<RunRecord> runs,
  }) {
    final bool unlocked = fastestPace > 0 && fastestPace < targetPace;

    double progress = 0;

    if (fastestPace > 0) {
      progress = (targetPace / fastestPace).clamp(0.0, 1.0);
    }

    return Badge(
      id: id,
      title: title,
      description: description,
      icon: icon,
      category: BadgeCategory.pace,
      isUnlocked: unlocked,
      unlockedDate: _datePaceReached(runs, targetPace),
      currentProgress: progress * 100,
      targetProgress: 100,
      progressUnit: '%',
    );
  }

  double _calculateFastestValidPace(List<RunRecord> runs) {
    final List<double> validPaces = runs
        .map((run) => run.avgPaceMinPerKm)
        .where((pace) => pace > 0 && pace.isFinite && pace < 30)
        .toList();

    if (validPaces.isEmpty) return 0;

    return validPaces.reduce((a, b) => a < b ? a : b);
  }

  double _calculateBestCadence(List<RunRecord> runs) {
    final List<double> values = runs
        .map((run) => run.avgCadence)
        .where((cadence) => cadence > 0 && cadence.isFinite)
        .toList();

    if (values.isEmpty) return 0;

    return values.reduce((a, b) => a > b ? a : b);
  }

  int _calculateUniqueRunningDays(List<RunRecord> runs) {
    return runs
        .map((run) {
          return DateTime(run.date.year, run.date.month, run.date.day);
        })
        .toSet()
        .length;
  }

  int _calculateLongestStreak(List<RunRecord> runs) {
    final List<DateTime> dates =
        runs
            .map((run) {
              return DateTime(run.date.year, run.date.month, run.date.day);
            })
            .toSet()
            .toList()
          ..sort();

    if (dates.isEmpty) return 0;

    int currentStreak = 1;
    int longestStreak = 1;

    for (int i = 1; i < dates.length; i++) {
      final int difference = dates[i].difference(dates[i - 1]).inDays;

      if (difference == 1) {
        currentStreak++;
      } else {
        currentStreak = 1;
      }

      if (currentStreak > longestStreak) {
        longestStreak = currentStreak;
      }
    }

    return longestStreak;
  }

  double _calculateCurrentWeekDistance(List<RunRecord> runs) {
    final DateTime start = _startOfCurrentWeek();

    return runs
        .where((run) => !run.date.isBefore(start))
        .fold(0.0, (sum, run) => sum + run.distanceKm);
  }

  double _calculateCurrentWeekCalories(List<RunRecord> runs) {
    final DateTime start = _startOfCurrentWeek();

    return runs
        .where((run) => !run.date.isBefore(start))
        .fold(0.0, (sum, run) => sum + run.calories);
  }

  DateTime _startOfCurrentWeek() {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);

    return today.subtract(Duration(days: today.weekday - 1));
  }

  DateTime? _firstRunDate(List<RunRecord> runs) {
    return runs.isEmpty ? null : runs.first.date;
  }

  DateTime? _dateTotalDistanceReached(List<RunRecord> runs, double target) {
    double total = 0;

    for (final RunRecord run in runs) {
      total += run.distanceKm;

      if (total >= target) {
        return run.date;
      }
    }

    return null;
  }

  DateTime? _dateSingleDistanceReached(List<RunRecord> runs, double target) {
    for (final RunRecord run in runs) {
      if (run.distanceKm >= target) {
        return run.date;
      }
    }

    return null;
  }

  DateTime? _dateTotalCaloriesReached(List<RunRecord> runs, double target) {
    double total = 0;

    for (final RunRecord run in runs) {
      total += run.calories;

      if (total >= target) {
        return run.date;
      }
    }

    return null;
  }

  DateTime? _datePaceReached(List<RunRecord> runs, double target) {
    for (final RunRecord run in runs) {
      final double pace = run.avgPaceMinPerKm;

      if (pace > 0 && pace < target) {
        return run.date;
      }
    }

    return null;
  }

  DateTime? _dateCadenceReached(List<RunRecord> runs, double target) {
    for (final RunRecord run in runs) {
      if (run.avgCadence >= target) {
        return run.date;
      }
    }

    return null;
  }

  DateTime? _dateUniqueDaysReached(List<RunRecord> runs, int target) {
    final Set<DateTime> uniqueDates = {};

    for (final RunRecord run in runs) {
      uniqueDates.add(DateTime(run.date.year, run.date.month, run.date.day));

      if (uniqueDates.length >= target) {
        return run.date;
      }
    }

    return null;
  }

  DateTime? _dateStreakReached(List<RunRecord> runs, int target) {
    final List<DateTime> dates =
        runs
            .map((run) {
              return DateTime(run.date.year, run.date.month, run.date.day);
            })
            .toSet()
            .toList()
          ..sort();

    if (dates.isEmpty) return null;

    int streak = 1;

    for (int i = 1; i < dates.length; i++) {
      final int difference = dates[i].difference(dates[i - 1]).inDays;

      if (difference == 1) {
        streak++;

        if (streak >= target) {
          return dates[i];
        }
      } else {
        streak = 1;
      }
    }

    return null;
  }
}
