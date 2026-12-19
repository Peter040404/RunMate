class RunningEnergyEstimate {
  final double calories;
  final double bodyWeightKg;
  final double distanceKm;
  final double coefficientKcalPerKgKm;

  const RunningEnergyEstimate({
    required this.calories,
    required this.bodyWeightKg,
    required this.distanceKm,
    required this.coefficientKcalPerKgKm,
  });
}

class RunningEnergyEstimator {
  final double coefficientKcalPerKgKm;

  const RunningEnergyEstimator({this.coefficientKcalPerKgKm = 1.0});

  RunningEnergyEstimate estimate({
    required double bodyWeightKg,
    required double distanceKm,
  }) {
    final double safeWeight = bodyWeightKg.isFinite
        ? bodyWeightKg.clamp(25, 300).toDouble()
        : 60;
    final double safeDistance = distanceKm.isFinite && distanceKm > 0
        ? distanceKm
        : 0;
    return RunningEnergyEstimate(
      calories: safeWeight * safeDistance * coefficientKcalPerKgKm,
      bodyWeightKg: safeWeight,
      distanceKm: safeDistance,
      coefficientKcalPerKgKm: coefficientKcalPerKgKm,
    );
  }
}
