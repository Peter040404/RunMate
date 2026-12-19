import 'package:flutter_test/flutter_test.dart';
import 'package:myapp/algorithms/historical_trend_analyzer.dart';
import 'package:myapp/models/run_record.dart';

RunRecord run(DateTime date, double km) => RunRecord(
  id: date.toString(),
  date: date,
  durationSeconds: 600,
  distanceKm: km,
  calories: km * 60,
  avgPaceMinPerKm: 6,
  avgCadence: 160,
  routePoints: const [],
);

void main() {
  const analyzer = HistoricalTrendAnalyzer();
  test('compares current week with previous week', () {
    final result = analyzer.weekly([
      run(DateTime(2026, 8, 18), 10),
      run(DateTime(2026, 8, 11), 5),
    ], DateTime(2026, 8, 21));
    expect(result.current.distanceKm, 10);
    expect(result.previous.distanceKm, 5);
    expect(result.distanceChangePercent, 100);
  });

  test('returns unavailable percentage without previous data', () {
    final result = analyzer.monthly([
      run(DateTime(2026, 8, 18), 5),
    ], DateTime(2026, 8, 21));
    expect(result.distanceChangePercent, isNull);
  });
}
