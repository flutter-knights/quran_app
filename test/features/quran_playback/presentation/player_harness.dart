import 'dart:async';

import 'package:dartz/dartz.dart' show Either, Right;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/semantic_colors.dart';
import 'package:quran_app/core/di/service_locator.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/domain/entities/pause_cause.dart';
import 'package:quran_app/features/quran_playback/domain/entities/range_draft.dart';
import 'package:quran_app/features/quran_playback/domain/entities/reciter.dart';
import 'package:quran_app/features/quran_playback/domain/entities/sleep_timer.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_state.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_state.dart';
import 'package:quran_app/features/quran_playback/presentation/pages/recitations/recitations_page.dart';
import 'package:quran_app/features/quran_playback/presentation/pages/reciters/reciters_page.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/mini_player.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/player_sheet.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:quran_app/features/surah/domain/entities/last_read.dart';
import 'package:quran_app/features/surah/domain/entities/mushaf_page_entity.dart';
import 'package:quran_app/features/surah/domain/usecases/get_mushaf_page.dart';
import 'package:quran_app/features/surah/presentation/cubit/last_read/last_read_cubit.dart';

import '../../../support/app_harness.dart';
import '../../surah/mushaf_bounds_fixture.dart';
import '../playback_fakes.dart';

export '../../../support/app_harness.dart';
export '../playback_fakes.dart';

class FakePlayer extends Cubit<PlaybackState> implements PlaybackCubit {
  FakePlayer(super.initialState);

  final log = <String>[];
  RangeDraft? applied;
  var startsNewPlay = false;

  void show(PlaybackState state) => emit(state);

  @override
  Future<void> pause() async {
    log.add('pause');
    emit(state.copyWith(isPlaying: false, isPaused: true));
  }

  @override
  Future<void> resume() async {
    log.add('resume');
    emit(state.copyWith(isPlaying: true, isPaused: false));
  }

  @override
  Future<void> retry() async => log.add('retry');

  @override
  Future<void> skipNext() async => log.add('next');

  @override
  Future<void> skipPrevious() async => log.add('previous');

  @override
  Future<void> stop() async {
    log.add('stop');
    emit(PlaybackState(reciter: state.reciter, speed: state.speed));
  }

  @override
  Future<void> playRange({
    required AyahIdentifier start,
    required AyahIdentifier end,
  }) async {
    log.add('range ${start.surah}:${start.ayah}-${end.surah}:${end.ayah}');
    emit(state.copyWith(currentAyah: start, isPlaying: true, rangeEnd: end));
  }

  @override
  bool applyRange(RangeDraft draft) {
    applied = draft;
    return startsNewPlay;
  }

  @override
  Future<void> setSpeed(double speed) async =>
      emit(state.copyWith(speed: speed));

  @override
  Future<void> setReciter(Reciter reciter) async =>
      emit(state.copyWith(reciter: reciter));

  @override
  void setSleepTimer(SleepTimer? timer) =>
      emit(state.copyWith(sleepTimer: timer, clearSleep: timer == null));

