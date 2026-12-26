import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/quran_playback/domain/entities/range_draft.dart';

import '../../playback_fakes.dart';

void main() {
  final draft = RangeDraft(start: id(18, 10), end: id(18, 13));

  test('counts ayat and recitations', () {
    final many = draft.copyWith(eachAyah: 5, passage: 3);
    expect(many.ayahCount, 4);
    expect(many.total, 60);
    expect(many.withEndless(RepeatTarget.range).total, isNull);
    expect(many.withEndless(RepeatTarget.range).withEndless(null).total, 60);
  });

  test('counts across surahs', () {
    final crossing = RangeDraft(start: id(17, 105), end: id(18, 4));
    expect(crossing.crossesSurahs, isTrue);
    expect(crossing.ayahCount, 11);
    expect(RangeDraft(start: id(17, 1), end: id(19, 2)).ayahCount, 223);
  });

  test('an end below the start moves to the start', () {
    expect(draft.withEnd(3).end, id(18, 10));
    expect(draft.withStart(40).start, id(18, 40));
    expect(draft.withStart(40).end, id(18, 40));
  });

  test('numbers beyond the surah stop at its last ayah', () {
    expect(draft.withEnd(500).end, id(18, 110));
    expect(draft.withStart(500).start, id(18, 110));
    expect(draft.withStart(0).start, id(18, 1));
  });

  test('a touch moves the nearest end', () {
    RangeDraft touch(int ayah) => draft.touch(id(18, ayah));
    expect(touch(8), draft.copyWith(start: id(18, 8)));
    expect(touch(11), draft.copyWith(start: id(18, 11)));
    expect(touch(12), draft.copyWith(end: id(18, 12)));
    expect(touch(20), draft.copyWith(end: id(18, 20)));
    final one = draft.withEnd(10);
    expect(one.touch(id(18, 9)), one.copyWith(start: id(18, 9)));
    expect(one.touch(id(18, 11)), one.copyWith(end: id(18, 11)));
  });

  test('a touch in another surah stops at the edge of this one', () {
    expect(draft.touch(id(19, 3)), draft.copyWith(end: id(18, 110)));
    expect(draft.touch(id(17, 100)), draft.copyWith(start: id(18, 1)));
  });

  test('a touch on a passage across surahs starts again from the ayah', () {
    final crossing = RangeDraft(
      start: id(17, 105),
      end: id(18, 4),
      eachAyah: 5,
    ).touch(id(18, 2));
    expect((crossing.start, crossing.end), (id(18, 2), id(18, 2)));
    expect(crossing.eachAyah, 5);
  });

  test('knows what is inside', () {
    expect(draft.contains(id(18, 10)), isTrue);
    expect(draft.contains(id(18, 14)), isFalse);
    expect(draft.contains(id(17, 11)), isFalse);
  });

  test('whole surah and whole page', () {
    expect(draft.isWholeSurah, isFalse);
    expect(draft.wholeSurah().isWholeSurah, isTrue);
    expect(draft.wholeSurah().end, id(18, 110));
    expect(draft.wholePage(1).start, id(1, 1));
    expect(draft.wholePage(1).end, id(1, 7));
    final crossing = draft.wholePage(604);
    expect(crossing.start, id(112, 1));
    expect(crossing.end, id(114, 6));
  });

  test('counts stay between 1 and 99', () {
    expect(draft.copyWith(eachAyah: 0).eachAyah, 1);
    expect(draft.copyWith(passage: 120).passage, 99);
  });
}
