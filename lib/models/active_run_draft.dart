import 'run_session_plan.dart';
import 'run_record.dart';
import 'run_split.dart';

class ActiveRunDraft {
  final DateTime updatedAt;
  final int elapsedSeconds;
  final double distanceMeters;
  final RunSessionPlan sessionPlan;
  final List<MapPoint> routePoints;
  final List<double> paceSamples;
  final List<RunSplit> splits;

  const ActiveRunDraft({
    required this.updatedAt,
    required this.elapsedSeconds,
    required this.distanceMeters,
    required this.sessionPlan,
    this.routePoints = const [],
    this.paceSamples = const [],
    this.splits = const [],
  });

  Map<String, dynamic> toMap() => {
    'updatedAt': updatedAt.toIso8601String(),
    'elapsedSeconds': elapsedSeconds,
    'distanceMeters': distanceMeters,
    'sessionPlan': sessionPlan.toMap(),
    'routePoints': routePoints.map((point) => point.toMap()).toList(),
    'paceSamples': paceSamples,
    'splits': splits.map((split) => split.toMap()).toList(),
  };

  factory ActiveRunDraft.fromMap(Map<String, dynamic> map) => ActiveRunDraft(
    updatedAt:
        DateTime.tryParse(map['updatedAt']?.toString() ?? '') ?? DateTime.now(),
    elapsedSeconds: (map['elapsedSeconds'] as num?)?.toInt() ?? 0,
    distanceMeters: (map['distanceMeters'] as num?)?.toDouble() ?? 0,
    sessionPlan: RunSessionPlan.fromMap(
      Map<String, dynamic>.from(map['sessionPlan'] as Map? ?? const {}),
    ),
    routePoints: (map['routePoints'] as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map((item) => MapPoint.fromMap(Map<String, dynamic>.from(item)))
        .toList(),
    paceSamples: (map['paceSamples'] as List<dynamic>? ?? const [])
        .whereType<num>()
        .map((value) => value.toDouble())
        .toList(),
    splits: (map['splits'] as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map((item) => RunSplit.fromMap(Map<String, dynamic>.from(item)))
        .toList(),
  );
}
