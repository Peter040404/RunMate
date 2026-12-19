import 'package:flutter/material.dart' hide Badge;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:share_plus/share_plus.dart';

import '../models/badge.dart';
import '../models/goal_plan.dart';
import '../models/run_analysis_result.dart';
import '../models/run_record.dart';
import '../models/run_recommendation.dart';
import '../models/run_type.dart';
import '../services/run_analysis_service.dart';
import '../services/storage_service.dart';
import '../services/badge_service.dart';

class SummaryScreen extends StatefulWidget {
  final RunRecord record;

  const SummaryScreen({super.key, required this.record});

  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen> {
  final StorageService storage = StorageService();
  final RunAnalysisService analysisService = RunAnalysisService();
  final BadgeService badgeService = BadgeService();

  GoalPlan goalPlan = GoalPlan.initial();
  RunAnalysisResult? analysis;

  List<Badge> newlyUnlockedBadges = [];

  bool isLoading = true;
  bool hasShownBadgeDialog = false;

  @override
  void initState() {
    super.initState();
    loadAnalysis();
  }

  Future<void> loadAnalysis() async {
    try {
      final GoalPlan loadedGoal = await storage.loadGoalPlan();

      final List<RunRecord> allRuns = await storage.loadRuns();

      final bool currentRunExists = allRuns.any(
        (run) => run.id == widget.record.id,
      );

      final List<RunRecord> currentRuns = [
        ...allRuns,
        if (!currentRunExists) widget.record,
      ];

      final List<RunRecord> previousRuns = currentRuns
          .where((run) => run.id != widget.record.id)
          .toList();

      final RunAnalysisResult result = analysisService.analyse(
        runs: currentRuns,
        goalPlan: loadedGoal,
      );

      final List<Badge> newBadges = badgeService.getNewlyUnlockedBadges(
        previousRuns: previousRuns,
        currentRuns: currentRuns,
        goalPlan: loadedGoal,
      );

      if (!mounted) return;

      setState(() {
        goalPlan = loadedGoal;
        analysis = result;
        newlyUnlockedBadges = newBadges;
        isLoading = false;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || hasShownBadgeDialog || newlyUnlockedBadges.isEmpty) {
          return;
        }

        hasShownBadgeDialog = true;
        showNewBadgeDialog();
      });
    } catch (error, stackTrace) {
      debugPrint('Summary analysis failed: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> showNewBadgeDialog() async {
    if (!mounted || newlyUnlockedBadges.isEmpty) {
      return;
    }

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: const Color(0xFF11182B),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(26),
          ),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 86,
                  height: 86,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [Color(0xFF00F5A0), Color(0xFF00D9F5)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.cyanAccent.withValues(alpha: 0.30),
                        blurRadius: 25,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      newlyUnlockedBadges.first.icon,
                      style: const TextStyle(fontSize: 42),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'New Badge Unlocked!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.cyanAccent,
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  newlyUnlockedBadges.length == 1
                      ? newlyUnlockedBadges.first.title
                      : '${newlyUnlockedBadges.length} New Badges',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  newlyUnlockedBadges.length == 1
                      ? newlyUnlockedBadges.first.description
                      : 'You unlocked multiple achievements during this run.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70, height: 1.4),
                ),
                if (newlyUnlockedBadges.length > 1) ...[
                  const SizedBox(height: 16),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 180),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: newlyUnlockedBadges.length,
                      separatorBuilder: (context, index) => const Divider(),
                      itemBuilder: (context, index) {
                        final Badge badge = newlyUnlockedBadges[index];

                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Text(
                            badge.icon,
                            style: const TextStyle(fontSize: 28),
                          ),
                          title: Text(
                            badge.title,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            badge.description,
                            style: const TextStyle(color: Colors.white70),
                          ),
                        );
                      },
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                  },
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  child: const Text('Awesome!'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop();

                    Navigator.pushNamed(context, '/badges');
                  },
                  child: const Text('View All Achievements'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget buildUnlockedBadgeCard() {
    if (newlyUnlockedBadges.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [Color(0xFF1B2338), Color(0xFF11182B)],
        ),
        border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.45)),
        boxShadow: [
          BoxShadow(
            color: Colors.amberAccent.withValues(alpha: 0.12),
            blurRadius: 18,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.emoji_events, color: Colors.amberAccent),
              SizedBox(width: 10),
              Text(
                'Achievements Unlocked',
                style: TextStyle(
                  color: Colors.amberAccent,
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...newlyUnlockedBadges.map((badge) {
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [Color(0xFF00F5A0), Color(0xFF00D9F5)],
                      ),
                    ),
                    child: Center(
                      child: Text(
                        badge.icon,
                        style: const TextStyle(fontSize: 28),
                      ),
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          badge.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          badge.description,
                          style: const TextStyle(
                            color: Colors.white70,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.check_circle, color: Colors.greenAccent),
                ],
              ),
            );
          }),
          const SizedBox(height: 4),
          TextButton.icon(
            onPressed: () {
              Navigator.pushNamed(context, '/badges');
            },
            icon: const Icon(Icons.arrow_forward),
            label: const Text('View All Achievements'),
          ),
        ],
      ),
    );
  }

  String formatDuration(int totalSeconds) {
    final int hours = totalSeconds ~/ 3600;
    final int minutes = (totalSeconds % 3600) ~/ 60;
    final int seconds = totalSeconds % 60;

    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:'
          '${minutes.toString().padLeft(2, '0')}:'
          '${seconds.toString().padLeft(2, '0')}';
    }

    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  List<LatLng> get route {
    return widget.record.routePoints.map((point) {
      return LatLng(point.latitude, point.longitude);
    }).toList();
  }

  double safeProgress(double value) {
    if (value.isNaN || value.isInfinite || value < 0) {
      return 0;
    }

    return value.clamp(0.0, 1.0);
  }

  Future<void> shareResult() async {
    final RunAnalysisResult? result = analysis;

    String message =
        'I completed ${widget.record.distanceKm.toStringAsFixed(2)} km '
        'with RunMate.\n'
        'Duration: ${formatDuration(widget.record.durationSeconds)}\n'
        'Pace: ${widget.record.avgPaceMinPerKm.toStringAsFixed(2)} min/km\n'
        'Calories: ${widget.record.calories.toStringAsFixed(0)} kcal\n'
        'Cadence: ${widget.record.avgCadence.toStringAsFixed(0)} spm\n'
        'Steps: ${widget.record.totalSteps}\n'
        'Pace consistency: '
        '${widget.record.paceConsistency.classificationLabel}';

    if (result != null) {
      message +=
          '\n\nRunMate Analysis:\n'
          '${result.paceStatus}\n'
          '${result.cadenceStatus}\n'
          '${result.goalStatus}';
    }

    await Share.share(message);
  }

  Widget buildMainResultCard() {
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
            color: Colors.cyanAccent.withValues(alpha: 0.22),
            blurRadius: 20,
          ),
        ],
      ),
      child: Column(
        children: [
          const Icon(Icons.emoji_events, color: Colors.black, size: 48),
          const SizedBox(height: 10),
          const Text(
            'Run Completed!',
            style: TextStyle(
              color: Colors.black,
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${widget.record.distanceKm.toStringAsFixed(2)} km',
            style: const TextStyle(
              color: Colors.black87,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            widget.record.runType.label,
            style: const TextStyle(
              color: Colors.black87,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildStatisticsCard() {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          children: [
            buildStatRow(
              icon: Icons.flag_outlined,
              title: 'Session Type',
              value: widget.record.runType.shortLabel,
            ),
            if (widget.record.sessionPlan != null)
              buildStatRow(
                icon: Icons.task_alt,
                title: 'Plan Result',
                value: sessionPlanResult(),
              ),
            buildStatRow(
              icon: Icons.timer_outlined,
              title: 'Duration',
              value: formatDuration(widget.record.durationSeconds),
            ),
            buildStatRow(
              icon: Icons.social_distance,
              title: 'Distance',
              value: '${widget.record.distanceKm.toStringAsFixed(2)} km',
            ),
            buildStatRow(
              icon: Icons.local_fire_department_outlined,
              title: 'Calories',
              value: '${widget.record.calories.toStringAsFixed(0)} kcal',
            ),
            buildStatRow(
              icon: Icons.speed,
              title: 'Average Pace',
              value:
                  '${widget.record.avgPaceMinPerKm.toStringAsFixed(2)} min/km',
            ),
            buildStatRow(
              icon: Icons.directions_walk,
              title: 'Cadence',
              value: '${widget.record.avgCadence.toStringAsFixed(0)} spm',
            ),
            buildStatRow(
              icon: Icons.numbers,
              title: 'Steps',
              value: '${widget.record.totalSteps}',
            ),
            if (widget.record.totalSteps > 0)
              buildStatRow(
                icon: Icons.straighten,
                title: 'Average Step Length',
                value:
                    '${(widget.record.distanceKm * 1000 / widget.record.totalSteps).toStringAsFixed(2)} m',
              ),
            if (widget.record.bodyWeightKgUsed > 0)
              buildStatRow(
                icon: Icons.calculate_outlined,
                title: 'Energy Estimate',
                value:
                    '${widget.record.bodyWeightKgUsed.toStringAsFixed(0)} kg × distance',
              ),
            if (widget.record.perceivedEffort > 0)
              buildStatRow(
                icon: Icons.psychology_outlined,
                title: 'Perceived Effort',
                value: '${widget.record.perceivedEffort} / 10',
              ),
          ],
        ),
      ),
    );
  }

  Widget buildSplitsCard() {
    if (widget.record.splits.isEmpty) return const SizedBox.shrink();
    final fastest = widget.record.splits.reduce(
      (a, b) => a.paceMinPerKm <= b.paceMinPerKm ? a : b,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Kilometre Splits',
          style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: widget.record.splits.map((split) {
              final minutes = split.paceMinPerKm.floor();
              final seconds = ((split.paceMinPerKm - minutes) * 60)
                  .round()
                  .clamp(0, 59);
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: identical(split, fastest)
                      ? Colors.greenAccent
                      : Colors.white12,
                  foregroundColor: identical(split, fastest)
                      ? Colors.black
                      : Colors.white,
                  child: Text('${split.kilometre}'),
                ),
                title: Text(
                  '$minutes:${seconds.toString().padLeft(2, '0')} min/km',
                ),
                subtitle: Text(formatDuration(split.durationSeconds)),
                trailing: Text(
                  split.averageCadence > 0
                      ? '${split.averageCadence.toStringAsFixed(0)} spm'
                      : '-- spm',
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  String sessionPlanResult() {
    final plan = widget.record.sessionPlan;
    if (plan == null) return '--';
    if (plan.hasIntervals) {
      final plannedSeconds =
          plan.workSeconds * plan.repetitions +
          plan.recoverySeconds * (plan.repetitions - 1);
      return widget.record.durationSeconds >= plannedSeconds
          ? '${plan.repetitions} repetitions completed'
          : 'Partial interval session';
    }
    final List<String> results = [];
    if (plan.hasDurationTarget) {
      results.add(
        widget.record.durationSeconds >= plan.targetDurationMinutes * 60
            ? 'time achieved'
            : 'time partial',
      );
    }
    if (plan.hasDistanceTarget) {
      results.add(
        widget.record.distanceKm >= plan.targetDistanceKm
            ? 'distance achieved'
            : 'distance partial',
      );
    }
    if (plan.hasPaceTarget && widget.record.avgPaceMinPerKm > 0) {
      final difference =
          widget.record.avgPaceMinPerKm - plan.targetPaceMinPerKm!;
      results.add('${difference.abs().toStringAsFixed(1)} min/km from target');
    }
    return results.isEmpty ? 'Open session' : results.join(' • ');
  }

  Widget buildStatRow({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return ListTile(
      leading: Icon(icon, color: Colors.cyanAccent),
      title: Text(title),
      trailing: Text(
        value,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget buildRouteMap() {
    final List<LatLng> points = route;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Route Map',
          style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Container(
          height: 300,
          width: double.infinity,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: const Color(0xFF11182B),
          ),
          child: points.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.map_outlined, size: 45, color: Colors.white38),
                      SizedBox(height: 10),
                      Text(
                        'No route data available',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                )
              : FlutterMap(
                  options: MapOptions(
                    initialCenter: points.last,
                    initialZoom: 16,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.runmate.app',
                    ),
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: points,
                          strokeWidth: 5,
                          color: Colors.cyanAccent,
                        ),
                      ],
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: points.first,
                          width: 44,
                          height: 44,
                          child: const Icon(
                            Icons.play_circle_fill,
                            color: Colors.greenAccent,
                            size: 36,
                          ),
                        ),
                        Marker(
                          point: points.last,
                          width: 44,
                          height: 44,
                          child: const Icon(
                            Icons.location_on,
                            color: Colors.redAccent,
                            size: 38,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget buildAIAnalysisCard() {
    if (isLoading) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: 12),
              Text('Analysing your run...'),
            ],
          ),
        ),
      );
    }

    final RunAnalysisResult? result = analysis;

    if (result == null || !result.hasRunData) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(18),
          child: Text('Run analysis is not available for this session.'),
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF11182B),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.purpleAccent.withValues(alpha: 0.35)),
        boxShadow: [
          BoxShadow(
            color: Colors.purpleAccent.withValues(alpha: 0.10),
            blurRadius: 16,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.psychology_alt, color: Colors.cyanAccent),
              SizedBox(width: 10),
              Text(
                'RunMate Performance Analysis',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: Colors.cyanAccent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          buildAnalysisItem(
            icon: Icons.flag_circle_outlined,
            title: 'Session Purpose',
            value:
                '${widget.record.runType.purpose}. ${widget.record.runType.effortCue}',
          ),
          buildAnalysisItem(
            icon: Icons.show_chart,
            title: 'Pace Consistency',
            value: widget.record.paceConsistency.classificationLabel,
          ),
          buildAnalysisItem(
            icon: Icons.score_outlined,
            title: 'Consistency Score',
            value: widget.record.paceConsistency.validSampleCount < 3
                ? 'Requires at least 3 valid pace samples'
                : '${widget.record.paceConsistency.consistencyScore.toStringAsFixed(0)} / 100 '
                      '(${widget.record.paceConsistency.validSampleCount} samples)',
          ),
          buildAnalysisItem(
            icon: Icons.speed,
            title: 'Pace Analysis',
            value: result.paceStatus,
          ),
          buildAnalysisItem(
            icon: Icons.directions_walk,
            title: 'Cadence Analysis',
            value: result.cadenceStatus,
          ),
          buildAnalysisItem(
            icon: Icons.flag_outlined,
            title: 'Goal Status',
            value: result.goalStatus,
          ),
          buildAnalysisItem(
            icon: Icons.bedtime_outlined,
            title: 'Recovery',
            value: result.recoveryStatus,
          ),
          const SizedBox(height: 8),
          const Divider(),
          const SizedBox(height: 8),
          const Text(
            'Personalized Recommendations',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.purpleAccent,
            ),
          ),
          const SizedBox(height: 12),
          ...(widget.record.recommendations.isNotEmpty
                  ? widget.record.recommendations.take(4)
                  : result.recommendations.take(4))
              .map((recommendation) {
                if (recommendation is RunRecommendation) {
                  return buildStructuredRecommendation(recommendation);
                }

                return Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 3),
                        child: Icon(
                          Icons.check_circle_outline,
                          color: Colors.greenAccent,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          recommendation.toString(),
                          style: const TextStyle(height: 1.4),
                        ),
                      ),
                    ],
                  ),
                );
              }),
        ],
      ),
    );
  }

  Widget buildStructuredRecommendation(RunRecommendation recommendation) {
    final Color priorityColor = switch (recommendation.priority) {
      RecommendationPriority.high => Colors.redAccent,
      RecommendationPriority.medium => Colors.orangeAccent,
      RecommendationPriority.low => Colors.greenAccent,
    };

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: priorityColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: priorityColor.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  recommendation.title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              Text(
                recommendation.priority.name.toUpperCase(),
                style: TextStyle(
                  color: priorityColor,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(recommendation.explanation),
          const SizedBox(height: 6),
          Text(
            'Next action: ${recommendation.suggestedAction}',
            style: const TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget buildAnalysisItem({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Colors.white70),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildGoalProgressCard() {
    final RunAnalysisResult? result = analysis;

    if (result == null || !result.hasRunData) {
      return const SizedBox.shrink();
    }

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Weekly Goal Progress',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 18),

            buildProgressSection(
              title: 'Distance',
              completed: '${result.weeklyDistanceKm.toStringAsFixed(2)} km',
              target: '${goalPlan.weeklyDistanceGoal.toStringAsFixed(2)} km',
              remaining:
                  '${result.remainingDistanceKm.toStringAsFixed(2)} km remaining',
              progress: result.distanceProgress,
            ),

            const SizedBox(height: 20),

            buildProgressSection(
              title: 'Calories',
              completed: '${result.weeklyCalories.toStringAsFixed(0)} kcal',
              target: '${goalPlan.weeklyCaloriesGoal.toStringAsFixed(0)} kcal',
              remaining:
                  '${result.remainingCalories.toStringAsFixed(0)} kcal remaining',
              progress: result.caloriesProgress,
            ),
          ],
        ),
      ),
    );
  }

  Widget buildProgressSection({
    required String title,
    required String completed,
    required String target,
    required String remaining,
    required double progress,
  }) {
    final double safeValue = safeProgress(progress);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            Text(
              '${(safeValue * 100).toStringAsFixed(0)}%',
              style: const TextStyle(
                color: Colors.cyanAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: LinearProgressIndicator(
            value: safeValue,
            minHeight: 12,
            backgroundColor: Colors.white12,
          ),
        ),
        const SizedBox(height: 9),
        Text('$completed / $target'),
        const SizedBox(height: 4),
        Text(
          remaining,
          style: const TextStyle(color: Colors.white70, fontSize: 13),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Run Summary'), centerTitle: true),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          buildMainResultCard(),
          const SizedBox(height: 18),

          buildStatisticsCard(),
          const SizedBox(height: 22),

          buildSplitsCard(),
          if (widget.record.splits.isNotEmpty) const SizedBox(height: 22),

          buildRouteMap(),
          const SizedBox(height: 22),

          buildAIAnalysisCard(),
          const SizedBox(height: 18),

          buildGoalProgressCard(),
          const SizedBox(height: 18),

          buildUnlockedBadgeCard(),
          const SizedBox(height: 22),

          ElevatedButton.icon(
            onPressed: shareResult,
            icon: const Icon(Icons.share),
            label: const Text('Share Result'),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
          ),
          const SizedBox(height: 10),

          OutlinedButton.icon(
            onPressed: () {
              Navigator.popUntil(context, (route) => route.isFirst);
            },
            icon: const Icon(Icons.home_outlined),
            label: const Text('Back to Home'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
