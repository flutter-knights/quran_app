import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/app_theme.dart';
import 'package:quran_app/config/theme/semantic_colors.dart';
import 'package:quran_app/core/constants/app_theme_choice.dart';
import 'package:quran_app/core/constants/leaf_tap_action.dart';
import 'package:quran_app/core/constants/mushaf_paper.dart';
import 'package:quran_app/core/constants/mushaf_reading_mode.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/utils/screen_wake.dart';
import 'package:quran_app/features/bookmarks/domain/entities/place.dart';
import 'package:quran_app/features/bookmarks/domain/usecases/get_places.dart';
import 'package:quran_app/features/bookmarks/domain/usecases/remove_place.dart';
import 'package:quran_app/features/bookmarks/domain/usecases/save_place.dart';
import 'package:quran_app/features/bookmarks/presentation/cubit/fasil_cubit.dart';
import 'package:quran_app/features/bookmarks/presentation/cubit/saved_ayat_cubit.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/domain/entities/playback_failure.dart';
import 'package:quran_app/features/quran_playback/domain/entities/range_draft.dart';
import 'package:quran_app/features/quran_playback/domain/entities/reciter.dart';
import 'package:quran_app/features/quran_playback/domain/services/quran_meta_service.dart';
import 'package:quran_app/features/quran_playback/domain/services/quran_page_service.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_state.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_state.dart';
import 'package:quran_app/features/settings/data/models/settings_model.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:quran_app/features/surah/domain/entities/last_read.dart';
import 'package:quran_app/features/surah/domain/entities/mushaf_page_entity.dart';
import 'package:quran_app/features/surah/domain/repositories/last_read_repository.dart';
import 'package:quran_app/features/surah/domain/repositories/mushaf_repo.dart';
import 'package:quran_app/features/surah/domain/usecases/get_mushaf_page.dart';
import 'package:quran_app/features/surah/presentation/cubit/last_read/last_read_cubit.dart';
import 'package:quran_app/features/surah/presentation/cubit/mushaf/mushaf_cubit.dart';
import 'package:quran_app/features/surah/presentation/pages/mushaf/mushaf_page.dart';
import 'package:quran_app/features/surah/presentation/utils/current_ayah_notifier.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_args.dart';
import 'package:quran_app/features/tafsir/presentation/cubit/tafsir_cubit.dart';
import 'package:quran_app/generated/l10n.dart';

import '../../../../../support/app_harness.dart';
import '../../../../bookmarks/place_fakes.dart';
import '../../../../tafsir/tafsir_fakes.dart';
import '../../../mushaf_bounds_fixture.dart';

class FakeSettings extends Cubit<SettingsState> implements SettingsCubit {
  FakeSettings({
    MushafReadingMode mode = MushafReadingMode.page,
    MushafPaper paper = MushafPaper.cream,
    AppThemeChoice theme = AppThemeChoice.light,
    bool hintSeen = true,
    bool downloadHintSeen = true,
    bool keepScreenOn = true,
    LeafTapAction tapAction = LeafTapAction.meaning,
    double pageBrightness = 1.0,
    bool use24h = true,
  }) : super(
         SettingsState(
           SettingsModel(
             theme: theme,
             mushafPaper: paper,
             isFormat12Hours: use24h,
             isArabic: true,
             readingMode: mode,
             hintSeen: hintSeen,
             downloadHintSeen: downloadHintSeen,
             keepScreenOn: keepScreenOn,
             tapAction: tapAction,
             pageBrightness: pageBrightness,
           ),
         ),
       );

  void _set(SettingsModel Function(SettingsModel m) change) =>
      emit(SettingsState(change(state.settingsModel)));

  @override
  void markHintSeen() => _set((m) => m.copyWith(hintSeen: true));

  @override
  void markDownloadHintSeen() =>
      _set((m) => m.copyWith(downloadHintSeen: true));

  @override
  void updateKeepScreenOn(bool value) =>
      _set((m) => m.copyWith(keepScreenOn: value));

  @override
  void updateMushafPaper(MushafPaper paper) =>
      _set((m) => m.copyWith(mushafPaper: paper));

  @override
  void updateReadingMode(MushafReadingMode mode) =>
      _set((m) => m.copyWith(readingMode: mode));

  @override
  void updateTapAction(LeafTapAction action) =>
      _set((m) => m.copyWith(tapAction: action));

