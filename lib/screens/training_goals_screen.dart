import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/goal_plan.dart';
import '../models/run_record.dart';
import '../services/storage_service.dart';

class TrainingGoalsScreen extends StatefulWidget {
  const TrainingGoalsScreen({super.key});

  @override
  State<TrainingGoalsScreen> createState() => _TrainingGoalsScreenState();
}

class _TrainingGoalsScreenState extends State<TrainingGoalsScreen> {
  final StorageService storage = StorageService();

  GoalPlan goalPlan = GoalPlan.initial();
  List<RunRecord> allRuns = [];

  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadGoalData();
  }

  Future<void> loadGoalData() async {
    final GoalPlan loadedGoal = await storage.loadGoalPlan();
    final List<RunRecord> loadedRuns = await storage.loadRuns();

    setState(() {
      goalPlan = loadedGoal;
      allRuns = loadedRuns;
      isLoading = false;
    });
  }

  DateTime get startOfWeek {
    final DateTime now = DateTime.now();
    return DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: now.weekday - 1));
  }

  DateTime get endOfWeek {
    return startOfWeek.add(const Duration(days: 6));
  }

  List<RunRecord> get thisWeekRuns {
    final DateTime start = startOfWeek;
    final DateTime end = endOfWeek;

    return allRuns.where((run) {
      final DateTime date = DateTime(
        run.date.year,
        run.date.month,
        run.date.day,
      );
      return !date.isBefore(start) && !date.isAfter(end);
    }).toList();
  }

  double get totalThisWeekDistance {
    return thisWeekRuns.fold<double>(0.0, (sum, run) => sum + run.distanceKm);
  }

  double get totalThisWeekCalories {
    return thisWeekRuns.fold<double>(0.0, (sum, run) => sum + run.calories);
  }

  double get remainingDistance {
    final double remaining =
        goalPlan.weeklyDistanceGoal - totalThisWeekDistance;
    return remaining > 0 ? remaining : 0.0;
  }

  double get remainingCalories {
    final double remaining =
        goalPlan.weeklyCaloriesGoal - totalThisWeekCalories;
    return remaining > 0 ? remaining : 0.0;
  }

  double get distanceProgressValue {
    if (goalPlan.weeklyDistanceGoal <= 0) return 0.0;
    final double progress = totalThisWeekDistance / goalPlan.weeklyDistanceGoal;
    return progress.clamp(0.0, 1.0);
  }

  double get caloriesProgressValue {
    if (goalPlan.weeklyCaloriesGoal <= 0) return 0.0;
    final double progress = totalThisWeekCalories / goalPlan.weeklyCaloriesGoal;
    return progress.clamp(0.0, 1.0);
  }

  Map<int, double> getDailyDistanceBreakdown() {
    final Map<int, double> dailyMap = {
      1: 0.0,
      2: 0.0,
      3: 0.0,
      4: 0.0,
      5: 0.0,
      6: 0.0,
      7: 0.0,
    };

    for (final run in thisWeekRuns) {
      dailyMap[run.date.weekday] =
          (dailyMap[run.date.weekday] ?? 0.0) + run.distanceKm;
    }

    return dailyMap;
  }

  Future<void> showGoalDialog() async {
    final TextEditingController distanceController = TextEditingController(
      text: goalPlan.weeklyDistanceGoal.toStringAsFixed(1),
    );

    final TextEditingController caloriesController = TextEditingController(
      text: goalPlan.weeklyCaloriesGoal.toStringAsFixed(0),
    );

    final TextEditingController runTargetController = TextEditingController(
      text: goalPlan.weeklyRunTarget.toString(),
    );

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Set Weekly Goal'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: distanceController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Weekly Distance Goal (km)',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: caloriesController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Weekly Calories Goal (kcal)',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: runTargetController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Weekly Run Target',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final double newDistance =
                    double.tryParse(distanceController.text) ??
                    goalPlan.weeklyDistanceGoal;

                final double newCalories =
                    double.tryParse(caloriesController.text) ??
                    goalPlan.weeklyCaloriesGoal;

                final int newRunTarget =
                    int.tryParse(runTargetController.text) ??
                    goalPlan.weeklyRunTarget;

                final GoalPlan updatedGoal = GoalPlan(
                  weeklyDistanceGoal: newDistance,
                  weeklyCaloriesGoal: newCalories,
                  weeklyRunTarget: newRunTarget,
                );

                await storage.saveGoalPlan(updatedGoal);

                if (!context.mounted) return;
                Navigator.pop(context);

                if (!mounted) return;
                await loadGoalData();
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  String getMotivationMessage() {
    if (totalThisWeekDistance == 0 && totalThisWeekCalories == 0) {
      return 'Start your week strong. Build consistency with a short and easy run.';
    }

    if (remainingDistance > 0 || remainingCalories > 0) {
      return 'Keep going. You still have ${remainingDistance.toStringAsFixed(2)} km and ${remainingCalories.toStringAsFixed(0)} kcal remaining this week.';
    }

    return 'Excellent work! You have achieved your weekly goals.';
  }

  Widget buildMainSummaryCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFF00F5A0), Color(0xFF00D9F5)],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.cyanAccent.withAlpha(60),
            blurRadius: 20,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Weekly Distance Goal',
            style: TextStyle(color: Colors.black87, fontSize: 16),
          ),
          const SizedBox(height: 8),
          Text(
            '${goalPlan.weeklyDistanceGoal.toStringAsFixed(2)} km',
            style: const TextStyle(
              color: Colors.black,
              fontSize: 30,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: LinearProgressIndicator(
              value: distanceProgressValue,
              minHeight: 14,
              backgroundColor: Colors.white54,
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.black87),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              buildGoalStat(
                title: 'Completed',
                value: '${totalThisWeekDistance.toStringAsFixed(2)} km',
              ),
              buildGoalStat(
                title: 'Remaining',
                value: '${remainingDistance.toStringAsFixed(2)} km',
              ),
              buildGoalStat(
                title: 'Progress',
                value: '${(distanceProgressValue * 100).toStringAsFixed(0)}%',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget buildCaloriesSummaryCard() {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Weekly Calories Goal',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: LinearProgressIndicator(
                value: caloriesProgressValue,
                minHeight: 12,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Goal: ${goalPlan.weeklyCaloriesGoal.toStringAsFixed(0)} kcal',
            ),
            const SizedBox(height: 6),
            Text('Completed: ${totalThisWeekCalories.toStringAsFixed(0)} kcal'),
            const SizedBox(height: 6),
            Text('Remaining: ${remainingCalories.toStringAsFixed(0)} kcal'),
            const SizedBox(height: 6),
            Text(
              'Progress: ${(caloriesProgressValue * 100).toStringAsFixed(0)}%',
            ),
          ],
        ),
      ),
    );
  }

  Widget buildGoalStat({required String title, required String value}) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          title,
          style: const TextStyle(color: Colors.black87, fontSize: 13),
        ),
      ],
    );
  }

  Widget buildWeekBreakdownCard() {
    final Map<int, double> dailyData = getDailyDistanceBreakdown();
    final List<String> dayNames = [
      'Mon',
      'Tue',
      'Wed',
      'Thu',
      'Fri',
      'Sat',
      'Sun',
    ];

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This Week Breakdown',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),
            ...List.generate(7, (index) {
              final int weekday = index + 1;
              final double km = dailyData[weekday] ?? 0.0;

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    SizedBox(
                      width: 40,
                      child: Text(
                        dayNames[index],
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: goalPlan.weeklyDistanceGoal == 0
                              ? 0
                              : (km / goalPlan.weeklyDistanceGoal).clamp(
                                  0.0,
                                  1.0,
                                ),
                          minHeight: 10,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 70,
                      child: Text(
                        '${km.toStringAsFixed(2)} km',
                        textAlign: TextAlign.right,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget buildInfoCard() {
    final String weekRange =
        '${DateFormat('dd MMM').format(startOfWeek)} - ${DateFormat('dd MMM').format(endOfWeek)}';

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Goal Information',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text('Week: $weekRange'),
            const SizedBox(height: 8),
            Text('Weekly Run Target: ${goalPlan.weeklyRunTarget} runs'),
            const SizedBox(height: 8),
            Text(getMotivationMessage()),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Training Goals'),
        centerTitle: true,
        actions: [
          IconButton(onPressed: showGoalDialog, icon: const Icon(Icons.edit)),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: loadGoalData,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            buildMainSummaryCard(),
            const SizedBox(height: 18),
            buildCaloriesSummaryCard(),
            const SizedBox(height: 18),
            buildInfoCard(),
            const SizedBox(height: 18),
            buildWeekBreakdownCard(),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: showGoalDialog,
              icon: const Icon(Icons.flag),
              label: const Text('Edit Weekly Goal'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
