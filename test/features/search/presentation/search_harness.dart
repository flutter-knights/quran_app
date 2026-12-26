import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/semantic_colors.dart';
import 'package:quran_app/core/di/service_locator.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/adhkar/presentation/cubit/adhkar_catalog_cubit.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/usecases/check_hadith_source.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_local_hadith_texts.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/download_book_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/hadith_bookmark_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/hadith_places_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/hadith_text_size_cubit.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/domain/services/quran_page_service.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_state.dart';
import 'package:quran_app/features/search/presentation/cubit/hadith_wording_cubit.dart';
import 'package:quran_app/features/search/presentation/cubit/recent_searches_cubit.dart';
import 'package:quran_app/features/search/presentation/pages/matching_ayat_page.dart';
import 'package:quran_app/features/search/presentation/pages/matching_hadith_page.dart';
import 'package:quran_app/features/search/presentation/pages/search_page.dart';
import 'package:quran_app/features/search/presentation/utils/search_routes.dart';
import 'package:quran_app/features/search/presentation/widgets/search_scope.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:quran_app/features/surah/domain/entities/last_read.dart';
import 'package:quran_app/features/surah/domain/usecases/get_mushaf_page.dart';
import 'package:quran_app/features/surah/presentation/cubit/last_read/last_read_cubit.dart';
import 'package:quran_app/features/tafsir/domain/entities/tafsir.dart';
import 'package:quran_app/features/tafsir/domain/repositories/tafsir_repository.dart';
import 'package:quran_app/features/tafsir/domain/usecases/get_ayah_tafsir.dart';
import 'package:quran_app/features/tafsir/presentation/cubit/tafsir_cubit.dart';

import '../../../support/app_harness.dart';
import '../../adhkar/presentation/adhkar_harness.dart'
    show BundledMushafPages, FakeCatalog;
import '../../ahadith/hadith_fixture.dart';
import '../../ahadith/presentation/fake_ahadith.dart';
import '../../notifications/presentation/alerts_test_harness.dart'
    show MemStorage;
import '../search_fakes.dart';

export '../../../support/app_harness.dart';
export '../search_fakes.dart';

class FakePlayback extends Cubit<PlaybackState> implements PlaybackCubit {
  FakePlayback() : super(const PlaybackState());

  final played = <Object>[];

  void recite(AyahIdentifier ayah) => emit(
    PlaybackState(currentAyah: ayah, requestedAyah: ayah, isPlaying: true),
  );

  @override
  Future<void> playSelected(AyahIdentifier ayah) async => played.add(ayah);

