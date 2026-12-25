import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/adhkar/domain/entities/adhkar_category.dart';
import 'package:quran_app/features/adhkar/domain/entities/set_progress.dart';
import 'package:quran_app/features/adhkar/domain/repositories/adhkar_repository.dart';
import 'package:quran_app/features/adhkar/domain/usecases/get_adhkar.dart';
import 'package:quran_app/features/adhkar/presentation/cubit/adhkar_catalog_cubit.dart';
import 'package:quran_app/features/adhkar/presentation/cubit/adhkar_moment_cubit.dart';
import 'package:quran_app/features/adhkar/presentation/cubit/adhkar_prefs_cubit.dart';
import 'package:quran_app/features/adhkar/presentation/cubit/adhkar_progress_cubit.dart';

import '../../notifications/presentation/alerts_test_harness.dart';
import '../adhkar_fixture.dart';
import 'adhkar_harness.dart';

class _FakeRepository implements AdhkarRepository {
  final results = <Either<Failure, List<AdhkarCategory>>>[];
  var calls = 0;

  @override
  Future<Either<Failure, List<AdhkarCategory>>> getAdhkar() async =>
      results[calls++];
}

void main() {
  late MemStorage storage;
  late DateTime now;

  setUp(() {
    storage = MemStorage();
    HydratedBloc.storage = storage;
    now = DateTime(2026, 12, 24, 17);
  });

  AdhkarProgressCubit progress() => AdhkarProgressCubit(clock: () => now);
  final evening = adhkarCategory(AdhkarCategoryId.evening);
  final afterPrayer = adhkarCategory(AdhkarCategoryId.afterPrayer);
  final tasbih = adhkarCategory(AdhkarCategoryId.tasbih);
  final dhuhr = DateTime(2026, 12, 24, 11, 52);
  final asr = DateTime(2026, 12, 24, 14, 55);

  group('progress', () {
    test('counts and place survive a restart', () {
      progress()
        ..count(evening.id, evening.items[2])
        ..moveTo(evening.id, evening.items[5]);
      final restored = progress().state[evening.id]!;
      expect(restored.countOf(evening.items[2]), 1);
      expect(restored.positionIn(evening.items), 5);
    });

    test('stale progress is gone after a restart', () {
      progress().count(evening.id, evening.items[2]);
      now = now.add(const Duration(hours: 13));
      expect(progress().state, isEmpty);
    });

    test('a tap that finds stale progress drops it and counts nothing', () {
      final cubit = progress()..count(evening.id, evening.items[10]);
      now = now.add(const Duration(hours: 13));
      expect(cubit.count(evening.id, evening.items[10]), CountStep.none);
      expect(cubit.state[evening.id], isNull);
      expect(cubit.count(evening.id, evening.items[10]), CountStep.counted);
    });

    test('expiry leaves fresh sets alone and does not emit for nothing', () {
      final cubit = progress()..count(evening.id, evening.items[2]);
      final before = cubit.state;
      cubit.expireStale();
      expect(identical(cubit.state, before), isTrue);
    });

    test('after-prayer keeps its tick until the next prayer', () {
      now = DateTime(2026, 12, 24, 12, 20);
      final cubit = progress()..finish(afterPrayer.id);
      now = DateTime(2026, 12, 24, 13, 30);
      cubit
        ..expireStale()
        ..open(afterPrayer, lastPrayerAt: dhuhr);
      expect(
        cubit.statusOf(afterPrayer, lastPrayerAt: dhuhr),
        const SetFinished(),
      );
      now = DateTime(2026, 12, 24, 15);
      cubit.open(afterPrayer, lastPrayerAt: asr);
      expect(cubit.state[afterPrayer.id], isNull);
    });

    test('tasbih counted after reading it to the end keeps its count', () {
      final cubit = progress()..finish(tasbih.id);
      for (var i = 0; i < 20; i++) {
        cubit.count(tasbih.id, tasbih.items.first);
      }
      cubit.open(tasbih);
      expect(cubit.state[tasbih.id]!.countOf(tasbih.items.first), 20);
    });

    test('after-prayer left half way opens clean at the next prayer', () {
      now = DateTime(2026, 12, 24, 14, 20);
      final cubit = progress()..moveTo(afterPrayer.id, afterPrayer.items[3]);
      now = DateTime(2026, 12, 24, 14, 40);
      cubit.open(afterPrayer, lastPrayerAt: dhuhr);
      expect(cubit.state[afterPrayer.id], isNotNull);
      now = DateTime(2026, 12, 24, 15, 10);
      cubit.open(afterPrayer, lastPrayerAt: asr);
      expect(cubit.state[afterPrayer.id], isNull);
    });

    test('opening a finished evening keeps it, a finished tasbih restarts', () {
      final cubit = progress()
        ..finish(evening.id)
        ..finish(tasbih.id)
        ..open(evening)
        ..open(tasbih);
      expect(cubit.state.keys, [evening.id]);
    });

    test('one malformed entry does not take the others with it', () {
      progress().count(evening.id, evening.items[2]);
      final key = (progress()..close()).storageToken;
      final json = Map<String, dynamic>.from(storage.read(key) as Map);
      final good = json['evening'] as Map;
      storage.write(key, {
        ...json,
        'morning': {...good, 'touchedAt': 'yesterday'},
        'sleep': 'broken',
        'removedSet': good,
        'waking': {
          ...good,
          'counts': {'waking-gave-us-life': 'one', 'waking-health-and-soul': 1},
          'currentId': 7,
        },
      });
      final state = progress().state;
      expect(state.keys, {AdhkarCategoryId.evening, AdhkarCategoryId.waking});
      expect(state[evening.id]!.countOf(evening.items[2]), 1);
      expect(state[AdhkarCategoryId.waking]!.counts, {
        'waking-health-and-soul': 1,
      });
    });
  });

  group('prefs', () {
    test('favourites are newest first and toggle off', () {
      final cubit = AdhkarPrefsCubit()
        ..toggleFavourite('a')
        ..toggleFavourite('b');
      expect(cubit.state.favourites, ['b', 'a']);
      cubit.toggleFavourite('b');
      expect(AdhkarPrefsCubit().state.favourites, ['a']);
    });

    test('a bad value falls back alone', () {
      final cubit = AdhkarPrefsCubit()
        ..toggleFavourite('unknown-to-this-version')
        ..setTextStep(3)
        ..setAutoAdvance(false);
      storage.write(cubit.storageToken, {
        'favourites': ['kept', 4],
        'textStep': 99,
        'autoAdvance': 'yes',
      });
      final state = AdhkarPrefsCubit().state;
      expect(state.favourites, ['kept']);
      expect(state.textStep, AdhkarPrefs.defaultTextStep);
      expect(state.autoAdvance, isTrue);
    });
  });

  group('catalogue', () {
    test('a failure can be retried, a loaded catalogue is kept', () async {
      final repository = _FakeRepository()
        ..results.addAll([
          const Left(CacheFailure('broken')),
          Right(allAdhkar),
        ]);
      final cubit = AdhkarCatalogCubit(GetAdhkar(repository));
      await cubit.load();
      expect(cubit.state, isA<AdhkarCatalogFailed>());
      await cubit.load();
      await cubit.load();
      expect(repository.calls, 2);
      final loaded = cubit.state as AdhkarCatalogLoaded;
      expect(loaded.category(AdhkarCategoryId.night).items, hasLength(2));
      expect(loaded.find('travel-dua')!.category.id, AdhkarCategoryId.travel);
      expect(loaded.find('gone'), isNull);
    });
  });

  group('moment', () {
    test(
      'it emits when the hour after a prayer ends, not every minute',
      () async {
        now = DateTime(2026, 12, 24, 12, 50);
        final cubit = AdhkarMomentCubit(FakePrayerDays(), clock: () => now);
        final emitted = <bool?>[];
        final sub = cubit.stream.listen((m) => emitted.add(m?.isAfterPrayer));
        await cubit.refresh();
        now = DateTime(2026, 12, 24, 12, 51);
        await cubit.refresh();
        now = DateTime(2026, 12, 24, 12, 53);
        await cubit.refresh();
        await pumpEventQueue();
        expect(emitted, [true, false]);
        expect(cubit.state!.prayer, PrayerName.dhuhr);
        await sub.cancel();
      },
    );

    test('no cached day means no moment', () async {
      final cubit = AdhkarMomentCubit(FakePrayerDays()..days = []);
      await cubit.refresh();
      expect(cubit.state, isNull);
    });
  });
}
