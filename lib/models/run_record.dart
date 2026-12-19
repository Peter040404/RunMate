import 'dart:convert';
import 'package:latlong2/latlong.dart';

import 'pace_consistency_result.dart';
import 'run_recommendation.dart';
import 'run_type.dart';
import 'run_session_plan.dart';
import 'run_split.dart';

class RunRecord {
  static const int currentSchemaVersion = 6;

  final int schemaVersion;
  final String id;
  final DateTime date;
  final int durationSeconds;
  final double distanceKm;
  final double calories;
  final double bodyWeightKgUsed;
  final double heightCmUsed;
  final RunType runType;
  final RunSessionPlan? sessionPlan;
  final double avgPaceMinPerKm;
  final double avgCadence;
  final int totalSteps;
  final List<MapPoint> routePoints;
  final List<double> paceSamples;
  final List<RunSplit> splits;
  final int perceivedEffort;
  final PaceConsistencyResult paceConsistency;
  final List<RunRecommendation> recommendations;

  RunRecord({
    this.schemaVersion = currentSchemaVersion,
    required this.id,
    required this.date,
    required this.durationSeconds,
    required this.distanceKm,
    required this.calories,
    this.bodyWeightKgUsed = 0,
    this.heightCmUsed = 0,
    this.runType = RunType.easy,
    this.sessionPlan,
    required this.avgPaceMinPerKm,
    required this.avgCadence,
    this.totalSteps = 0,
    required this.routePoints,
    this.paceSamples = const [],
    this.splits = const [],
    this.perceivedEffort = 0,
    this.paceConsistency = const PaceConsistencyResult.insufficient(),
    this.recommendations = const [],
  });

  List<LatLng> get latLngRoute {
    return routePoints.map((p) => LatLng(p.latitude, p.longitude)).toList();
  }

  Map<String, dynamic> toMap() {
    return {
      'schemaVersion': schemaVersion,
      'id': id,
      'date': date.toIso8601String(),
      'durationSeconds': durationSeconds,
      'distanceKm': distanceKm,
      'calories': calories,
      'bodyWeightKgUsed': bodyWeightKgUsed,
      'heightCmUsed': heightCmUsed,
      'runType': runType.name,
      'sessionPlan': sessionPlan?.toMap(),
      'avgPaceMinPerKm': avgPaceMinPerKm,
      'avgCadence': avgCadence,
      'totalSteps': totalSteps,
      'routePoints': routePoints.map((e) => e.toMap()).toList(),
      'paceSamples': paceSamples,
      'splits': splits.map((split) => split.toMap()).toList(),
      'perceivedEffort': perceivedEffort,
      'paceConsistency': paceConsistency.toMap(),
      'recommendations': recommendations.map((item) => item.toMap()).toList(),
    };
  }

  factory RunRecord.fromMap(Map<String, dynamic> map) {
    final dynamic consistencyValue = map['paceConsistency'];
    final dynamic recommendationValues = map['recommendations'];

    return RunRecord(
      schemaVersion:
          (map['schemaVersion'] as num?)?.toInt() ?? currentSchemaVersion,
      id: map['id']?.toString() ?? '',
      date: DateTime.tryParse(map['date']?.toString() ?? '') ?? DateTime.now(),
      durationSeconds: (map['durationSeconds'] as num?)?.toInt() ?? 0,
      distanceKm: _safeDouble(map['distanceKm']),
      calories: _safeDouble(map['calories']),
      bodyWeightKgUsed: _safeDouble(map['bodyWeightKgUsed']),
      heightCmUsed: _safeDouble(map['heightCmUsed']),
      runType: RunTypeDetails.fromStorage(map['runType']),
      sessionPlan: map['sessionPlan'] is Map
          ? RunSessionPlan.fromMap(
              Map<String, dynamic>.from(map['sessionPlan'] as Map),
            )
          : null,
      avgPaceMinPerKm: _safeDouble(map['avgPaceMinPerKm']),
      avgCadence: _safeDouble(map['avgCadence']),
      totalSteps: (map['totalSteps'] as num?)?.toInt() ?? 0,
      routePoints: (map['routePoints'] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map((e) => MapPoint.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
      paceSamples: (map['paceSamples'] as List<dynamic>? ?? [])
          .whereType<num>()
          .map((value) => value.toDouble())
          .where((value) => value.isFinite && value > 0)
          .toList(),
      splits: (map['splits'] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map((value) => RunSplit.fromMap(Map<String, dynamic>.from(value)))
          .where((split) => split.kilometre > 0)
          .toList(),
      perceivedEffort: ((map['perceivedEffort'] as num?)?.toInt() ?? 0).clamp(
        0,
        10,
      ),
      paceConsistency: consistencyValue is Map
          ? PaceConsistencyResult.fromMap(
              Map<String, dynamic>.from(consistencyValue),
            )
          : const PaceConsistencyResult.insufficient(),
      recommendations: recommendationValues is List
          ? recommendationValues
                .whereType<Map>()
                .map(
                  (value) => RunRecommendation.fromMap(
                    Map<String, dynamic>.from(value),
                  ),
                )
                .toList()
          : const [],
    );
  }

  static double _safeDouble(dynamic value) {
    final double parsed = value is num
        ? value.toDouble()
        : double.tryParse(value?.toString() ?? '') ?? 0;
    return parsed.isFinite && parsed >= 0 ? parsed : 0;
  }

  String toJson() => jsonEncode(toMap());

  factory RunRecord.fromJson(String source) {
    return RunRecord.fromMap(jsonDecode(source));
  }
}

class MapPoint {
  final double latitude;
  final double longitude;

  MapPoint({required this.latitude, required this.longitude});

  Map<String, dynamic> toMap() {
    return {'latitude': latitude, 'longitude': longitude};
  }

  factory MapPoint.fromMap(Map<String, dynamic> map) {
    return MapPoint(
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
    );
  }
}
