import 'package:flutter_test/flutter_test.dart';
import 'package:myapp/models/running_place.dart';

void main() {
  test('maps Google name address rating and coordinates', () {
    final place = RunningPlace.fromGoogleMap({
      'id': 'abc',
      'name': 'Taman Example',
      'address': 'Jalan Example, George Town, Penang, Malaysia',
      'rating': 4.6,
      'ratingCount': 321,
      'latitude': 5.4,
      'longitude': 100.3,
      'googleMapsUri': 'https://maps.google.com/example',
    });
    expect(place.isGooglePlace, isTrue);
    expect(place.name, 'Taman Example');
    expect(place.address, contains('Penang'));
    expect(place.rating, 4.6);
    expect(place.ratingCount, 321);
    expect(place.latitude, 5.4);
  });
}
