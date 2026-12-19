import 'package:flutter_test/flutter_test.dart';
import 'package:myapp/algorithms/training_load_analyzer.dart';
import 'package:myapp/models/pace_consistency_result.dart';
import 'package:myapp/models/run_record.dart';

RunRecord run(DateTime date, double distance) => RunRecord(
  id: date.toIso8601String(),
  date: date,
  durationSeconds: 1800,
  distanceKm: distance,
  calories: 200,
  avgPaceMinPerKm: 6,
  avgCadence: 165,
  routePoints: const [],
  paceConsistency: const PaceConsistencyResult.insufficient(),
);

void main() {
  test('flags a sharp recent load increase for recovery', () {
    const analyzer = TrainingLoadAnalyzer();
    final result = analyzer.analyze([
      run(DateTime(2026, 8, 22), 20),
      run(DateTime(2026, 8, 2), 4),
    ], DateTime(2026, 8, 24));
    expect(result.status, RecoveryStatus.recover);
  });
}
