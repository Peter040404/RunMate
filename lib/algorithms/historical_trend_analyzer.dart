import '../models/run_record.dart';

class PeriodRunSummary {
  final int runCount;
  final double distanceKm;
  final double calories;
  final double averagePace;
  final double averageCadence;

  const PeriodRunSummary({
    required this.runCount,
    required this.distanceKm,
    required this.calories,
    required this.averagePace,
    required this.averageCadence,
  });
}

class HistoricalComparison {
  final PeriodRunSummary current;
  final PeriodRunSummary previous;

  const HistoricalComparison({required this.current, required this.previous});

  double? get distanceChangePercent =>
      _change(current.distanceKm, previous.distanceKm);
  double? get runCountChangePercent =>
      _change(current.runCount.toDouble(), previous.runCount.toDouble());

  static double? _change(double current, double previous) {
    if (previous <= 0) return null;
    return (current - previous) / previous * 100;
  }
}

class HistoricalTrendAnalyzer {
  const HistoricalTrendAnalyzer();

  HistoricalComparison weekly(List<RunRecord> runs, DateTime now) {
    final day = DateTime(now.year, now.month, now.day);
    final currentStart = day.subtract(Duration(days: day.weekday - 1));
    return _compare(
      runs,
      currentStart,
      currentStart.add(const Duration(days: 7)),
      currentStart.subtract(const Duration(days: 7)),
    );
  }

  HistoricalComparison monthly(List<RunRecord> runs, DateTime now) {
    final currentStart = DateTime(now.year, now.month);
    final previousStart = DateTime(now.year, now.month - 1);
    return _compare(
      runs,
      currentStart,
      DateTime(now.year, now.month + 1),
      previousStart,
    );
  }

  HistoricalComparison _compare(
    List<RunRecord> runs,
    DateTime currentStart,
    DateTime currentEnd,
    DateTime previousStart,
  ) {
    return HistoricalComparison(
      current: summarize(
        runs.where(
          (run) =>
              !run.date.isBefore(currentStart) && run.date.isBefore(currentEnd),
        ),
      ),
      previous: summarize(
        runs.where(
          (run) =>
              !run.date.isBefore(previousStart) &&
              run.date.isBefore(currentStart),
        ),
      ),
    );
  }

  PeriodRunSummary summarize(Iterable<RunRecord> runs) {
    final values = runs.toList(growable: false);
    double average(Iterable<double> source) {
      final valid = source
          .where((value) => value.isFinite && value > 0)
          .toList();
      return valid.isEmpty
          ? 0
          : valid.reduce((left, right) => left + right) / valid.length;
    }

    return PeriodRunSummary(
      runCount: values.length,
      distanceKm: values.fold(0, (sum, run) => sum + run.distanceKm),
      calories: values.fold(0, (sum, run) => sum + run.calories),
      averagePace: average(values.map((run) => run.avgPaceMinPerKm)),
      averageCadence: average(values.map((run) => run.avgCadence)),
    );
  }
}
