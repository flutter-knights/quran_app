import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_bookmark.dart';

class SavedHadith {
  const SavedHadith({required this.bookmark, this.hadith});

  final HadithBookmark bookmark;
  final Hadith? hadith;
}
