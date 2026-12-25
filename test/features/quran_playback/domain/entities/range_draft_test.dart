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
