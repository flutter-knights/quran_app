import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:quran_app/core/constants/prayers_list_constants.dart';
import 'package:quran_app/features/home/data/datasources/local/prayer_times_local_data_source.dart';
import 'package:quran_app/features/home/data/models/prayer_times_hive_model.dart';
import 'package:quran_app/features/home/domain/entities/prayer_times.dart';

class _AdapterOf140 extends TypeAdapter<PrayerTimesHiveModel> {
  @override
  final typeId = 0;

  @override
  PrayerTimesHiveModel read(BinaryReader reader) => throw UnimplementedError();

  @override
  void write(BinaryWriter writer, PrayerTimesHiveModel obj) {
    final fields = [
      obj.fajr,
      obj.sunrise,
      obj.dhuhr,
      obj.asr,
      obj.maghrib,
      obj.isha,
      obj.hijriMonth,
      obj.hijriWeekDay,
      obj.hijriYear,
      obj.hijriDay,
      obj.key,
      obj.enHijriMonth,
      obj.enHijriWeekDay,
    ];
    writer.writeByte(fields.length);
    for (final (i, field) in fields.indexed) {
      writer
        ..writeByte(i)
        ..write(field);
    }
  }
}

void main() {
  late Directory tempDir;
  late Box<PrayerTimesHiveModel> box;
  late PrayerTimesLocalDataSource ds;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('hive_test_');
    Hive.init(tempDir.path);
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(PrayerTimesHiveModelAdapter());
    }
  });

  setUp(() async {
    box = await Hive.openBox<PrayerTimesHiveModel>(
      'prayerTimesCache_test_${DateTime.now().microsecondsSinceEpoch}',
    );
    ds = PrayerTimesLocalDataSource(prayerTimesBox: box);
  });

  tearDown(() async => box.deleteFromDisk());

  tearDownAll(() async {
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  PrayerTimes mkEntry(String ddMMyyyy) => PrayerTimes(
    key: ddMMyyyy,
    timings: const {
      PrayerName.fajr: '04:00',
      PrayerName.sunrise: '05:30',
      PrayerName.dhuhr: '12:00',
      PrayerName.asr: '15:30',
      PrayerName.maghrib: '18:00',
      PrayerName.isha: '19:30',
    },
    date: Date(
      month: '1',
      weekDay: 'Mon',
      year: '1446',
      day: '1',
      enMonth: 'Muharram',
      enWeekDay: 'Mon',
      gregorianDate: ddMMyyyy,
    ),
  );

  String fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-${d.year}';

  test('times stored by 1.4.0 still open, without an offset', () async {
    Hive.registerAdapter(_AdapterOf140(), override: true);
    final old = await Hive.openBox<PrayerTimesHiveModel>('of140');
    await old.put('a', mkEntry('25-12-2026').toHive());
    await old.close();
    Hive.registerAdapter(PrayerTimesHiveModelAdapter(), override: true);
    final now = await Hive.openBox<PrayerTimesHiveModel>('of140');
    final kept = now.get('a')!.toEntity();
    expect(kept.timings, mkEntry('25-12-2026').timings);
    expect(kept.date.enMonth, 'Muharram');
    expect(kept.utcOffset, isNull);
    await now.put(
      'b',
      PrayerTimes(
        key: kept.key,
        timings: kept.timings,
        date: kept.date,
        utcOffset: 180,
      ).toHive(),
    );
    await now.close();
    final again = await Hive.openBox<PrayerTimesHiveModel>('of140');
    expect(again.get('b')!.toEntity().utcOffset, 180);
    await again.deleteFromDisk();
  });

  group('getCachedKeysForMonth', () {
    test('returns only keys whose month/year match', () async {
      await ds.cache([
        mkEntry('01-05-2029'),
        mkEntry('15-05-2029'),
        mkEntry('02-06-2029'),
      ]);

      final mayKeys = ds.getCachedKeysForMonth(year: 2029, month: 5);
      expect(mayKeys, containsAll(<String>['01-05-2029', '15-05-2029']));
      expect(mayKeys, isNot(contains('02-06-2029')));

      final juneKeys = ds.getCachedKeysForMonth(year: 2029, month: 6);
      expect(juneKeys, equals(<String>['02-06-2029']));

      final julyKeys = ds.getCachedKeysForMonth(year: 2029, month: 7);
      expect(julyKeys, isEmpty);
    });
  });

  group('isMonthCached', () {
    List<PrayerTimes> monthFrom(DateTime start, DateTime end) => [
      for (var d = start; !d.isAfter(end); d = d.add(const Duration(days: 1)))
        mkEntry(formatKey(date: d)),
    ];

    test('is true for the current month once past days are pruned', () async {
      final now = DateTime.now();
      final yesterday = DateTime(now.year, now.month, now.day - 1);
      final lastDay = DateTime(yesterday.year, yesterday.month + 1, 0);
      await ds.cache(monthFrom(yesterday, lastDay));

      expect(ds.isMonthCached(yesterday.year, yesterday.month), isTrue);
    });

    test('is false when a needed day is missing', () async {
      final now = DateTime.now();
      final yesterday = DateTime(now.year, now.month, now.day - 1);
      final lastDay = DateTime(yesterday.year, yesterday.month + 1, 0);
      await ds.cache(monthFrom(yesterday, lastDay));
      await box.delete(formatKey(date: lastDay));

      expect(ds.isMonthCached(yesterday.year, yesterday.month), isFalse);
    });

    test('is false for a future month with no entries', () {
      expect(ds.isMonthCached(2099, 1), isFalse);
    });
  });

  group('replaceAll', () {
    test('writes the new days and removes days not in the list', () async {
      final now = DateTime.now();
      final kept = fmt(now);
      final dropped = fmt(now.add(const Duration(days: 3)));
      final added = fmt(now.add(const Duration(days: 4)));
      await ds.cache([mkEntry(kept), mkEntry(dropped)]);

      await ds.replaceAll([mkEntry(kept), mkEntry(added)]);

      expect(box.keys, unorderedEquals([kept, added]));
    });
  });

  group('clearOldCache', () {
    test(
      'deletes entries strictly before yesterday (dd-MM-yyyy keys)',
      () async {
        final now = DateTime.now();
        final older = fmt(now.subtract(const Duration(days: 10)));
        final yesterday = fmt(now.subtract(const Duration(days: 1)));
        final today = fmt(now);

        await ds.cache([mkEntry(older), mkEntry(yesterday), mkEntry(today)]);

        expect(
          box.containsKey(older),
          isFalse,
          reason: 'entry older than yesterday should be removed',
        );
        expect(box.containsKey(yesterday), isTrue);
        expect(box.containsKey(today), isTrue);
      },
    );

    test('keeps entries from a future month', () async {
      final now = DateTime.now();
      final future = DateTime(now.year, now.month + 2, 5);
      await ds.cache([mkEntry(fmt(future))]);
      expect(box.containsKey(fmt(future)), isTrue);
    });
  });
}
