import '../models/personal_best.dart';
import '../models/run_record.dart';

class PersonalBestService {
  const PersonalBestService();

  List<PersonalBest> calculate(List<RunRecord> runs) {
    final valid = runs.where((run) => run.distanceKm > 0).toList();
    if (valid.isEmpty) return const [];
    final longest = valid.reduce(
      (a, b) => a.distanceKm >= b.distanceKm ? a : b,
    );
    final paced = valid
        .where(
          (run) => run.avgPaceMinPerKm > 0 && run.avgPaceMinPerKm < 30,
        )
        .toList();
    final fastest = paced.isEmpty
        ? null
        : paced.reduce(
            (a, b) => a.avgPaceMinPerKm <= b.avgPaceMinPerKm ? a : b,
          );
    final fiveK = paced.where((run) => run.distanceKm >= 5).toList();
    final fastest5K = fiveK.isEmpty
        ? null
        : fiveK.reduce(
            (a, b) => a.avgPaceMinPerKm <= b.avgPaceMinPerKm ? a : b,
          );
    final cadenceRuns = valid.where((run) => run.avgCadence > 0).toList();
    final bestCadence = cadenceRuns.isEmpty
        ? null
        : cadenceRuns.reduce(
            (a, b) => a.avgCadence >= b.avgCadence ? a : b,
          );
    final weekly = <DateTime, double>{};
    for (final run in valid) {
      final day = DateTime(run.date.year, run.date.month, run.date.day);
      final monday = day.subtract(Duration(days: day.weekday - 1));
      weekly[monday] = (weekly[monday] ?? 0) + run.distanceKm;
    }
    final bestWeek = weekly.entries.reduce((a, b) => a.value >= b.value ? a : b);
    return [
      PersonalBest(
        title: 'Longest Run',
        value: '${longest.distanceKm.toStringAsFixed(2)} km',
        achievedAt: longest.date,
        explanation: 'Longest valid single activity.',
      ),
      PersonalBest(
        title: 'Fastest Average Pace',
        value: fastest == null ? '--' : _pace(fastest.avgPaceMinPerKm),
        achievedAt: fastest?.date,
        explanation: 'Fastest valid average pace across all runs.',
      ),
      PersonalBest(
        title: 'Fastest 5K+ Pace',
        value: fastest5K == null ? '--' : _pace(fastest5K.avgPaceMinPerKm),
        achievedAt: fastest5K?.date,
        explanation: 'Fastest average pace in a run of at least 5 km.',
      ),
      PersonalBest(
        title: 'Best Average Cadence',
        value: bestCadence == null
            ? '--'
            : '${bestCadence.avgCadence.toStringAsFixed(0)} spm',
        achievedAt: bestCadence?.date,
        explanation: 'Highest valid session-average cadence.',
      ),
      PersonalBest(
        title: 'Highest Weekly Distance',
        value: '${bestWeek.value.toStringAsFixed(2)} km',
        achievedAt: bestWeek.key,
        explanation: 'Largest Monday-to-Sunday total.',
      ),
    ];
  }

  String _pace(double value) {
    final minutes = value.floor();
    final seconds = ((value - minutes) * 60).round().clamp(0, 59);
    return '$minutes:${seconds.toString().padLeft(2, '0')} min/km';
  }
}
