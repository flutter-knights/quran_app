import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:go_transitions/go_transitions.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/router/app_shell.dart';
import 'package:quran_app/features/adhkar/domain/entities/adhkar_category.dart';
import 'package:quran_app/features/adhkar/presentation/pages/adhkar_category_page.dart';
import 'package:quran_app/features/adhkar/presentation/pages/adhkar_favourites_page.dart';
import 'package:quran_app/features/adhkar/presentation/pages/adhkar_hub_page.dart';
import 'package:quran_app/features/adhkar/presentation/pages/adhkar_reading_page.dart';
import 'package:quran_app/features/adhkar/presentation/pages/adhkar_search_page.dart';
import 'package:quran_app/features/adhkar/presentation/pages/adhkar_session_page.dart';
import 'package:quran_app/features/adhkar/presentation/utils/adhkar_args.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/presentation/pages/ahadith_list_page.dart';
import 'package:quran_app/features/ahadith/presentation/pages/books_list_page.dart';
import 'package:quran_app/features/ahadith/presentation/pages/hadith_page.dart';
import 'package:quran_app/features/bookmarks/presentation/pages/bookmarks_page.dart';
import 'package:quran_app/features/home/presentation/cubit/location_cubit.dart';
import 'package:quran_app/features/qibla/presentation/cubit/qibla_cubit.dart';
import 'package:quran_app/features/qibla/presentation/pages/qibla_page.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_calendar_cubit.dart';
import 'package:quran_app/features/home/presentation/pages/city/city_page.dart';
import 'package:quran_app/features/home/presentation/pages/times/month_page.dart';
import 'package:quran_app/features/home/presentation/pages/times/times_page.dart';
import 'package:quran_app/features/home/presentation/pages/today/today_page.dart';
import 'package:quran_app/features/notifications/presentation/cubit/android_sdk_cubit.dart';
import 'package:quran_app/features/notifications/presentation/cubit/today_prayer_times_cubit.dart';
import 'package:quran_app/features/notifications/presentation/pages/notifications_settings_page.dart';
import 'package:quran_app/features/notifications/presentation/pages/prayer_strip_settings_page.dart';
import 'package:quran_app/features/notifications/presentation/pages/reliability_page.dart';
import 'package:quran_app/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:quran_app/features/settings/presentation/pages/settings_page.dart';
import 'package:quran_app/features/splash/pages/splash_page.dart';
import 'package:quran_app/features/search/presentation/cubit/search_cubit.dart';
import 'package:quran_app/features/surah/presentation/cubit/surah/surah_cubit.dart';
import 'package:quran_app/features/surah/presentation/cubit/mushaf/mushaf_cubit.dart';
import 'package:quran_app/features/tafsir/presentation/cubit/tafsir_cubit.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_args.dart';
import 'package:quran_app/features/surah/presentation/pages/mushaf/mushaf_page.dart';
import 'package:quran_app/features/surah/presentation/pages/surah_list/surah_list_page.dart';

import '../../core/di/dependency_injection.dart';

GoRouter createRouter({required String initialLocation}) => GoRouter(
  initialLocation: initialLocation,
  routes: [
    GoRoute(
      path: AppRouter.splashPath,
      pageBuilder: GoTransitions.fade.withScale.build(
        builder: (context, state) => SplashPage(),
      ),
    ),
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
                builder: (context, state) => const SettingsPage(),
              ),
            ),
            GoRoute(
              path: AppRouter.notificationsPath,
              pageBuilder: _fadePage(
                builder: (context, state) => BlocProvider(
                  create: (_) => sl<TodayPrayerTimesCubit>()..load(),
                  child: const NotificationsSettingsPage(),
                ),
              ),
            ),
            GoRoute(
              path: AppRouter.prayerStripPath,
              pageBuilder: _fadePage(
                builder: (context, state) => MultiBlocProvider(
                  providers: [
                    BlocProvider(
                      create: (_) => sl<TodayPrayerTimesCubit>()..load(),
                    ),
                    BlocProvider(create: (_) => sl<AndroidSdkCubit>()..load()),
                  ],
                  child: const PrayerStripSettingsPage(),
                ),
              ),
            ),
            GoRoute(
              path: AppRouter.alertsReliabilityPath,
              pageBuilder: _fadePage(
                builder: (context, state) => const ReliabilityPage(),
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRouter.surahListPath,
              pageBuilder: _fadePage(
                tabRoot: true,
                builder: (context, state) => MultiBlocProvider(
                  providers: [
                    BlocProvider(
                      create: (_) => sl<SurahCubit>()..fetchSurahs(),
                    ),
                    BlocProvider(create: (_) => sl<SearchCubit>()),
                  ],
                  child: SurahListPage(),
                ),
              ),
            ),
            GoRoute(
              path: AppRouter.bookmarksPath,
              pageBuilder: _fadePage(
                builder: (context, state) => const BookmarksPage(),
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRouter.adhkarPath,
              pageBuilder: _fadePage(
                tabRoot: true,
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
                tabRoot: true,
                builder: (context, state) => BooksListPage(),
              ),
            ),
            GoRoute(
              path: AppRouter.ahadithPath,

              pageBuilder: _fadePage(
                builder: (context, state) {
                  final bookSlug = state.extra as String;

                  return AhadithListPage(bookSlug: bookSlug);
                },
              ),
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: AppRouter.cityPath,
      pageBuilder: _fadePage(builder: (context, state) => const CityPage()),
    ),
    GoRoute(
      path: AppRouter.mushafPath,
      pageBuilder: _fadePage(builder: (context, state) => _mushafScope(state)),
    ),
    GoRoute(
      path: AppRouter.hadithPath,
      pageBuilder: _fadePage(
        builder: (context, state) {
          final extra = state.extra as ({Hadith hadith, String bookSlug});
          return HadithPage(hadith: extra.hadith, bookSlug: extra.bookSlug);
        },
      ),
    ),
    GoRoute(
      path: AppRouter.adhkarReadingPath,
      pageBuilder: _fadePage(
        builder: (context, state) =>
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
        builder: (context, state) => const AdhkarSearchPage(),
      ),
    ),
  ],
);

Widget _calendarScope(Widget page) =>
    BlocProvider(create: (_) => sl<PrayerCalendarCubit>(), child: page);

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

GoRouterPageBuilder _fadePage({
  required GoRouterWidgetBuilder builder,
  bool tabRoot = false,
}) => GoTransitions.fade
    .withStyle(curve: Curves.easeInOut)
    .build(
      settings: const GoTransitionSettings(
        duration: Duration(milliseconds: 200),
      ),
      builder: tabRoot
          ? (context, state) => BackToToday(child: builder(context, state))
          : builder,
    );
