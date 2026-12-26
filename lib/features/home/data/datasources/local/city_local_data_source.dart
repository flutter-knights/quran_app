import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:quran_app/features/home/domain/entities/city_country.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/home/domain/usecases/search_cities.dart';

class CityLocalDataSource {
  CityLocalDataSource({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  static const asset = 'assets/data/cities.json.gz';

  final AssetBundle _bundle;
  Future<List<CityCountry>>? _countries;

  Future<List<CityCountry>> load() =>
      _countries ??= _read().onError((Object error, stack) {
        _countries = null;
        return Future.error(error, stack);
      });

  Future<List<CityCountry>> _read() async {
    final data = await _bundle.load(asset);
    return compute(
      parseCities,
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
  }
}

PlaceName _name(List pair) => (
  ar: (pair[0] as String).isEmpty ? null : pair[0] as String,
  en: pair[1] as String,
);

List<CityCountry> parseCities(Uint8List packed) {
  final rows = jsonDecode(utf8.decode(gzip.decode(packed))) as List;
  return [
    for (final row in rows.cast<Map<String, dynamic>>())
      CityCountry(
        code: row['code'] as String,
        name: _name([row['ar'], row['en']]),
        cities: _citiesOf(row['cities'] as List, [
          for (final region in row['regions'] as List) _name(region as List),
        ]),
      ),
  ];
}

List<City> _citiesOf(List rows, List<PlaceName> regions) => [
  for (final row in rows.cast<List>())
    City(
      name: _name(row),
      keys: SearchCities.keysOf(_name(row)),
      latitude: (row[2] as num).toDouble(),
      longitude: (row[3] as num).toDouble(),
      region: row[4] == null || (row[4] as int) < 0
          ? null
          : regions[row[4] as int],
    ),
];