  @override
  void updatePageBrightness(double value) =>
      _set((m) => m.copyWith(pageBrightness: value));

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class FakeScreenWake extends ScreenWake {
  final calls = <bool>[];

  @override
  Future<void> set(bool on) async => calls.add(on);
}

class FakePlayback extends Cubit<PlaybackState> implements PlaybackCubit {
  FakePlayback([super.initial = const PlaybackState()]);

  late final current = CurrentAyahNotifier(playbackCubit: this);
  final playRanges = <(AyahIdentifier, AyahIdentifier)>[];
  final applied = <RangeDraft>[];
  var slow = false;
  var stopCalls = 0;
  var pauseCalls = 0;
  var resumeCalls = 0;
  var retryCalls = 0;

  void push(PlaybackState s) => emit(s);

  void recite(AyahIdentifier ayah) => push(
    state.copyWith(
      currentAyah: ayah,
      requestedAyah: ayah,
      isPlaying: true,
      isLoading: false,
      isWaiting: false,
      clearError: true,
    ),
  );

  void sound() => recite(state.requestedAyah!);

  void fail() => push(
    state.copyWith(
      isPlaying: false,
      isLoading: false,
      isWaiting: false,
      error: 'boom',
      failure: PlaybackFailure.offline,
    ),
  );

  @override
  Future<void> playRange({
    required AyahIdentifier start,
    required AyahIdentifier end,
  }) async {
    playRanges.add((start, end));
    push(
      state.copyWith(
        requestedAyah: start,
        rangeStart: start,
        rangeEnd: end,
        isLoading: true,
        isWaiting: true,
        clearError: true,
      ),
    );
    if (!slow) sound();
  }

  @override
  bool applyRange(RangeDraft draft) {
    applied.add(draft);
    final at = state.skipOrigin;
    if (at == null) return false;
    if (draft.start == state.rangeStart && at.compareTo(draft.end) <= 0) {
      push(state.copyWith(rangeEnd: draft.end));
      return false;
    }
    playRange(start: draft.start, end: draft.end);
    return true;
  }

  @override
  Future<void> skipNext() async => recite(
    AyahIdentifier(
      surah: state.requestedAyah!.surah,
      ayah: state.requestedAyah!.ayah + 1,
    ),
  );

  @override
  Future<void> stop() async {
    stopCalls++;
    push(const PlaybackState());
  }

  @override
  Future<void> pause() async => pauseCalls++;

  @override
  Future<void> resume() async => resumeCalls++;

