import 'package:flutter_test/flutter_test.dart';
import 'package:myapp/algorithms/pace_consistency_analyzer.dart';
import 'package:myapp/models/pace_consistency_result.dart';

void main() {
  const PaceConsistencyAnalyzer analyzer = PaceConsistencyAnalyzer();

  test('classifies a stable pace pattern as consistent', () {
    final PaceConsistencyResult result = analyzer.analyze([
      6.0,
      6.1,
      5.9,
      6.0,
      6.05,
    ]);

    expect(result.classification, PaceConsistencyClassification.consistent);
    expect(result.validSampleCount, 5);
    expect(result.averagePaceMinPerKm, closeTo(6.01, 0.01));
    expect(result.consistencyScore, greaterThan(80));
  });

  test('classifies a moderately varying pattern', () {
    final PaceConsistencyResult result = analyzer.analyze([
      6.0,
      6.5,
      5.7,
      6.4,
      5.8,
    ]);

    expect(
      result.classification,
      PaceConsistencyClassification.moderateVariation,
    );
  });

  test('classifies a highly varying pattern as inconsistent', () {
    final PaceConsistencyResult result = analyzer.analyze([
      5.0,
      8.0,
      5.2,
      8.5,
      6.0,
    ]);

    expect(result.classification, PaceConsistencyClassification.inconsistent);
    expect(result.consistencyScore, 0);
  });

  test('removes invalid samples and requires three valid values', () {
    final PaceConsistencyResult result = analyzer.analyze([
      0,
      -1,
      double.infinity,
      6.0,
      6.1,
    ]);

    expect(
      result.classification,
      PaceConsistencyClassification.insufficientData,
    );
    expect(result.validSampleCount, 2);
  });

  test('supports configurable documented thresholds', () {
    const PaceConsistencyAnalyzer strictAnalyzer = PaceConsistencyAnalyzer(
      thresholds: PaceConsistencyThresholds(
        consistentMaximumCv: 0.01,
        moderateMaximumCv: 0.03,
      ),
    );

    final PaceConsistencyResult result = strictAnalyzer.analyze([
      6.0,
      6.2,
      5.8,
      6.1,
    ]);

    expect(
      result.classification,
      isNot(PaceConsistencyClassification.consistent),
    );
  });
}
