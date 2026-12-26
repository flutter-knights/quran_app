import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:go_transitions/go_transitions.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/router/app_shell.dart';
import 'package:quran_app/core/di/service_locator.dart' show sl;
import 'package:quran_app/features/adhkar/domain/entities/adhkar_category.dart';
import 'package:quran_app/features/adhkar/presentation/pages/adhkar_category_page.dart';
import 'package:quran_app/features/adhkar/presentation/pages/adhkar_favourites_page.dart';
import 'package:quran_app/features/adhkar/presentation/pages/adhkar_hub_page.dart';
import 'package:quran_app/features/adhkar/presentation/pages/adhkar_reading_page.dart';
import 'package:quran_app/features/adhkar/presentation/pages/adhkar_session_page.dart';
import 'package:quran_app/features/adhkar/presentation/utils/adhkar_args.dart';
import 'package:quran_app/features/ahadith/presentation/pages/ahadith_list_page.dart';
import 'package:quran_app/features/ahadith/presentation/pages/books_list_page.dart';
import 'package:quran_app/features/ahadith/presentation/pages/hadith_page.dart';
import 'package:quran_app/features/ahadith/presentation/pages/kitab_page.dart';
import 'package:quran_app/features/ahadith/presentation/pages/saved_hadith_page.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_routes.dart';
import 'package:quran_app/features/bookmarks/presentation/pages/bookmarks_page.dart';
import 'package:quran_app/features/home/presentation/cubit/location_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_calendar_cubit.dart';
import 'package:quran_app/features/home/presentation/pages/city/city_page.dart';
import 'package:quran_app/features/home/presentation/pages/times/month_page.dart';
import 'package:quran_app/features/home/presentation/pages/times/times_page.dart';
import 'package:quran_app/features/home/presentation/pages/today/today_page.dart';
import 'package:quran_app/features/notifications/presentation/cubit/test_adhan_cubit.dart';
import 'package:quran_app/features/notifications/presentation/pages/alert_status_page.dart';
import 'package:quran_app/features/notifications/presentation/pages/alerts_page.dart';
import 'package:quran_app/features/notifications/presentation/pages/prayer_strip_page.dart';
import 'package:quran_app/features/notifications/presentation/pages/test_adhan_page.dart';
import 'package:quran_app/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:quran_app/features/qibla/presentation/cubit/qibla_cubit.dart';
import 'package:quran_app/features/qibla/presentation/pages/qibla_page.dart';
import 'package:quran_app/features/quran_playback/presentation/pages/recitations/recitations_page.dart';
import 'package:quran_app/features/quran_playback/presentation/pages/reciters/reciters_page.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/with_mini_player.dart';
import 'package:quran_app/features/search/presentation/pages/matching_ayat_page.dart';
import 'package:quran_app/features/search/presentation/pages/matching_hadith_page.dart';
import 'package:quran_app/features/search/presentation/pages/search_page.dart';
import 'package:quran_app/features/search/presentation/utils/search_routes.dart';
import 'package:quran_app/features/search/presentation/widgets/search_scope.dart';
import 'package:quran_app/features/settings/presentation/cubit/storage_cubit.dart';
import 'package:quran_app/features/settings/presentation/pages/about_page.dart';
import 'package:quran_app/features/settings/presentation/pages/appearance_page.dart';
import 'package:quran_app/features/settings/presentation/pages/method_page.dart';
import 'package:quran_app/features/settings/presentation/pages/settings_page.dart';
import 'package:quran_app/features/settings/presentation/pages/storage_page.dart';
import 'package:quran_app/features/surah/presentation/cubit/mushaf/mushaf_cubit.dart';
import 'package:quran_app/features/surah/presentation/cubit/surah/surah_cubit.dart';
import 'package:quran_app/features/surah/presentation/pages/mushaf/mushaf_page.dart';
import 'package:quran_app/features/surah/presentation/pages/surah_list/surah_list_page.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_args.dart';
import 'package:quran_app/features/tafsir/presentation/cubit/tafsir_cubit.dart';