  @override
  Future<void> playRange({
    required AyahIdentifier start,
    required AyahIdentifier end,
  }) async => played.add((start, end));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeLastRead extends Cubit<LastRead?> implements LastReadCubit {
  FakeLastRead() : super(null);

  void at(LastRead place) => emit(place);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeTafsir implements TafsirRepository {
  String? words;

  @override
  Future<Either<Failure, Tafsir>> getAyahTafsir({
    required int surah,
    required int ayah,
    required int page,
    required CancelToken cancelToken,
  }) async => Right(
    Tafsir(surah: surah, ayah: ayah, text: words ?? 'شرح $surah:$ayah'),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class SearchHarness {
  SearchHarness() {
    HydratedBloc.storage = MemStorage();
    sl
      ..registerSingleton(world.findAnswer)
      ..registerSingleton(world.findInBook)
      ..registerFactory(world.cubit)
      ..registerSingleton(GetHadithBook(hadithCatalog))
      ..registerFactory(
        () => HadithWordingCubit(
          source.loadTexts,
          GetLocalHadithTexts(source),
          CheckHadithSource(source),
        ),
      )
      ..registerLazySingleton(RecentSearchesCubit.new)
      ..registerLazySingleton<DownloadBookCubit>(source.downloads)
      ..registerLazySingleton<HadithBookmarkCubit>(source.bookmarks)
      ..registerLazySingleton(HadithPlacesCubit.new)
      ..registerLazySingleton(HadithTextSizeCubit.new)
      ..registerSingleton<GetMushafPage>(BundledMushafPages())
      ..registerFactory(
        () => TafsirCubit(
          getAyahTafsir: GetAyahTafsir(tafsir),
          pageService: QuranPageServiceImpl(),
        ),
      );
    addTearDown(sl.reset);
  }

  final world = SearchWorld();
  final source = FakeAhadith();
  final playback = FakePlayback();
  final lastRead = FakeLastRead();
  final tafsir = FakeTafsir();
  final catalog = FakeCatalog();
  late final settings = SettingsCubit();
  final pushed = <({String path, Object? extra})>[];
  late GoRouter router;

  RecentSearchesCubit get recents => sl();

  List<String> get recentQueries => [
    for (final search in recents.state) search.query,
  ];

  void hadith(String query, Map<String, List<String>> books) =>
      world.hadith.has(query, books);

  void hadithCounts(String query, Map<String, int> counts) => hadith(query, {
    for (final MapEntry(key: slug, value: count) in counts.entries)
      slug: [
        for (final HadithEntry(:number) in bookOf(slug).entries.take(count))
          number,
      ],
  });

  GoRouter _router(
    Object? extra, {
    required bool adhkar,
    required bool grades,
  }) {
    void saw(String path, Object? extra) {
      final visit = (path: path, extra: extra);
      if (pushed.isEmpty || pushed.last != visit) pushed.add(visit);
    }

    return GoRouter(
      initialLocation: '/under/test',
      routes: [
        GoRoute(
          path: '/under',
          builder: (_, _) => const Scaffold(body: Text('under')),
          routes: [
            GoRoute(
              path: 'test',
              builder: (_, _) => SearchScope(
                child: SearchPage.from(extra, adhkarFirst: adhkar),
              ),
            ),
          ],
        ),
        GoRoute(
          path: AppRouter.searchAyatPath,
          builder: (_, state) {
            saw(AppRouter.searchAyatPath, state.extra);
            return MatchingAyatPage(args: state.extra! as MatchingAyatArgs);
          },
        ),
        GoRoute(
          path: AppRouter.searchHadithPath,
          builder: (_, state) {
            saw(AppRouter.searchHadithPath, state.extra);
            return SearchScope(
              child: MatchingHadithPage(
                args: state.extra! as MatchingHadithArgs,
                grades: grades,
              ),
            );
          },
        ),
        for (final path in [
          AppRouter.mushafPath,
          AppRouter.hadithPath,
          AppRouter.adhkarReadingPath,
          AppRouter.adhkarSearchPath,
        ])
          GoRoute(
            path: path,
            builder: (_, state) {
              saw(path, state.extra);
              return Scaffold(body: Text('at $path'));
            },
          ),
      ],
    );
  }

  Future<void> open(
    WidgetTester tester, {
    Object? extra,
    bool adhkar = false,
    bool grades = false,
    String locale = 'ar',
    AppLook look = AppLook.light,
    double textScale = 1,
    Size size = phone,
    TransitionBuilder? above,
  }) async {
    router = _router(extra, adhkar: adhkar, grades: grades);
    addTearDown(router.dispose);
    await tester.pumpRouter(
      router,
      locale: locale,
      look: look,
      textScale: textScale,
      size: size,
      above: (context, app) {
        final providers = MultiBlocProvider(
          providers: [
            BlocProvider<AdhkarCatalogCubit>.value(value: catalog),
            BlocProvider<PlaybackCubit>.value(value: playback),
            BlocProvider<LastReadCubit>.value(value: lastRead),
            BlocProvider.value(value: settings),
          ],
          child: app!,
        );
        return above == null ? providers : above(context, providers);
      },
    );
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 700));
  }

  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await answered(tester);
  }

  Future<void> answered(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 800));
  }
}

Future<void> expectUsable(WidgetTester tester) async {
  expect(tester.takeException(), isNull);
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
}
