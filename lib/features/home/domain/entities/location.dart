import 'package:equatable/equatable.dart';

class Location extends Equatable {
  final double latitude;
  final double longitude;
  final String? country;
  final String? enCountry;
  final String? city;
  final String? enCity;
  const Location({
    required this.latitude,
    required this.longitude,
    this.country,
    this.city,
    this.enCountry,
    this.enCity,
  });

  bool get hasCityName => _filled(city) || _filled(enCity);

  bool get hasCountry => _filled(country) || _filled(enCountry);

  static bool _filled(String? value) => value != null && value.isNotEmpty;

  @override
  List<Object?> get props => [
    latitude,
    longitude,
    country,
    enCountry,
    city,
    enCity,
  ];
}
