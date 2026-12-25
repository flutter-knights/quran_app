import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/ayah_share/domain/entities/reel_stop.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';

void main() {
  ReelStop stop({
    int surah = 18,
    int last = 12,
    int count = 3,
    int total = 29,
    ReelNext next = ReelNext.ready,
    int nextLength = 9,
  }) => reelStop(
    last: AyahIdentifier(surah: surah, ayah: last),
    count: count,
    total: Duration(seconds: total),
    next: next,
    nextLength: Duration(seconds: nextLength),
  );

  test('an ayah that fits can be added, to the last second', () {
    expect(stop(), ReelStop.none);
    expect(stop(total: 50, nextLength: 10), ReelStop.none);
  });

  test('an ayah that passes 60 seconds stops before it is tried', () {
    expect(stop(total: 50, nextLength: 11), ReelStop.tooLong);
    expect(stop(total: 60, nextLength: 1), ReelStop.tooLong);
  });

  test('ten ayat are the most, whatever the next one takes', () {
    for (final next in ReelNext.values) {
      expect(stop(count: 10, next: next), ReelStop.tenAyat);
    }
  });

  test('the last ayah of the surah ends the range', () {
    expect(stop(last: 110), ReelStop.surahEnd);
    expect(stop(last: 110, next: ReelNext.measuring), ReelStop.surahEnd);
    expect(stop(surah: 108, last: 3), ReelStop.surahEnd);
  });

  test('one ayah over 60 seconds says so before anything else', () {
    expect(
      stop(count: 1, total: 61, next: ReelNext.measuring),
      ReelStop.longVideo,
    );
  });

  test('an unmeasured or failed next ayah has its own reason', () {
    expect(stop(next: ReelNext.measuring), ReelStop.measuring);
    expect(stop(next: ReelNext.failed), ReelStop.audioFailed);
  });
}
