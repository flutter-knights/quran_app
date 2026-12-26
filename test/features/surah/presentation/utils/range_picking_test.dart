import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/quran_playback/domain/entities/range_draft.dart';
import 'package:quran_app/features/surah/presentation/utils/range_picking.dart';

import '../../../quran_playback/playback_fakes.dart';

void main() {
  late RangePicking picking;
  (int, int) ends() =>
      (picking.value!.draft.start.ayah, picking.value!.draft.end.ayah);

  setUp(
    () =>
        picking = RangePicking()
          ..begin(RangeDraft(start: id(18, 10), end: id(18, 13), eachAyah: 5)),
  );

  test('a dragged end moves itself, also past the other one', () {
    picking.moveStart(id(18, 12));
    expect(ends(), (12, 13));
    picking.moveStart(id(18, 15));
    expect(ends(), (15, 15));
    picking.moveEnd(id(18, 11));
    expect(ends(), (15, 15));
    picking.moveEnd(id(18, 16));
    expect(ends(), (15, 16));
    expect(picking.value!.draft.eachAyah, 5);
  });

  test('another surah is said until the next good touch', () {
    picking.touch(id(19, 1));
    expect(ends(), (10, 110));
    expect(picking.value!.outside, isTrue);
    picking.moveEnd(id(17, 111));
    expect(picking.value!.outside, isTrue);
    expect(ends().$1, 1);
    picking.touch(id(18, 100));
    expect(picking.value!.outside, isFalse);
  });

  test('a surah title touched in a passage over two surahs is its first '
      'ayah', () {
    picking
      ..begin(RangeDraft(start: id(112, 1), end: id(114, 6)))
      ..touch(id(113, 0));
    expect(picking.value!.draft.start, id(113, 1));
    expect(picking.value!.draft.end, id(113, 1));
  });

  test('nothing moves after the end', () {
    picking
      ..end()
      ..touch(id(18, 4));
    expect(picking.value, isNull);
  });
}
