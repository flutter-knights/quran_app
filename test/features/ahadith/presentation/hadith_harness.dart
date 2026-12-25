import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/semantic_colors.dart';
import 'package:quran_app/core/di/service_locator.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_place.dart';
import 'package:quran_app/features/ahadith/domain/usecases/check_hadith_source.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_hadith_books.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_local_hadith_texts.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/daily_hadith_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/download_book_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/hadith_bookmark_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/hadith_places_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/hadith_text_size_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/pages/ahadith_list_page.dart';
import 'package:quran_app/features/ahadith/presentation/pages/books_list_page.dart';
import 'package:quran_app/features/ahadith/presentation/pages/hadith_page.dart';
import 'package:quran_app/features/ahadith/presentation/pages/kitab_page.dart';
import 'package:quran_app/features/ahadith/presentation/pages/saved_hadith_page.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_routes.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/daily_hadith_block.dart';

import '../../../support/app_harness.dart';
import '../../notifications/presentation/alerts_test_harness.dart'
    show MemStorage;
import '../hadith_fixture.dart';
import 'fake_ahadith.dart';

export '../../../support/app_harness.dart';

class HadithHarness {
  HadithHarness() {
    HydratedBloc.storage = MemStorage();
    sl
      ..registerSingleton(GetHadithBooks(hadithCatalog))
      ..registerSingleton(GetHadithBook(hadithCatalog))
      ..registerSingleton(GetLocalHadithTexts(source))
      ..registerSingleton(CheckHadithSource(source))
      ..registerSingleton(source.getHadith)
      ..registerSingleton(source.loadTexts)
      ..registerLazySingleton<DownloadBookCubit>(source.downloads)
      ..registerLazySingleton<HadithBookmarkCubit>(source.bookmarks)
      ..registerLazySingleton(HadithPlacesCubit.new)
      ..registerLazySingleton(HadithTextSizeCubit.new)
      ..registerFactory(
        () => DailyHadithCubit(getDailyHadith: source.daily, now: () => now),
      );
    addTearDown(sl.reset);
  }

  final source = FakeAhadith();
  var now = DateTime(2026, 5, 29, 22);
  final pushed = <({String path, Object? extra})>[];
  late GoRouter router;

  DownloadBookCubit get downloads => sl();
  HadithBookmarkCubit get bookmarks => sl();
  HadithPlacesCubit get places => sl();
  HadithTextSizeCubit get size => sl();

  void readAt(String slug, String number) => places.keep(
    HadithPlace(
      bookSlug: slug,
      kitabId: bookOf(slug).entryOf(number)!.kitabId,
      number: number,
    ),
  );

  void keep(String slug, List<String> numbers) {
    source.cached[slug] = {
      for (final number in numbers)
        number: source.texts[number] ?? textOf(number),
    };
  }

  GoRouter _router(
    String at,
    Object? extra, {
    required bool grades,
    required double player,
  }) {
    GoRoute page(String path, Widget Function(Object? extra) build) => GoRoute(
      path: path,
      pageBuilder: (context, state) {
        pushed.add((path: path, extra: state.extra));
        return NoTransitionPage(key: state.pageKey, child: build(state.extra));
      },
    );
    GoRoute elsewhere(String path) =>
        page(path, (_) => Scaffold(body: Center(child: Text(path))));
    return GoRouter(
      initialLocation: at,
      initialExtra: extra,
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (_, _, shell) => Scaffold(
            body: shell,
            bottomNavigationBar: SizedBox(
              height: 60,
              child: Text('tab ${shell.currentIndex}'),
            ),
          ),
          branches: [
            StatefulShellBranch(
              routes: [
                page(
                  AppRouter.homePath,
                  (_) => const Scaffold(body: DailyHadithBlock()),
                ),
                elsewhere(AppRouter.storagePath),
              ],
            ),
            StatefulShellBranch(
              routes: [
                page(AppRouter.booksPath, (_) => const BooksListPage()),
                page(
                  AppRouter.ahadithPath,
                  (extra) => AhadithListPage(bookSlug: extra! as String),
                ),
                page(AppRouter.savedHadithPath, (_) => const SavedHadithPage()),
              ],
            ),
          ],
        ),
        page(
          AppRouter.kitabPath,
          (extra) => KitabPage(args: extra! as KitabArgs, grades: grades),
        ),
        page(
          AppRouter.hadithPath,
          (extra) => Column(
            children: [
              Expanded(
                child: HadithPage(args: HadithArgs.from(extra), grades: grades),
              ),
              SizedBox(height: player),
            ],
          ),
        ),
        elsewhere(AppRouter.searchPath),
      ],
    );
  }

  Future<void> open(
    WidgetTester tester,
    String path, {
    Object? extra,
    String locale = 'ar',
    AppLook look = AppLook.light,
    double textScale = 1,
    Size size = phone,
    bool grades = false,
    bool settle = true,
    double player = 0,
  }) async {
    router = _router(path, extra, grades: grades, player: player);
    addTearDown(router.dispose);
    await tester.pumpRouter(
      router,
      locale: locale,
      look: look,
      textScale: textScale,
      size: size,
    );
    settle ? await tester.pumpAndSettle() : await tester.pump();
  }
}

Future<void> resetHadith() => sl.reset();

void resumeApp(WidgetTester tester) => [
  AppLifecycleState.inactive,
  AppLifecycleState.resumed,
].forEach(tester.binding.handleAppLifecycleStateChanged);

Future<void> expectUsable(WidgetTester tester) async {
  expect(tester.takeException(), isNull);
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
}

Hadith realHadith(String number, {int kitabId = 1}) => textOf(
  number,
  kitabId: kitabId,
  arabic: List.filled(6, 'كلمة أولى وثانية وثالثة').join(' '),
);
