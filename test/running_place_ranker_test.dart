import 'package:flutter_test/flutter_test.dart';
import 'package:myapp/algorithms/running_place_ranker.dart';
import 'package:myapp/models/running_place.dart';
import 'package:myapp/services/running_place_service.dart';

void main() {
  const RunningPlace beginnerPlace = RunningPlace(
    id: 'beginner',
    name: 'Beginner Park',
    city: 'Kampar',
    state: 'Perak',
    description: '',
    latitude: 4.33,
    longitude: 101.14,
    suggestedDistanceKm: 5,
    difficulty: 'Beginner',
    facilities: ['Parking', 'Toilet', 'Water', 'Rest Area'],
    tags: [],
    surfaceType: 'Park Path',
    suitableForBeginner: true,
    hasLighting: true,
    isScenic: true,
  );
  const RunningPlace basicPlace = RunningPlace(
    id: 'basic',
    name: 'Basic Road',
    city: 'Kampar',
    state: 'Perak',
    description: '',
    latitude: 4.60,
    longitude: 101.30,
    suggestedDistanceKm: 10,
    difficulty: 'Advanced',
    facilities: [],
    tags: [],
    surfaceType: 'Road',
    suitableForBeginner: false,
    hasLighting: false,
    isScenic: false,
  );

  test('ranks the stronger beginner place first with default weights', () {
    const RunningPlaceRanker ranker = RunningPlaceRanker();
    final results = ranker.rank(places: [basicPlace, beginnerPlace]);

    expect(results.first.place.id, 'beginner');
    expect(results.first.score, greaterThan(results.last.score));
    expect(results.first.reasons, contains('Beginner friendly'));
  });

  test('configurable weights can change ranking priorities', () {
    const RunningPlace scenicOnly = RunningPlace(
      id: 'scenic',
      name: 'Scenic Trail',
      city: 'Kampar',
      state: 'Perak',
      description: '',
      latitude: 4.4,
      longitude: 101.2,
      suggestedDistanceKm: 8,
      difficulty: 'Intermediate',
      facilities: [],
      tags: [],
      surfaceType: 'Trail',
      suitableForBeginner: false,
      hasLighting: false,
      isScenic: true,
    );
    const preferences = RunningPlaceRankingPreferences(
      weights: RunningPlaceWeights(
        distanceFromUser: 0,
        beginnerSuitability: 0,
        lighting: 0,
        facilities: 0,
        surface: 0,
        scenicValue: 1,
        preferredRouteDistance: 0,
      ),
    );

    final results = const RunningPlaceRanker().rank(
      places: [basicPlace, scenicOnly],
      preferences: preferences,
    );
    expect(results.first.place.id, 'scenic');
  });

  test('uses user distance when location and distance weight are provided', () {
    const preferences = RunningPlaceRankingPreferences(
      userLatitude: 4.33,
      userLongitude: 101.14,
      weights: RunningPlaceWeights(
        distanceFromUser: 1,
        beginnerSuitability: 0,
        lighting: 0,
        facilities: 0,
        surface: 0,
        scenicValue: 0,
        preferredRouteDistance: 0,
      ),
    );

    final results = const RunningPlaceRanker().rank(
      places: [basicPlace, beginnerPlace],
      preferences: preferences,
    );
    expect(results.first.place.id, 'beginner');
    expect(results.first.distanceFromUserKm, lessThan(1));
  });

  test('combines country state city and keyword filters', () {
    const RunningPlaceService service = RunningPlaceService();

    final results = service.filterPlaces(
      query: 'lake',
      country: 'Malaysia',
      state: 'Perak',
      city: 'Kampar',
    );

    expect(results.map((place) => place.id), ['westlake_kampar']);
  });
}
