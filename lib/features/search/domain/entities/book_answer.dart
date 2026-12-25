import 'package:equatable/equatable.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_matches.dart';

class BookAnswer extends Equatable {
  const BookAnswer({
    this.total = 0,
    this.entries = const [],
    this.hasMore = false,
    this.pages = 1,
    this.reordered = const [],
    this.words = const {},
    this.failure,
    this.pageFailure,
  });

  final int total;
  final List<HadithEntry> entries;
  final bool hasMore;
  final int pages;
  final List<HadithEntry> reordered;
  final Map<String, int> words;
  final Failure? failure;
  final Failure? pageFailure;

  BookAnswer nextPage({HadithMatches? found, Failure? failure}) => BookAnswer(
    total: total,
    entries: found == null ? entries : {...entries, ...found.entries}.toList(),
    hasMore: found?.hasMore ?? hasMore,
    pages: found == null ? pages : pages + 1,
    pageFailure: failure,
  );

  @override
  List<Object?> get props => [
    total,
    entries,
    hasMore,
    pages,
    reordered,
    words,
    failure,
    pageFailure,
  ];
}
