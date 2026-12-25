import 'package:equatable/equatable.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_place.dart';

class HadithPlaces extends Equatable {
  const HadithPlaces({this.byBook = const {}, this.lastBook});

  final Map<String, HadithPlace> byBook;
  final String? lastBook;

  HadithPlace? get last => byBook[lastBook];

  @override
  List<Object?> get props => [byBook, lastBook];
}

class HadithPlacesCubit extends HydratedCubit<HadithPlaces> {
  HadithPlacesCubit() : super(const HadithPlaces());

  void keep(HadithPlace place) => emit(
    HadithPlaces(
      byBook: {...state.byBook, place.bookSlug: place},
      lastBook: place.bookSlug,
    ),
  );

  @override
  HadithPlaces fromJson(Map<String, dynamic> json) {
    final places = json['places'];
    final last = json['last'];
    return HadithPlaces(
      byBook: {
        if (places is Map)
          for (final MapEntry(:key, :value) in places.entries)
            if (value case {
              'kitab': final int kitabId,
              'number': final String number,
            })
              '$key': HadithPlace(
                bookSlug: '$key',
                kitabId: kitabId,
                number: number,
              ),
      },
      lastBook: last is String ? last : null,
    );
  }

  @override
  Map<String, dynamic> toJson(HadithPlaces state) => {
    'last': state.lastBook,
    'places': {
      for (final place in state.byBook.values)
        place.bookSlug: {'kitab': place.kitabId, 'number': place.number},
    },
  };
}
