import 'dart:math';

import '../models/pace_consistency_result.dart';

class PaceConsistencyThresholds {
  final double consistentMaximumCv;
  final double moderateMaximumCv;
  final double maximumValidPaceMinPerKm;
  final int minimumSamples;

  const PaceConsistencyThresholds({
    this.consistentMaximumCv = 0.05,
    this.moderateMaximumCv = 0.10,
    this.maximumValidPaceMinPerKm = 30,
    this.minimumSamples = 3,
  }) : assert(consistentMaximumCv >= 0),
       assert(moderateMaximumCv >= consistentMaximumCv),
       assert(maximumValidPaceMinPerKm > 0),
       assert(minimumSamples >= 2);
}

class PaceConsistencyAnalyzer {
  final PaceConsistencyThresholds thresholds;

  const PaceConsistencyAnalyzer({
    this.thresholds = const PaceConsistencyThresholds(),
  });

  PaceConsistencyResult analyze(Iterable<double> paceSamples) {
    final List<double> validSamples = paceSamples
        .where(
          (pace) =>
              pace.isFinite &&
              pace > 0 &&
              pace <= thresholds.maximumValidPaceMinPerKm,
        )
        .toList(growable: false);

    if (validSamples.length < thresholds.minimumSamples) {
      return PaceConsistencyResult.insufficient(
        validSampleCount: validSamples.length,
      );
    }

    final double mean =
        validSamples.reduce((left, right) => left + right) /
        validSamples.length;
    final double squaredDifferenceTotal = validSamples.fold<double>(
      0,
      (total, pace) => total + pow(pace - mean, 2).toDouble(),
    );
    final double standardDeviation = sqrt(
      squaredDifferenceTotal / validSamples.length,
    );
    final double coefficientOfVariation = standardDeviation / mean;

    final PaceConsistencyClassification classification;
    if (coefficientOfVariation <= thresholds.consistentMaximumCv) {
      classification = PaceConsistencyClassification.consistent;
    } else if (coefficientOfVariation <= thresholds.moderateMaximumCv) {
      classification = PaceConsistencyClassification.moderateVariation;
    } else {
      classification = PaceConsistencyClassification.inconsistent;
    }

    final double score =
        (100 * (1 - coefficientOfVariation / thresholds.moderateMaximumCv))
            .clamp(0, 100)
            .toDouble();

    return PaceConsistencyResult(
      averagePaceMinPerKm: mean,
      standardDeviation: standardDeviation,
      coefficientOfVariation: coefficientOfVariation,
      consistencyScore: score,
      classification: classification,
      validSampleCount: validSamples.length,
    );
  }
}
