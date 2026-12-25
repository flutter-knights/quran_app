import 'package:equatable/equatable.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';

sealed class Place extends Equatable {
  const Place();

  bool get named => false;
}

final class SurahPlace extends Place {
  const SurahPlace(this.surah, {this.named = false});

  final int surah;
  @override
  final bool named;

  @override
  List<Object?> get props => [surah, named];
}

final class SurahsPlace extends Place {
  const SurahsPlace(this.surahs);

  final List<int> surahs;

  @override
  bool get named => true;

  @override
  List<Object?> get props => [surahs];
}

final class AyahPlace extends Place {
  const AyahPlace(this.ayah);

  final AyahIdentifier ayah;

  @override
  List<Object?> get props => [ayah];
}

final class AyahBeyondPlace extends Place {
  const AyahBeyondPlace(this.surah);

  final int surah;

  @override
  List<Object?> get props => [surah];
}

final class PagePlace extends Place {
  const PagePlace(this.page);

  final int page;

  @override
  List<Object?> get props => [page];
}

final class JuzPlace extends Place {
  const JuzPlace(this.juz);

  final int juz;

  @override
  List<Object?> get props => [juz];
}

final class NumberPlace extends Place {
  const NumberPlace(this.number);

  final int number;

  bool get isJuz => number <= 30;
  bool get isSurah => number <= 114;

  @override
  List<Object?> get props => [number];
}

final class OutOfRangePlace extends Place {
  const OutOfRangePlace({this.page = false});

  final bool page;

  @override
  List<Object?> get props => [page];
}

final class HadithPlace extends Place {
  const HadithPlace(this.bookSlug, this.number);

  final String bookSlug;
  final String number;

  @override
  List<Object?> get props => [bookSlug, number];
}
