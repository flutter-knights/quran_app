import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/surah/domain/entities/ayah_bound_entity.dart';
import 'package:quran_app/features/surah/domain/entities/normalized_rect.dart';
import 'package:quran_app/features/surah/presentation/utils/page_crop.dart';
import 'package:quran_app/features/surah/presentation/utils/reader_rules.dart';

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

  group('playbackScope', () {
    test('a range to the last ayah of a surah is surahEnd', () {
      expect(playbackScope(id(3, 7), id(3, 200)), PlaybackScope.surahEnd);
    });

    test('a range ending a page is pageEnd', () {
      expect(playbackScope(id(4, 176), id(5, 2)), PlaybackScope.pageEnd);
      expect(playbackScope(id(112, 1), id(114, 6)), PlaybackScope.pageEnd);
      expect(playbackScope(id(2, 6), id(2, 16)), PlaybackScope.pageEnd);
    });

    test('a page ending in a surah banner still ends on its last ayah', () {
      expect(playbackScope(id(2, 286), id(3, 200)), PlaybackScope.pageEnd);
      expect(playbackScope(id(3, 190), id(3, 200)), PlaybackScope.surahEnd);
    });

    test('a range ending mid-page is none', () {
      expect(playbackScope(id(2, 5), id(2, 20)), PlaybackScope.none);
      expect(playbackScope(null, null), PlaybackScope.none);
    });
  });

  group('pageBottomOf', () {
    test('is the lowest line of any ayah on the page', () {
      final ayahs = [
        AyahBoundEntity(
          ayah: id(2, 3),
          lines: const [NormalizedRect(x: 0, y: 0.1, w: 1, h: 0.05)],
        ),
        AyahBoundEntity(
          ayah: id(2, 4),
          lines: const [
            NormalizedRect(x: 0, y: 0.5, w: 1, h: 0.05),
            NormalizedRect(x: 0, y: 0.9, w: 1, h: 0.05),
          ],
        ),
      ];
      expect(pageBottomOf(ayahs), closeTo(0.95, 1e-9));
    });

    test('is null with no lines', () {
      expect(pageBottomOf(const []), isNull);
    });
  });

  group('lineBottomOf', () {
    test('is the lowest line edge of the ayah', () {
      final ayahs = [
        AyahBoundEntity(
          ayah: id(2, 3),
          lines: const [
            NormalizedRect(x: 0, y: 0.40, w: 1, h: 0.05),
            NormalizedRect(x: 0, y: 0.45, w: 1, h: 0.05),
          ],
        ),
      ];
      expect(lineBottomOf(ayahs, id(2, 3)), closeTo(0.5, 1e-9));
      expect(lineBottomOf(ayahs, id(2, 4)), isNull);
      expect(lineBottomOf(ayahs, null), isNull);
    });
  });

  group('leafSlide', () {
    test('a tall area leaves the page flush at the top', () {
      const area = Size(390, 651);
      expect(leafSlide(area: area, lineBottom: 0.5, overlay: 168), 0);
      expect(
        leafSlide(area: area, lineBottom: 0.8, overlay: 168),
        closeTo(46.06, 0.01),
      );
      expect(
        leafSlide(area: area, lineBottom: 1.0, overlay: 168),
        closeTo(168, 0.01),
      );
    });

    test('a wide area centres the page', () {
      const area = Size(390, 800);
      expect(
        leafSlide(area: area, lineBottom: 0.95, overlay: 168),
        closeTo(111.84, 0.01),
      );
      expect(leafSlide(area: area, lineBottom: 0.5, overlay: 168), 0);
    });
  });

  group('pageFit', () {
    const area = Size(390, 700);

    test('nothing moves when the cover clears the last line', () {
      expect(pageFit(area: area, pageTop: 0.06, pageBottom: 0.96, cover: 0), (
        slide: 0.0,
        scale: 1.0,
      ));
    });

    test('the page slides while the paper above the text lasts', () {
      final fit = pageFit(
        area: area,
        pageTop: 0.06,
        pageBottom: 0.96,
        cover: 10,
      );
      expect(fit.scale, 1);
      expect(fit.slide, greaterThan(0));
    });

    test('a tall cover eases the page smaller so both ends stay clear', () {
      const cover = 120.0;
      final fit = pageFit(
        area: area,
        pageTop: 0.06,
        pageBottom: 0.96,
        cover: cover,
      );
      const crop = PageCrop.window;
      final boxHeight = crop.boxHeightIn(area);
      final offset = (area.height - boxHeight) / 2;
      final top = offset + crop.toBoxY(0.06, boxHeight);
      final bottom = offset + crop.toBoxY(0.96, boxHeight);
      expect(fit.scale, lessThan(1));
      expect(fit.scale * top - fit.slide, closeTo(0, 1e-9));
      expect(
        fit.scale * bottom - fit.slide,
        closeTo(area.height - cover, 1e-9),
      );
    });
  });

  test('pageHeadroom measures the paper above a line inside the window', () {
    expect(
      pageHeadroom(area: const Size(390, 800), pageTop: 0.06),
      closeTo(46.90, 0.01),
    );
  });

  group('readerNotice', () {
    test('a jump origin wins', () {
      expect(
        readerNotice(jumpFrom: 50, downloadHintSurah: 3, hintSeen: false),
        const ReturnToPageNotice(50),
      );
      expect(
        readerNotice(jumpFrom: 50, hintSeen: true, audioError: true),
        const ReturnToPageNotice(50),
      );
    });

    test('the download hint comes next', () {
      expect(
        readerNotice(downloadHintSurah: 3, hintSeen: false),
        const DownloadHintNotice(3),
      );
    });

    test('an audio error hides the download hint', () {
      expect(
        readerNotice(downloadHintSurah: 3, hintSeen: true, audioError: true),
        isNull,
      );
      expect(
        readerNotice(downloadHintSurah: 3, hintSeen: false, audioError: true),
        const TapHintNotice(),
      );
    });

    test('the first-open hint shows until seen', () {
      expect(readerNotice(hintSeen: false), const TapHintNotice());
      expect(readerNotice(hintSeen: true), isNull);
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
}
