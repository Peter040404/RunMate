import '../models/run_record.dart';
import '../models/run_type.dart';

enum RecoveryStatus { ready, maintain, recover }

class TrainingLoadResult {
  final double acuteLoad;
  final double chronicLoad;
  final double? loadRatio;
  final RecoveryStatus status;
  final String recommendation;

  const TrainingLoadResult({
    required this.acuteLoad,
    required this.chronicLoad,
    required this.loadRatio,
    required this.status,
    required this.recommendation,
  });
}

class TrainingLoadAnalyzer {
  const TrainingLoadAnalyzer();

  TrainingLoadResult analyze(List<RunRecord> runs, DateTime now) {
    final DateTime day = DateTime(now.year, now.month, now.day);
    final double acute = _loadSince(
      runs,
      day.subtract(const Duration(days: 7)),
    );
    final double chronicTotal = _loadSince(
      runs,
      day.subtract(const Duration(days: 28)),
    );
    final double chronic = chronicTotal / 4;
    final double? ratio = chronic > 0 ? acute / chronic : null;

    if (acute == 0) {
      return TrainingLoadResult(
        acuteLoad: acute,
        chronicLoad: chronic,
        loadRatio: ratio,
        status: RecoveryStatus.ready,
        recommendation: 'No recent load detected. Start with an easy run.',
      );
    }
    if (ratio != null && ratio > 1.3) {
      return TrainingLoadResult(
        acuteLoad: acute,
        chronicLoad: chronic,
        loadRatio: ratio,
        status: RecoveryStatus.recover,
        recommendation:
            'Recent load is above your four-week baseline. Choose rest or an easy run.',
      );
    }
    return TrainingLoadResult(
      acuteLoad: acute,
      chronicLoad: chronic,
      loadRatio: ratio,
      status: RecoveryStatus.maintain,
      recommendation:
          'Load is near your recent baseline. Continue the planned session with normal recovery.',
    );
  }

  double _loadSince(List<RunRecord> runs, DateTime start) => runs
      .where((run) => !run.date.isBefore(start))
      .fold(0, (sum, run) => sum + run.distanceKm * _factor(run.runType));

  double _factor(RunType type) => switch (type) {
    RunType.easy => 1,
    RunType.longSlowDistance => 1.1,
    RunType.tempo => 1.3,
    RunType.interval => 1.5,
  };
}
