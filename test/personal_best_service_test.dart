import 'package:flutter_test/flutter_test.dart';
import 'package:myapp/models/run_record.dart';
import 'package:myapp/services/personal_best_service.dart';

RunRecord run(String id, DateTime date, double distance, double pace) =>
    RunRecord(
      id: id,
      date: date,
      durationSeconds: (distance * pace * 60).round(),
      distanceKm: distance,
      calories: 100,
      avgPaceMinPerKm: pace,
      avgCadence: 160,
      routePoints: const [],
    );

void main() {
  test('calculates longest and fastest personal bests', () {
    final values = const PersonalBestService().calculate([
      run('a', DateTime(2026, 8, 18), 3, 6.5),
      run('b', DateTime(2026, 8, 20), 6, 5.8),
    ]);
    expect(values.first.value, '6.00 km');
    expect(values[1].value, '5:48 min/km');
    expect(values[2].value, '5:48 min/km');
  });

  test('returns no bests without valid runs', () {
    expect(const PersonalBestService().calculate(const []), isEmpty);
  });
}
