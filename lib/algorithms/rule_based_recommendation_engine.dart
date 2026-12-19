import '../models/pace_consistency_result.dart';
import '../models/run_recommendation.dart';
import '../models/run_type.dart';

class RecommendationInput {
  final double averageCadence;
  final PaceConsistencyClassification paceConsistency;
  final double distanceKm;
  final double weeklyDistanceProgress;
  final double weeklyCaloriesProgress;
  final double weeklyRunProgress;
  final RunType runType;

  const RecommendationInput({
    required this.averageCadence,
    required this.paceConsistency,
    required this.distanceKm,
    required this.weeklyDistanceProgress,
    this.weeklyCaloriesProgress = -1,
    this.weeklyRunProgress = -1,
    this.runType = RunType.easy,
  });
}

class RuleBasedRecommendationEngine {
  final double lowCadenceThreshold;

  const RuleBasedRecommendationEngine({this.lowCadenceThreshold = 150});

  List<RunRecommendation> generate(RecommendationInput input) {
    final List<RunRecommendation> results = [];
    final bool cadenceIsLow =
        input.averageCadence > 0 && input.averageCadence < lowCadenceThreshold;
    final bool paceIsInconsistent =
        input.paceConsistency == PaceConsistencyClassification.inconsistent;
    final bool steadyPaceExpected = input.runType != RunType.interval;

    if (cadenceIsLow && paceIsInconsistent && steadyPaceExpected) {
      results.add(
        const RunRecommendation(
          code: 'rhythm_and_pace',
          title: 'Improve rhythm and pace control',
          priority: RecommendationPriority.high,
          explanation:
              'Your cadence was below the configured reference and your pace varied considerably.',
          suggestedAction:
              'Use shorter, comfortable steps and aim for an even effort on your next easy run.',
        ),
      );
    } else if (cadenceIsLow) {
      results.add(
        const RunRecommendation(
          code: 'low_cadence',
          title: 'Build a steadier step rhythm',
          priority: RecommendationPriority.medium,
          explanation:
              'Your average cadence was below the configured screening reference. Cadence also depends on speed and individual characteristics, so this is not a universal target.',
          suggestedAction:
              'Increase cadence gradually with slightly shorter steps without forcing your speed.',
        ),
      );
    } else if (paceIsInconsistent && steadyPaceExpected) {
      results.add(
        const RunRecommendation(
          code: 'inconsistent_pace',
          title: 'Maintain a steadier effort',
          priority: RecommendationPriority.medium,
          explanation: 'Your pace samples showed substantial variation.',
          suggestedAction:
              'Start conservatively and use pace updates to avoid repeated speeding up and slowing down.',
        ),
      );
    }

    if (results.isEmpty) {
      results.add(
        const RunRecommendation(
          code: 'stable_run',
          title: 'Continue progressing gradually',
          priority: RecommendationPriority.low,
          explanation: 'No major pace or cadence issue was detected.',
          suggestedAction:
              'Keep the next increase in distance or intensity small and comfortable.',
        ),
      );
    }

    switch (input.runType) {
      case RunType.easy:
        results.add(
          const RunRecommendation(
            code: 'easy_effort',
            title: 'Keep easy running conversational',
            priority: RecommendationPriority.low,
            explanation:
                'Easy runs are intended to be controlled aerobic sessions rather than pace tests.',
            suggestedAction:
                'Use the talk test: you should normally be able to speak in complete sentences.',
          ),
        );
      case RunType.longSlowDistance:
        results.add(
          const RunRecommendation(
            code: 'lsd_effort',
            title: 'Protect the purpose of the long run',
            priority: RecommendationPriority.medium,
            explanation:
                'LSD training prioritises sustainable time on feet and controlled endurance.',
            suggestedAction:
                'Keep the effort conversational, hydrate appropriately, and avoid racing the final kilometres.',
          ),
        );
      case RunType.tempo:
        results.add(
          RunRecommendation(
            code: 'tempo_control',
            title: paceIsInconsistent
                ? 'Settle into a more controlled tempo effort'
                : 'Tempo effort was controlled',
            priority: paceIsInconsistent
                ? RecommendationPriority.medium
                : RecommendationPriority.low,
            explanation:
                'Tempo running should feel comfortably hard and sustainable, not like an all-out interval.',
            suggestedAction: paceIsInconsistent
                ? 'Start the work section conservatively and aim for even 100-metre pace samples.'
                : 'Keep using an even effort and include an easy warm-up and cool-down.',
          ),
        );
      case RunType.interval:
        results.add(
          const RunRecommendation(
            code: 'interval_structure',
            title: 'Judge intervals by repetition control',
            priority: RecommendationPriority.medium,
            explanation:
                'Whole-run pace variation is expected when hard repetitions alternate with recovery.',
            suggestedAction:
                'Use clear work and recovery repetitions; avoid treating overall pace consistency as a failure.',
          ),
        );
    }

    if (input.weeklyDistanceProgress >= 1) {
      results.add(
        const RunRecommendation(
          code: 'weekly_goal_complete',
          title: 'Weekly distance goal achieved',
          priority: RecommendationPriority.low,
          explanation: 'You have completed your weekly distance target.',
          suggestedAction:
              'Prioritise recovery and avoid adding distance only to exceed the target.',
        ),
      );
    } else if (input.weeklyDistanceProgress >= 0 &&
        input.weeklyDistanceProgress < 0.5) {
      results.add(
        const RunRecommendation(
          code: 'weekly_goal_progress',
          title: 'Build weekly activity gradually',
          priority: RecommendationPriority.low,
          explanation:
              'Less than half of the weekly distance goal has been completed.',
          suggestedAction:
              'Add one manageable easy run if you feel sufficiently recovered.',
        ),
      );
    }

    if (input.weeklyCaloriesProgress >= 1) {
      results.add(
        const RunRecommendation(
          code: 'weekly_calories_goal_complete',
          title: 'Weekly calories goal achieved',
          priority: RecommendationPriority.low,
          explanation: 'You have completed your weekly calories target.',
          suggestedAction:
              'Maintain a balanced schedule and prioritise recovery.',
        ),
      );
    }

    if (input.weeklyRunProgress >= 1) {
      results.add(
        const RunRecommendation(
          code: 'weekly_run_goal_complete',
          title: 'Weekly run target achieved',
          priority: RecommendationPriority.low,
          explanation: 'You have completed your planned number of weekly runs.',
          suggestedAction:
              'Only add another run if it fits your recovery and training plan.',
        ),
      );
    } else if (input.weeklyRunProgress >= 0 && input.weeklyRunProgress < 0.5) {
      results.add(
        const RunRecommendation(
          code: 'weekly_run_progress',
          title: 'Build running frequency gradually',
          priority: RecommendationPriority.low,
          explanation: 'Less than half of the weekly run target is complete.',
          suggestedAction:
              'Plan another manageable easy run if you have recovered.',
        ),
      );
    }

    if (input.distanceKm >= 10 || input.runType == RunType.longSlowDistance) {
      results.add(
        const RunRecommendation(
          code: 'long_run_recovery',
          title: 'Recover after the longer run',
          priority: RecommendationPriority.medium,
          explanation: 'This run reached the configured long-run distance.',
          suggestedAction:
              'Rehydrate, eat a balanced meal, and allow adequate recovery before another hard session.',
        ),
      );
    }

    return List.unmodifiable(results);
  }
}
