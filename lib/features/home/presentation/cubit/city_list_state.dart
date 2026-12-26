part of 'city_list_cubit.dart';

class CityListState extends Equatable {
  const CityListState({
    this.countries = const [],
    this.country,
    this.query = '',
    this.matches = const [],
    this.failed = false,
  });

  final List<CityCountry> countries;
  final CityCountry? country;
  final String query;
  final List<CityMatch> matches;
  final bool failed;

  @override
  List<Object?> get props => [countries, country, query, matches, failed];
}
