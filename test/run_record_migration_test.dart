import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:myapp/models/pace_consistency_result.dart';
import 'package:myapp/models/run_record.dart';
import 'package:myapp/models/run_split.dart';
import 'package:myapp/models/run_type.dart';
import 'package:myapp/models/run_recommendation.dart';

void main() {
  test('loads a legacy run without new fields', () {
    final RunRecord record = RunRecord.fromMap({
      'id': 'legacy-run',
      'date': '2026-08-20T08:00:00.000',
      'durationSeconds': 600,
      'distanceKm': 1.5,
      'calories': 90,
      'avgPaceMinPerKm': 6.67,
      'avgCadence': 158,
      'routePoints': <dynamic>[],
    });

    expect(record.id, 'legacy-run');
    expect(record.totalSteps, 0);
    expect(record.paceSamples, isEmpty);
    expect(
      record.paceConsistency.classification,
      PaceConsistencyClassification.insufficientData,
    );
    expect(record.recommendations, isEmpty);
    expect(record.runType, RunType.easy);
    expect(record.bodyWeightKgUsed, 0);
  });

  test('round trips the current run schema', () {
    final RunRecord original = RunRecord(
      id: 'current-run',
      date: DateTime(2026, 8, 20, 9),
      durationSeconds: 1800,
      distanceKm: 5,
      calories: 300,
      avgPaceMinPerKm: 6,
      avgCadence: 165,
      totalSteps: 4950,
      routePoints: [MapPoint(latitude: 4.33, longitude: 101.14)],
      paceSamples: const [6.0, 6.1, 5.9],
      paceConsistency: const PaceConsistencyResult(
        averagePaceMinPerKm: 6,
        standardDeviation: 0.08,
        coefficientOfVariation: 0.013,
        consistencyScore: 87,
        classification: PaceConsistencyClassification.consistent,
        validSampleCount: 3,
      ),
      recommendations: const [
        RunRecommendation(
          code: 'stable_run',
          title: 'Stable run',
          priority: RecommendationPriority.low,
          explanation: 'Pace was stable.',
          suggestedAction: 'Progress gradually.',
        ),
      ],
    );

    final RunRecord decoded = RunRecord.fromMap(
      Map<String, dynamic>.from(jsonDecode(original.toJson()) as Map),
    );

    expect(decoded.schemaVersion, RunRecord.currentSchemaVersion);
    expect(decoded.totalSteps, 4950);
    expect(decoded.paceSamples, [6.0, 6.1, 5.9]);
    expect(
      decoded.paceConsistency.classification,
      PaceConsistencyClassification.consistent,
    );
    expect(decoded.recommendations.single.code, 'stable_run');
  });

  test('sanitizes missing and invalid legacy numeric values', () {
    final RunRecord record = RunRecord.fromMap({
      'date': 'invalid',
      'distanceKm': -2,
      'calories': double.infinity,
      'avgPaceMinPerKm': 'not-a-number',
    });

    expect(record.distanceKm, 0);
    expect(record.calories, 0);
    expect(record.avgPaceMinPerKm, 0);
  });

  test('round trips splits and perceived effort in schema six', () {
  final record = RunRecord(
    id: 'split-run',
    date: DateTime(2026, 8, 23),
    durationSeconds: 360,
    distanceKm: 1,
    calories: 60,
    avgPaceMinPerKm: 6,
    avgCadence: 165,
    routePoints: const [],
    splits: const [
      RunSplit(
        kilometre: 1,
        durationSeconds: 360,
        paceMinPerKm: 6,
        averageCadence: 165,
      ),
    ],
    perceivedEffort: 6,
  );
  final migrated = RunRecord.fromJson(record.toJson());
  expect(migrated.schemaVersion, RunRecord.currentSchemaVersion);
  expect(migrated.splits.single.kilometre, 1);
  expect(migrated.perceivedEffort, 6);
  });
}
