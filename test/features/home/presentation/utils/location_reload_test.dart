import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/home/presentation/utils/location_reload.dart';

void main() {
  final cairo = Location(
    latitude: 30,
    longitude: 31,
    city: 'القاهرة',
    enCity: 'Cairo',
    enCountry: 'Egypt',
  );

  test('null to a location reloads', () {
    expect(locationReloadNeeded(null, cairo), isTrue);
  });

  test('moved coordinates reload', () {
    final moved = Location(
      latitude: 31,
      longitude: 31,
      city: cairo.city,
      enCity: cairo.enCity,
      enCountry: cairo.enCountry,
    );
    expect(locationReloadNeeded(cairo, moved), isTrue);
  });

  test('enCountry null to Egypt reloads', () {
    final bare = Location(latitude: 30, longitude: 31);
    expect(locationReloadNeeded(bare, cairo), isTrue);
  });

  test('a name filled in later reloads, so the times carry it', () {
    final bare = Location(latitude: 30, longitude: 31, enCountry: 'Egypt');
    expect(locationReloadNeeded(bare, cairo), isTrue);
  });

  test('a null current does not reload', () {
    expect(locationReloadNeeded(cairo, null), isFalse);
    expect(locationReloadNeeded(null, null), isFalse);
  });
}
