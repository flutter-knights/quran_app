import 'dart:math';

import 'package:quran_app/core/constants/hadith_constants.dart';

class DailyHadithSelection {
  const DailyHadithSelection({
    required this.bookSlug,
    required this.hadithNumber,
  });

  final String bookSlug;
  final int hadithNumber;
}

class DailyHadithSelector {
  static const List<String> books = ['sahih-bukhari', 'sahih-muslim'];
  static String dateKey(DateTime date) {
    final utc = date.toUtc();
    final m = utc.month.toString().padLeft(2, '0');
    final d = utc.day.toString().padLeft(2, '0');
    return '${utc.year}-$m-$d';
  }

  static int _seed(String key, int attempt) {
    int hash = 0x811c9dc5;
    for (final code in key.codeUnits) {
      hash ^= code;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return (hash + attempt) & 0xFFFFFFFF;
  }

  static DailyHadithSelection select(DateTime date, {int attempt = 0}) {
    final rng = Random(_seed(dateKey(date), attempt));
    final book = books[rng.nextInt(books.length)];
    final count = HadithPagination.hadithCount(book);
    final number = count > 0 ? rng.nextInt(count) + 1 : 1;
    return DailyHadithSelection(bookSlug: book, hadithNumber: number);
  }
}
