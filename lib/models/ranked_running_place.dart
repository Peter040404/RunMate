import 'running_place.dart';

class RankedRunningPlace {
  final RunningPlace place;
  final double score;
  final Map<String, double> criterionScores;
  final List<String> reasons;
  final double? distanceFromUserKm;

  const RankedRunningPlace({
    required this.place,
    required this.score,
    required this.criterionScores,
    required this.reasons,
    required this.distanceFromUserKm,
  });
}
