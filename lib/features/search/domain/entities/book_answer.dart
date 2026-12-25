import 'package:equatable/equatable.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';

class BookAnswer extends Equatable {
  const BookAnswer({
    this.total = 0,
    this.entries = const [],
    this.hasMore = false,
    this.pages = 1,
    this.reordered = const [],
    this.words = const {},
    this.failure,
  });

  final int total;
  final List<HadithEntry> entries;
  final bool hasMore;
  final int pages;
  final List<HadithEntry> reordered;
  final Map<String, int> words;
  final Failure? failure;

  @override
  List<Object?> get props => [
    total,
    entries,
    hasMore,
    pages,
    reordered,
    words,
    failure,
  ];
}