  @override
  void explainPause(PauseCause cause) =>
      emit(state.copyWith(pauseCause: cause));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeDownloads extends Cubit<SurahDownloadState>
    implements SurahDownloadCubit {
  FakeDownloads([Map<String, SurahDownloadStatus> statuses = const {}])
    : super(SurahDownloadState(statuses: statuses));

  final log = <String>[];
  final _viewers = <Object, bool Function(Reciter, int)>{};

  void show(Map<String, SurahDownloadStatus> statuses) =>
      emit(SurahDownloadState(statuses: {...state.statuses, ...statuses}));

  @override
  void refresh(Reciter reciter) => log.add('refresh ${reciter.name}');

  @override
  void refreshSurah(int surah) => log.add('refresh $surah');

  @override
  void download(Reciter reciter, int surah) =>
      log.add('download ${reciter.downloadKey(surah)}');

  @override
  Future<void> cancel(Reciter reciter, int surah) async =>
      log.add('cancel ${reciter.downloadKey(surah)}');

  var deletes = true;

  @override
  Future<bool> delete(Reciter reciter, int surah) async {
    log.add('delete ${reciter.downloadKey(surah)}');
    if (deletes) {
      show({reciter.downloadKey(surah): const SurahNotDownloaded()});
    }
    return deletes;
  }

  @override
  void addViewer(Object viewer, bool Function(Reciter, int) shows) =>
      _viewers[viewer] = shows;

  @override
  void removeViewer(Object viewer) => _viewers.remove(viewer);

  @override
  bool isInView(Reciter reciter, int surah) =>
      _viewers.values.any((shows) => shows(reciter, surah));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeLastRead extends Cubit<LastRead?> implements LastReadCubit {
  FakeLastRead(super.initialState);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Pages implements GetMushafPage {
  @override
  Future<Either<Failure, MushafPageEntity>> call(int page) async =>
      Right(MushafPageEntity(pageNumber: page, ayahs: boundsOf(page)));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final kahf10 = id(18, 10);

PlaybackState listening({
  AyahIdentifier? ayah,
  AyahIdentifier? end,
  Reciter reciter = Reciter.husaryMujawwad,
}) => PlaybackState(
  currentAyah: ayah ?? kahf10,
  isPlaying: true,
  rangeEnd: end ?? id(18, 110),
  reciter: reciter,
);

class PlayerHarness {
  PlayerHarness({
    PlaybackState? state,
    Map<String, SurahDownloadStatus> downloads = const {},
    LastRead? lastRead = const LastRead(
      page: 294,
      ayah: AyahIdentifier(surah: 18, ayah: 10),
    ),
  }) : player = FakePlayer(state ?? listening()),
       downloads = FakeDownloads(downloads),
       lastRead = FakeLastRead(lastRead) {
    sl.allowReassignment = true;
    sl.registerSingleton<GetMushafPage>(_Pages());
  }

  final FakePlayer player;
  final FakeDownloads downloads;
  final FakeLastRead lastRead;
  final settings = FakePlaybackSettings();
  final opened = <Object?>[];
  var newPlays = 0;
  RangeDraft? chosenOnPage;

  late final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const Scaffold(
          body: SizedBox.expand(child: Text('home')),
          bottomNavigationBar: MiniPlayer(),
        ),
      ),
      GoRoute(
        path: AppRouter.recitersPath,
        builder: (context, state) => const RecitersPage(docked: true),
      ),
      GoRoute(
        path: AppRouter.recitationsRecitersPath,
        builder: (context, state) => const RecitersPage(),
      ),
      GoRoute(
        path: AppRouter.recitationsPath,
        builder: (context, state) => const RecitationsPage(),
      ),
      GoRoute(
        path: AppRouter.mushafPath,
        builder: (context, state) {
          opened.add(state.extra);
          return const Scaffold(body: Text('reader'));
        },
      ),
    ],
  );

  Future<void> pump(
    WidgetTester tester, {
    String locale = 'ar',
    AppLook look = AppLook.light,
    double textScale = 1,
    Size size = phone,
  }) async {
    await tester.pumpRouter(
      router,
      locale: locale,
      look: look,
      textScale: textScale,
      size: size,
      above: (context, child) => MultiBlocProvider(
        providers: [
          BlocProvider<PlaybackCubit>.value(value: player),
          BlocProvider<SurahDownloadCubit>.value(value: downloads),
          BlocProvider<LastReadCubit>.value(value: lastRead),
          BlocProvider<SettingsCubit>.value(value: settings),
        ],
        child: child!,
      ),
    );
    await tester.pump();
  }

  Future<void> openSheet(
    WidgetTester tester, {
    AyahIdentifier? from,
    AyahIdentifier? to,
    bool choosesOnPage = false,
  }) async {
    unawaited(
      showPlayerSheet(
        tester.element(find.text('home')),
        onNewPlay: () => newPlays++,
        from: from,
        to: to,
        onChooseOnPage: choosesOnPage ? (draft) => chosenOnPage = draft : null,
      ),
    );
    await still(tester);
  }

  Future<void> open(WidgetTester tester, String path) async {
    unawaited(router.push(path));
    await still(tester);
  }

  Future<void> still(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }
}
