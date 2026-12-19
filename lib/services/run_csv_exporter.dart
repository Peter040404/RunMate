import '../models/run_record.dart';

class RunCsvExporter {
  const RunCsvExporter();

  String exportRuns(List<RunRecord> runs) {
    final rows = <List<Object?>>[
      [
        'id',
        'date',
        'run_type',
        'duration_seconds',
        'distance_km',
        'calories',
        'average_pace_min_km',
        'steps',
        'average_cadence_spm',
        'pace_consistency',
        'consistency_score',
        'gps_points',
        'split_count',
        'fastest_split_min_km',
        'perceived_effort_rpe',
      ],
      ...runs.map(
        (run) => [
          run.id,
          run.date.toIso8601String(),
          run.runType.name,
          run.durationSeconds,
          run.distanceKm,
          run.calories,
          run.avgPaceMinPerKm,
          run.totalSteps,
          run.avgCadence,
          run.paceConsistency.classification.name,
          run.paceConsistency.consistencyScore,
          run.routePoints.length,
          run.splits.length,
          run.splits.isEmpty
              ? ''
              : run.splits
                    .map((split) => split.paceMinPerKm)
                    .reduce((a, b) => a < b ? a : b),
          run.perceivedEffort,
        ],
      ),
    ];
    return rows.map((row) => row.map(_cell).join(',')).join('\n');
  }

  String evaluationTemplate() => [
    'trial_id,date,phone_position,run_type,reference_distance_km,'
        'runmate_distance_km,distance_absolute_error_km,distance_error_percent,'
        'manual_steps,runmate_steps,step_absolute_error,step_error_percent,'
        'reference_cadence_spm,runmate_cadence_spm,cadence_absolute_error_spm,notes',
    '1,,,,,,,,,,,,,,,',
  ].join('\n');

  String _cell(Object? value) {
    final text = value?.toString() ?? '';
    return '"${text.replaceAll('"', '""')}"';
  }
}
