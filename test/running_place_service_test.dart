import 'package:flutter_test/flutter_test.dart';
import 'package:myapp/services/running_place_service.dart';

void main() {
  const service = RunningPlaceService();

  test('catalog covers every Malaysian state and federal territory', () {
    final states = service.places.map((place) => place.state).toSet();
    expect(
      states,
      containsAll({
        'Johor',
        'Kedah',
        'Kelantan',
        'Melaka',
        'Negeri Sembilan',
        'Pahang',
        'Penang',
        'Perak',
        'Perlis',
        'Sabah',
        'Sarawak',
        'Selangor',
        'Terengganu',
        'Kuala Lumpur',
        'Putrajaya',
        'Labuan',
      }),
    );
  });

  test('Penang and Kedah can be filtered and ranked independently', () {
    final penang = service.filterPlaces(state: 'Penang');
    final kedah = service.filterPlaces(state: 'Kedah');
    expect(penang, isNotEmpty);
    expect(kedah, isNotEmpty);
    expect(service.rankPlaces(penang).first.place.state, 'Penang');
    expect(service.rankPlaces(kedah).first.place.state, 'Kedah');
  });
}
