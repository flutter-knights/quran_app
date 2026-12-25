import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/app_theme.dart';
import 'package:quran_app/config/theme/semantic_colors.dart';
import 'package:quran_app/core/widgets/layout/tab_reselect.dart';
import 'package:quran_app/features/bookmarks/domain/entities/place.dart';
import 'package:quran_app/features/bookmarks/presentation/cubit/fasil_cubit.dart';
import 'package:quran_app/features/bookmarks/presentation/cubit/saved_ayat_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_cubit.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:quran_app/features/surah/data/datasources/surah_local_data_source.dart';
import 'package:quran_app/features/surah/data/repositories/surah_repo_impl.dart';
import 'package:quran_app/features/surah/domain/entities/last_read.dart';
import 'package:quran_app/features/surah/domain/entities/surah_entity.dart';
import 'package:quran_app/features/surah/domain/repositories/surah_repo.dart';
import 'package:quran_app/features/surah/domain/usecases/get_surah_list.dart';
import 'package:quran_app/features/surah/presentation/cubit/last_read/last_read_cubit.dart';
import 'package:quran_app/features/surah/presentation/cubit/surah/surah_cubit.dart';
import 'package:quran_app/features/surah/presentation/pages/surah_list/surah_list_page.dart';
import 'package:quran_app/generated/l10n.dart';

import '../../../../../support/app_harness.dart';
import '../../../../bookmarks/place_fakes.dart';
import '../mushaf/mushaf_page_harness.dart';

class FlakySurahs implements SurahRepository {
  FlakySurahs({this.failing = false, this.waiting = false});

  final _real = SurahRepositoryImpl(SurahLocalDataSourceImpl());
  bool failing;
  final bool waiting;

  @override
  Future<List<SurahEntity>> getAllSurahs() {
    if (waiting) return Future.any(const []);
    return failing ? Future.error('boom') : _real.getAllSurahs();
  }
}

typedef TabHarness = ({
  FakePlayback playback,
  InMemoryPlacesRepository places,
  FasilCubit fawasil,
  SavedAyatCubit saved,
  FlakySurahs surahs,
  TabReselect reselect,
  StubLastReadRepo repo,
  List<(String, Object?)> pushed,
});

Future<TabHarness> pumpMushafTab(
  WidgetTester tester, {
  Widget page = const SurahListPage(),
  LastRead? last,
  Iterable<Place> places = const [],
  InMemoryPlacesRepository? repository,
  FlakySurahs? surahs,
  FakePlayback? playback,
  bool placesFail = false,
  bool use24h = false,
  String locale = 'ar',
  AppLook look = AppLook.light,
  double textScale = 1,
  Size size = phone,
  bool reduceMotion = true,
}) async {
  rootBundle.clear();
  final stock = repository ?? InMemoryPlacesRepository(places);
  final h = (
    playback: playback ?? FakePlayback(),
    places: stock,
    fawasil: fasilCubitOver(stock..failNext = placesFail),
    saved: savedCubitOver(stock),
    surahs: surahs ?? FlakySurahs(),
    reselect: TabReselect(),
    repo: StubLastReadRepo(last),
    pushed: <(String, Object?)>[],
  );
  final settings = FakeSettings(use24h: use24h);
  final lastRead = LastReadCubit(repository: h.repo);
  final list = SurahCubit(GetSurahList(h.surahs))..fetchSurahs();
  await tester.pump();
  for (final cubit in <BlocBase<Object?>>[
    h.playback,
    h.fawasil,
    h.saved,
    settings,
    lastRead,
    list,
  ]) {
    addTearDown(cubit.close);
  }
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => TabReselectScope(reselect: h.reselect, child: page),
      ),
      for (final path in [
        AppRouter.mushafPath,
        AppRouter.searchPath,
        AppRouter.recitationsPath,
      ])
        GoRoute(
          path: path,
          builder: (_, state) {
            h.pushed.add((path, state.extra));
            return Scaffold(body: Text('at $path'));
          },
        ),
    ],
  );
  addTearDown(router.dispose);
  tester.useScreen(size);
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider<SettingsCubit>.value(value: settings),
        BlocProvider<PlaybackCubit>.value(value: h.playback),
        BlocProvider<LastReadCubit>.value(value: lastRead),
        BlocProvider<FasilCubit>.value(value: h.fawasil),
        BlocProvider<SavedAyatCubit>.value(value: h.saved),
        BlocProvider<SurahCubit>.value(value: list),
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        routerConfig: router,
        theme: furqanTheme(FurqanColors.of(look)),
        locale: Locale(locale),
        localizationsDelegates: appDelegates,
        supportedLocales: S.delegate.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: reduceMotion,
          ),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  return h;
}
