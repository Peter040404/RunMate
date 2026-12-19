import '../models/running_place.dart';
import '../models/ranked_running_place.dart';
import '../algorithms/running_place_ranker.dart';

class RunningPlaceService {
  final RunningPlaceRanker ranker;

  const RunningPlaceService({this.ranker = const RunningPlaceRanker()});

  List<RunningPlace> get places => const [
    RunningPlace(
      id: 'utar_kampar',
      name: 'UTAR Kampar Campus',
      city: 'Kampar',
      state: 'Perak',
      description:
          'A convenient campus running area with wide roads and several flexible route options.',
      latitude: 4.3386,
      longitude: 101.1423,
      suggestedDistanceKm: 5,
      difficulty: 'Beginner',
      facilities: ['Parking', 'Toilet', 'Water', 'Food Nearby'],
      tags: ['Campus', 'Morning', '5K', 'Social'],
      surfaceType: 'Road / Pavement',
      suitableForBeginner: true,
      hasLighting: true,
      isScenic: false,
    ),

    RunningPlace(
      id: 'westlake_kampar',
      name: 'Westlake',
      city: 'Kampar',
      state: 'Perak',
      description:
          'A quiet lakeside and residential running area suitable for easy jogging and evening runs.',
      latitude: 4.3275,
      longitude: 101.1427,
      suggestedDistanceKm: 3,
      difficulty: 'Beginner',
      facilities: ['Parking', 'Food Nearby'],
      tags: ['Lake', 'Evening', 'Easy Run'],
      surfaceType: 'Road / Pavement',
      suitableForBeginner: true,
      hasLighting: true,
      isScenic: true,
    ),

    RunningPlace(
      id: 'taiping_lake',
      name: 'Taiping Lake Gardens',
      city: 'Taiping',
      state: 'Perak',
      description:
          'A scenic lakeside destination with shaded areas and multiple route options.',
      latitude: 4.8520,
      longitude: 100.7455,
      suggestedDistanceKm: 8,
      difficulty: 'Intermediate',
      facilities: ['Parking', 'Toilet', 'Food Nearby', 'Rest Area'],
      tags: ['Lake', 'Weekend', 'Scenic', 'Long Run'],
      surfaceType: 'Path / Road',
      suitableForBeginner: true,
      hasLighting: false,
      isScenic: true,
    ),

    RunningPlace(
      id: 'dr_park_ipoh',
      name: 'D.R. Seenivasagam Recreational Park',
      city: 'Ipoh',
      state: 'Perak',
      description:
          'A recreational park with mostly flat paths that is suitable for casual and beginner runners.',
      latitude: 4.6043,
      longitude: 101.0901,
      suggestedDistanceKm: 5,
      difficulty: 'Beginner',
      facilities: ['Parking', 'Toilet', 'Playground'],
      tags: ['Park', 'Family', 'Beginner'],
      surfaceType: 'Park Path',
      suitableForBeginner: true,
      hasLighting: false,
      isScenic: true,
    ),
    RunningPlace(
      id: 'penang_botanic_gardens',
      name: 'Penang Botanic Gardens',
      city: 'George Town',
      state: 'Penang',
      description:
          'A well-known green setting with walking paths that is popular with joggers and brisk walkers.',
      latitude: 5.4377,
      longitude: 100.2907,
      suggestedDistanceKm: 5,
      difficulty: 'Beginner',
      facilities: ['Toilet', 'Rest Area'],
      tags: ['Garden', 'Morning', 'Jogging', 'Scenic'],
      surfaceType: 'Park Path',
      suitableForBeginner: true,
      hasLighting: false,
      isScenic: true,
    ),
    RunningPlace(
      id: 'ujana_sungai_petani',
      name: 'Taman Rekreasi Ujana Perbandaran',
      city: 'Sungai Petani',
      state: 'Kedah',
      description:
          'A municipal recreation area used for community activity and running events, including a public 5K fun run.',
      latitude: 5.6435,
      longitude: 100.4870,
      suggestedDistanceKm: 5,
      difficulty: 'Beginner',
      facilities: ['Parking', 'Rest Area'],
      tags: ['Park', 'Community', '5K', 'Morning'],
      surfaceType: 'Park Path / Road',
      suitableForBeginner: true,
      hasLighting: false,
      isScenic: true,
    ),
    RunningPlace(
      id: 'tasik_melati_perlis',
      name: 'Tasik Melati Recreational Park',
      city: 'Kangar',
      state: 'Perlis',
      description:
          'A lakeside recreational setting suited to relaxed running and walking; check local opening conditions before visiting.',
      latitude: 6.5125,
      longitude: 100.2441,
      suggestedDistanceKm: 3,
      difficulty: 'Beginner',
      facilities: ['Parking', 'Rest Area'],
      tags: ['Lake', 'Park', 'Scenic', 'Easy Run'],
      surfaceType: 'Park Path',
      suitableForBeginner: true,
      hasLighting: false,
      isScenic: true,
    ),
    RunningPlace(
      id: 'taman_tasik_shah_alam',
      name: 'Taman Tasik Shah Alam',
      city: 'Shah Alam',
      state: 'Selangor',
      description:
          'A central lakeside urban park with connected paths for easy and moderate recreational runs.',
      latitude: 3.0723,
      longitude: 101.5156,
      suggestedDistanceKm: 5,
      difficulty: 'Beginner',
      facilities: ['Parking', 'Toilet', 'Food Nearby', 'Rest Area'],
      tags: ['Lake', 'Urban Park', '5K', 'Social'],
      surfaceType: 'Park Path',
      suitableForBeginner: true,
      hasLighting: true,
      isScenic: true,
    ),
    RunningPlace(
      id: 'perdana_botanical_garden',
      name: 'Perdana Botanical Garden',
      city: 'Kuala Lumpur',
      state: 'Kuala Lumpur',
      description:
          'A large city garden with established pathways and a dedicated jogging route.',
      latitude: 3.1430,
      longitude: 101.6842,
      suggestedDistanceKm: 5,
      difficulty: 'Beginner',
      facilities: ['Parking', 'Toilet', 'Rest Area'],
      tags: ['Garden', 'Jogging Track', 'Urban', '5K'],
      surfaceType: 'Park Path',
      suitableForBeginner: true,
      hasLighting: false,
      isScenic: true,
    ),
    RunningPlace(
      id: 'saujana_hijau_putrajaya',
      name: 'Saujana Hijau Park',
      city: 'Putrajaya',
      state: 'Putrajaya',
      description:
          'A landscaped park with a wide route across several hills for either a short jog or a more challenging run.',
      latitude: 2.9611,
      longitude: 101.6836,
      suggestedDistanceKm: 5,
      difficulty: 'Intermediate',
      facilities: ['Parking', 'Rest Area', 'Food Nearby'],
      tags: ['Hills', 'Garden', 'Scenic', 'Morning'],
      surfaceType: 'Paved Park Path',
      suitableForBeginner: true,
      hasLighting: false,
      isScenic: true,
    ),
    RunningPlace(
      id: 'seremban_lake_garden',
      name: 'Seremban Lake Garden',
      city: 'Seremban',
      state: 'Negeri Sembilan',
      description:
          'A central lake garden suitable for short recreational runs and beginner-friendly loops.',
      latitude: 2.7258,
      longitude: 101.9424,
      suggestedDistanceKm: 3,
      difficulty: 'Beginner',
      facilities: ['Parking', 'Rest Area', 'Food Nearby'],
      tags: ['Lake', 'Garden', 'Easy Run'],
      surfaceType: 'Park Path',
      suitableForBeginner: true,
      hasLighting: false,
      isScenic: true,
    ),
    RunningPlace(
      id: 'melaka_botanical_garden',
      name: 'Melaka Botanical Garden',
      city: 'Ayer Keroh',
      state: 'Melaka',
      description:
          'A green recreational area with longer paths suitable for easy running and endurance sessions.',
      latitude: 2.2787,
      longitude: 102.2995,
      suggestedDistanceKm: 6,
      difficulty: 'Intermediate',
      facilities: ['Parking', 'Toilet', 'Rest Area'],
      tags: ['Garden', 'Nature', 'Long Run'],
      surfaceType: 'Park Path',
      suitableForBeginner: true,
      hasLighting: false,
      isScenic: true,
    ),
    RunningPlace(
      id: 'hutan_bandar_mbjb',
      name: 'Hutan Bandar MBJB',
      city: 'Johor Bahru',
      state: 'Johor',
      description:
          'An urban recreational park with paths and open areas for casual running in Johor Bahru.',
      latitude: 1.4816,
      longitude: 103.7410,
      suggestedDistanceKm: 4,
      difficulty: 'Beginner',
      facilities: ['Parking', 'Toilet', 'Food Nearby'],
      tags: ['Urban Park', 'Family', 'Easy Run'],
      surfaceType: 'Park Path',
      suitableForBeginner: true,
      hasLighting: false,
      isScenic: true,
    ),
    RunningPlace(
      id: 'taman_gelora_kuantan',
      name: 'Taman Gelora',
      city: 'Kuantan',
      state: 'Pahang',
      description:
          'A coastal recreational park with flat paths suited to relaxed running and scenic loops.',
      latitude: 3.8077,
      longitude: 103.3390,
      suggestedDistanceKm: 5,
      difficulty: 'Beginner',
      facilities: ['Parking', 'Food Nearby', 'Rest Area'],
      tags: ['Coastal', 'Park', 'Scenic', '5K'],
      surfaceType: 'Park Path / Road',
      suitableForBeginner: true,
      hasLighting: false,
      isScenic: true,
    ),
    RunningPlace(
      id: 'taman_tengku_anis',
      name: 'Taman Perbandaran Tengku Anis',
      city: 'Kota Bharu',
      state: 'Kelantan',
      description:
          'A city recreational park suitable for short community runs and walking sessions.',
      latitude: 6.1411,
      longitude: 102.2525,
      suggestedDistanceKm: 3,
      difficulty: 'Beginner',
      facilities: ['Parking', 'Rest Area'],
      tags: ['City Park', 'Community', 'Easy Run'],
      surfaceType: 'Park Path',
      suitableForBeginner: true,
      hasLighting: false,
      isScenic: true,
    ),
    RunningPlace(
      id: 'batu_buruk_terengganu',
      name: 'Batu Buruk Beach Promenade',
      city: 'Kuala Terengganu',
      state: 'Terengganu',
      description:
          'A coastal promenade area for easy running; weather and local access should be checked before a session.',
      latitude: 5.3224,
      longitude: 103.1502,
      suggestedDistanceKm: 5,
      difficulty: 'Beginner',
      facilities: ['Parking', 'Food Nearby', 'Rest Area'],
      tags: ['Beach', 'Coastal', 'Scenic', 'Morning'],
      surfaceType: 'Promenade / Path',
      suitableForBeginner: true,
      hasLighting: true,
      isScenic: true,
    ),
    RunningPlace(
      id: 'tanjung_aru_sabah',
      name: 'Tanjung Aru Beach Park',
      city: 'Kota Kinabalu',
      state: 'Sabah',
      description:
          'A popular coastal recreation area suited to easy runs, particularly during cooler morning periods.',
      latitude: 5.9472,
      longitude: 116.0466,
      suggestedDistanceKm: 5,
      difficulty: 'Beginner',
      facilities: ['Parking', 'Food Nearby', 'Rest Area'],
      tags: ['Beach', 'Sunset', 'Scenic', '5K'],
      surfaceType: 'Promenade / Path',
      suitableForBeginner: true,
      hasLighting: true,
      isScenic: true,
    ),
    RunningPlace(
      id: 'kuching_waterfront',
      name: 'Kuching Waterfront',
      city: 'Kuching',
      state: 'Sarawak',
      description:
          'A central riverside promenade suited to short urban runs with convenient access to nearby amenities.',
      latitude: 1.5596,
      longitude: 110.3442,
      suggestedDistanceKm: 4,
      difficulty: 'Beginner',
      facilities: ['Parking', 'Food Nearby', 'Rest Area'],
      tags: ['Waterfront', 'Urban', 'Scenic', 'Evening'],
      surfaceType: 'Promenade',
      suitableForBeginner: true,
      hasLighting: true,
      isScenic: true,
    ),
    RunningPlace(
      id: 'labuan_botanical_garden',
      name: 'Labuan Botanical Garden',
      city: 'Victoria',
      state: 'Labuan',
      description:
          'A quiet garden setting for relaxed walking and short recreational runs.',
      latitude: 5.2819,
      longitude: 115.2386,
      suggestedDistanceKm: 3,
      difficulty: 'Beginner',
      facilities: ['Parking', 'Rest Area'],
      tags: ['Garden', 'Easy Run', 'Nature'],
      surfaceType: 'Garden Path',
      suitableForBeginner: true,
      hasLighting: false,
      isScenic: true,
    ),
  ];

