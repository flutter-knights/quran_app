import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/home/data/datasources/local/city_local_data_source.dart';
import 'package:quran_app/features/home/data/models/location_hive_model.dart';
import 'package:quran_app/features/home/data/models/location_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const occupied = (ar: 'فلسطين المحتلة', en: 'Occupied Palestine');
  const palestine = (ar: 'فلسطين', en: 'Palestine');

  test('the city list has فلسطين and فلسطين المحتلة', () async {
    final countries = await CityLocalDataSource().load();
    final names = {for (final it in countries) it.code: it.name};
    expect(names['IL'], occupied);
    expect(names['PS'], palestine);
    final shown = jsonEncode([
      for (final it in countries) ...[
        it.name.ar,
        it.name.en,
        for (final city in it.cities) ...[
          city.name.ar,
          city.name.en,
          city.region?.ar,
          city.region?.en,
        ],
      ],
    ]);
    expect(shown.toLowerCase(), isNot(contains('israel')));
    expect(shown, isNot(matches('[إا]سرائيل')));
  });

  test('القدس chosen by hand is in فلسطين المحتلة', () async {
    final country = (await CityLocalDataSource().load()).firstWhere(
      (it) => it.cities.any((city) => city.name.ar == 'القدس'),
    );
    final quds = country.locationOf(
      country.cities.firstWhere((city) => city.name.ar == 'القدس'),
    );
    expect((ar: quds.country, en: quds.enCountry), occupied);
  });

  for (final (ar, en, name) in [
    ('إسرائيل', 'Israel', occupied),
    ('الأراضي الفلسطينية', 'Palestinian Territory', palestine),
    ('الأراضي الفلسطينية', 'Palestinian Territories', palestine),
    ('السعودية', 'Saudi Arabia', (ar: 'السعودية', en: 'Saudi Arabia')),
  ]) {
    test('the location service says $en', () {
      final location = LocationModel.fromJson(
        latitude: 31.8,
        longitude: 35.2,
        arJson: {
          'address': {'country': ar},
        },
        enJson: {
          'address': {'country': en},
        },
      );
      expect((ar: location.country, en: location.enCountry), name);
    });

    test('a place saved by 1.4.0 with $en', () {
      final location = LocationHiveModel(
        latitude: 31.8,
        longitude: 35.2,
        country: ar,
        enCountry: en,
      ).toEntity();
      expect((ar: location.country, en: location.enCountry), name);
    });
  }
}
