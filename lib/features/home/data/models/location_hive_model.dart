import 'package:hive_ce/hive.dart';
import 'package:quran_app/features/home/domain/entities/country_names.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';

part 'location_hive_model.g.dart';

@HiveType(typeId: 2)
class LocationHiveModel extends HiveObject {
  @HiveField(0)
  final double latitude;

  @HiveField(1)
  final double longitude;

  @HiveField(2)
  final String? country;

  @HiveField(3)
  final String? city;
  @HiveField(4)
  final String? enCity;
  @HiveField(5)
  final String? enCountry;
  @HiveField(6, defaultValue: false)
  final bool byHand;

  LocationHiveModel({
    required this.latitude,
    required this.longitude,
    this.country,

    this.city,
    this.enCity,
    this.enCountry,
    this.byHand = false,
  });
}

extension LocationEntityMapper on Location {
  LocationHiveModel toHive() {
    return LocationHiveModel(
      latitude: latitude,
      longitude: longitude,
      country: country,
      enCity: enCity,
      city: city,
      enCountry: enCountry,
      byHand: byHand,
    );
  }
}

extension LocationHiveMapper on LocationHiveModel {
  Location toEntity() {
    final name = countryNameOf(country, enCountry);
    return Location(
      latitude: latitude,
      longitude: longitude,
      country: name.ar,
      city: city,
      enCity: enCity,
      enCountry: name.en,
      byHand: byHand,
    );
  }
}
