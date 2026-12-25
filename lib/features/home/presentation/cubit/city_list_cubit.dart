import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/features/home/domain/entities/city_country.dart';
import 'package:quran_app/features/home/domain/repositories/city_repository.dart';
import 'package:quran_app/features/home/domain/usecases/search_cities.dart';

part 'city_list_state.dart';

class CityListCubit extends Cubit<CityListState> {
  CityListCubit({required this.cityRepository, required this.searchCities})
    : super(const CityListState());

  final CityRepository cityRepository;
  final SearchCities searchCities;

  Future<void> load({String? enCountry, String? region}) async {
    final result = await cityRepository.countries();
    if (isClosed) return;
    result.fold((_) => emit(const CityListState(failed: true)), (countries) {
      bool chosen(CityCountry country) =>
          country.name.en?.toLowerCase() == enCountry?.toLowerCase();
      emit(
        CityListState(
          countries: countries,
          country:
              countries.where(chosen).firstOrNull ??
              countries.where((c) => c.code == region).firstOrNull ??
              countries.where((c) => c.code == 'SA').firstOrNull,
        ),
      );
    });
  }

  void pickCountry(CityCountry country) =>
      emit(CityListState(countries: state.countries, country: country));

  void search(String query) => emit(
    CityListState(
      countries: state.countries,
      country: state.country,
      query: query.trim(),
      matches: searchCities(state.countries, query, near: state.country),
    ),
  );
}
