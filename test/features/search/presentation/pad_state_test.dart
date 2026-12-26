import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/search/presentation/utils/pad_state.dart';

void main() {
  final kahf = PadState.at(const AyahIdentifier(surah: 18, ayah: 10));

  PadState type(PadState pad, List<int> digits) =>
      digits.fold(pad, (pad, digit) => pad.press(digit));

  test('starts at a place with its page, waiting for an ayah', () {
    expect((kahf.surah, kahf.ayah, kahf.page), (18, 10, 294));
    expect(kahf.slot, PadSlot.ayah);
    expect(kahf.place, const AyahIdentifier(surah: 18, ayah: 10));
  });

  test('starts from the basmala as the first ayah', () {
    expect(PadState.at(const AyahIdentifier(surah: 18, ayah: 0)).ayah, 1);
  });

  test('the first digit replaces, the next ones add, the page follows', () {
    final pad = type(kahf, [1, 1, 0]);
    expect((pad.ayah, pad.page), (110, 304));
  });

  test('an ayah past the surah stays written and has no place', () {
    final pad = type(kahf, [1, 1, 1]);
    expect(pad.ayah, 111);
    expect(pad.place, isNull);
    expect(pad.delete().place, const AyahIdentifier(surah: 18, ayah: 11));
  });

  test('a fourth digit is not taken', () {
    expect(type(kahf, [1, 1, 0, 5]).ayah, 110);
  });

  test('deleting everything leaves no place', () {
    final pad = kahf.delete().delete();
    expect(pad.ayah, 0);
    expect(pad.place, isNull);
    expect(pad.press(5).place, const AyahIdentifier(surah: 18, ayah: 5));
  });

  test('a page moves the surah and the ayah to the first on it', () {
    final pad = type(kahf.select(PadSlot.page), [5, 0]);
    expect((pad.surah, pad.ayah, pad.page), (3, 1, 50));
  });

  test('a page out of range keeps its digits and the last surah', () {
    final pad = type(kahf.select(PadSlot.page), [6, 0, 5]);
    expect((pad.page, pad.place), (605, null));
    expect(pad.delete().page, 60);
  });

  test('going back to a slot starts it again', () {
    final pad = type(kahf, [2]).select(PadSlot.page).select(PadSlot.ayah);
    expect(pad.press(7).ayah, 7);
  });

  test('choosing a surah moves to its first ayah', () {
    final pad = kahf.select(PadSlot.surah).choose(2);
    expect((pad.surah, pad.ayah, pad.page, pad.slot), (2, 1, 2, PadSlot.ayah));
  });
}
