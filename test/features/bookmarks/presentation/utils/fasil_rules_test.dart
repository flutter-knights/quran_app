import 'package:flutter_test/flutter_test.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/features/bookmarks/domain/entities/fasil_slot.dart';
import 'package:quran_app/features/bookmarks/domain/entities/place.dart';
import 'package:quran_app/features/bookmarks/presentation/utils/fasil_rules.dart';
import 'package:quran_app/features/surah/presentation/utils/page_crop.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';

Place place(FasilSlot slot, int surah, int ayah, {int day = 1}) => Place(
  id: slot.name,
  ayah: AyahIdentifier(surah: surah, ayah: ayah),
  page: quran.getPageNumber(surah, ayah),
  slot: slot,
  createdAt: DateTime(2026, 1, day),
  updatedAt: DateTime(2026, 1, day),
);

AyahIdentifier at(int surah, int ayah) =>
    AyahIdentifier(surah: surah, ayah: ayah);

void main() {
  group('chooserPreselect', () {
    test('the slot on this page wins', () {
      final slots = {
        FasilSlot.hifz: place(FasilSlot.hifz, 3, 6),
        FasilSlot.wird: place(FasilSlot.wird, 2, 5),
      };
      expect(
        chooserPreselect(slots: slots, page: 50, at: at(3, 10)),
        FasilSlot.hifz,
      );
    });

    test('two on this page: the last at or before the ayah', () {
      final slots = {
        FasilSlot.wird: place(FasilSlot.wird, 3, 4),
        FasilSlot.hifz: place(FasilSlot.hifz, 3, 6),
      };
      expect(
        chooserPreselect(slots: slots, page: 50, at: at(3, 5)),
        FasilSlot.wird,
      );
      expect(
        chooserPreselect(slots: slots, page: 50, at: at(3, 7)),
        FasilSlot.hifz,
      );
      expect(
        chooserPreselect(slots: slots, page: 50, at: at(3, 2)),
        FasilSlot.wird,
      );
    });

    test('two on one ayah: the later slot wins whatever the map order', () {
      final wirdFirst = {
        FasilSlot.wird: place(FasilSlot.wird, 3, 6),
        FasilSlot.hifz: place(FasilSlot.hifz, 3, 6),
      };
      final hifzFirst = {
        FasilSlot.hifz: place(FasilSlot.hifz, 3, 6),
        FasilSlot.wird: place(FasilSlot.wird, 3, 6),
      };
      for (final slots in [wirdFirst, hifzFirst]) {
        expect(
          chooserPreselect(slots: slots, page: 50, at: at(3, 10)),
          FasilSlot.hifz,
        );
      }
    });

    test('a slot already on the ayah is skipped', () {
      final slots = {
        FasilSlot.wird: place(FasilSlot.wird, 3, 4),
        FasilSlot.hifz: place(FasilSlot.hifz, 3, 6),
      };
      expect(
        chooserPreselect(slots: slots, page: 50, at: at(3, 6)),
        FasilSlot.wird,
      );
      expect(
        chooserPreselect(
          slots: {FasilSlot.hifz: place(FasilSlot.hifz, 3, 6)},
          page: 50,
          at: at(3, 6),
        ),
        FasilSlot.wird,
      );
    });

    test('else the nearest preceding', () {
      final slots = {
        FasilSlot.wird: place(FasilSlot.wird, 2, 5),
        FasilSlot.hifz: place(FasilSlot.hifz, 2, 102),
      };
      expect(
        chooserPreselect(slots: slots, page: 50, at: at(3, 7)),
        FasilSlot.hifz,
      );
    });

    test('else the last used', () {
      final slots = {
        FasilSlot.wird: place(FasilSlot.wird, 5, 1),
        FasilSlot.hifz: place(FasilSlot.hifz, 10, 1, day: 2),
      };
      expect(
        chooserPreselect(slots: slots, page: 2, at: at(2, 5)),
        FasilSlot.hifz,
      );
    });

    test('nothing placed gives wird', () {
      expect(
        chooserPreselect(slots: const {}, page: 2, at: at(2, 5)),
        FasilSlot.wird,
      );
    });
  });

  group('layoutTailTops', () {
    test('a lone tab keeps its place', () {
      expect(layoutTailTops([200], pageHeight: 700), [200]);
    });

    test('a tab stays below the cluster', () {
      expect(layoutTailTops([10], pageHeight: 700), [56]);
    });

    test('tabs on one line stack', () {
      expect(layoutTailTops([200, 200], pageHeight: 700), [200, 288]);
      expect(layoutTailTops([200, 230, 250], pageHeight: 700), [200, 288, 376]);
    });

    test('the stack is pushed up from the page bottom', () {
      expect(layoutTailTops([650, 650], pageHeight: 700), [524, 612]);
    });
  });

  group('pagePreselect', () {
    Place at(FasilSlot slot, int ayah, int page) => Place(
      id: '${slot.name}$ayah',
      ayah: AyahIdentifier(surah: 2, ayah: ayah),
      page: page,
      slot: slot,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );
    const anchor = AyahIdentifier(surah: 2, ayah: 100);

    test('no ribbons suggests الورد', () {
      expect(
        pagePreselect(slots: const {}, page: 15, anchor: anchor),
        FasilSlot.wird,
      );
    });

    test('ribbons on the page are skipped for the first unset slot', () {
      expect(
        pagePreselect(
          slots: {FasilSlot.wird: at(FasilSlot.wird, 101, 15)},
          page: 15,
          anchor: anchor,
        ),
        FasilSlot.hifz,
      );
    });

    test('the ribbon just behind the page is advanced', () {
      expect(
        pagePreselect(
          slots: {
            FasilSlot.wird: at(FasilSlot.wird, 40, 6),
            FasilSlot.hifz: at(FasilSlot.hifz, 90, 14),
            FasilSlot.muraja: at(FasilSlot.muraja, 101, 15),
          },
          page: 15,
          anchor: anchor,
        ),
        FasilSlot.hifz,
      );
    });

    test('every ribbon on the page suggests nothing', () {
      expect(
        pagePreselect(
          slots: {for (final slot in FasilSlot.values) slot: at(slot, 101, 15)},
          page: 15,
          anchor: anchor,
        ),
        isNull,
      );
    });
  });

  group('FasilGeometry', () {
    test('at 40 px the ribbons fit the margin, 12 px apart', () {
      const g = FasilGeometry(40);
      expect(g.ribbonWidth, closeTo(9.6, 0.001));
      expect(g.ribbonOffset(FasilSlot.wird), closeTo(1.6, 0.001));
      expect(g.ribbonOffset(FasilSlot.hifz), closeTo(13.6, 0.001));
      expect(g.ribbonOffset(FasilSlot.muraja), closeTo(25.6, 0.001));
    });

    test('a wide margin caps at 12 px ribbons 14 px apart', () {
      const g = FasilGeometry(100);
      expect(g.ribbonWidth, 12);
      expect(g.labelWidth, 22);
      expect(g.ribbonOffset(FasilSlot.wird), 4);
      expect(g.ribbonOffset(FasilSlot.hifz), 18);
      expect(g.ribbonOffset(FasilSlot.muraja), 32);
    });

    test('everything stays inside the margin on any page width', () {
      for (final width in [240.0, 320.0, 360.0, 412.0, 600.0, 1000.0]) {
        for (final textLeft in [null, 0.0733, 0.1, 0.2]) {
          final g = FasilGeometry.forPage(
            toBoxX: (x) => PageCrop.window.toBoxX(x, width),
            textLeft: textLeft,
          );
          expect(g.margin, lessThanOrEqualTo(width * fasilMaxTextLeft));
          for (final slot in FasilSlot.values) {
            expect(
              g.ribbonOffset(slot) + g.ribbonWidth,
              lessThanOrEqualTo(g.margin),
            );
            expect(
              g.labelOffset(slot) + g.labelWidth,
              lessThanOrEqualTo(g.margin),
            );
          }
        }
      }
    });

    test('the margin runs from the window edge to the page text edge', () {
      const crop = PageCrop.window;
      expect(
        FasilGeometry.forPage(
          toBoxX: (x) => crop.toBoxX(x, 360),
          textLeft: 0.08,
        ).margin,
        closeTo(crop.toBoxX(0.08, 360), 0.001),
      );
      expect(
        FasilGeometry.forPage(toBoxX: (x) => crop.toBoxX(x, 360)).margin,
        closeTo(crop.toBoxX(fasilDefaultTextLeft, 360), 0.001),
      );
      expect(
        FasilGeometry.forPage(
          toBoxX: (x) => crop.toBoxX(x, 360),
          textLeft: 0.3,
        ).margin,
        closeTo(crop.toBoxX(fasilMaxTextLeft, 360), 0.001),
      );
      expect(
        FasilGeometry.forPage(
          toBoxX: (x) => crop.toBoxX(x, 412),
          textLeft: 160 / 1536,
        ).margin,
        closeTo(88 * 412 / 1392, 0.001),
      );
      expect(
        FasilGeometry.forPage(
          toBoxX: (x) => crop.toBoxX(x, 360),
          textLeft: 0.02,
        ).margin,
        0,
      );
    });
  });

  group('fasilTails', () {
    Place at(FasilSlot slot, int surah, int ayah, int page) => Place(
      id: '${slot.name}$ayah',
      ayah: AyahIdentifier(surah: surah, ayah: ayah),
      page: page,
      slot: slot,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

    double? bottomOf(AyahIdentifier a) => switch (a.ayah) {
      1 => 0.10,
      2 => 0.50,
      _ => null,
    };

    test('keeps only this page and ayat that have a line', () {
      final tails = fasilTails(
        places: [
          at(FasilSlot.wird, 2, 1, 2),
          at(FasilSlot.hifz, 2, 2, 3),
          at(FasilSlot.muraja, 2, 9, 2),
        ],
        page: 2,
        pageHeight: 1000,
        toBoxY: (y) => y * 1000,
        firstLineBottom: bottomOf,
      );
      expect(tails.map((t) => t.place.slot), [FasilSlot.wird]);
    });

    test(
      'hangs each tail so it ends at the line bottom, below the cluster',
      () {
        final tails = fasilTails(
          places: [at(FasilSlot.wird, 2, 2, 2), at(FasilSlot.hifz, 2, 1, 2)],
          page: 2,
          pageHeight: 1000,
          toBoxY: (y) => y * 1000,
          firstLineBottom: bottomOf,
        );
        expect(tails.map((t) => t.place.slot), [
          FasilSlot.hifz,
          FasilSlot.wird,
        ]);
        expect(tails[0].top, fasilClusterHeight);
        expect(tails[1].top, 500 - fasilTailHeight);
      },
    );

    test('the line bottom reaches the box through toBoxY', () {
      final tails = fasilTails(
        places: [at(FasilSlot.wird, 2, 2, 2)],
        page: 2,
        pageHeight: 1000,
        toBoxY: (y) => y * 1000 - 100,
        firstLineBottom: bottomOf,
      );
      expect(tails.single.top, 400 - fasilTailHeight);
    });

    test('two tails on one ayah stack in slot order', () {
      final tails = fasilTails(
        places: [at(FasilSlot.hifz, 2, 2, 2), at(FasilSlot.wird, 2, 2, 2)],
        page: 2,
        pageHeight: 1000,
        toBoxY: (y) => y * 1000,
        firstLineBottom: bottomOf,
      );
      expect(tails.map((t) => t.place.slot), [FasilSlot.wird, FasilSlot.hifz]);
      expect(tails[1].top, tails[0].top + fasilTailHeight);
    });

    test('nothing placed gives no tails', () {
      expect(
        fasilTails(
          places: const [],
          page: 2,
          pageHeight: 1000,
          toBoxY: (y) => y * 1000,
          firstLineBottom: bottomOf,
        ),
        isEmpty,
      );
    });
  });
}
