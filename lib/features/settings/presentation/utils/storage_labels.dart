import 'package:flutter/widgets.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/counted.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book_space.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_names.dart';

const _kb = 1024;
const _mb = _kb * 1024;
const _gb = _mb * 1024;

String sizeLabel(BuildContext context, int bytes) {
  final s = PendingS.of(context);
  if (bytes >= _gb) {
    final size = (bytes / _gb).toStringAsFixed(1).toLocalized(context);
    return s.storage_gb(context.isArabic ? size.replaceAll('.', '٫') : size);
  }
  if (bytes < _mb)
    return s.storage_kb((bytes / _kb).ceil().toLocalized(context));
  return switch ((bytes / _mb).round()) {
    1 => s.storage_mbOne,
    2 => s.storage_mbTwo,
    final size => s.storage_mb(size.toLocalized(context)),
  };
}

String booksSummary(BuildContext context, List<HadithBookSpace> books) {
  final s = PendingS.of(context);
  final whole = books.where((book) => book.complete).toList();
  final part = books.where((book) => !book.complete).toList();
  final texts = [
    if (whole.isNotEmpty)
      switch (whole.length) {
        1 => s.storage_bookWholeName(
          hadithBookTitle(context, whole.single.bookSlug),
        ),
        2 => s.storage_booksWholeTwo,
        final count => s.storage_booksWhole(Counted.book.of(context, count)),
      },
    if (part.isNotEmpty)
      switch (part.length) {
        1 => s.storage_bookPartName(
          hadithBookTitle(context, part.single.bookSlug),
        ),
        2 => s.storage_booksPartTwo,
        final count => s.storage_booksPart(Counted.book.of(context, count)),
      },
  ];
  return texts.length == 2 ? s.storage_both(texts[0], texts[1]) : texts.single;
}
