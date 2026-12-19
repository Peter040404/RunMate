import 'package:flutter_test/flutter_test.dart';
import 'package:myapp/models/recovery_check_in.dart';

void main() {
  test('well-rested check-in produces a ready score', () {
    final result = RecoveryCheckIn(
      date: DateTime(2026, 8, 23),
      sleepHours: 8,
      fatigue: 1,
      soreness: 1,
      mood: 5,
    );
    expect(result.readinessScore, greaterThanOrEqualTo(75));
    expect(result.status, 'Ready');
  });

  test('fatigue and soreness lower readiness', () {
    final result = RecoveryCheckIn(
      date: DateTime(2026, 8, 23),
      sleepHours: 4,
      fatigue: 5,
      soreness: 5,
      mood: 1,
    );
    expect(result.readinessScore, lessThan(50));
    expect(result.status, 'Recover');
  });

  test('check-in round trips through map', () {
    final input = RecoveryCheckIn(
      date: DateTime(2026, 8, 23, 7),
      sleepHours: 7.5,
      fatigue: 2,
      soreness: 3,
      mood: 4,
    );
    final output = RecoveryCheckIn.fromMap(input.toMap());
    expect(output.sleepHours, 7.5);
    expect(output.fatigue, 2);
    expect(output.soreness, 3);
    expect(output.mood, 4);
  });
}
