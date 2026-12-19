enum PaceConsistencyClassification {
  insufficientData,
  consistent,
  moderateVariation,
  inconsistent,
}

class PaceConsistencyResult {
  final double averagePaceMinPerKm;
  final double standardDeviation;
  final double coefficientOfVariation;
  final double consistencyScore;
  final PaceConsistencyClassification classification;
  final int validSampleCount;

  const PaceConsistencyResult({
    required this.averagePaceMinPerKm,
    required this.standardDeviation,
    required this.coefficientOfVariation,
    required this.consistencyScore,
    required this.classification,
    required this.validSampleCount,
  });

  const PaceConsistencyResult.insufficient({this.validSampleCount = 0})
    : averagePaceMinPerKm = 0,
      standardDeviation = 0,
      coefficientOfVariation = 0,
      consistencyScore = 0,
      classification = PaceConsistencyClassification.insufficientData;

  String get classificationLabel {
    switch (classification) {
      case PaceConsistencyClassification.insufficientData:
        return 'Insufficient data';
      case PaceConsistencyClassification.consistent:
        return 'Consistent';
      case PaceConsistencyClassification.moderateVariation:
        return 'Moderate variation';
      case PaceConsistencyClassification.inconsistent:
        return 'Inconsistent';
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'averagePaceMinPerKm': averagePaceMinPerKm,
      'standardDeviation': standardDeviation,
      'coefficientOfVariation': coefficientOfVariation,
      'consistencyScore': consistencyScore,
      'classification': classification.name,
      'validSampleCount': validSampleCount,
    };
  }

  factory PaceConsistencyResult.fromMap(Map<String, dynamic> map) {
    return PaceConsistencyResult(
      averagePaceMinPerKm:
          (map['averagePaceMinPerKm'] as num?)?.toDouble() ?? 0,
      standardDeviation: (map['standardDeviation'] as num?)?.toDouble() ?? 0,
      coefficientOfVariation:
          (map['coefficientOfVariation'] as num?)?.toDouble() ?? 0,
      consistencyScore: (map['consistencyScore'] as num?)?.toDouble() ?? 0,
      classification: PaceConsistencyClassification.values.firstWhere(
        (value) => value.name == map['classification'],
        orElse: () => PaceConsistencyClassification.insufficientData,
      ),
      validSampleCount: (map['validSampleCount'] as num?)?.toInt() ?? 0,
    );
  }
}
