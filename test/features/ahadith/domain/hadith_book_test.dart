import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/services/kitab_search.dart';

import '../hadith_fixture.dart';

void main() {
  group('finding a hadith', () {
    test('by a number inside a group', () {
      for (final number in ['299', '300', '301', '299, 300, 301']) {
        expect(bukhari.entryOf(number)?.number, '299, 300, 301');
      }
      expect(bukhari.entryOf('299')!.numbers, [299, 300, 301]);
    });

    test('its own entry wins over a group that repeats its number', () {
      expect(bukhari.entryOf('537')!.number, '537');
      expect(bukhari.entryOf('536')!.number, '536, 537');
    });

    test('is nothing for a number the book does not have', () {
      expect(bukhari.entryOf('99999'), isNull);
      expect(bookOf('mishkat').entryOf('1'), isNull);
    });
  });

  group('next and previous', () {
    test('stay in the kitab', () {
      final ten = bukhari.entryOf('10')!;
      expect(bukhari.next(ten)!.number, '11');
      expect(bukhari.previous(ten)!.number, '9');
    });

    test('step over a group as one', () {
      final group = bukhari.entryOf('300')!;
      expect(bukhari.previous(group)!.number, '298');
      expect(bukhari.next(group)!.number, '302');
    });

    test('cross into the next kitab and back', () {
      final last = bukhari.entryOf('58')!;
      final first = bukhari.next(last)!;
      expect(first.number, '59');
      expect(bukhari.kitabOf(first)!.number, 3);
      expect(bukhari.previous(first), last);
    });

    test('end at both ends of the book', () {
      expect(bukhari.previous(bukhari.entries.first), isNull);
      expect(bukhari.next(bukhari.entries.last), isNull);
    });

    test('follow the filter, across kutub', () {
      final weak = ibnMajah.entriesOf(grade: HadithStatus.daeef);
      expect(weak, hasLength(1103));
      for (var i = 1; i < weak.length; i++) {
        expect(ibnMajah.next(weak[i - 1], grade: HadithStatus.daeef), weak[i]);
        expect(
          ibnMajah.previous(weak[i], grade: HadithStatus.daeef),
          weak[i - 1],
        );
      }
    });

    test('are in order by number inside a kitab', () {
      for (final book in hadithCatalog.books) {
        for (final kitab in book.kutub) {
          final numbers = [
            for (final e in book.entriesOf(kitabId: kitab.id)) e.numbers.first,
          ];
          expect(numbers, [...numbers]..sort(), reason: book.slug);
        }
      }
    });
  });

  group('counts', () {
    test('by kitab and grade', () {
      final funerals = ibnMajah.kutub.firstWhere((k) => k.number == 8);
      expect(funerals.count, 205);
      expect(funerals.countOf(HadithStatus.sahih), 130);
      expect(funerals.countOf(HadithStatus.daeef), 75);
      expect(
        ibnMajah.countOf(kitabId: funerals.id, grade: HadithStatus.daeef),
        75,
      );
      expect(ibnMajah.countOf(grade: HadithStatus.daeef), 1103);
    });

    test('a book lists only the grades it has', () {
      expect(bukhari.grades, [HadithStatus.sahih]);
      expect(ibnMajah.grades, [HadithStatus.sahih, HadithStatus.daeef]);
      expect(bookOf('abu-dawood').grades, HadithStatus.values);
    });
  });

  group('a grade name', () {
    test('is read in every spelling of the source', () {
      expect(HadithStatus.parse('Sahih'), HadithStatus.sahih);
      expect(HadithStatus.parse('Hasan'), HadithStatus.hasan);
      expect(HadithStatus.parse('Da`eef'), HadithStatus.daeef);
      expect(HadithStatus.parse('daeef'), HadithStatus.daeef);
    });

    test('is unknown and never weak when the source says something else', () {
      for (final value in [null, '', 'unknown', 'Mawquf', 7]) {
        expect(HadithStatus.parse(value), isNull);
      }
    });
  });

  group('kitab search', () {
    List<int> found(String query) => [
      for (final kitab in searchKutub(bukhari.kutub, query)) kitab.number,
    ];

    test('ignores hamza, marks, ta marbuta and kaf shapes', () {
      expect(found('الايمان'), contains(2));
      expect(found('الإيمَان'), contains(2));
      expect(found('الاذان'), containsAll([10, 11]));
      expect(found('الجزيه'), [59]);
      expect(found('بدء'), contains(1));
      expect(found('بد'), contains(1));
    });

    test('ignores brackets, commas and dashes', () {
      for (final book in hadithCatalog.books) {
        for (final kitab in book.kutub) {
          for (final name in [
            kitab.chapter.chapterArabic,
            kitab.chapter.chapterEnglish,
          ]) {
            final typed = name.replaceAll(RegExp(r'[(),\-]+ *| +(?=,)'), ' ');
            expect(searchKutub(book.kutub, typed), contains(kitab));
            expect(searchKutub(book.kutub, '«$name»'), contains(kitab));
          }
        }
      }
    });

    test('takes a kitab number in either digits', () {
      expect(found('٢').first, 2);
      expect(found('2'), found('٢'));
      expect(found('99'), [99]);
      expect(found('603'), isEmpty);
    });

    test('takes an English name', () {
      expect(found('belief'), contains(2));
    });

    test('gives everything for no words and nothing for other words', () {
      expect(found('  '), hasLength(99));
      expect(found('قسطلان'), isEmpty);
    });
  });

  test('a hadith number is read in Arabic, Persian or Latin digits', () {
    expect(hadithNumberIn(' ٦٠٣ '), '603');
    expect(hadithNumberIn('۶۰۳'), '603');
    expect(hadithNumberIn('0603'), '603');
    expect(hadithNumberIn('الأذان'), isNull);
    expect(hadithNumberIn('-3'), isNull);
    expect(hadithNumberIn(''), isNull);
  });
}
