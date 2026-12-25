import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';

class HadithMatches {
  const HadithMatches({
    required this.total,
    required this.entries,
    this.hasMore = false,
    this.reordered = const [],
    this.words = const {},
  });

  final int total;
  final List<HadithEntry> entries;
  final bool hasMore;
  final List<HadithEntry> reordered;
  final Map<String, int> words;
}
