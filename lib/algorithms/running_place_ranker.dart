import 'dart:math';

import '../models/ranked_running_place.dart';
import '../models/running_place.dart';

class RunningPlaceWeights {
  final double distanceFromUser;
  final double beginnerSuitability;
  final double lighting;
  final double facilities;
  final double surface;
  final double scenicValue;
  final double preferredRouteDistance;

  const RunningPlaceWeights({
    this.distanceFromUser = 0.25,
    this.beginnerSuitability = 0.20,
    this.lighting = 0.15,
    this.facilities = 0.15,
    this.surface = 0.10,
    this.scenicValue = 0.10,
    this.preferredRouteDistance = 0.05,
  });

  RunningPlaceWeights copyWith({
    double? distanceFromUser,
    double? beginnerSuitability,
    double? lighting,
    double? facilities,
    double? surface,
    double? scenicValue,
    double? preferredRouteDistance,
  }) {
    return RunningPlaceWeights(
      distanceFromUser: distanceFromUser ?? this.distanceFromUser,
      beginnerSuitability: beginnerSuitability ?? this.beginnerSuitability,
      lighting: lighting ?? this.lighting,
      facilities: facilities ?? this.facilities,
      surface: surface ?? this.surface,
      scenicValue: scenicValue ?? this.scenicValue,
      preferredRouteDistance:
          preferredRouteDistance ?? this.preferredRouteDistance,
    );
  }
}

class RunningPlaceRankingPreferences {
  final RunningPlaceWeights weights;
  final double? userLatitude;
  final double? userLongitude;
  final double preferredDistanceKm;
  final double distanceNormalizationKm;

  const RunningPlaceRankingPreferences({
    this.weights = const RunningPlaceWeights(),
    this.userLatitude,
    this.userLongitude,
    this.preferredDistanceKm = 5,
    this.distanceNormalizationKm = 30,
  });

  bool get hasUserLocation => userLatitude != null && userLongitude != null;
}

class RunningPlaceRanker {
  const RunningPlaceRanker();

  List<RankedRunningPlace> rank({
    required Iterable<RunningPlace> places,
    RunningPlaceRankingPreferences preferences =
        const RunningPlaceRankingPreferences(),
  }) {
    final List<RankedRunningPlace> ranked = places
        .map((place) => _score(place, preferences))
        .toList(growable: false);
    ranked.sort((left, right) {
      final int scoreOrder = right.score.compareTo(left.score);
      return scoreOrder != 0
          ? scoreOrder
          : left.place.name.compareTo(right.place.name);
    });
    return ranked;
  }

  RankedRunningPlace _score(
    RunningPlace place,
    RunningPlaceRankingPreferences preferences,
  ) {
    final RunningPlaceWeights weights = preferences.weights;
    final Map<String, double> criteria = {
      'beginnerSuitability': place.suitableForBeginner ? 1 : 0,
      'lighting': place.hasLighting ? 1 : 0,
      'facilities': (place.facilities.length / 4).clamp(0, 1).toDouble(),
      'surface': _surfaceScore(place.surfaceType),
      'scenicValue': place.isScenic ? 1 : 0,
      'preferredRouteDistance': _closenessScore(
        place.suggestedDistanceKm,
        preferences.preferredDistanceKm,
      ),
    };
    final Map<String, double> activeWeights = {
      'beginnerSuitability': weights.beginnerSuitability,
      'lighting': weights.lighting,
      'facilities': weights.facilities,
      'surface': weights.surface,
      'scenicValue': weights.scenicValue,
      'preferredRouteDistance': weights.preferredRouteDistance,
    };

    double? distanceKm;
    if (preferences.hasUserLocation) {
      distanceKm = _distanceKm(
        preferences.userLatitude!,
        preferences.userLongitude!,
        place.latitude,
        place.longitude,
      );
      criteria['distanceFromUser'] =
          (1 - distanceKm / preferences.distanceNormalizationKm)
              .clamp(0, 1)
              .toDouble();
      activeWeights['distanceFromUser'] = weights.distanceFromUser;
    }

    double weightedTotal = 0;
    double totalWeight = 0;
    for (final MapEntry<String, double> entry in activeWeights.entries) {
      final double weight = entry.value.isFinite && entry.value > 0
          ? entry.value
          : 0;
      weightedTotal += (criteria[entry.key] ?? 0) * weight;
      totalWeight += weight;
    }
    final double score = totalWeight > 0
        ? (weightedTotal / totalWeight * 100).clamp(0, 100).toDouble()
        : 0;

    final List<String> reasons = [];
    if (place.suitableForBeginner) {
      reasons.add('Beginner friendly');
    }
    if (place.hasLighting) {
      reasons.add('Lighting available');
    }
    if (place.facilities.length >= 3) {
      reasons.add('Good facilities');
    }
    if (place.isScenic) {
      reasons.add('Scenic route');
    }
    if (distanceKm != null && distanceKm <= 10) {
      reasons.add('Near your location');
    }

    return RankedRunningPlace(
      place: place,
      score: score,
      criterionScores: Map.unmodifiable(criteria),
      reasons: List.unmodifiable(reasons),
      distanceFromUserKm: distanceKm,
    );
  }

  double _closenessScore(double actual, double preferred) {
    if (preferred <= 0 || actual < 0) return 0;
    return (1 - (actual - preferred).abs() / preferred).clamp(0, 1).toDouble();
  }

  double _surfaceScore(String surface) {
    final String normalized = surface.toLowerCase();
    if (normalized.contains('pavement') || normalized.contains('park path')) {
      return 1;
    }
    if (normalized.contains('road') || normalized.contains('path')) return 0.8;
    if (normalized.contains('trail')) return 0.5;
    return 0.6;
  }

  double _distanceKm(double lat1, double lon1, double lat2, double lon2) {
    const double earthRadiusKm = 6371;
    double radians(double degrees) => degrees * pi / 180;
    final double latitudeDifference = radians(lat2 - lat1);
    final double longitudeDifference = radians(lon2 - lon1);
    final double a =
        pow(sin(latitudeDifference / 2), 2).toDouble() +
        cos(radians(lat1)) *
            cos(radians(lat2)) *
            pow(sin(longitudeDifference / 2), 2).toDouble();
    return earthRadiusKm * 2 * atan2(sqrt(a), sqrt(1 - a));
  }
}
