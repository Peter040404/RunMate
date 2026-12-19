import 'package:cloud_functions/cloud_functions.dart';

import '../models/running_place.dart';

class GooglePlacesService {
  final FirebaseFunctions functions;

  GooglePlacesService({FirebaseFunctions? functions})
    : functions =
          functions ?? FirebaseFunctions.instanceFor(region: 'asia-southeast1');

  Future<List<RunningPlace>> search({
    required String query,
    double? latitude,
    double? longitude,
  }) async {
    final payload = <String, dynamic>{'query': query};
    if (latitude != null) payload['latitude'] = latitude;
    if (longitude != null) payload['longitude'] = longitude;
    final result = await functions
        .httpsCallable('searchRunningPlaces')
        .call(payload);
    final data = Map<String, dynamic>.from(result.data as Map);
    final values = data['places'];
    if (values is! List) return const [];
    return values
        .whereType<Map>()
        .map(
          (item) => RunningPlace.fromGoogleMap(Map<String, dynamic>.from(item)),
        )
        .where((place) => place.name.isNotEmpty)
        .toList();
  }
}
