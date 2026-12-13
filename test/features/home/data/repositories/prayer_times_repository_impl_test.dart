import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/core/constants/prayers_list_constants.dart';
import 'package:quran_app/features/home/data/datasources/local/prayer_config_signature.dart';
import 'package:quran_app/features/home/data/datasources/local/prayer_times_local_data_source.dart'
    show PrayerTimesLocalDataSource, formatKey;
import 'package:quran_app/features/home/data/datasources/remote/prayer_time_remote_data_source.dart';
import 'package:quran_app/features/home/data/repositories/prayer_times_repository_impl.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/home/domain/entities/prayer_times.dart';

class _MockRemote extends Mock implements PrayerTimeRemoteDataSource {}

class _MockLocal extends Mock implements PrayerTimesLocalDataSource {}

class _MockStore extends Mock implements PrayerConfigSignatureStore {}

void main() {
  late _MockRemote remote;
  late _MockLocal local;
  late PrayerTimesRepositoryImpl repo;
  late Box box;
  late PrayerConfigSignatureStore store;

  setUpAll(() {
    registerFallbackValue(Location(latitude: 0, longitude: 0));
    registerFallbackValue(<PrayerTimes>[]);
  });

  setUp(() async {
    Hive.init(
      './.dart_tool/hive_test_${DateTime.now().microsecondsSinceEpoch}',
    );
    box = await Hive.openBox('prayerConfig_test');
    remote = _MockRemote();
    local = _MockLocal();
    store = PrayerConfigSignatureStore(box: box);
    repo = PrayerTimesRepositoryImpl(
      prayerTimeRemoteDataSource: remote,
      prayerTimesLocalDataSource: local,
      signatureStore: store,
    );
  });

  tearDown(() async => box.deleteFromDisk());

  final location = Location(latitude: 30.0, longitude: 31.2);
  final other = Location(latitude: 21.4, longitude: 39.8);

  String sigOf(Location at, {int method = 3, int school = 0}) =>
      buildPrayerConfigSignature(
        latitude: at.latitude,
        longitude: at.longitude,
        method: method,
        school: school,
      );

  Future<void> seed(Location at) => store.store(sigOf(at));

  String todayKey() => formatKey(date: DateTime.now());

  void stubRemote(Location at, Future<List<PrayerTimes>> Function() answer) {
    when(
      () => remote.getPrayerTimesList(
        at,
        method: any(named: 'method'),
        school: any(named: 'school'),
        year: any(named: 'year'),
        month: any(named: 'month'),
      ),
    ).thenAnswer((_) => answer());
  }

  void stubWrites() {
    when(() => local.replaceAll(any())).thenAnswer((_) async {});
    when(() => local.cache(any())).thenAnswer((_) async {});
  }

  PrayerTimes mk(String key, {String isha = '19:30'}) => PrayerTimes(
    key: key,
    timings: {
      PrayerName.fajr: '04:00',
      PrayerName.sunrise: '05:30',
      PrayerName.dhuhr: '12:00',
      PrayerName.asr: '15:30',
      PrayerName.maghrib: '18:00',
      PrayerName.isha: isha,
    },
    date: Date(
      month: '1',
      weekDay: 'Mon',
      year: '1446',
      day: '1',
      enMonth: 'Muharram',
      enWeekDay: 'Mon',
      gregorianDate: key,
    ),
  );

  group('getPrayerTimes', () {
    test(
      'after-Isha: returns tomorrow wholesale (key, date, timings all from tomorrow)',
      () async {
        final now = DateTime.now();
        final tomorrow = now.add(const Duration(days: 1));

        final String todayKey = formatKey(date: now);
        final String tomorrowKey = formatKey(date: tomorrow);

        // Today's object has Isha at 00:01 so that DateTime.now() is always after it.
        final todayObj = PrayerTimes(
          key: todayKey,
          timings: {
            PrayerName.fajr: '00:00',
            PrayerName.sunrise: '00:00',
            PrayerName.dhuhr: '00:00',
            PrayerName.asr: '00:00',
            PrayerName.maghrib: '00:00',
            PrayerName.isha: '00:01',
          },
          date: Date(
            month: '1',
            weekDay: 'Mon',
            year: '1446',
            day: '1',
            enMonth: 'Muharram',
            enWeekDay: 'Mon',
            gregorianDate: todayKey,
          ),
        );

        // Tomorrow's object has distinct timings and its own key/gregorianDate.
        final tomorrowObj = PrayerTimes(
          key: tomorrowKey,
          timings: {
            PrayerName.fajr: '04:15',
            PrayerName.sunrise: '05:45',
            PrayerName.dhuhr: '12:15',
            PrayerName.asr: '15:45',
            PrayerName.maghrib: '18:15',
            PrayerName.isha: '19:45',
          },
          date: Date(
            month: '2',
            weekDay: 'Tue',
            year: '1446',
            day: '2',
            enMonth: 'Muharram',
            enWeekDay: 'Tue',
            gregorianDate: tomorrowKey,
          ),
        );

        await seed(location);

        // getCached dispatches by date: today → todayObj, tomorrow → tomorrowObj.
        when(() => local.getCached(date: any(named: 'date'))).thenAnswer((inv) {
          final d = inv.namedArguments[#date] as DateTime;
          final isTomorrow =
              d.year == tomorrow.year &&
              d.month == tomorrow.month &&
              d.day == tomorrow.day;
          return isTomorrow ? tomorrowObj : todayObj;
        });

        final result = await repo.getPrayerTimes(location);

        final pt = result.getOrElse(() => throw Exception('Expected Right'));

        expect(
          pt.key,
          equals(tomorrowKey),
          reason: 'key must come from tomorrow, not today',
        );
        expect(
          pt.date.gregorianDate,
          equals(tomorrowKey),
          reason: 'gregorianDate must come from tomorrow',
        );
        expect(
          pt.timings[PrayerName.isha],
          equals('19:45'),
          reason: 'timings must come from tomorrow wholesale',
        );
      },
    );
  });

  group('replacing the cache', () {
    test(
      'a signature change with a failing remote keeps the cache and the old signature',
      () async {
        await seed(location);
        stubRemote(
          other,
          () async => throw DioException(requestOptions: RequestOptions()),
        );

        final result = await repo.getPrayerTimes(other);

        expect(result.isLeft(), isTrue);
        verifyNever(() => local.replaceAll(any()));
        verifyNever(() => local.cache(any()));
        expect(store.stored, sigOf(location));
      },
    );

    test(
      'a signature change that succeeds replaces the days, then stores the signature',
      () async {
        await seed(location);
        final fetched = [mk(todayKey())];
        stubRemote(other, () async => fetched);
        String? storedWhileReplacing;
        when(() => local.replaceAll(any())).thenAnswer((_) async {
          storedWhileReplacing = store.stored;
        });

        final result = await repo.getPrayerTimes(other);

        expect(result.isRight(), isTrue);
        verify(() => local.replaceAll(fetched)).called(1);
        verifyNever(() => local.cache(any()));
        expect(storedWhileReplacing, sigOf(location));
        expect(store.stored, sigOf(other));
      },
    );

    test(
      'a write failure after a signature change keeps the old signature',
      () async {
        await seed(location);
        stubRemote(other, () async => [mk(todayKey())]);
        when(() => local.replaceAll(any())).thenThrow(StateError('disk full'));

        final result = await repo.getPrayerTimes(other);

        expect(result.isLeft(), isTrue);
        verify(() => local.replaceAll(any())).called(1);
        expect(store.stored, sigOf(location));
      },
    );

    test('the write chain survives a write that throws', () async {
      final firstList = [mk(todayKey())];
      final secondList = [mk(todayKey())];
      stubRemote(location, () async => firstList);
      stubRemote(other, () async => secondList);
      when(
        () => local.replaceAll(firstList),
      ).thenThrow(StateError('disk full'));
      when(() => local.replaceAll(secondList)).thenAnswer((_) async {});

      final first = await repo.getPrayerTimes(location);
      final second = await repo.getPrayerTimes(other);

      expect(first.isLeft(), isTrue);
      expect(second.isRight(), isTrue);
      verify(() => local.replaceAll(secondList)).called(1);
      expect(store.stored, sigOf(other));
    });

    test(
      'a dropped write after Isha returns tomorrow\'s day from the fetched list',
      () async {
        stubWrites();
        final now = DateTime.now();
        final today = mk(formatKey(date: now), isha: '00:00');
        final tomorrow = mk(formatKey(date: now.add(const Duration(days: 1))));
        final fetched = [today, tomorrow];
        final gate = Completer<List<PrayerTimes>>();
        stubRemote(location, () => gate.future);
        stubRemote(other, () async => [mk(todayKey())]);

        final older = repo.getPrayerTimes(location);
        await repo.getPrayerTimes(other);
        gate.complete(fetched);
        final result = await older;

        expect(
          result.getOrElse(() => throw Exception('Expected Right')),
          tomorrow,
        );
        verifyNever(() => local.replaceAll(fetched));
      },
    );

    test(
      'an older fetch that finishes after a newer request writes nothing',
      () async {
        stubWrites();
        final listA = [mk(todayKey())];
        final listB = [mk(todayKey())];
        final gateA = Completer<List<PrayerTimes>>();
        stubRemote(location, () => gateA.future);
        stubRemote(other, () async => listB);

        final older = repo.getPrayerTimes(location);
        await repo.getPrayerTimes(other);
        gateA.complete(listA);
        final olderResult = await older;

        expect(olderResult.isRight(), isTrue);
        verify(() => local.replaceAll(listB)).called(1);
        verifyNever(() => local.replaceAll(listA));
        expect(store.stored, sigOf(other));
      },
    );

    test(
      'a re-request of the stored signature drops an older in-flight fetch for another signature',
      () async {
        stubWrites();
        await seed(location);
        when(
          () => local.getCached(date: any(named: 'date')),
        ).thenReturn(mk(todayKey()));
        final gate = Completer<List<PrayerTimes>>();
        stubRemote(other, () => gate.future);

        final older = repo.getPrayerTimes(other);
        final served = await repo.getPrayerTimes(location);
        gate.complete([mk(todayKey())]);
        final olderResult = await older;

        expect(served.isRight(), isTrue);
        expect(olderResult.isRight(), isTrue);
        verifyNever(() => local.replaceAll(any()));
        verifyNever(() => local.cache(any()));
        expect(store.stored, sigOf(location));
      },
    );

    test(
      'a pre-cache that finishes after a signature change writes nothing',
      () async {
        stubWrites();
        await seed(location);
        when(() => local.isMonthCached(2025, 7)).thenReturn(false);
        final preCached = [mk('01-07-2025')];
        final replaced = [mk(todayKey())];
        final gate = Completer<List<PrayerTimes>>();
        stubRemote(location, () => gate.future);
        stubRemote(other, () async => replaced);

        final preCache = repo.preCacheMonth(
          location: location,
          year: 2025,
          month: 7,
        );
        await repo.getPrayerTimes(other);
        gate.complete(preCached);

        expect(await preCache, isFalse);
        verifyNever(() => local.cache(preCached));
        verify(() => local.replaceAll(replaced)).called(1);
        expect(store.stored, sigOf(other));
      },
    );

    test(
      'a pre-cache that finishes after a newer request for another signature writes nothing',
      () async {
        stubWrites();
        await seed(location);
        when(() => local.isMonthCached(2025, 7)).thenReturn(false);
        final preCached = [mk('01-07-2025')];
        final gate = Completer<List<PrayerTimes>>();
        stubRemote(location, () => gate.future);
        stubRemote(
          other,
          () async => throw DioException(requestOptions: RequestOptions()),
        );

        final preCache = repo.preCacheMonth(
          location: location,
          year: 2025,
          month: 7,
        );
        await repo.getPrayerTimes(other);
        gate.complete(preCached);

        expect(await preCache, isFalse);
        verifyNever(() => local.cache(any()));
        expect(store.stored, sigOf(location));
      },
    );

    test(
      'a month-rollover fetch that finishes after a signature change writes nothing',
      () async {
        stubWrites();
        await seed(location);
        when(() => local.getCached(date: any(named: 'date'))).thenReturn(null);
        final rolledOver = [mk(todayKey())];
        final replaced = [mk(todayKey())];
        final gate = Completer<List<PrayerTimes>>();
        stubRemote(location, () => gate.future);
        stubRemote(other, () async => replaced);

        final rollover = repo.getPrayerTimes(location);
        await repo.getPrayerTimes(other);
        gate.complete(rolledOver);
        final rolloverResult = await rollover;

        expect(rolloverResult.isRight(), isTrue);
        verifyNever(() => local.cache(rolledOver));
        verify(() => local.replaceAll(replaced)).called(1);
        expect(store.stored, sigOf(other));
      },
    );

    test('cache writes run one at a time', () async {
      final firstList = [mk(todayKey())];
      final secondList = [mk(todayKey())];
      final firstStarted = Completer<void>();
      final firstWrite = Completer<void>();
      stubRemote(location, () async => firstList);
      stubRemote(other, () async => secondList);
      var replaces = 0;
      when(() => local.replaceAll(firstList)).thenAnswer((_) {
        replaces++;
        firstStarted.complete();
        return firstWrite.future;
      });
      when(() => local.replaceAll(secondList)).thenAnswer((_) async {
        replaces++;
      });

      final first = repo.getPrayerTimes(location);
      await firstStarted.future;
      final second = repo.getPrayerTimes(other);
      await pumpEventQueue();

      expect(replaces, 1);
      firstWrite.complete();
      await Future.wait([first, second]);

      verifyInOrder([
        () => local.replaceAll(firstList),
        () => local.replaceAll(secondList),
      ]);
      expect(store.stored, sigOf(other));
    });

    test(
      'a stored 1.2.1 signature for these inputs is current and today is read with no remote call',
      () async {
        await seed(location);
        when(
          () => local.getCached(date: any(named: 'date')),
        ).thenReturn(mk(todayKey()));

        final result = await repo.getPrayerTimes(location);

        expect(repo.isCurrent(location), isTrue);
        expect(result.isRight(), isTrue);
        verifyNever(
          () => remote.getPrayerTimesList(
            any(),
            method: any(named: 'method'),
            school: any(named: 'school'),
            year: any(named: 'year'),
            month: any(named: 'month'),
          ),
        );
        verifyNever(() => local.replaceAll(any()));
      },
    );
  });

  group('reads', () {
    test('isCurrent and cachedDayFor write nothing', () async {
      when(
        () => local.getCached(date: any(named: 'date')),
      ).thenReturn(mk(todayKey()));
      expect(repo.isCurrent(location), isFalse);

      await seed(location);

      expect(repo.isCurrent(location), isTrue);
      expect(repo.isCurrent(other), isFalse);
      expect(repo.isCurrent(location, method: 5), isFalse);
      expect(repo.isCurrent(location, school: 1), isFalse);
      expect(repo.cachedDayFor(DateTime.now()), isNotNull);
      verifyNever(() => local.cache(any()));
      verifyNever(() => local.replaceAll(any()));
      expect(store.stored, sigOf(location));
    });

    test('isCurrent is false when the stored signature cannot be read', () {
      final unreadable = _MockStore();
      when(() => unreadable.stored).thenThrow(HiveError('unreadable'));
      final guarded = PrayerTimesRepositoryImpl(
        prayerTimeRemoteDataSource: remote,
        prayerTimesLocalDataSource: local,
        signatureStore: unreadable,
      );

      expect(guarded.isCurrent(location), isFalse);
    });

    test('cachedDayFor is null when the cache read throws', () {
      when(
        () => local.getCached(date: any(named: 'date')),
      ).thenThrow(HiveError('unreadable'));

      expect(repo.cachedDayFor(DateTime.now()), isNull);
    });

    test('cachedDayFor returns tomorrow after Isha', () {
      final now = DateTime(2025, 7, 1, 21);
      final today = mk('01-07-2025');
      final tomorrow = mk('02-07-2025');
      when(() => local.getCached(date: any(named: 'date'))).thenAnswer((inv) {
        final key = formatKey(date: inv.namedArguments[#date] as DateTime);
        return {today.key: today, tomorrow.key: tomorrow}[key];
      });

      expect(repo.cachedDayFor(now), same(tomorrow));
      expect(repo.cachedDayFor(DateTime(2025, 7, 1, 12)), same(today));
    });
  });

  group('preCacheMonth', () {
    test('skips when isCurrent is false', () async {
      await seed(other);
      when(() => local.isMonthCached(2025, 7)).thenReturn(false);

      expect(
        await repo.preCacheMonth(location: location, year: 2025, month: 7),
        isFalse,
      );

      verifyNever(
        () => remote.getPrayerTimesList(
          any(),
          year: any(named: 'year'),
          month: any(named: 'month'),
          method: any(named: 'method'),
          school: any(named: 'school'),
        ),
      );
    });

    test('skips network when month is already fully cached', () async {
      await seed(location);
      when(() => local.isMonthCached(2025, 6)).thenReturn(true);

      expect(
        await repo.preCacheMonth(location: location, year: 2025, month: 6),
        isFalse,
      );

      verifyNever(
        () => remote.getPrayerTimesList(
          any(),
          year: any(named: 'year'),
          month: any(named: 'month'),
          method: any(named: 'method'),
          school: any(named: 'school'),
        ),
      );
    });

    test('fetches and caches when target month is missing', () async {
      await seed(location);
      when(() => local.isMonthCached(2025, 7)).thenReturn(false);
      when(
        () => remote.getPrayerTimesList(
          any(),
          year: any(named: 'year'),
          month: any(named: 'month'),
          method: any(named: 'method'),
          school: any(named: 'school'),
        ),
      ).thenAnswer((_) async => [mk('01-07-2025')]);
      when(() => local.cache(any())).thenAnswer((_) async {});

      expect(
        await repo.preCacheMonth(location: location, year: 2025, month: 7),
        isTrue,
      );

      verify(
        () => remote.getPrayerTimesList(
          location,
          year: 2025,
          month: 7,
          method: any(named: 'method'),
          school: any(named: 'school'),
        ),
      ).called(1);
      verify(() => local.cache(any())).called(1);
    });

    test('swallows DioException without throwing', () async {
      await seed(location);
      when(() => local.isMonthCached(2025, 7)).thenReturn(false);
      when(
        () => remote.getPrayerTimesList(
          any(),
          year: any(named: 'year'),
          month: any(named: 'month'),
          method: any(named: 'method'),
          school: any(named: 'school'),
        ),
      ).thenThrow(DioException(requestOptions: RequestOptions(path: '')));

      expect(
        await repo.preCacheMonth(location: location, year: 2025, month: 7),
        isFalse,
      );
    });
  });
}
