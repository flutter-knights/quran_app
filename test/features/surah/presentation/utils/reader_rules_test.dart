import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/surah/domain/entities/ayah_bound_entity.dart';
import 'package:quran_app/features/surah/domain/entities/normalized_rect.dart';
import 'package:quran_app/features/surah/presentation/utils/reader_rules.dart';

import '../../mushaf_bounds_fixture.dart';

AyahIdentifier id(int s, int a) => AyahIdentifier(surah: s, ayah: a);

AyahBoundEntity bound(int s, int a, [double y = 0]) => AyahBoundEntity(
  ayah: id(s, a),
  lines: [NormalizedRect(x: 0, y: y, w: 1, h: 0.05)],
);

void main() {
  group('listenRange', () {
    test('a selected ayah listens to the end of its surah', () {
      final range = listenRange(selected: id(3, 7), ayahs: const []);
      expect(range?.start, id(3, 7));
      expect(range?.end, id(3, 200));
    });

    test('a selected banner starts at the first ayah', () {
      final range = listenRange(selected: id(5, 0), ayahs: const []);
      expect(range?.start, id(5, 1));
      expect(range?.end, id(5, 120));
    });

    test('with no selection the first real ayah on the page starts', () {
      final range = listenRange(
        ayahs: [bound(4, 176), bound(5, 0), bound(5, 1), bound(5, 2)],
      );
      expect(range?.start, id(4, 176));
      expect(range?.end, id(4, 176));
    });

    test('nothing selected and no bounds gives null', () {
      expect(listenRange(ayahs: const []), isNull);
    });
  });

  group('adjacentAyah', () {
    test('next stays in the surah', () {
      expect(adjacentAyah(id(3, 7), 1), id(3, 8));
    });

    test('next crosses into the next surah', () {
      expect(adjacentAyah(id(1, 7), 1), id(2, 1));
    });

    test('previous crosses back', () {
      expect(adjacentAyah(id(2, 1), -1), id(1, 7));
    });

    test('nothing before 1:1 or after 114:6', () {
      expect(adjacentAyah(id(1, 1), -1), isNull);
      expect(adjacentAyah(id(114, 6), 1), isNull);
    });

    test('a banner steps as ayah 1', () {
      expect(adjacentAyah(id(2, 0), 1), id(2, 2));
      expect(adjacentAyah(id(2, 0), -1), id(1, 7));
    });

    test('only a single step is accepted', () {
      expect(() => adjacentAyah(id(3, 7), 2), throwsAssertionError);
      expect(() => adjacentAyah(id(3, 7), 0), throwsAssertionError);
    });
  });

  group('gridSpanOf', () {
    test('counts the page lines an ayah stands on', () {
      expect(gridSpanOf(boundsOf(294), id(18, 10)), (first: 6, last: 7));
      expect(gridSpanOf(boundsOf(294), id(18, 40)), isNull);
    });
  });

  group('slideLines', () {
    test('an ayah above the cover stays where it is', () {
      expect(slideLines(first: 2, last: 4, covered: 7), 0);
      expect(slideLines(first: 7, last: 7, covered: 7), 0);
    });

    test('a covered ayah rises by whole lines', () {
      expect(slideLines(first: 9, last: 10, covered: 7), 3);
      expect(slideLines(first: 13, last: 14, covered: 7), 7);
    });

    test('a long ayah never slides past its own first line', () {
      expect(slideLines(first: 3, last: 14, covered: 7), 3);
      expect(slideLines(first: 0, last: 14, covered: 7), 0);
    });
  });

  group('surahTitles', () {
    test('finds the titles printed on a page', () {
      expect(surahTitles(604, boundsOf(604)), [
        (surah: 112, line: 0),
        (surah: 113, line: 4),
        (surah: 114, line: 9),
      ]);
      expect(surahTitles(294, boundsOf(294)), isEmpty);
      expect(surahTitles(293, boundsOf(293)), hasLength(1));
    });

    test('a title at the foot of a page belongs to the next surah', () {
      final foot = [
        for (var page = 1; page < 604; page++)
          for (final title in surahTitles(page, boundsOf(page)))
            if (title.line == 14) (page, title.surah),
      ];
      expect(foot, isNotEmpty);
      for (final (page, surah) in foot) {
        expect(boundsOf(page + 1).first.ayah.surah, surah);
      }
    });

    test('every surah has one title', () {
      final seen = [
        for (var page = 1; page <= 604; page++)
          for (final title in surahTitles(page, boundsOf(page))) title.surah,
      ];
      expect(seen, [for (var s = 1; s <= 114; s++) s]);
    });
  });
}
