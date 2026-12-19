import '../algorithms/weekly_goal_progress_calculator.dart';
import '../models/goal_plan.dart';
import '../models/pace_consistency_result.dart';
import '../models/run_analysis_result.dart';
import '../models/run_record.dart';
import '../models/run_recommendation.dart';
import '../models/run_type.dart';
import '../models/user_profile.dart';
import 'run_analysis_service.dart';

class AIService {
  final RunAnalysisService analysisService;
  final WeeklyGoalProgressCalculator goalCalculator;

  AIService({
    RunAnalysisService? analysisService,
    this.goalCalculator = const WeeklyGoalProgressCalculator(),
  }) : analysisService = analysisService ?? RunAnalysisService();

  String getRecommendation({
    required List<RunRecord> runs,
    required GoalPlan goalPlan,
    required UserProfile profile,
  }) {
    final RunRecord? latest = _latestRun(runs);
    if (latest == null) {
      return 'Welcome ${profile.name}. Complete your first run so RunMate can '
          'analyse your pace, cadence, goals, and recovery needs.';
    }

    final RunRecommendation? recommendation = latest.recommendations.isEmpty
        ? null
        : latest.recommendations.first;
    final WeeklyGoalProgress progress = goalCalculator.calculate(
      runs: runs,
      goal: goalPlan,
      now: DateTime.now(),
    );
    final String consistency =
        latest.paceConsistency.classification ==
            PaceConsistencyClassification.insufficientData
        ? 'not enough pace samples yet'
        : '${latest.paceConsistency.classificationLabel.toLowerCase()} '
              '(${latest.paceConsistency.consistencyScore.toStringAsFixed(0)}/100)';
    final String focus = recommendation == null
        ? latest.runType.effortCue
        : recommendation.suggestedAction;
    return '${profile.name}, your latest ${latest.runType.shortLabel} run was '
        '${latest.distanceKm.toStringAsFixed(2)} km at '
        '${_paceText(latest.avgPaceMinPerKm)}. Pace was $consistency and '
        'cadence was ${_cadenceText(latest.avgCadence)}. This week: '
        '${progress.distanceKm.toStringAsFixed(1)} / '
        '${goalPlan.weeklyDistanceGoal.toStringAsFixed(1)} km. Focus: $focus';
  }

  String chatReply({
    required String message,
    required List<RunRecord> runs,
    required GoalPlan goalPlan,
  }) {
    final String question = message.trim().toLowerCase();

    if (_containsAny(question, ['injury', 'pain', 'hurt', 'medical', 'safe'])) {
      return _safetyResponse();
    }

    final RunRecord? latest = _latestRun(runs);
    if (latest == null) {
      if (_containsAny(question, [
        'food',
        'eat',
        'nutrition',
        'drink',
        'water',
      ])) {
        return 'For a beginner run, hydrate normally and choose a balanced meal. '
            'Complete a run before asking for distance-specific recovery advice.';
      }
      return 'I do not have enough running data yet. Complete your first run '
          'so I can analyse steps, cadence, pace consistency, and goal progress.';
    }

    final RunAnalysisResult analysis = analysisService.analyse(
      runs: runs,
      goalPlan: goalPlan,
    );

    if (_containsAny(question, [
      'latest',
      'last run',
      'analyse',
      'analyze',
      'performance',
      'how was my run',
    ])) {
      return _latestRunResponse(latest);
    }

    if (_containsAny(question, [
      'pace',
      'speed',
      'fast',
      'slow',
      'consistency',
      'consistent',
      'variation',
      'steady',
    ])) {
      return _paceResponse(latest);
    }

    if (_containsAny(question, [
      'cadence',
      'step',
      'steps per minute',
      'spm',
    ])) {
      return _cadenceResponse(latest);
    }

    if (_containsAny(question, ['goal', 'remaining', 'progress', 'target'])) {
      return _goalResponse(runs, goalPlan);
    }

    if (_containsAny(question, [
      'recover',
      'recovery',
      'rest',
      'tired',
      'fatigue',
    ])) {
      return _recoveryResponse(analysis);
    }

    if (_containsAny(question, [
      'food',
      'eat',
      'nutrition',
      'drink',
      'water',
      'meal',
    ])) {
      return _nutritionResponse(latest);
    }

    return _generalResponse(latest, analysis);
  }

