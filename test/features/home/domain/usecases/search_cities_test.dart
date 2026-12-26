import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/home/data/datasources/local/city_local_data_source.dart';
import 'package:quran_app/features/home/domain/usecases/search_cities.dart';

void main() {
  final countries = parseCities(
    File(CityLocalDataSource.asset).readAsBytesSync(),
  );
  const search = SearchCities();

  String? first(String query) =>
      search(countries, query).firstOrNull?.city.name.en;

  test('the bundled list holds valid places', () {
    expect(countries.length, greaterThan(200));
    expect(countries.map((c) => c.code).toSet().length, countries.length);
    for (final country in countries) {
      expect(country.name.en, isNotEmpty);
      for (final city in country.cities) {
        expect(city.name.en, isNotEmpty, reason: country.code);
        expect(city.latitude.abs(), lessThanOrEqualTo(90));
        expect(city.longitude.abs(), lessThanOrEqualTo(180));
      }
    }
  });

  test('Arabic is found with or without hamza, marks and the article', () {
    for (final query in ['القاهرة', 'القاهره', 'قاهرة', 'القَاهِرَة']) {
      expect(first(query), 'Cairo', reason: query);
    }
    expect(first('الاسكندرية'), first('الإسكندرية'));
    expect(first('مكة'), 'Makkah');
    expect(first('المدينة المنورة'), 'Madinah');
  });

  test('English is found without its accents', () {
    expect(first('SAO PAULO'), 'São Paulo');
  });

  test('the country in view comes first, an exact name before it', () {
    final egypt = countries.singleWhere((c) => c.code == 'EG');
    expect(search(countries, 'cair', near: egypt).first.city.name.en, 'Cairo');
    final saudi = countries.singleWhere((c) => c.code == 'SA');
    expect(search(countries, 'cairo', near: saudi).first.city.name.en, 'Cairo');
  });

  test('names that start with the text come before names that hold it', () {
    final found = search(countries, 'york');
    final starts = found
        .map((m) => SearchCities.fold(m.city.name.en!).startsWith('york'))
        .toList();
    expect(starts, contains(false));
    expect(starts.lastIndexOf(true), lessThan(starts.indexOf(false)));
  });

  test('an unknown or empty name finds nothing', () {
    expect(search(countries, 'zzzzzz'), isEmpty);
    expect(search(countries, '  '), isEmpty);
  });

  test('a chosen city carries both names, its country and byHand', () {
    final (:city, :country) = search(countries, 'القاهرة').first;
    final place = country.locationOf(city);
    expect(place.byHand, isTrue);
    expect((place.city, place.enCity), ('القاهرة', 'Cairo'));
    expect(place.enCountry, 'Egypt');
  });
}