GoRouter createRouter({required String initialLocation}) => GoRouter(
  initialLocation: initialLocation,
  routes: [
    GoRoute(
      path: AppRouter.onboardingPath,
      pageBuilder: GoTransitions.fade
          .withStyle(curve: Curves.easeInOut)
          .build(
            settings: const GoTransitionSettings(
              duration: Duration(milliseconds: 450),
            ),
            builder: (context, state) => const OnboardingPage(),
          ),
    ),
    StatefulShellRoute.indexedStack(
      builder: (_, _, shell) => AppShell(shell: shell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRouter.homePath,
              pageBuilder: _fadePage(
                builder: (context, state) => const TodayPage(),
              ),
            ),
            GoRoute(
              path: AppRouter.timesPath,
              pageBuilder: _fadePage(
                builder: (context, state) =>
                    _calendarScope(TimesPage(day: state.extra as DateTime?)),
              ),
            ),
            GoRoute(
              path: AppRouter.timesMonthPath,
              pageBuilder: _fadePage(
                builder: (context, state) => _calendarScope(const MonthPage()),
              ),
            ),
            GoRoute(
              path: AppRouter.qiblaPath,
              pageBuilder: _fadePage(
                builder: (context, state) => BlocProvider(
                  create: (context) {
                    final cubit = sl<QiblaCubit>();
                    final saved = context.read<LocationCubit>().state.saved;
                    if (saved != null) cubit.setLocation(saved);
                    return cubit;
                  },
                  child: const QiblaPage(),
                ),
              ),
            ),
            GoRoute(
              path: AppRouter.settingsPath,
              pageBuilder: _fadePage(
                builder: (context, state) =>
                    _storageScope(const SettingsPage()),
              ),
            ),
            GoRoute(
              path: AppRouter.notificationsPath,
              pageBuilder: _fadePage(
                builder: (context, state) => const AlertsPage(),
              ),
            ),
            GoRoute(
              path: AppRouter.prayerStripPath,
              pageBuilder: _fadePage(
                builder: (context, state) => const PrayerStripPage(),
              ),
            ),
            GoRoute(
              path: AppRouter.alertsReliabilityPath,
              pageBuilder: _fadePage(
                builder: (context, state) => const AlertStatusPage(),
              ),
            ),
            GoRoute(
              path: AppRouter.testAdhanPath,
              pageBuilder: _fadePage(
                builder: (context, state) => BlocProvider(
                  create: (_) => sl<TestAdhanCubit>(),
                  child: const TestAdhanPage(),
                ),
              ),
            ),
            GoRoute(
              path: AppRouter.appearancePath,
              pageBuilder: _fadePage(
                builder: (context, state) => const AppearancePage(),
              ),
            ),
            GoRoute(
              path: AppRouter.settingsRecitersPath,
              pageBuilder: _fadePage(
                builder: (context, state) => const RecitersPage(),
              ),
            ),
            GoRoute(
              path: AppRouter.methodPath,
              pageBuilder: _fadePage(
                builder: (context, state) => const MethodPage(),
              ),
            ),
            GoRoute(
              path: AppRouter.storagePath,
              pageBuilder: _fadePage(
                builder: (context, state) => _storageScope(const StoragePage()),
              ),
            ),
            GoRoute(
              path: AppRouter.aboutPath,
              pageBuilder: _fadePage(
                builder: (context, state) => const AboutPage(),
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRouter.surahListPath,
              pageBuilder: _fadePage(
                builder: (context, state) => BlocProvider(
                  create: (_) => sl<SurahCubit>()..fetchSurahs(),
                  child: const SurahListPage(),
                ),
              ),
            ),
            GoRoute(
              path: AppRouter.bookmarksPath,
              pageBuilder: _fadePage(
                builder: (context, state) => const BookmarksPage(),
              ),
            ),
            GoRoute(
              path: AppRouter.recitationsPath,
              pageBuilder: _fadePage(
                builder: (context, state) => const RecitationsPage(),
              ),
            ),
            GoRoute(
              path: AppRouter.recitationsRecitersPath,
              pageBuilder: _fadePage(
                builder: (context, state) => const RecitersPage(),
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRouter.adhkarPath,
              pageBuilder: _fadePage(
                builder: (context, state) => const AdhkarHubPage(),
              ),
            ),
            GoRoute(
              path: AppRouter.adhkarCategoryPath,
              pageBuilder: _fadePage(
                builder: (context, state) =>
                    AdhkarCategoryPage(id: state.extra as AdhkarCategoryId),
              ),
            ),
            GoRoute(
              path: AppRouter.adhkarFavouritesPath,
              pageBuilder: _fadePage(
                builder: (context, state) => const AdhkarFavouritesPage(),
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRouter.booksPath,
              pageBuilder: _fadePage(
                builder: (context, state) => BooksListPage(),
              ),
            ),
            GoRoute(
              path: AppRouter.ahadithPath,
              pageBuilder: _fadePage(
                builder: (context, state) =>
                    AhadithListPage(bookSlug: state.extra as String),
              ),
            ),
            GoRoute(
              path: AppRouter.savedHadithPath,
              pageBuilder: _fadePage(
                builder: (context, state) => const SavedHadithPage(),
              ),
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: AppRouter.cityPath,
      pageBuilder: _dockedPage((context, state) => const CityPage()),
    ),
    GoRoute(
      path: AppRouter.recitersPath,
      pageBuilder: _fadePage(
        builder: (context, state) => const RecitersPage(docked: true),
      ),
    ),
    GoRoute(
      path: AppRouter.mushafPath,
      pageBuilder: _fadePage(builder: (context, state) => _mushafScope(state)),
    ),
    GoRoute(
      path: AppRouter.hadithPath,
      pageBuilder: _dockedPage(
        (context, state) => HadithPage(args: HadithArgs.from(state.extra)),
      ),
    ),
    GoRoute(
      path: AppRouter.kitabPath,
      pageBuilder: _dockedPage(
        (context, state) => KitabPage(args: state.extra as KitabArgs),
      ),
    ),
    GoRoute(
      path: AppRouter.adhkarReadingPath,
      pageBuilder: _dockedPage(
        (context, state) =>
            AdhkarReadingPage(args: state.extra as AdhkarReadingArgs),
      ),
    ),
    GoRoute(
      path: AppRouter.adhkarSessionPath,
      pageBuilder: _fadePage(
        builder: (context, state) =>
            AdhkarSessionPage(args: state.extra as AdhkarSessionArgs),
      ),
    ),
    GoRoute(
      path: AppRouter.adhkarSearchPath,
      pageBuilder: _fadePage(
        builder: (context, state) =>
            SearchScope(child: SearchPage.from(state.extra, adhkarFirst: true)),
      ),
    ),
    GoRoute(
      path: AppRouter.searchPath,
      pageBuilder: _fadePage(
        builder: (context, state) =>
            SearchScope(child: SearchPage.from(state.extra)),
      ),
    ),
    GoRoute(
      path: AppRouter.searchAyatPath,
      pageBuilder: _dockedPage(
        (context, state) =>
            MatchingAyatPage(args: state.extra as MatchingAyatArgs),
      ),
    ),
    GoRoute(
      path: AppRouter.searchHadithPath,
      pageBuilder: _dockedPage(
        (context, state) => SearchScope(
          child: MatchingHadithPage(args: state.extra as MatchingHadithArgs),
        ),
      ),
    ),
  ],
);

Widget _calendarScope(Widget page) =>
    BlocProvider(create: (_) => sl<PrayerCalendarCubit>(), child: page);

Widget _storageScope(Widget page) =>
    BlocProvider(create: (_) => sl<StorageCubit>()..measure(), child: page);

Widget _mushafScope(GoRouterState state) {
  final args = _mushafArgsFrom(state.extra);
  return MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => sl<MushafCubit>(param1: args)),
      BlocProvider(create: (_) => sl<TafsirCubit>()),
    ],
    child: MushafPage(args: args),
  );
}

MushafArgs _mushafArgsFrom(Object? extra) {
  if (extra is MushafArgs) return extra;
  if (extra is int) return MushafArgs(page: extra);
  return const MushafArgs(page: 1);
}

GoRouterPageBuilder _dockedPage(GoRouterWidgetBuilder builder) => _fadePage(
  builder: (context, state) => WithMiniPlayer(child: builder(context, state)),
);

GoRouterPageBuilder _fadePage({required GoRouterWidgetBuilder builder}) =>
    GoTransitions.fade
        .withStyle(curve: Curves.easeInOut)
        .build(
          settings: const GoTransitionSettings(
            duration: Duration(milliseconds: 200),
          ),
          builder: builder,
        );
