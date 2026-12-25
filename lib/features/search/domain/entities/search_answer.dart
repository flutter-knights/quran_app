import 'package:equatable/equatable.dart';
import 'package:quran_app/features/adhkar/domain/usecases/search_adhkar.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/search/domain/entities/place.dart';

typedef WordCount = ({int ayat, int adhkar});

class SearchAnswer extends Equatable {
  const SearchAnswer({
    required this.query,
    this.place,
    this.searched = false,
    this.ayat = const [],
    this.adhkar = const [],
    this.adhkarFailed = false,
    this.reordered = false,
    this.words = const {},
    this.closest,
  });

  final String query;
  final Place? place;
  final bool searched;
  final List<AyahIdentifier> ayat;
  final List<DhikrHit> adhkar;
  final bool adhkarFailed;
  final bool reordered;
  final Map<String, WordCount> words;
  final int? closest;

  int get total => ayat.length + adhkar.length;

  bool get isExact => total > 0 && !reordered;

  @override
  List<Object?> get props => [
    query,
    place,
    searched,
    ayat,
    adhkar,
    adhkarFailed,
    reordered,
    words,
    closest,
  ];
}
