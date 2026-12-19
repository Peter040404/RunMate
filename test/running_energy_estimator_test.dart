import 'package:flutter_test/flutter_test.dart';
import 'package:myapp/algorithms/running_energy_estimator.dart';

void main() {
  const RunningEnergyEstimator estimator = RunningEnergyEstimator();

  test('uses body mass and distance transparently', () {
    final result = estimator.estimate(bodyWeightKg: 70, distanceKm: 5);
    expect(result.calories, 350);
    expect(result.coefficientKcalPerKgKm, 1);
  });

  test('a higher body mass changes estimate for the same distance', () {
    final lighter = estimator.estimate(bodyWeightKg: 50, distanceKm: 5);
    final heavier = estimator.estimate(bodyWeightKg: 80, distanceKm: 5);
    expect(lighter.calories, 250);
    expect(heavier.calories, 400);
  });

  test('invalid values cannot create negative or infinite calories', () {
    expect(
      estimator.estimate(bodyWeightKg: double.nan, distanceKm: -1).calories,
      0,
    );
  });
}
