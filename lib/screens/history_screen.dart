import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/run_record.dart';
import '../models/goal_plan.dart';
import '../algorithms/run_history_period_filter.dart';
import '../services/storage_service.dart';
import 'run_detail_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final StorageService storage = StorageService();

  List<RunRecord> allRuns = [];
  GoalPlan goalPlan = GoalPlan.initial();
  bool isLoading = true;
  RunHistoryPeriod selectedPeriod = RunHistoryPeriod.week;
  DateTime periodAnchor = DateTime.now();
  static const RunHistoryPeriodFilter periodFilter = RunHistoryPeriodFilter();

  List<RunRecord> get visibleRuns =>
      periodFilter.apply(allRuns, anchor: periodAnchor, period: selectedPeriod);

  String get periodLabel {
    if (selectedPeriod == RunHistoryPeriod.all) return 'All recorded runs';
    final DateTime start = periodFilter.startOf(periodAnchor, selectedPeriod);
    final DateTime end = periodFilter
        .endExclusive(periodAnchor, selectedPeriod)
        .subtract(const Duration(days: 1));
    return switch (selectedPeriod) {
      RunHistoryPeriod.week =>
        '${DateFormat('dd MMM').format(start)} – ${DateFormat('dd MMM yyyy').format(end)}',
      RunHistoryPeriod.month => DateFormat('MMMM yyyy').format(start),
      RunHistoryPeriod.year => DateFormat('yyyy').format(start),
      RunHistoryPeriod.all => 'All recorded runs',
    };
  }

  @override
  void initState() {
    super.initState();
    loadHistoryData();
  }

  Future<void> loadHistoryData() async {
    final List<RunRecord> loadedRuns = await storage.loadRuns();
    final GoalPlan loadedGoal = await storage.loadGoalPlan();

    loadedRuns.sort((a, b) => b.date.compareTo(a.date));

    setState(() {
      allRuns = loadedRuns;
      goalPlan = loadedGoal;
      isLoading = false;
    });
  }

  String formatDuration(int totalSeconds) {
    final int minutes = totalSeconds ~/ 60;
    final int seconds = totalSeconds % 60;

    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  DateTime normalizeDate(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  DateTime getStartOfWeek(DateTime date) {
    final DateTime normalized = normalizeDate(date);
    return normalized.subtract(Duration(days: normalized.weekday - 1));
  }

  Map<DateTime, List<RunRecord>> groupRunsByDay(List<RunRecord> runs) {
    final Map<DateTime, List<RunRecord>> grouped = {};

    for (final run in runs) {
      final DateTime day = normalizeDate(run.date);

      if (!grouped.containsKey(day)) {
        grouped[day] = [];
      }

      grouped[day]!.add(run);
    }

    return grouped;
  }

  double getDayTotalDistance(List<RunRecord> runs) {
    return runs.fold<double>(0.0, (sum, run) => sum + run.distanceKm);
  }

  double getDayTotalCalories(List<RunRecord> runs) {
    return runs.fold<double>(0.0, (sum, run) => sum + run.calories);
  }

  int getDayTotalRuns(List<RunRecord> runs) {
    return runs.length;
  }

  double getCompletedDistanceBeforeOrOn(DateTime day) {
    final DateTime startOfWeek = getStartOfWeek(day);

    final List<RunRecord> weekRuns = allRuns.where((run) {
      final DateTime runDay = normalizeDate(run.date);
      return !runDay.isBefore(startOfWeek) && !runDay.isAfter(day);
    }).toList();

    return weekRuns.fold<double>(0.0, (sum, run) => sum + run.distanceKm);
  }

  double getCompletedCaloriesBeforeOrOn(DateTime day) {
    final DateTime startOfWeek = getStartOfWeek(day);

    final List<RunRecord> weekRuns = allRuns.where((run) {
      final DateTime runDay = normalizeDate(run.date);
      return !runDay.isBefore(startOfWeek) && !runDay.isAfter(day);
    }).toList();

    return weekRuns.fold<double>(0.0, (sum, run) => sum + run.calories);
  }

  double getRemainingWeeklyGoal(DateTime day) {
    final double completed = getCompletedDistanceBeforeOrOn(day);
    final double remaining = goalPlan.weeklyDistanceGoal - completed;
    return remaining > 0 ? remaining : 0.0;
  }

  double getRemainingWeeklyCaloriesGoal(DateTime day) {
    final double completed = getCompletedCaloriesBeforeOrOn(day);
    final double remaining = goalPlan.weeklyCaloriesGoal - completed;
    return remaining > 0 ? remaining : 0.0;
  }

  void showDayDetail(BuildContext context, DateTime day, List<RunRecord> runs) {
    final double totalDistance = getDayTotalDistance(runs);
    final double totalCalories = getDayTotalCalories(runs);
    final double remainingGoal = getRemainingWeeklyGoal(day);
    final double remainingCaloriesGoal = getRemainingWeeklyCaloriesGoal(day);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF111827),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.75,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DateFormat('EEEE, dd MMMM yyyy').format(day),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 14),
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.social_distance),
                          title: const Text('Total Distance'),
                          trailing: Text(
                            '${totalDistance.toStringAsFixed(2)} km',
                          ),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.local_fire_department),
                          title: const Text('Total Calories'),
                          trailing: Text(
                            '${totalCalories.toStringAsFixed(0)} kcal',
                          ),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.flag),
                          title: const Text('Distance Goal Remaining'),
                          trailing: Text(
                            '${remainingGoal.toStringAsFixed(2)} km',
                          ),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.whatshot),
                          title: const Text('Calories Goal Remaining'),
                          trailing: Text(
                            '${remainingCaloriesGoal.toStringAsFixed(0)} kcal',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Runs on this day',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView.builder(
                    itemCount: runs.length,
                    itemBuilder: (context, index) {
                      final RunRecord run = runs[index];

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: ListTile(
                          leading: const Icon(Icons.directions_run),
                          title: Text(
                            '${run.distanceKm.toStringAsFixed(2)} km • ${run.avgPaceMinPerKm.toStringAsFixed(2)} min/km',
                          ),
                          subtitle: Text(
                            'Time: ${formatDuration(run.durationSeconds)} • Calories: ${run.calories.toStringAsFixed(0)} kcal',
                          ),
                          trailing: const Icon(Icons.map),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => RunDetailScreen(run: run),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget buildOverallSummary(List<RunRecord> runs) {
    final double overallDistance = runs.fold<double>(
      0.0,
      (sum, run) => sum + run.distanceKm,
    );
    final double overallCalories = runs.fold<double>(
      0.0,
      (sum, run) => sum + run.calories,
    );
    final List<double> validPaces = runs
        .map((run) => run.avgPaceMinPerKm)
        .where((pace) => pace > 0 && pace < 30)
        .toList(growable: false);
    final double averagePace = validPaces.isEmpty
        ? 0
        : validPaces.reduce((left, right) => left + right) / validPaces.length;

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
          Text(
            periodLabel,
            style: const TextStyle(color: Colors.black87, fontSize: 16),
          ),
          const SizedBox(height: 10),
          Text(
            '${runs.length} runs recorded',
            style: const TextStyle(
              color: Colors.black,
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              buildSummaryStat(
                title: 'Distance',
                value: '${overallDistance.toStringAsFixed(2)} km',
              ),
              buildSummaryStat(
                title: 'Calories',
                value: '${overallCalories.toStringAsFixed(0)} kcal',
              ),
              buildSummaryStat(
                title: 'Avg Pace',
                value: averagePace > 0
                    ? '${averagePace.toStringAsFixed(1)} min/km'
                    : '--',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget buildPeriodControls() {
    return Column(
      children: [
        SegmentedButton<RunHistoryPeriod>(
          segments: RunHistoryPeriod.values
              .map(
                (period) =>
                    ButtonSegment(value: period, label: Text(period.label)),
              )
              .toList(growable: false),
          selected: {selectedPeriod},
          onSelectionChanged: (selection) {
            setState(() {
              selectedPeriod = selection.first;
              periodAnchor = DateTime.now();
            });
          },
        ),
        if (selectedPeriod != RunHistoryPeriod.all) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              IconButton(
                tooltip: 'Previous ${selectedPeriod.label.toLowerCase()}',
                onPressed: () => setState(
                  () => periodAnchor = periodFilter.move(
                    periodAnchor,
                    selectedPeriod,
                    -1,
                  ),
                ),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  periodLabel,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              IconButton(
                tooltip: 'Next ${selectedPeriod.label.toLowerCase()}',
                onPressed: () => setState(
                  () => periodAnchor = periodFilter.move(
                    periodAnchor,
                    selectedPeriod,
                    1,
                  ),
                ),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget buildSummaryStat({required String title, required String value}) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 15,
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

  @override
  Widget build(BuildContext context) {
    final List<RunRecord> filteredRuns = visibleRuns;
    final Map<DateTime, List<RunRecord>> groupedRuns = groupRunsByDay(
      filteredRuns,
    );
    final List<DateTime> days = groupedRuns.keys.toList()
      ..sort((a, b) => b.compareTo(a));

    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Run History'), centerTitle: true),
      body: RefreshIndicator(
        onRefresh: loadHistoryData,
        child: allRuns.isEmpty
            ? ListView(
                padding: const EdgeInsets.all(20),
                children: const [
                  SizedBox(height: 120),
                  Icon(Icons.history, size: 70, color: Colors.white54),
                  SizedBox(height: 16),
                  Center(
                    child: Text(
                      'No run history yet',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  SizedBox(height: 8),
                  Center(
                    child: Text(
                      'Complete a run and your history will appear here.',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ),
                ],
              )
            : ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  buildPeriodControls(),
                  const SizedBox(height: 16),
                  buildOverallSummary(filteredRuns),
                  const SizedBox(height: 18),
                  Text(
                    filteredRuns.isEmpty
                        ? 'No runs in this ${selectedPeriod.label.toLowerCase()}'
                        : 'Daily Records',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...days.map((day) {
                    final List<RunRecord> runs = groupedRuns[day]!;
                    final double dayDistance = getDayTotalDistance(runs);
                    final double dayCalories = getDayTotalCalories(runs);
                    final int dayRuns = getDayTotalRuns(runs);
                    final double remainingGoal = getRemainingWeeklyGoal(day);
                    final double remainingCaloriesGoal =
                        getRemainingWeeklyCaloriesGoal(day);

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Card(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () => showDayDetail(context, day, runs),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  DateFormat('EEEE, dd MMM yyyy').format(day),
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    const Icon(Icons.directions_run, size: 18),
                                    const SizedBox(width: 6),
                                    Text('$dayRuns run(s)'),
                                    const SizedBox(width: 16),
                                    const Icon(Icons.social_distance, size: 18),
                                    const SizedBox(width: 6),
                                    Text(
                                      '${dayDistance.toStringAsFixed(2)} km',
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.local_fire_department,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '${dayCalories.toStringAsFixed(0)} kcal',
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.blueAccent.withAlpha(25),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        remainingGoal > 0
                                            ? 'Distance remaining: ${remainingGoal.toStringAsFixed(2)} km'
                                            : 'Distance goal achieved',
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        remainingCaloriesGoal > 0
                                            ? 'Calories remaining: ${remainingCaloriesGoal.toStringAsFixed(0)} kcal'
                                            : 'Calories goal achieved',
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 10),
                                const Align(
                                  alignment: Alignment.centerRight,
                                  child: Text(
                                    'Tap to view details',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
      ),
    );
  }
}
