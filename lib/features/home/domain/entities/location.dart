import 'package:equatable/equatable.dart';

typedef PlaceName = ({String? ar, String? en});

class Location extends Equatable {
  final double latitude;
  final double longitude;
  final String? country;
  final String? enCountry;
  final String? city;
  final String? enCity;
  final bool byHand;

  const Location({
    required this.latitude,
    required this.longitude,
    this.country,
    this.city,
    this.enCountry,
    this.enCity,
    this.byHand = false,
  });

  PlaceName? get name => hasCityName
      ? (ar: city, en: enCity)
      : hasCountry
      ? (ar: country, en: enCountry)
      : null;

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
    byHand,
  ];
}
