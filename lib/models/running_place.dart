class RunningPlace {
  final String id;
  final String name;
  final String country;
  final String city;
  final String state;
  final String description;

  final double latitude;
  final double longitude;

  final double suggestedDistanceKm;
  final String difficulty;

  final List<String> facilities;
  final List<String> tags;

  final String surfaceType;
  final bool suitableForBeginner;
  final bool hasLighting;
  final bool isScenic;
  final String address;
  final double rating;
  final int ratingCount;
  final String googleMapsUri;
  final bool isGooglePlace;

  const RunningPlace({
    required this.id,
    required this.name,
    this.country = 'Malaysia',
    required this.city,
    required this.state,
    required this.description,
    required this.latitude,
    required this.longitude,
    required this.suggestedDistanceKm,
    required this.difficulty,
    required this.facilities,
    required this.tags,
    required this.surfaceType,
    required this.suitableForBeginner,
    required this.hasLighting,
    required this.isScenic,
    this.address = '',
    this.rating = 0,
    this.ratingCount = 0,
    this.googleMapsUri = '',
    this.isGooglePlace = false,
  });

  String get fullLocation {
    return '$name, $city, $state, $country';
  }

  factory RunningPlace.fromGoogleMap(Map<String, dynamic> map) {
    final address = map['address']?.toString() ?? '';
    final parts = address.split(',').map((item) => item.trim()).toList();
    return RunningPlace(
      id: 'google_${map['id'] ?? address.hashCode}',
      name: map['name']?.toString() ?? 'Running place',
      city: parts.length >= 3 ? parts[parts.length - 3] : '',
      state: parts.length >= 2 ? parts[parts.length - 2] : '',
      description: address,
      address: address,
      latitude: (map['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 0,
      suggestedDistanceKm: 0,
      difficulty: 'Not specified',
      facilities: const [],
      tags: const ['Google Places'],
      surfaceType: 'Not specified',
      suitableForBeginner: false,
      hasLighting: false,
      isScenic: false,
      rating: (map['rating'] as num?)?.toDouble() ?? 0,
      ratingCount: (map['ratingCount'] as num?)?.toInt() ?? 0,
      googleMapsUri: map['googleMapsUri']?.toString() ?? '',
      isGooglePlace: true,
    );
  }

  String get beginnerLabel {
    if (suitableForBeginner) {
      return 'Beginner Friendly';
    }

    return 'Experienced Runners';
  }
}
