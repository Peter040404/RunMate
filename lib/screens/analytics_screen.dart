import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../models/pace_consistency_result.dart';
import '../models/run_record.dart';
import '../services/storage_service.dart';
import '../algorithms/historical_trend_analyzer.dart';
import '../services/run_csv_exporter.dart';

enum AnalyticsMetric { distance, pace, cadence, consistency }

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  final StorageService storage = StorageService();
  List<RunRecord> runs = [];
  bool isLoading = true;
  AnalyticsMetric selectedMetric = AnalyticsMetric.distance;
  static const HistoricalTrendAnalyzer trendAnalyzer =
      HistoricalTrendAnalyzer();
  static const RunCsvExporter csvExporter = RunCsvExporter();

  Future<void> exportCsv(bool template) async {
    final String content = template
        ? csvExporter.evaluationTemplate()
        : csvExporter.exportRuns(runs);
    await Share.share(
      content,
      subject: template
          ? 'RunMate Measurement Evaluation Template.csv'
          : 'RunMate Running Data.csv',
    );
  }

  @override
  void initState() {
    super.initState();
    loadAnalytics();
  }

  Future<void> loadAnalytics() async {
    final List<RunRecord> loadedRuns = await storage.loadRuns();
    loadedRuns.sort((left, right) => left.date.compareTo(right.date));
    if (!mounted) return;
    setState(() {
      runs = loadedRuns;
      isLoading = false;
    });
  }

  double get totalDistance =>
      runs.fold<double>(0, (sum, run) => sum + run.distanceKm);
  double get totalCalories =>
      runs.fold<double>(0, (sum, run) => sum + run.calories);
  double get averagePace => _average(
    runs
        .map((run) => run.avgPaceMinPerKm)
        .where((value) => value > 0 && value < 30),
  );
  double get averageCadence =>
      _average(runs.map((run) => run.avgCadence).where((value) => value > 0));
  double get averageConsistency => _average(
    runs
        .where(
          (run) =>
              run.paceConsistency.classification !=
              PaceConsistencyClassification.insufficientData,
        )
        .map((run) => run.paceConsistency.consistencyScore),
  );

  double _average(Iterable<double> values) {
    final List<double> valid = values
        .where((value) => value.isFinite && value >= 0)
        .toList();
    if (valid.isEmpty) return 0;
    return valid.reduce((left, right) => left + right) / valid.length;
  }

  List<RunRecord> get chartRuns => runs
      .where((run) {
        switch (selectedMetric) {
          case AnalyticsMetric.distance:
            return run.distanceKm.isFinite && run.distanceKm > 0;
          case AnalyticsMetric.pace:
            return run.avgPaceMinPerKm.isFinite &&
                run.avgPaceMinPerKm > 0 &&
                run.avgPaceMinPerKm < 30;
          case AnalyticsMetric.cadence:
            return run.avgCadence.isFinite && run.avgCadence > 0;
          case AnalyticsMetric.consistency:
            return run.paceConsistency.classification !=
                PaceConsistencyClassification.insufficientData;
        }
      })
      .toList(growable: false);

  double metricValue(RunRecord run) {
    switch (selectedMetric) {
      case AnalyticsMetric.distance:
        return run.distanceKm;
      case AnalyticsMetric.pace:
        return run.avgPaceMinPerKm;
      case AnalyticsMetric.cadence:
        return run.avgCadence;
      case AnalyticsMetric.consistency:
        return run.paceConsistency.consistencyScore;
    }
  }

  String get metricLabel => switch (selectedMetric) {
    AnalyticsMetric.distance => 'Distance',
    AnalyticsMetric.pace => 'Average Pace',
    AnalyticsMetric.cadence => 'Average Cadence',
    AnalyticsMetric.consistency => 'Consistency Score',
  };

  String get metricUnit => switch (selectedMetric) {
    AnalyticsMetric.distance => 'km',
    AnalyticsMetric.pace => 'min/km',
    AnalyticsMetric.cadence => 'spm',
    AnalyticsMetric.consistency => 'score',
  };

  String formatMetricValue(double value) {
    return switch (selectedMetric) {
      AnalyticsMetric.distance ||
      AnalyticsMetric.pace => value.toStringAsFixed(1),
      AnalyticsMetric.cadence ||
      AnalyticsMetric.consistency => value.toStringAsFixed(0),
    };
  }

  List<FlSpot> get chartSpots => List.generate(
    chartRuns.length,
    (index) => FlSpot(
      index.toDouble(),
      metricValue(chartRuns[index]).clamp(0.0, double.infinity).toDouble(),
    ),
  );

  double get maxY {
    if (chartRuns.isEmpty) return 10;
    if (selectedMetric == AnalyticsMetric.consistency) return 100;
    final double maximum = chartRuns
        .map(metricValue)
        .reduce((left, right) => left > right ? left : right);
    return maximum <= 0 ? 10 : maximum * 1.2;
  }

  Widget buildSummaryCard({
    required String title,
    required String value,
    required IconData icon,
  }) {
    return Expanded(
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Icon(icon, color: Colors.cyanAccent),
              const SizedBox(height: 8),
              Text(
                value,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildMetricSelector() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: AnalyticsMetric.values
          .map((metric) {
            final String label = switch (metric) {
              AnalyticsMetric.distance => 'Distance',
              AnalyticsMetric.pace => 'Pace',
              AnalyticsMetric.cadence => 'Cadence',
              AnalyticsMetric.consistency => 'Consistency',
            };
            return ChoiceChip(
              label: Text(label),
              selected: selectedMetric == metric,
              onSelected: (_) => setState(() => selectedMetric = metric),
            );
          })
          .toList(growable: false),
    );
  }

  Widget buildChart() {
    if (chartRuns.isEmpty) {
      return SizedBox(
        height: 280,
        child: Center(child: Text('No valid $metricLabel data yet')),
      );
    }

    return SizedBox(
      height: 320,
      child: LineChart(
        LineChartData(
          minY: 0,
          maxY: maxY,
          gridData: const FlGridData(show: true),
          borderData: FlBorderData(show: true),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              axisNameWidget: const Padding(
                padding: EdgeInsets.only(top: 10),
                child: Text('Run Date'),
              ),
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 36,
                interval: 1,
                getTitlesWidget: (value, meta) {
                  final int index = value.toInt();
                  if (index < 0 || index >= chartRuns.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      DateFormat('dd/MM').format(chartRuns[index].date),
                      style: const TextStyle(fontSize: 10),
                    ),
                  );
                },
              ),
            ),
            leftTitles: AxisTitles(
              axisNameWidget: Text(metricUnit),
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 48,
                getTitlesWidget: (value, meta) => value < 0
                    ? const SizedBox.shrink()
                    : Text(
                        formatMetricValue(value),
                        style: const TextStyle(fontSize: 10),
                      ),
              ),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: chartSpots,
              // Bezier smoothing can visually overshoot below zero even when
              // every stored distance is valid. Straight segments preserve the
              // real measured values and cannot create a negative curve.
              isCurved: false,
              barWidth: 4,
              dotData: const FlDotData(show: true),
              belowBarData: BarAreaData(
                show: true,
                color: Colors.cyanAccent.withValues(alpha: 0.15),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildComparisonCard(String title, HistoricalComparison comparison) {
    final double? change = comparison.distanceChangePercent;
    final Color changeColor = change == null || change == 0
        ? Colors.white70
        : change > 0
        ? Colors.greenAccent
        : Colors.orangeAccent;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Text(
              '${comparison.current.distanceKm.toStringAsFixed(1)} km • '
              '${comparison.current.runCount} runs',
              style: const TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 6),
            Text(
              change == null
                  ? 'No previous-period baseline yet'
                  : '${change >= 0 ? '+' : ''}${change.toStringAsFixed(0)}% distance vs previous period',
              style: TextStyle(color: changeColor),
            ),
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
        title: const Text('Analytics'),
        centerTitle: true,
        actions: [
          PopupMenuButton<bool>(
            tooltip: 'Export data',
            onSelected: exportCsv,
            itemBuilder: (_) => const [
              PopupMenuItem(value: false, child: Text('Export running CSV')),
              PopupMenuItem(
                value: true,
                child: Text('Export evaluation template'),
              ),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: loadAnalytics,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Performance Analytics',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                buildSummaryCard(
                  title: 'Total Runs',
                  value: '${runs.length}',
                  icon: Icons.directions_run,
                ),
                const SizedBox(width: 10),
                buildSummaryCard(
                  title: 'Total Distance',
                  value: '${totalDistance.toStringAsFixed(2)} km',
                  icon: Icons.social_distance,
                ),
                const SizedBox(width: 10),
                buildSummaryCard(
                  title: 'Calories',
                  value: totalCalories.toStringAsFixed(0),
                  icon: Icons.local_fire_department,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                buildSummaryCard(
                  title: 'Average Pace',
                  value: averagePace > 0
                      ? '${averagePace.toStringAsFixed(2)} min/km'
                      : '--',
                  icon: Icons.speed,
                ),
                const SizedBox(width: 10),
                buildSummaryCard(
                  title: 'Average Cadence',
                  value: averageCadence > 0
                      ? '${averageCadence.toStringAsFixed(0)} spm'
                      : '--',
                  icon: Icons.directions_walk,
                ),
                const SizedBox(width: 10),
                buildSummaryCard(
                  title: 'Consistency',
                  value: averageConsistency > 0
                      ? '${averageConsistency.toStringAsFixed(0)} / 100'
                      : '--',
                  icon: Icons.score_outlined,
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: buildComparisonCard(
                    'This Week',
                    trendAnalyzer.weekly(runs, DateTime.now()),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: buildComparisonCard(
                    'This Month',
                    trendAnalyzer.monthly(runs, DateTime.now()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            buildMetricSelector(),
            const SizedBox(height: 18),
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$metricLabel Trend',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 14),
                    buildChart(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
