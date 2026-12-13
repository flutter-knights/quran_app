import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';

void main() {
  test('two Locations with equal fields are equal', () {
    final a = Location(
      latitude: 21.4,
      longitude: 39.8,
      country: 'السعودية',
      enCountry: 'Saudi Arabia',
      city: 'مكة',
      enCity: 'Makkah',
    );
    final b = Location(
      latitude: 21.4,
      longitude: 39.8,
      country: 'السعودية',
      enCountry: 'Saudi Arabia',
      city: 'مكة',
      enCity: 'Makkah',
    );

    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(a, isNot(Location(latitude: 21.4, longitude: 39.9)));
  });

  test('hasCityName is false for null and empty names', () {
    expect(Location(latitude: 1, longitude: 1).hasCityName, isFalse);
    expect(
      Location(latitude: 1, longitude: 1, city: '', enCity: '').hasCityName,
      isFalse,
    );
    expect(
      Location(latitude: 1, longitude: 1, city: 'مكة').hasCityName,
      isTrue,
    );
    expect(
      Location(latitude: 1, longitude: 1, enCity: 'Makkah').hasCityName,
      isTrue,
    );
  });

  test('hasCountry is true when only enCountry is set', () {
    expect(Location(latitude: 1, longitude: 1).hasCountry, isFalse);
    expect(
      Location(
        latitude: 1,
        longitude: 1,
        country: '',
        enCountry: '',
      ).hasCountry,
      isFalse,
    );
    expect(
      Location(latitude: 1, longitude: 1, enCountry: 'Egypt').hasCountry,
      isTrue,
    );
  });
}