  List<RunningPlace> searchPlaces(String query) {
    final String cleanedQuery = query.trim().toLowerCase().replaceAll(',', ' ');

    if (cleanedQuery.isEmpty) {
      return places;
    }

    final List<String> keywords = cleanedQuery
        .split(RegExp(r'\s+'))
        .where((keyword) => keyword.isNotEmpty)
        .toList();

    return places.where((place) {
      final String searchableText = [
        // Current running-place dataset is Malaysia based.
        'malaysia',
        place.name,
        place.city,
        place.state,
        place.description,
        place.difficulty,
        place.surfaceType,
        ...place.tags,
        ...place.facilities,
        if (place.suitableForBeginner) 'beginner friendly',
        if (place.hasLighting) 'lighting',
        if (place.isScenic) 'scenic',
        '${place.suggestedDistanceKm}km',
        '${place.suggestedDistanceKm} km',
      ].join(' ').toLowerCase();

      // Every keyword entered by the user must match.
      return keywords.every((keyword) => searchableText.contains(keyword));
    }).toList();
  }

  List<RunningPlace> filterPlaces({
    String query = '',
    String? country,
    String? state,
    String? city,
  }) {
    final List<RunningPlace> searched = searchPlaces(query);
    String normalize(String? value) => value?.trim().toLowerCase() ?? '';
    final String selectedCountry = normalize(country);
    final String selectedState = normalize(state);
    final String selectedCity = normalize(city);

    return searched.where((place) {
      return (selectedCountry.isEmpty ||
              place.country.toLowerCase() == selectedCountry) &&
          (selectedState.isEmpty ||
              place.state.toLowerCase() == selectedState) &&
          (selectedCity.isEmpty || place.city.toLowerCase() == selectedCity);
    }).toList();
  }

  List<RunningPlace> filterByState(String state) {
    final String value = state.trim().toLowerCase();

    if (value.isEmpty) {
      return places;
    }

    return places.where((place) {
      return place.state.toLowerCase() == value;
    }).toList();
  }

  List<RunningPlace> getBeginnerPlaces() {
    return places.where((place) {
      return place.suitableForBeginner;
    }).toList();
  }

  List<RunningPlace> getScenicPlaces() {
    return places.where((place) {
      return place.isScenic;
    }).toList();
  }

  List<RunningPlace> getPlacesWithLighting() {
    return places.where((place) {
      return place.hasLighting;
    }).toList();
  }

  RunningPlace? findById(String id) {
    for (final RunningPlace place in places) {
      if (place.id == id) {
        return place;
      }
    }

    return null;
  }

  List<RankedRunningPlace> rankPlaces(
    Iterable<RunningPlace> candidates, {
    RunningPlaceRankingPreferences preferences =
        const RunningPlaceRankingPreferences(),
  }) {
    return ranker.rank(places: candidates, preferences: preferences);
  }
}
