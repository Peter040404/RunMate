import 'package:flutter_test/flutter_test.dart';
import 'package:myapp/models/goal_plan.dart';
import 'package:myapp/models/pace_consistency_result.dart';
import 'package:myapp/models/run_record.dart';
import 'package:myapp/models/run_recommendation.dart';
import 'package:myapp/services/ai_service.dart';
import 'package:myapp/models/user_profile.dart';

void main() {
  final GoalPlan goal = GoalPlan(
    weeklyDistanceGoal: 10,
    weeklyCaloriesGoal: 1000,
    weeklyRunTarget: 3,
  );

  RunRecord run({DateTime? date}) => RunRecord(
    id: 'run',
    date: date ?? DateTime.now(),
    durationSeconds: 1800,
    distanceKm: 5,
    calories: 300,
    avgPaceMinPerKm: 6,
    avgCadence: 145,
    totalSteps: 4350,
    routePoints: const [],
    paceSamples: const [6, 6.1, 5.9, 6],
    paceConsistency: const PaceConsistencyResult(
      averagePaceMinPerKm: 6,
      standardDeviation: 0.07,
      coefficientOfVariation: 0.012,
      consistencyScore: 88,
      classification: PaceConsistencyClassification.consistent,
      validSampleCount: 4,
    ),
    recommendations: const [
      RunRecommendation(
        code: 'low_cadence',
        title: 'Build a steadier step rhythm',
        priority: RecommendationPriority.medium,
        explanation: 'The saved cadence rule detected a low cadence.',
        suggestedAction: 'Use comfortable, slightly shorter steps.',
      ),
    ],
  );

  test('latest-run answer uses saved steps and consistency data', () {
    final String response = AIService().chatReply(
      message: 'Analyse my latest run',
      runs: [run()],
      goalPlan: goal,
    );

    expect(response, contains('4350'));
    expect(response, contains('Consistent'));
    expect(response, contains('88 / 100'));
  });

  test('cadence answer reuses saved structured recommendation', () {
    final String response = AIService().chatReply(
      message: 'How is my cadence?',
      runs: [run()],
      goalPlan: goal,
    );

    expect(response, contains('145 spm'));
    expect(response, contains('slightly shorter steps'));
  });

  test('goal answer includes distance calories and run-count progress', () {
    final String response = AIService().chatReply(
      message: 'Am I on track for my goal?',
      runs: [run()],
      goalPlan: goal,
    );

    expect(response, contains('5.00 / 10.00 km'));
    expect(response, contains('300 / 1000 kcal'));
    expect(response, contains('1 / 3 runs'));
  });

  test('safety response works without run data and avoids diagnosis', () {
    final String response = AIService().chatReply(
      message: 'I have sharp pain, is it safe?',
      runs: const [],
      goalPlan: goal,
    );

    expect(response, contains('not medical diagnosis'));
    expect(response, contains('qualified healthcare professional'));
  });

  test('latest run is selected by date rather than list order', () {
    final RunRecord older = run(date: DateTime(2025));
    final RunRecord newer = RunRecord(
      id: 'newer',
      date: DateTime(2026),
      durationSeconds: 600,
      distanceKm: 2,
      calories: 100,
      avgPaceMinPerKm: 7,
      avgCadence: 160,
      totalSteps: 1000,
      routePoints: const [],
    );

    final String response = AIService().chatReply(
      message: 'Analyse my latest run',
      runs: [newer, older],
      goalPlan: goal,
    );
    expect(response, contains('2.00 km'));
  });

  test('home insight combines profile latest run and weekly progress', () {
    final String insight = AIService().getRecommendation(
      runs: [run()],
      goalPlan: goal,
      profile: UserProfile.initial().copyWith(name: 'Alex'),
    );
    expect(insight, contains('Alex'));
    expect(insight, contains('5.00 km'));
    expect(insight, contains('88/100'));
    expect(insight, contains('5.0 / 10.0 km'));
  });

  test('hybrid coach preserves verified facts in cloud context', () {
    final service = AIService();
    final local = service.chatReply(
      message: 'Analyse my latest run',
      runs: [run()],
      goalPlan: goal,
    );
    final context = service.buildVerifiedContext(
      runs: [run()],
      goalPlan: goal,
      localResponse: local,
    );
    expect(service.isVerifiedAnalysisQuestion('How is my cadence?'), isTrue);
    expect(service.isVerifiedAnalysisQuestion('Hello, who are you?'), isFalse);
    expect(context, contains('5.00 km'));
    expect(context, contains('4350 steps'));
    expect(context, contains('Weekly goals'));
  });

  test('general cloud context does not inject a deterministic run answer', () {
    final context = AIService().buildVerifiedContext(
      runs: [run()],
      goalPlan: goal,
    );

    expect(context, isNot(contains('Deterministic RunMate answer')));
    expect(context, contains('Recent saved runs'));
  });
}
