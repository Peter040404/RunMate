import 'package:flutter_test/flutter_test.dart';
import 'package:myapp/algorithms/run_history_period_filter.dart';
import 'package:myapp/models/run_record.dart';

RunRecord run(String id, DateTime date) => RunRecord(
  id: id,
  date: date,
  durationSeconds: 60,
  distanceKm: 1,
  calories: 50,
  avgPaceMinPerKm: 6,
  avgCadence: 160,
  routePoints: const [],
);

void main() {
  const filter = RunHistoryPeriodFilter();
  final runs = [
    run('monday', DateTime(2026, 8, 17)),
    run('sunday', DateTime(2026, 8, 23, 23, 59)),
    run('nextMonday', DateTime(2026, 8, 24)),
    run('july', DateTime(2026, 7, 31)),
    run('lastYear', DateTime(2025, 12, 31)),
  ];

  test('week uses Monday inclusive and next Monday exclusive', () {
    final result = filter.apply(
      runs,
      anchor: DateTime(2026, 8, 21),
      period: RunHistoryPeriod.week,
    );
    expect(result.map((item) => item.id), ['monday', 'sunday']);
  });

  test('month and year use calendar boundaries', () {
    expect(
      filter
          .apply(
            runs,
            anchor: DateTime(2026, 8, 21),
            period: RunHistoryPeriod.month,
          )
          .length,
      3,
    );
    expect(
      filter
          .apply(
            runs,
            anchor: DateTime(2026, 8, 21),
            period: RunHistoryPeriod.year,
          )
          .length,
      4,
    );
  });

  test('moves between calendar periods', () {
    expect(
      filter.move(DateTime(2026, 1, 15), RunHistoryPeriod.month, -1),
      DateTime(2025, 12),
    );
    expect(
      filter.move(DateTime(2026, 1, 15), RunHistoryPeriod.year, 1),
      DateTime(2027),
    );
  });
}
