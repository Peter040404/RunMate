import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../algorithms/adaptive_training_plan_generator.dart';
import '../algorithms/training_load_analyzer.dart';
import '../models/adaptive_training_plan.dart';
import '../models/goal_plan.dart';
import '../models/run_record.dart';
import '../models/user_profile.dart';
import '../models/recovery_check_in.dart';
import '../services/storage_service.dart';
import 'run_screen.dart';

class TrainingPlanScreen extends StatefulWidget {
  const TrainingPlanScreen({super.key});

  @override
  State<TrainingPlanScreen> createState() => _TrainingPlanScreenState();
}

class _TrainingPlanScreenState extends State<TrainingPlanScreen> {
  final storage = StorageService();
  bool loading = true;
  AdaptiveTrainingPlan? plan;
  TrainingLoadResult? load;
  List<RunRecord> runs = const [];
  RecoveryCheckIn? recovery;

  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh() async {
    final results = await Future.wait<dynamic>([
      storage.loadRuns(),
      storage.loadGoalPlan(),
      storage.loadProfile(),
      storage.loadRecoveryCheckIns(),
    ]);
    final loadedRuns = results[0] as List<RunRecord>;
    final goal = results[1] as GoalPlan;
    final profile = results[2] as UserProfile;
    final checkIns = results[3] as List<RecoveryCheckIn>;
    final latestRecovery = checkIns.isEmpty ? null : checkIns.first;
    if (!mounted) return;
    setState(() {
      plan = const AdaptiveTrainingPlanGenerator().generate(
        runs: loadedRuns,
        goal: goal,
        profile: profile,
        now: DateTime.now(),
        recovery: latestRecovery,
      );
      load = const TrainingLoadAnalyzer().analyze(loadedRuns, DateTime.now());
      runs = loadedRuns;
      recovery = latestRecovery;
      loading = false;
    });
  }

  bool completed(PlannedWorkout workout) => runs.any((run) {
    final sameDay = run.date.year == workout.date.year &&
        run.date.month == workout.date.month &&
        run.date.day == workout.date.day;
    return sameDay && run.runType == workout.sessionPlan.runType;
  });

  Future<void> startWorkout(PlannedWorkout workout) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RunScreen(sessionPlan: workout.sessionPlan),
      ),
    );
    await refresh();
  }

  @override
  Widget build(BuildContext context) {
    if (loading || plan == null || load == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final Color statusColor = switch (load!.status) {
      RecoveryStatus.ready => Colors.cyanAccent,
      RecoveryStatus.maintain => Colors.greenAccent,
      RecoveryStatus.recover => Colors.orangeAccent,
    };
    return Scaffold(
      appBar: AppBar(title: const Text('Adaptive Training Plan')),
      body: RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.monitor_heart, color: statusColor),
                        const SizedBox(width: 8),
                        const Text(
                          'Training Load & Recovery',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(load!.recommendation),
                    const SizedBox(height: 8),
                    Text(
                      '7-day load ${load!.acuteLoad.toStringAsFixed(1)} • '
                      '4-week weekly baseline ${load!.chronicLoad.toStringAsFixed(1)}'
                      '${load!.loadRatio == null ? '' : ' • ratio ${load!.loadRatio!.toStringAsFixed(2)}'}',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ),
            if (recovery != null) ...[
              const SizedBox(height: 12),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.favorite, color: Colors.pinkAccent),
                  title: Text(
                    'Readiness ${recovery!.readinessScore.toStringAsFixed(0)}/100 • ${recovery!.status}',
                  ),
                  subtitle: Text(recovery!.recommendation),
                ),
              ),
            ],
            const SizedBox(height: 18),
            Text(
              'This week • ${plan!.targetDistanceKm.toStringAsFixed(1)} km target',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              plan!.explanation,
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Why this plan?',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    Text('Recent data: ${plan!.recentRunCount} runs • '
                        '${plan!.recentFourWeekDistanceKm.toStringAsFixed(1)} km / 4 weeks'),
                    Text('Calculated baseline: '
                        '${plan!.weeklyBaselineKm.toStringAsFixed(1)} km/week'),
                    Text('After goal and 5% safety rule: '
                        '${plan!.goalLimitedTargetKm.toStringAsFixed(1)} km'),
                    Text('Readiness adjustment: '
                        '${(plan!.readinessMultiplier * 100).toStringAsFixed(0)}%'),
                    Text('Final target: '
                        '${plan!.targetDistanceKm.toStringAsFixed(1)} km'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            ...plan!.workouts.map(
              (workout) {
                final isCompleted = completed(workout);
                final isToday = DateUtils.isSameDay(workout.date, DateTime.now());
                return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.cyanAccent,
                    foregroundColor: Colors.black,
                    child: Text(DateFormat('E').format(workout.date)),
                  ),
                  title: Text('${isToday ? 'TODAY • ' : ''}${workout.title}'),
                  subtitle: Text(
                    '${DateFormat('dd MMM').format(workout.date)}\n${workout.reason}',
                  ),
                  isThreeLine: true,
                  trailing: isCompleted
                      ? const Icon(Icons.check_circle, color: Colors.greenAccent)
                      : IconButton(
                          tooltip: 'Start planned workout',
                          onPressed: () => startWorkout(workout),
                          icon: const Icon(Icons.play_circle_fill, color: Colors.cyanAccent),
                        ),
                ),
              );
              },
            ),
            const SizedBox(height: 12),
            const Text(
              'Training guidance only. Reduce or stop exercise if you feel unwell or have pain.',
              style: TextStyle(color: Colors.white54, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