  @override
  Future<void> retry() async => retryCalls++;

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class FakeDownloads extends Cubit<SurahDownloadState>
    implements SurahDownloadCubit {
  FakeDownloads() : super(const SurahDownloadState());

  final downloads = <(Reciter, int)>[];

  void keep(Reciter reciter, int surah) => emit(
    SurahDownloadState(
      statuses: {reciter.downloadKey(surah): const SurahDownloaded()},
    ),
  );

  @override
  void download(Reciter reciter, int surah) => downloads.add((reciter, surah));

  @override
  void refreshSurah(int surah) {}

  @override
  void addViewer(
    Object viewer,
    bool Function(Reciter reciter, int surah) shows,
  ) {}

  @override
  void removeViewer(Object viewer) {}

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class StubLastReadRepo implements LastReadRepository {
  StubLastReadRepo([this.stored]);

  final LastRead? stored;
  final changes = StreamController<LastRead?>.broadcast();
  LastRead? saved;

  @override
  Future<LastRead?> get() async => stored;

  @override
  Future<void> save(LastRead value) async => saved = value;

  @override
  Stream<LastRead?> watch() => changes.stream;
}

class BoundsRepo implements MushafRepository {
  final failing = <int>{};

  @override
  Future<Either<Failure, MushafPageEntity>> getPage(int pageNumber) async =>
      failing.contains(pageNumber)
      ? const Left(CacheFailure('boom'))
      : Right(
          MushafPageEntity(pageNumber: pageNumber, ayahs: boundsOf(pageNumber)),
        );
}

void _replace<T extends Object>(T instance) {
  final sl = GetIt.instance;
  if (sl.isRegistered<T>()) sl.unregister<T>();
  sl.registerSingleton<T>(instance);
}

late BoundsRepo mushafBounds;

void setUpMushafHarness() {
  mushafBounds = BoundsRepo();
  final pages = QuranPageServiceImpl();
  _replace<QuranPageService>(pages);
  _replace<QuranMetaService>(QuranMetaServiceImpl(pageService: pages));
  _replace<GetMushafPage>(GetMushafPage(mushafBounds));
}

FasilCubit fasilCubitOver(InMemoryPlacesRepository repo) => FasilCubit(
  getPlaces: GetPlaces(repo),
  savePlace: SavePlace(repo),
  removePlace: RemovePlace(repo),
  pageService: QuranPageServiceImpl(),
);

SavedAyatCubit savedCubitOver(InMemoryPlacesRepository repo) => SavedAyatCubit(
  getPlaces: GetPlaces(repo),
  savePlace: SavePlace(repo),
  removePlace: RemovePlace(repo),
  pageService: QuranPageServiceImpl(),
);

typedef MushafHarness = ({
  MushafCubit mushaf,
  FakePlayback playback,
  FakeSettings settings,
  FakeDownloads downloads,
  FakeScreenWake wake,
  StubLastReadRepo repo,
  InMemoryPlacesRepository places,
  FasilCubit fawasil,
  SavedAyatCubit saved,
  FakeTafsirCubit tafsir,
  List<(String, Object?)> pushed,
  List<String> copied,
});

Future<MushafHarness> pumpMushafPage(
  WidgetTester tester,
  MushafArgs args, {
  FakePlayback? playback,
  FakeSettings? settings,
  Iterable<Place> places = const [],
  FakeTafsirCubit? tafsir,
  LastRead? stored,
  double textScale = 1,
  String locale = 'ar',
  Size size = const Size(360, 780),
  EdgeInsets padding = EdgeInsets.zero,
  bool accessible = false,
  bool reduceMotion = true,
  bool settle = true,
  bool placesFail = false,
  Future<void>? placesWait,
}) async {
  tester.useScreen(size);
  final copied = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'Clipboard.setData') {
        copied.add((call.arguments as Map)['text'] as String);
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  final speaker = playback ?? FakePlayback();
  final stock = InMemoryPlacesRepository(places)..wait = placesWait;
  final h = (
    mushaf: MushafCubit(
      args: args,
      currentAyahNotifier: speaker.current,
      pageService: GetIt.instance<QuranPageService>(),
      getMushafPage: GetIt.instance<GetMushafPage>(),
    ),
    playback: speaker,
    settings: settings ?? FakeSettings(),
    downloads: FakeDownloads(),
    wake: FakeScreenWake(),
    repo: StubLastReadRepo(stored),
    places: stock,
    fawasil: fasilCubitOver(stock..failNext = placesFail),
    saved: savedCubitOver(stock),
    tafsir: tafsir ?? FakeTafsirCubit(),
    pushed: <(String, Object?)>[],
    copied: copied,
  );
  final lastRead = LastReadCubit(repository: h.repo);
  await tester.pump();
  for (final cubit in <BlocBase<Object?>>[
    h.mushaf,
    h.fawasil,
    h.saved,
    h.tafsir,
    lastRead,
    h.downloads,
    h.playback,
    h.settings,
  ]) {
    addTearDown(cubit.close);
  }
  Widget Function(BuildContext, GoRouterState) other(String path) =>
      (_, state) {
        h.pushed.add((path, state.extra));
        return Scaffold(body: Text('at $path'));
      };
  final router = GoRouter(
    initialLocation: AppRouter.homePath,
    routes: [
      for (final path in [AppRouter.homePath, AppRouter.searchPath])
        GoRoute(path: path, builder: other(path)),
      GoRoute(
        path: AppRouter.mushafPath,
        builder: (_, _) => MushafPage(args: args, screenWake: h.wake),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider<SettingsCubit>.value(value: h.settings),
        BlocProvider<MushafCubit>.value(value: h.mushaf),
        BlocProvider<PlaybackCubit>.value(value: h.playback),
        BlocProvider<LastReadCubit>.value(value: lastRead),
        BlocProvider<FasilCubit>.value(value: h.fawasil),
        BlocProvider<SavedAyatCubit>.value(value: h.saved),
        BlocProvider<TafsirCubit>.value(value: h.tafsir),
        BlocProvider<SurahDownloadCubit>.value(value: h.downloads),
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        routerConfig: router,
        theme: furqanTheme(FurqanColors.of(AppLook.light)),
        locale: Locale(locale),
        localizationsDelegates: appDelegates,
        supportedLocales: S.delegate.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: reduceMotion,
            accessibleNavigation: accessible,
            padding: padding,
            viewPadding: padding,
          ),
          child: child!,
        ),
      ),
    ),
  );
  router.push(AppRouter.mushafPath);
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }
  h.pushed.clear();
  return h;
}

Future<void> closeReader(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 9));
}

Future<void> loadArt(WidgetTester tester) async {
  for (var i = 0; i < 40; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump(const Duration(milliseconds: 40));
  }
}
