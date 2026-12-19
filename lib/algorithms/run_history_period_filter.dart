import '../models/run_record.dart';

enum RunHistoryPeriod { week, month, year, all }

extension RunHistoryPeriodDetails on RunHistoryPeriod {
  String get label => switch (this) {
    RunHistoryPeriod.week => 'Week',
    RunHistoryPeriod.month => 'Month',
    RunHistoryPeriod.year => 'Year',
    RunHistoryPeriod.all => 'All',
  };
}

class RunHistoryPeriodFilter {
  const RunHistoryPeriodFilter();

  DateTime startOf(DateTime anchor, RunHistoryPeriod period) {
    final DateTime day = DateTime(anchor.year, anchor.month, anchor.day);
    return switch (period) {
      RunHistoryPeriod.week => day.subtract(
        Duration(days: day.weekday - DateTime.monday),
      ),
      RunHistoryPeriod.month => DateTime(anchor.year, anchor.month),
      RunHistoryPeriod.year => DateTime(anchor.year),
      RunHistoryPeriod.all => DateTime.fromMillisecondsSinceEpoch(0),
    };
  }

  DateTime endExclusive(DateTime anchor, RunHistoryPeriod period) {
    final DateTime start = startOf(anchor, period);
    return switch (period) {
      RunHistoryPeriod.week => start.add(const Duration(days: 7)),
      RunHistoryPeriod.month => DateTime(start.year, start.month + 1),
      RunHistoryPeriod.year => DateTime(start.year + 1),
      RunHistoryPeriod.all => DateTime(9999),
    };
  }

  List<RunRecord> apply(
    Iterable<RunRecord> runs, {
    required DateTime anchor,
    required RunHistoryPeriod period,
  }) {
    if (period == RunHistoryPeriod.all) return runs.toList(growable: false);
    final DateTime start = startOf(anchor, period);
    final DateTime end = endExclusive(anchor, period);
    return runs
        .where((run) => !run.date.isBefore(start) && run.date.isBefore(end))
        .toList(growable: false);
  }

  DateTime move(DateTime anchor, RunHistoryPeriod period, int amount) {
    return switch (period) {
      RunHistoryPeriod.week => anchor.add(Duration(days: amount * 7)),
      RunHistoryPeriod.month => DateTime(anchor.year, anchor.month + amount, 1),
      RunHistoryPeriod.year => DateTime(anchor.year + amount),
      RunHistoryPeriod.all => anchor,
    };
  }
}
