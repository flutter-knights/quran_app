import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/constants/hadith_constants.dart';
import 'package:quran_app/features/ahadith/data/datasources/local/ahadith_arabic_search_local_data_source.dart';
import 'package:quran_app/features/ahadith/data/models/hadith_book_model.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';

import '../hadith_fixture.dart';

void main() {
  for (final slug in hadithBookSlugs) {
    group(slug, () {
      late Map<String, ArabicIndexEntry> source;
      late HadithBook book;

      setUpAll(() {
        source = decodeArabicIndex(
          File('assets/json/ahadith/$slug.json.xz').readAsBytesSync(),
        );
        book = bookOf(slug);
      });

      test('has every hadith of the source, once, in its kitab and grade', () {
        expect(book.count, source.length);
        expect(book.count, HadithPagination.hadithCount(slug));
        expect(book.entries, hasLength(source.length));
        expect({for (final e in book.entries) e.number}, source.keys.toSet());
        for (final entry in book.entries) {
          final from = source[entry.number]!;
          expect(entry.kitabId, from.chapterId, reason: entry.number);
          expect(entry.grade, from.status, reason: entry.number);
        }
      });

      test('places every hadith on its page of the source', () {
        final places = {for (final (i, n) in source.keys.indexed) n: i};
        for (final entry in book.entries) {
          expect(entry.page, places[entry.number]! ~/ 100 + 1);
        }
      });

      test('counts each kitab and each grade as the source does', () {
        for (final kitab in book.kutub) {
          final inKitab = source.values.where((e) => e.chapterId == kitab.id);
          expect(kitab.count, inKitab.length);
          for (final grade in HadithStatus.values) {
            expect(
              kitab.countOf(grade),
              inKitab.where((e) => e.status == grade).length,
            );
          }
        }
        expect(book.countOf(), source.length);
      });
    });
  }

  test('the books hold 368 kutub', () {
    expect(
      [for (final book in hadithCatalog.books) book.kutub.length],
      [99, 56, 50, 43, 39, 52, 29],
    );
  });

  test('only four names are corrected, all in Bukhari', () {
    expect(kitabNameCorrections.keys, ['sahih-bukhari']);
    expect(
      {
        for (final number in [1, 11, 59, 98])
          number: bukhari.kutub
              .firstWhere((k) => k.number == number)
              .chapter
              .chapterArabic,
      },
      {
        1: 'بدء الوحي',
        11: 'الأذان (صفة الصلاة)',
        59: 'الجزية والموادعة',
        98: 'الاعتصام بالكتاب والسنة',
      },
    );
  });
}
