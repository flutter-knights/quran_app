import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/bookmarks/domain/entities/fasil_slot.dart';
import 'package:quran_app/features/bookmarks/domain/entities/place.dart';
import 'package:quran_app/features/bookmarks/presentation/utils/marker_rules.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';

import '../../place_fakes.dart';

void main() {
  const at = AyahIdentifier(surah: 18, ayah: 10);

  FasilSlot? suggest(List<Place> places) => suggestMarker(
    slots: {for (final p in places) p.slot!: p},
    at: at,
    page: 294,
  );

  Place mark(FasilSlot slot, int surah, int ayah, [int day = 1]) => fasilPlace(
    slot,
    AyahIdentifier(surah: surah, ayah: ayah),
    at: DateTime(2026, 11, day),
  );

  test('the first free فاصل when none is placed', () {
    expect(suggest([]), FasilSlot.wird);
  });

  test('the nearest فاصل at most 20 pages before', () {
    expect(
      suggest([mark(FasilSlot.wird, 17, 1), mark(FasilSlot.hifz, 18, 1)]),
      FasilSlot.hifz,
    );
  });

  test('a free one when every placed فاصل is far or after', () {
    expect(
      suggest([mark(FasilSlot.wird, 2, 1), mark(FasilSlot.hifz, 67, 1)]),
      FasilSlot.muraja,
    );
  });

  test('with none free, the nearest before however far', () {
    expect(
      suggest([
        mark(FasilSlot.wird, 2, 1),
        mark(FasilSlot.hifz, 3, 1),
        mark(FasilSlot.muraja, 67, 1),
      ]),
      FasilSlot.hifz,
    );
  });

  test('with all after, the last one moved', () {
    expect(
      suggest([
        mark(FasilSlot.wird, 67, 1),
        mark(FasilSlot.hifz, 68, 1, 9),
        mark(FasilSlot.muraja, 69, 1, 3),
      ]),
      FasilSlot.hifz,
    );
  });

  test('never the فاصل already on this ayah', () {
    expect(suggest([mark(FasilSlot.wird, 18, 10)]), FasilSlot.hifz);
    expect(
      suggest([for (final slot in FasilSlot.values) mark(slot, 18, 10)]),
      isNull,
    );
  });
}
