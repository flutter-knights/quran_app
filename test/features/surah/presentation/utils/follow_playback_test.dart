import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/quran_playback/domain/entities/reciter.dart';
import 'package:quran_app/features/quran_playback/domain/services/aya_sequence_service.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_cubit.dart';
import 'package:quran_app/features/surah/presentation/utils/follow_playback.dart';

import '../../../quran_playback/playback_fakes.dart';

void main() {
  group('nextFollowAction', () {
    test('no playing page returns null', () {
      expect(
        nextFollowAction(
          followPlayback: true,
          currentPage: 50,
          playingPage: null,
        ),
        isNull,
      );
    });

    test('already on the playing page returns null', () {
      expect(
        nextFollowAction(
          followPlayback: true,
          currentPage: 50,
          playingPage: 50,
        ),
        isNull,
      );
    });

    test('following on another page returns the playing page', () {
      expect(
        nextFollowAction(
          followPlayback: true,
          currentPage: 50,
          playingPage: 51,
        ),
        51,
      );
    });

    test('not following returns null', () {
      expect(
        nextFollowAction(
          followPlayback: false,
          currentPage: 50,
          playingPage: 51,
        ),
        isNull,
      );
    });
  });

  group('followAfterManualTurn', () {
    test('no playing page leaves follow true', () {
      expect(
        followAfterManualTurn(
          followPlayback: true,
          newPage: 9,
          playingPage: null,
        ),
        isTrue,
      );
    });

    test('no playing page leaves follow false', () {
      expect(
        followAfterManualTurn(
          followPlayback: false,
          newPage: 9,
          playingPage: null,
        ),
        isFalse,
      );
    });

    test('turning away by hand while following drops follow', () {
      expect(
        followAfterManualTurn(
          followPlayback: true,
          newPage: 51,
          playingPage: 50,
        ),
        isFalse,
      );
    });

    test('turning elsewhere while not following stays false', () {
      expect(
        followAfterManualTurn(
          followPlayback: false,
          newPage: 49,
          playingPage: 50,
        ),
        isFalse,
      );
    });

    test('landing by hand on the playing page re-arms follow', () {
      expect(
        followAfterManualTurn(
          followPlayback: false,
          newPage: 50,
          playingPage: 50,
        ),
        isTrue,
      );
    });

    test('staying on the playing page keeps follow', () {
      expect(
        followAfterManualTurn(
          followPlayback: true,
          newPage: 50,
          playingPage: 50,
        ),
        isTrue,
      );
    });
  });

  group('startsRecitation, over the real playback', () {
    late FakePlaybackRepo repo;
    late PlaybackCubit playback;

    setUp(() {
      repo = FakePlaybackRepo();
      playback = PlaybackCubit(
        ayahSequenceService: AyahSequenceService(),
        repository: repo,
        settingsCubit: FakePlaybackSettings(),
      );
    });

    tearDown(() => playback.close());

    Future<void> play([int from = 10, int to = 110]) =>
        playback.playRange(start: id(18, from), end: id(18, to));

    Future<int> starts(Future<void> Function() act) async {
      var before = playback.state;
      var count = 0;
      final sub = playback.stream.listen((now) {
        if (startsRecitation(before, now)) count++;
        before = now;
      });
      await act();
      await repo.settle();
      await sub.cancel();
      return count;
    }

    test('counts a start from silence once', () async {
      expect(await starts(play), 1);
    });

    test('counts another passage, and the same one from its start', () async {
      await play();
      expect(await starts(() => play(40)), 1);
      await repo.complete();
      expect(await starts(() => play(40)), 1);
    });

    test('counts a start over one that still loads', () async {
      repo
        ..allCached = false
        ..fetches[id(18, 10)] = Completer();
      unawaited(play());
      await repo.settle();
      expect(await starts(() => play(40)), 1);
    });

    test('does not count what goes on inside one recitation', () async {
      await play(10, 13);
      expect(await starts(repo.complete), 0);
      expect(await starts(playback.skipNext), 0);
      expect(await starts(playback.skipPrevious), 0);
      expect(await starts(playback.skipPrevious), 0);
      expect(playback.state.currentAyah, id(18, 10));
      expect(await starts(playback.pause), 0);
      expect(await starts(playback.resume), 0);
      expect(await starts(() => playback.setReciter(Reciter.values.last)), 0);
      final draft = playback.state.draft();
      expect(
        await starts(
          () async => playback.applyRange(draft.copyWith(end: id(18, 20))),
        ),
        0,
      );
      expect(await starts(playback.stop), 0);
    });

    test('does not count a step before the start of an open passage', () async {
      await playback.playSelected(id(18, 10));
      expect(await starts(playback.skipPrevious), 0);
      expect(playback.state.rangeStart, id(18, 9));
    });

    test('does not count a failure and its retry', () async {
      await play();
      repo.failures[id(18, 11)] = const NetworkFailure('off');
      expect(await starts(repo.complete), 0);
      expect(playback.state.error, isNotNull);
      repo.failures.clear();
      expect(await starts(playback.retry), 0);
      expect(playback.state.currentAyah, id(18, 11));
    });
  });
}
