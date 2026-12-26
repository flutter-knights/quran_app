import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/quran_playback/domain/entities/pause_cause.dart';
import 'package:quran_app/features/quran_playback/domain/entities/playback_failure.dart';
import 'package:quran_app/features/quran_playback/domain/entities/range_draft.dart';
import 'package:quran_app/features/quran_playback/domain/entities/reciter.dart';
import 'package:quran_app/features/quran_playback/domain/entities/repeat_pause.dart';
import 'package:quran_app/features/quran_playback/domain/entities/sleep_timer.dart';
import 'package:quran_app/features/quran_playback/domain/services/aya_sequence_service.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_state.dart';

import 'playback_fakes.dart';

void main() {
  late FakePlaybackRepo repo;
  late PlaybackCubit cubit;
  late DateTime now;

  setUp(() {
    repo = FakePlaybackRepo();
    now = DateTime(2026, 12, 25, 12, 20);
    cubit = PlaybackCubit(
      ayahSequenceService: AyahSequenceService(),
      repository: repo,
      settingsCubit: FakePlaybackSettings(),
      now: () => now,
    );
  });

  tearDown(() => cubit.close());

  Future<void> play([int from = 10, int to = 13]) =>
      cubit.playRange(start: id(18, from), end: id(18, to));

  test(
    'playSelected runs to the end of the surah, open at the start',
    () async {
      await cubit.playSelected(id(18, 10));
      expect(cubit.state.rangeStart, id(18, 10));
      expect(cubit.state.rangeEnd, id(18, 110));
      expect(cubit.state.canSkipPrevious, isTrue);
      await cubit.skipPrevious();
      expect(cubit.state.currentAyah, id(18, 9));
      expect(cubit.state.rangeStart, id(18, 9));
      await play();
      expect(cubit.state.canSkipPrevious, isFalse);
    },
  );

  test('repeat of a listened ayah starts where the listening did', () async {
    await cubit.playSelected(id(18, 10));
    await repo.complete();
    final draft = cubit.state.draft(from: id(2, 255), to: id(2, 286));
    expect((draft.start, draft.end), (id(18, 10), id(18, 110)));
    repo.log.clear();
    expect(cubit.applyRange(draft.copyWith(passage: 3)), isFalse);
    expect(cubit.state.currentAyah, id(18, 11));
    expect(cubit.state.canSkipPrevious, isTrue);
    expect(repo.log, isEmpty);
    await cubit.skipPrevious();
    expect(cubit.state.canSkipPrevious, isFalse);
  });

  test('a passage repeat chosen before goes back to the first ayah', () async {
    cubit.applyRange(
      RangeDraft(start: id(2, 255), end: id(2, 286), passage: 2),
    );
    await cubit.playSelected(id(18, 108));
    await repo.complete();
    await repo.complete();
    expect(cubit.state.currentAyah, id(18, 110));
    await repo.complete();
    expect(cubit.state.currentAyah, id(18, 108));
    expect(cubit.state.currentRangePass, 2);
  });

  group('waiting', () {
    test('cached audio never waits', () async {
      final waits = <bool>[];
      cubit.stream.listen((s) => waits.add(s.isWaiting));
      await play();
      expect(waits, everyElement(isFalse));
      expect(cubit.state.isSounding, isTrue);
    });

    test('a fetch waits, and the asked ayah is shown at once', () async {
      repo
        ..allCached = false
        ..fetches[id(18, 10)] = Completer();
      unawaited(play());
      await repo.settle();
      expect(cubit.state.isWaiting, isTrue);
      expect(cubit.state.displayedAyah, id(18, 10));
      repo.fetches[id(18, 10)]!.complete();
      await repo.settle();
      expect(cubit.state.isWaiting, isFalse);
      expect(cubit.state.isSounding, isTrue);
    });

    test('between two ayat the next one is named and nothing sounds', () async {
      repo.allCached = false;
      await play();
      repo.fetches[id(18, 11)] = Completer();
      await repo.complete();
      expect(cubit.state.isWaiting, isTrue);
      expect(cubit.state.isSounding, isFalse);
      expect(cubit.state.displayedAyah, id(18, 11));
    });

    test('after ten seconds the connection is slow', () {
      fakeAsync((async) {
        repo
          ..allCached = false
          ..fetches[id(18, 10)] = Completer();
        unawaited(play());
        async.elapse(const Duration(seconds: 9));
        expect(cubit.state.isSlow, isFalse);
        async.elapse(const Duration(seconds: 1));
        expect(cubit.state.isSlow, isTrue);
        repo.fetches[id(18, 10)]!.complete();
        async.flushMicrotasks();
        expect(cubit.state.isSlow, isFalse);
        expect(cubit.state.isWaiting, isFalse);
      });
    });

    test('a pause while fetching is kept: prepared, not started', () async {
      repo
        ..allCached = false
        ..fetches[id(18, 10)] = Completer();
      unawaited(play());
      await repo.settle();
      await cubit.pause();
      repo.fetches[id(18, 10)]!.complete();
      await repo.settle();
      expect(cubit.state.isPaused, isTrue);
      expect(cubit.state.isWaiting, isFalse);
      expect(repo.log.where((l) => l.startsWith('play')), isEmpty);
      await cubit.resume();
      expect(repo.log.last, 'play alafasy/18:10');
    });
  });

  group('a cut', () {
    setUp(() async {
      await play();
      repo
        ..allCached = false
        ..cached.addAll([id(18, 10), id(18, 12)])
        ..fetches[id(18, 11)] = Completer()
        ..fetches[id(18, 60)] = Completer()
        ..log.clear();
    });

    test('silences the ayah in progress while the next is fetched', () async {
      unawaited(cubit.skipNext());
      await repo.settle();
      expect(cubit.state.isWaiting, isTrue);
      expect(repo.log, ['silence 10000']);
      unawaited(cubit.skipNext());
      await repo.settle();
      expect(repo.log, ['silence 10000', 'play alafasy/18:12']);
    });

    test('silences the old recitation when another one starts', () async {
      unawaited(cubit.playSelected(id(18, 60)));
      await repo.settle();
      expect(repo.log, ['silence 10000']);
    });

    test('goes straight to an ayah on the phone', () async {
      repo.cached.add(id(18, 11));
      repo.fetches.clear();
      await cubit.skipNext();
      expect(repo.log, ['play alafasy/18:11']);
    });

    test('is not needed when an ayah ended by itself', () async {
      await repo.complete();
      expect(cubit.state.isWaiting, isTrue);
      expect(repo.log, isEmpty);
    });

    test('pause then play during the fetch leaves the player alone', () async {
      unawaited(cubit.skipNext());
      await repo.settle();
      await cubit.pause();
      await cubit.resume();
      expect(repo.log, ['silence 10000', 'pause']);
      expect(cubit.state.isPaused, isFalse);
      repo.fetches[id(18, 11)]!.complete();
      await repo.settle();
      expect(repo.log.last, 'play alafasy/18:11');
      expect(cubit.state.isSounding, isTrue);
    });
  });

  group('failures', () {
    for (final (failure, type) in const [
      (NetworkFailure('x'), PlaybackFailure.offline),
      (TimeoutFailure('x'), PlaybackFailure.timeout),
      (NotFoundFailure('x'), PlaybackFailure.missing),
      (ServerFailure('x'), PlaybackFailure.server),
      (UnknownFailure('x'), PlaybackFailure.unknown),
    ]) {
      test('${failure.runtimeType} is $type, beside the message', () async {
        repo.failures[id(18, 10)] = failure;
        await play();
        expect(cubit.state.failure, type);
        expect(cubit.state.error, 'x');
        repo.failures.clear();
        await cubit.retry();
        expect(cubit.state.failure, isNull);
        expect(cubit.state.isSounding, isTrue);
      });
    }

    test('the next ayah failing early only warns, then fails', () async {
      repo.failures[id(18, 11)] = const NetworkFailure('x');
      await play();
      await repo.settle();
      expect(cubit.state.failedNext, id(18, 11));
      expect(cubit.state.error, isNull);
      expect(cubit.state.isSounding, isTrue);
      await repo.complete();
      expect(cubit.state.failedNext, isNull);
      expect(cubit.state.failure, PlaybackFailure.offline);
      expect(cubit.state.displayedAyah, id(18, 11));
    });
  });

  group('causes of a stop', () {
    test('a cause explains the pause and leaves with it', () async {
      await play();
      await cubit.pause();
      expect(cubit.state.pauseCause, isNull);
      cubit.explainPause(const PauseCause.adhan(PrayerName.asr));
      expect(cubit.state.pauseCause, const PauseCause.adhan(PrayerName.asr));
      await cubit.resume();
      expect(cubit.state.pauseCause, isNull);
    });

    test('a cause that comes after the reader went on is dropped', () async {
      await play();
      cubit.explainPause(const PauseCause(PauseReason.call));
      expect(cubit.state.pauseCause, isNull);
    });
  });

  group('pause to repeat', () {
    test('a silence of the ayah length follows each play', () async {
      cubit.applyRange(
        RangeDraft(
          start: id(18, 10),
          end: id(18, 11),
          eachAyah: 2,
          pause: RepeatPause.ayahLength,
        ),
      );
      await play(10, 11);
      await repo.complete();
      expect(repo.log.last, 'silence 8000');
      expect(cubit.state.isRepeatPause, isTrue);
      expect(cubit.state.isSounding, isFalse);
      expect(cubit.state.currentAyahPlayCount, 1);
      await repo.complete();
      expect(repo.log.last, 'play alafasy/18:10');
      expect(cubit.state.isRepeatPause, isFalse);
      expect(cubit.state.currentAyahPlayCount, 2);
      await repo.complete();
      await repo.complete();
      expect(cubit.state.currentAyah, id(18, 11));
      await repo.complete();
      await repo.complete();
      await repo.complete();
      expect(cubit.state.isActive, isFalse);
      expect(repo.log.where((l) => l.startsWith('silence')).length, 3);
    });

    test('three seconds stay three seconds at another speed', () async {
      await cubit.setSpeed(1.5);
      cubit.applyRange(
        RangeDraft(
          start: id(18, 10),
          end: id(18, 11),
          pause: RepeatPause.threeSeconds,
        ),
      );
      await play();
      await repo.complete();
      expect(repo.log.last, 'silence 4500');
    });

    test('pausing in the silence goes on with the next step', () async {
      cubit.applyRange(
        RangeDraft(
          start: id(18, 10),
          end: id(18, 11),
          pause: RepeatPause.fiveSeconds,
        ),
      );
      await play();
      await repo.complete();
      await cubit.pause();
      await repo.complete();
      expect(repo.log.last, 'pause');
      await cubit.resume();
      await repo.settle();
      expect(repo.log.last, 'play alafasy/18:11');
    });
  });

  group('sleep timer', () {
    test('minutes: the ayah is finished, then the place stays', () async {
      await play();
      cubit.setSleepTimer(SleepTimer.minutes30);
      expect(cubit.state.sleepAt, DateTime(2026, 12, 25, 12, 50));
      now = DateTime(2026, 12, 25, 12, 49);
      await repo.complete();
      expect(cubit.state.currentAyah, id(18, 11));
      expect(cubit.state.isSounding, isTrue);
      now = DateTime(2026, 12, 25, 12, 51);
      await repo.complete();
      expect(cubit.state.isPaused, isTrue);
      expect(cubit.state.currentAyah, id(18, 11));
      expect(cubit.state.pauseCause, const PauseCause(PauseReason.timer));
      expect(cubit.state.sleepTimer, isNull);
      expect(repo.log.last, 'pause');
      await repo.complete();
      expect(cubit.state.isPaused, isTrue);
      await cubit.resume();
      await repo.settle();
      expect(cubit.state.currentAyah, id(18, 12));
      expect(cubit.state.isSounding, isTrue);
    });

    test('chosen before playing, it counts from the start', () async {
      cubit.setSleepTimer(SleepTimer.minutes15);
      expect(cubit.state.sleepAt, isNull);
      now = DateTime(2026, 12, 25, 13);
      await play();
      expect(cubit.state.sleepAt, DateTime(2026, 12, 25, 13, 15));
    });

    test('a time that passed while paused is dropped on resume', () async {
      await play();
      cubit.setSleepTimer(SleepTimer.minutes15);
      await cubit.pause();
      expect(cubit.state.sleepAt, isNotNull);
      now = DateTime(2026, 12, 25, 14);
      await cubit.resume();
      expect(cubit.state.sleepTimer, isNull);
      expect(cubit.state.sleepAt, isNull);
    });

    test('end of the surah stops before the next surah', () async {
      await cubit.playRange(start: id(17, 111), end: id(18, 4));
      cubit.setSleepTimer(SleepTimer.endOfSurah);
      expect(cubit.state.sleepAt, isNull);
      expect(cubit.state.reachesSurahEnd, isTrue);
      await repo.complete();
      expect(cubit.state.isPaused, isTrue);
      expect(cubit.state.currentAyah, id(17, 111));
      expect(cubit.state.pauseCause, const PauseCause(PauseReason.timer));
      await cubit.resume();
      await repo.settle();
      expect(cubit.state.currentAyah, id(18, 1));
    });

    test('no timer clears it', () async {
      await play();
      cubit
        ..setSleepTimer(SleepTimer.hour)
        ..setSleepTimer(null);
      expect(cubit.state.sleepTimer, isNull);
      expect(cubit.state.sleepAt, isNull);
    });
  });

  group('applyRange', () {
    RangeDraft draft(int from, int to, {int each = 1, int passage = 1}) =>
        RangeDraft(
          start: id(18, from),
          end: id(18, to),
          eachAyah: each,
          passage: passage,
        );

    test('before playing only the counts are kept', () async {
      expect(cubit.applyRange(draft(10, 13, each: 5)), isFalse);
      expect(cubit.state.isActive, isFalse);
      await play();
      expect(cubit.state.eachAyahRepeat, 5);
    });

    test('the same start goes on without a jump', () async {
      await play(10, 110);
      await repo.complete();
      repo.log.clear();
      expect(cubit.applyRange(draft(10, 13, passage: 3)), isFalse);
      expect(cubit.state.rangeEnd, id(18, 13));
      expect(cubit.state.rangeRepeat, 3);
      expect(cubit.state.currentAyah, id(18, 11));
      expect(repo.log, isEmpty);
    });

    test('a new start begins at its ayah', () async {
      await play(10, 110);
      expect(cubit.applyRange(draft(20, 25)), isTrue);
      await repo.settle();
      expect(cubit.state.currentAyah, id(18, 20));
      expect(cubit.state.rangeStart, id(18, 20));
    });

    test('an end before the ayah in progress begins the passage', () async {
      await play(10, 110);
      await repo.complete();
      await repo.complete();
      expect(cubit.applyRange(draft(10, 11)), isTrue);
      await repo.settle();
      expect(cubit.state.currentAyah, id(18, 10));
    });

    test('a paused recitation moves and stays paused', () async {
      await play(10, 110);
      await cubit.pause();
      repo.log.clear();
      cubit.applyRange(draft(20, 25));
      await repo.settle();
      expect(cubit.state.isPaused, isTrue);
      expect(cubit.state.currentAyah, id(18, 20));
      expect(repo.log.where((l) => l.startsWith('play')), isEmpty);
    });
  });

  test('the end of a recitation resets repeat and timer', () async {
    cubit
      ..applyRange(RangeDraft(start: id(18, 10), end: id(18, 10), eachAyah: 2))
      ..setSleepTimer(SleepTimer.hour);
    await play(10, 10);
    await repo.complete();
    await repo.complete();
    expect(cubit.state, const PlaybackState());
  });

  test('a new voice on a paused recitation stays paused', () async {
    await play();
    await cubit.pause();
    repo.log.clear();
    await cubit.setReciter(Reciter.husary);
    expect(cubit.state.isPaused, isTrue);
    expect(repo.log, ['stop']);
    await cubit.resume();
    expect(repo.log.last, 'play husary/18:10');
  });

  test('a skip starts the count again and always plays', () async {
    cubit.applyRange(
      RangeDraft(start: id(18, 10), end: id(18, 13), eachAyah: 3),
    );
    await play();
    await repo.complete();
    expect(cubit.state.currentAyahPlayCount, 2);
    await cubit.pause();
    await cubit.skipNext();
    expect(cubit.state.currentAyahPlayCount, 1);
    expect(cubit.state.isSounding, isTrue);
  });
}
