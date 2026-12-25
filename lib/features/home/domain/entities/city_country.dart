import 'package:quran_app/features/home/domain/entities/location.dart';

class City {
  const City({
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.region,
    required this.keys,
  });

  final PlaceName name;
  final List<String> keys;
  final double latitude;
  final double longitude;
  final PlaceName? region;
}

class CityCountry {
  const CityCountry({
    required this.code,
    required this.name,
    required this.cities,
  });

  final String code;
  final PlaceName name;
  final List<City> cities;

  Location locationOf(City city) => Location(
    latitude: city.latitude,
    longitude: city.longitude,
    city: city.name.ar,
    enCity: city.name.en,
    country: name.ar,
    enCountry: name.en,
    byHand: true,
  );
}
