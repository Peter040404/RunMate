import 'package:flutter_test/flutter_test.dart';
import 'package:myapp/algorithms/rule_based_recommendation_engine.dart';
import 'package:myapp/models/pace_consistency_result.dart';
import 'package:myapp/models/run_recommendation.dart';
import 'package:myapp/models/run_type.dart';

void main() {
  const RuleBasedRecommendationEngine engine = RuleBasedRecommendationEngine();

  test(
    'combines low cadence and inconsistent pace into a high priority rule',
    () {
      final List<RunRecommendation> results = engine.generate(
        const RecommendationInput(
          averageCadence: 140,
          paceConsistency: PaceConsistencyClassification.inconsistent,
          distanceKm: 5,
          weeklyDistanceProgress: 0.7,
        ),
      );

      expect(results.first.code, 'rhythm_and_pace');
      expect(results.first.priority, RecommendationPriority.high);
    },
  );

  test('recognizes a completed weekly goal', () {
    final List<RunRecommendation> results = engine.generate(
      const RecommendationInput(
        averageCadence: 165,
        paceConsistency: PaceConsistencyClassification.consistent,
        distanceKm: 5,
        weeklyDistanceProgress: 1,
      ),
    );

    expect(results.map((item) => item.code), contains('weekly_goal_complete'));
  });

  test('recognizes calories and run-count goals from real progress inputs', () {
    final List<RunRecommendation> results = engine.generate(
      const RecommendationInput(
        averageCadence: 165,
        paceConsistency: PaceConsistencyClassification.consistent,
        distanceKm: 5,
        weeklyDistanceProgress: 0.8,
        weeklyCaloriesProgress: 1,
        weeklyRunProgress: 1,
      ),
    );

    final codes = results.map((item) => item.code);
    expect(codes, contains('weekly_calories_goal_complete'));
    expect(codes, contains('weekly_run_goal_complete'));
  });

  test('returns a stable fallback when no warning rule matches', () {
    final List<RunRecommendation> results = engine.generate(
      const RecommendationInput(
        averageCadence: 165,
        paceConsistency: PaceConsistencyClassification.consistent,
        distanceKm: 5,
        weeklyDistanceProgress: 0.7,
      ),
    );

    expect(results.first.code, 'stable_run');
    expect(results.any((item) => item.code == 'easy_effort'), isTrue);
  });

  test(
    'interval pace variation is interpreted as expected session structure',
    () {
      final recommendations = engine.generate(
        const RecommendationInput(
          averageCadence: 165,
          paceConsistency: PaceConsistencyClassification.inconsistent,
          distanceKm: 5,
          weeklyDistanceProgress: 0.8,
          runType: RunType.interval,
        ),
      );
      expect(
        recommendations.any((item) => item.code == 'inconsistent_pace'),
        isFalse,
      );
      expect(
        recommendations.any((item) => item.code == 'interval_structure'),
        isTrue,
      );
    },
  );

  test('tempo run receives purpose-specific control feedback', () {
    final recommendations = engine.generate(
      const RecommendationInput(
        averageCadence: 165,
        paceConsistency: PaceConsistencyClassification.consistent,
        distanceKm: 5,
        weeklyDistanceProgress: 0.8,
        runType: RunType.tempo,
      ),
    );
    expect(recommendations.any((item) => item.code == 'tempo_control'), isTrue);
  });
}