  bool isVerifiedAnalysisQuestion(String message) {
    final question = message.trim().toLowerCase();
    return _containsAny(question, const [
      'latest',
      'last run',
      'analyse',
      'analyze',
      'performance',
      'pace',
      'cadence',
      'step',
      'goal',
      'progress',
      'recover',
      'rest today',
      'nutrition',
      'eat after',
    ]);
  }

  String buildVerifiedContext({
    required List<RunRecord> runs,
    required GoalPlan goalPlan,
    String? localResponse,
  }) {
    final valid = runs.where((run) => run.distanceKm >= 0).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final recent = valid.take(5).map((run) {
      return '${run.date.toIso8601String()}: ${run.runType.shortLabel}, '
          '${run.distanceKm.toStringAsFixed(2)} km, '
          '${_paceText(run.avgPaceMinPerKm)}, '
          '${_cadenceText(run.avgCadence)}, ${run.totalSteps} steps, '
          'RPE ${run.perceivedEffort > 0 ? run.perceivedEffort : 'not recorded'}, '
          'pace consistency ${run.paceConsistency.classificationLabel}.';
    }).join('\n');
    final deterministic = localResponse == null || localResponse.trim().isEmpty
        ? ''
        : 'Deterministic RunMate answer for a data-analysis question: '
              '${localResponse.trim()}\n';
    return '${deterministic}Weekly goals: '
        '${goalPlan.weeklyDistanceGoal.toStringAsFixed(1)} km, '
        '${goalPlan.weeklyCaloriesGoal.toStringAsFixed(0)} kcal, '
        '${goalPlan.weeklyRunTarget} runs.\n'
        'Recent saved runs:\n${recent.isEmpty ? 'None' : recent}';
  }

  RunRecord? _latestRun(List<RunRecord> runs) {
    final List<RunRecord> valid = runs
        .where((run) => run.distanceKm >= 0 && run.durationSeconds >= 0)
        .toList();
    if (valid.isEmpty) return null;
    valid.sort((left, right) => left.date.compareTo(right.date));
    return valid.last;
  }

  bool _containsAny(String text, List<String> keywords) {
    return keywords.any(text.contains);
  }

  String _latestRunResponse(RunRecord run) {
    final StringBuffer response = StringBuffer()
      ..writeln(
        'Your latest ${run.runType.label} was '
        '${run.distanceKm.toStringAsFixed(2)} km.',
      )
      ..writeln(
        'Average pace: ${_paceText(run.avgPaceMinPerKm)}. '
        'Cadence: ${_cadenceText(run.avgCadence)}.',
      )
      ..writeln('Steps: ${run.totalSteps}.')
      ..writeln(_consistencyExplanation(run));

    final RunRecommendation? recommendation = run.recommendations.isEmpty
        ? null
        : run.recommendations.first;
    if (recommendation != null) {
      response.write(
        'Recommendation: ${recommendation.title}. '
        '${recommendation.suggestedAction}',
      );
    }
    return response.toString().trim();
  }

  String _paceResponse(RunRecord run) {
    if (run.avgPaceMinPerKm <= 0) {
      return 'No valid pace data is available for the latest run.';
    }
    return 'Your latest average pace was ${_paceText(run.avgPaceMinPerKm)}. '
        '${_consistencyExplanation(run)} '
        '${run.runType.effortCue}';
  }

  String _cadenceResponse(RunRecord run) {
    if (run.avgCadence <= 0) {
      return 'No valid cadence data is available for the latest run. '
          'The saved record contains ${run.totalSteps} detected steps.';
    }

    final RunRecommendation? cadenceRecommendation = _findRecommendation(
      run,
      const {'low_cadence', 'rhythm_and_pace'},
    );
    final String advice = cadenceRecommendation == null
        ? 'No cadence-specific warning was saved for this run.'
        : '${cadenceRecommendation.explanation} '
              '${cadenceRecommendation.suggestedAction}';
    return 'Your latest cadence was ${_cadenceText(run.avgCadence)} with '
        '${run.totalSteps} detected steps. $advice';
  }

