import 'package:quran_app/features/home/domain/entities/country_names.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';

class LocationModel extends Location {
  const LocationModel({
    required super.latitude,
    required super.longitude,
    super.country,
    super.city,
    super.enCountry,
    super.enCity,
  });

  factory LocationModel.fromJson({
    required double latitude,
    required double longitude,
    required Map<String, dynamic> arJson,
    required Map<String, dynamic> enJson,
  }) {
    final arAddress = arJson['address'];
    final enAddress = enJson['address'];
    final country = countryNameOf(arAddress['country'], enAddress['country']);

    return LocationModel(
      latitude: latitude,
      longitude: longitude,
      country: country.ar ?? '',
      city:
          arAddress['city'] ??
          arAddress['town'] ??
          arAddress['village'] ??
          arAddress['state'] ??
          '',
      enCountry: country.en ?? '',
      enCity:
          enAddress['city'] ??
          enAddress['town'] ??
          enAddress['village'] ??
          enAddress['state'] ??
          '',
    );
  }
}
