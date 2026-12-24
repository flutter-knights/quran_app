import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/features/adhkar/domain/entities/adhkar_category.dart';
import 'package:quran_app/features/adhkar/domain/entities/adhkar_moment.dart';

import '../adhkar_fixture.dart';

void main() {
  AdhkarMoment at(int hour, int minute) => AdhkarMoment.at(
    DateTime(2026, 12, 24, hour, minute),
    cairoTimes.timings,
  )!;

  test('the current set follows the last prayer that has passed', () {
    expect(at(0, 30).currentSet, AdhkarCategoryId.sleep);
    expect(at(3, 0).currentSet, AdhkarCategoryId.sleep);
    expect(at(5, 13).currentSet, AdhkarCategoryId.morning);
    expect(at(9, 0).currentSet, AdhkarCategoryId.morning);
    expect(at(11, 52).currentSet, isNull);
    expect(at(14, 54).currentSet, isNull);
    expect(at(14, 55).currentSet, AdhkarCategoryId.evening);
    expect(at(17, 30).currentSet, AdhkarCategoryId.evening);
    expect(at(18, 45).currentSet, AdhkarCategoryId.sleep);
  });

  test('sunrise is not a prayer', () {
    expect(at(7, 0).prayer, PrayerName.fajr);
    expect(at(7, 0).lastPrayerAt, DateTime(2026, 12, 24, 5, 13));
    expect(at(7, 0).isAfterPrayer, isFalse);
  });

  test('the hour after a prayer is marked', () {
    expect(at(11, 52).isAfterPrayer, isTrue);
    expect(at(12, 51).isAfterPrayer, isTrue);
    expect(at(12, 52).isAfterPrayer, isFalse);
  });

  test('before dawn the last prayer is yesterday\'s isha', () {
    expect(at(0, 30).lastPrayerAt, DateTime(2026, 12, 23, 18, 45));
  });

  test('missing or unreadable times give no moment', () {
    expect(AdhkarMoment.at(DateTime(2026), const {}), isNull);
    expect(
      AdhkarMoment.at(DateTime(2026), const {PrayerName.fajr: 'soon'}),
      isNull,
    );
  });
}