  String _goalResponse(List<RunRecord> runs, GoalPlan goalPlan) {
    final WeeklyGoalProgress progress = goalCalculator.calculate(
      runs: runs,
      goal: goalPlan,
      now: DateTime.now(),
    );
    return 'This week: ${progress.distanceKm.toStringAsFixed(2)} / '
        '${goalPlan.weeklyDistanceGoal.toStringAsFixed(2)} km, '
        '${progress.calories.toStringAsFixed(0)} / '
        '${goalPlan.weeklyCaloriesGoal.toStringAsFixed(0)} kcal, and '
        '${progress.runCount} / ${goalPlan.weeklyRunTarget} runs. '
        '${_goalAction(progress)}';
  }

  String _goalAction(WeeklyGoalProgress progress) {
    final bool distanceDone = progress.distanceProgress >= 1;
    final bool caloriesDone = progress.caloriesProgress >= 1;
    final bool runsDone = progress.runProgress >= 1;
    if (distanceDone && caloriesDone && runsDone) {
      return 'All configured weekly goals are complete. Prioritise recovery.';
    }
    return 'Continue with manageable sessions and avoid increasing distance '
        'or intensity too quickly.';
  }

  String _recoveryResponse(RunAnalysisResult analysis) {
    if (analysis.recoveryRecommended) {
      return 'Your recent run frequency triggered RunMate’s recovery rule. '
          'Consider an easy day, walking, hydration, and sufficient sleep.';
    }
    return 'Your recent frequency does not trigger RunMate’s recovery rule. '
        'An easy session may be reasonable if you feel comfortable.';
  }

  String _nutritionResponse(RunRecord run) {
    if (run.distanceKm >= 10) {
      return 'After this longer run, prioritise fluids, carbohydrates, and '
          'protein as part of a balanced recovery meal.';
    }
    if (run.distanceKm >= 5) {
      return 'After this moderate-distance run, drink water and choose a '
          'balanced meal containing carbohydrates and protein.';
    }
    return 'For this shorter run, normal hydration and a balanced meal are '
        'usually sufficient.';
  }

  String _safetyResponse() {
    return 'RunMate provides general running guidance, not medical diagnosis. '
        'Stop running if you experience sharp, persistent, or worsening pain, '
        'and seek advice from a qualified healthcare professional.';
  }

  String _generalResponse(RunRecord run, RunAnalysisResult analysis) {
    final String recommendations = run.recommendations.isEmpty
        ? analysis.recommendations.take(3).map((item) => '• $item').join('\n')
        : run.recommendations
              .take(3)
              .map((item) => '• ${item.title}: ${item.suggestedAction}')
              .join('\n');
    return 'Latest run summary:\n'
        '• ${run.runType.label}: ${run.distanceKm.toStringAsFixed(2)} km\n'
        '• ${_paceText(run.avgPaceMinPerKm)}\n'
        '• ${_cadenceText(run.avgCadence)} and ${run.totalSteps} steps\n'
        '• ${run.paceConsistency.classificationLabel}\n\n'
        'Recommendations:\n$recommendations';
  }

  String _consistencyExplanation(RunRecord run) {
    final result = run.paceConsistency;
    if (result.classification ==
        PaceConsistencyClassification.insufficientData) {
      return 'Pace consistency is unavailable because fewer than 3 valid '
          '100-metre pace samples were recorded.';
    }
    return 'Pace consistency: ${result.classificationLabel}, '
        '${result.consistencyScore.toStringAsFixed(0)} / 100 from '
        '${result.validSampleCount} samples.';
  }

  RunRecommendation? _findRecommendation(RunRecord run, Set<String> codes) {
    for (final RunRecommendation recommendation in run.recommendations) {
      if (codes.contains(recommendation.code)) return recommendation;
    }
    return null;
  }

  String _paceText(double pace) =>
      pace > 0 ? '${pace.toStringAsFixed(2)} min/km' : 'no valid pace data';

  String _cadenceText(double cadence) => cadence > 0
      ? '${cadence.toStringAsFixed(0)} spm'
      : 'no valid cadence data';
}
