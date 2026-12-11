import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/constants/prayers_list_constants.dart';
import 'package:quran_app/features/home/domain/entities/daily_prayer_context.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/home/domain/entities/prayer_countdown.dart';
import 'package:quran_app/features/home/domain/entities/prayer_times.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_countdown_cubit.dart';

// All six prayers are placed at ishaHour:00 through ishaHour:05, ensuring
// that when ishaHour=0 (midnight) every prayer is already past at any
// normal test runtime, making currentPrayer == isha reliably.
DailyPrayerContext ctxFor(DateTime d, {int ishaHour = 19}) {
  String two(int n) => n.toString().padLeft(2, '0');
  final key = '${two(d.day)}-${two(d.month)}-${d.year}';
  return DailyPrayerContext(
    location: Location(latitude: 30, longitude: 31),
    date: key,
    prayerTimes: PrayerTimes(
      key: key,
      timings: {
        PrayerName.fajr: '${two(ishaHour)}:00',
        PrayerName.sunrise: '${two(ishaHour)}:01',
        PrayerName.dhuhr: '${two(ishaHour)}:02',
        PrayerName.asr: '${two(ishaHour)}:03',
        PrayerName.maghrib: '${two(ishaHour)}:04',
        PrayerName.isha: '${two(ishaHour)}:05',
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
    ),
  );
}

DailyPrayerContext contextWithOffsets(
  DateTime now,
  Map<PrayerName, int> minutes,
) {
  final base = ctxFor(now);
  String hm(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  return DailyPrayerContext(
    location: base.location,
    date: base.date,
    prayerTimes: PrayerTimes(
      key: base.prayerTimes.key,
      timings: {
        for (final e in minutes.entries)
          e.key: hm(now.add(Duration(minutes: e.value))),
      },
      date: base.prayerTimes.date,
    ),
  );
}

void main() {
  test('no crash before startTimer is called', () async {
    final cubit = PrayerCountdownCubit();
    expect(cubit.state, isA<PrayerCountdownInitial>());
    await cubit.close();
  });

  test(
    'after Isha on same day: emits Tick then one silent RequestRefresh',
    () async {
      final cubit = PrayerCountdownCubit();
      final today = DateTime.now();
      // ishaHour=0 → all prayers at 00:00-00:05, so now (daytime) is always after isha
      final ctx = ctxFor(today, ishaHour: 0);

      final emitted = <PrayerCountdownState>[];
      final sub = cubit.stream.listen(emitted.add);

      cubit.startTimer(ctx);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(emitted.whereType<PrayerCountdownTick>().isNotEmpty, isTrue);
      final refreshes = emitted
          .whereType<PrayerCountdownRequestRefresh>()
          .toList();
      expect(refreshes, hasLength(1));
      expect(refreshes.first.silent, isTrue);

      await sub.cancel();
      await cubit.close();
    },
  );

  test(
    'same-day reload after Isha: startTimer with same date does NOT re-fire refresh',
    () async {
      final cubit = PrayerCountdownCubit();
      final today = DateTime.now();
      final ctx = ctxFor(today, ishaHour: 0);

      // First start — fires refresh
      cubit.startTimer(ctx);
      await Future<void>.delayed(const Duration(milliseconds: 30));

      // Second start with SAME date (simulates after-Isha reload)
      final emitted = <PrayerCountdownState>[];
      final sub = cubit.stream.listen(emitted.add);

      cubit.startTimer(ctx); // same date → flags preserved
      await Future<void>.delayed(const Duration(milliseconds: 30));

      expect(
        emitted.whereType<PrayerCountdownRequestRefresh>(),
        isEmpty,
        reason: 'same-day reload must not re-fire to avoid infinite loop',
      );

      await sub.cancel();
      await cubit.close();
    },
  );

  test(
    'midnight crossing: context date behind device date fires one silent refresh',
    () async {
      final cubit = PrayerCountdownCubit();
      // Use yesterday's context so device day != context day
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final ctx = ctxFor(yesterday, ishaHour: 0);

      final emitted = <PrayerCountdownState>[];
      final sub = cubit.stream.listen(emitted.add);

      cubit.startTimer(ctx);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final refreshes = emitted
          .whereType<PrayerCountdownRequestRefresh>()
          .toList();
      expect(refreshes, hasLength(1));
      expect(refreshes.first.silent, isTrue);

      await sub.cancel();
      await cubit.close();
    },
  );

  test(
    'context dated ahead (post-Isha wholesale roll) does NOT fire a spurious refresh',
    () async {
      final cubit = PrayerCountdownCubit();
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      // Context is for tomorrow while the device clock is still today.
      final ctx = ctxFor(tomorrow, ishaHour: 0);

      final emitted = <PrayerCountdownState>[];
      final sub = cubit.stream.listen(emitted.add);

      cubit.startTimer(ctx);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(emitted.whereType<PrayerCountdownTick>().isNotEmpty, isTrue);
      expect(
        emitted.whereType<PrayerCountdownRequestRefresh>(),
        isEmpty,
        reason: 'a context dated ahead of the device is not stale; no refresh',
      );

      await sub.cancel();
      await cubit.close();
    },
  );
  test(
    'before Fajr on the context day does NOT fire an after-Isha refresh',
    () async {
      final day = DateTime(2026, 11, 15);
      final cubit = PrayerCountdownCubit(
        clock: () => day.add(const Duration(hours: 3)),
      );
      final emitted = <PrayerCountdownState>[];
      final sub = cubit.stream.listen(emitted.add);

      cubit.startTimer(ctxFor(day));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(emitted.whereType<PrayerCountdownTick>().isNotEmpty, isTrue);
      expect(emitted.whereType<PrayerCountdownRequestRefresh>(), isEmpty);

      await sub.cancel();
      await cubit.close();
    },
  );

  group('next prayer with a fixed clock', () {
    const timings = {
      PrayerName.fajr: '04:52',
      PrayerName.sunrise: '06:18',
      PrayerName.dhuhr: '11:41',
      PrayerName.asr: '14:40',
      PrayerName.maghrib: '17:00',
      PrayerName.isha: '18:20',
    };

    DailyPrayerContext dayCtx(DateTime day) {
      final base = ctxFor(day);
      return DailyPrayerContext(
        location: base.location,
        date: base.date,
        prayerTimes: PrayerTimes(
          key: base.prayerTimes.key,
          timings: timings,
          date: base.prayerTimes.date,
        ),
      );
    }

    Future<PrayerCountdown> firstTick(
      DateTime now, {
      DateTime? contextDay,
    }) async {
      final cubit = PrayerCountdownCubit(clock: () => now);
      final tick = cubit.stream
          .firstWhere((s) => s is PrayerCountdownTick)
          .then((s) => (s as PrayerCountdownTick).prayerCountdown);
      cubit.startTimer(dayCtx(contextDay ?? now));
      final countdown = await tick;
      await cubit.close();
      return countdown;
    }

    final day = DateTime(2026, 11, 15);

    test('before Fajr counts down to Fajr', () async {
      final c = await firstTick(day.add(const Duration(hours: 4)));
      expect(c.nextPrayer, PrayerName.fajr);
      expect(c.remainingTime, const Duration(minutes: 52));
    });

    test('between Fajr and sunrise counts down to sunrise', () async {
      final c = await firstTick(day.add(const Duration(hours: 5, minutes: 30)));
      expect(c.currentPrayer, PrayerName.fajr);
      expect(c.nextPrayer, PrayerName.sunrise);
      expect(c.remainingTime, const Duration(minutes: 48));
    });

    test('exactly at sunrise still counts sunrise as upcoming', () async {
      final c = await firstTick(day.add(const Duration(hours: 6, minutes: 18)));
      expect(c.nextPrayer, PrayerName.sunrise);
      expect(c.remainingTime, Duration.zero);
    });

    test('one second after sunrise counts down to Dhuhr', () async {
      final c = await firstTick(
        day.add(const Duration(hours: 6, minutes: 18, seconds: 1)),
      );
      expect(c.currentPrayer, PrayerName.sunrise);
      expect(c.nextPrayer, PrayerName.dhuhr);
    });

    test('between sunrise and Dhuhr counts down to Dhuhr', () async {
      final c = await firstTick(day.add(const Duration(hours: 9)));
      expect(c.currentPrayer, PrayerName.sunrise);
      expect(c.nextPrayer, PrayerName.dhuhr);
      expect(c.remainingTime, const Duration(hours: 2, minutes: 41));
    });

    test('after Isha counts down to tomorrow\'s Fajr', () async {
      final now = day.add(const Duration(hours: 20));
      final sameDay = await firstTick(now);
      expect(sameDay.currentPrayer, PrayerName.isha);
      expect(sameDay.nextPrayer, PrayerName.fajr);
      expect(sameDay.remainingTime, const Duration(hours: 8, minutes: 52));

      final rolled = await firstTick(
        now,
        contextDay: day.add(const Duration(days: 1)),
      );
      expect(rolled.nextPrayer, PrayerName.fajr);
      expect(rolled.remainingTime, const Duration(hours: 8, minutes: 52));
    });
  });
}
