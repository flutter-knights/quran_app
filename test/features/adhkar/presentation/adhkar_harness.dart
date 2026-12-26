import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/app_theme.dart';
import 'package:quran_app/config/theme/semantic_colors.dart';
import 'package:quran_app/core/di/service_locator.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/prayer/prayer_moment.dart';
import 'package:quran_app/features/adhkar/presentation/cubit/adhkar_catalog_cubit.dart';
import 'package:quran_app/features/adhkar/presentation/cubit/adhkar_prefs_cubit.dart';
import 'package:quran_app/features/adhkar/presentation/cubit/adhkar_progress_cubit.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/home/domain/entities/prayer_day.dart';
import 'package:quran_app/features/home/presentation/cubit/location_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/location_request_result.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_day_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_state.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:quran_app/features/surah/domain/entities/mushaf_page_entity.dart';
import 'package:quran_app/features/surah/domain/usecases/get_mushaf_page.dart';
import 'package:quran_app/generated/l10n.dart';

import '../../../support/app_harness.dart';
import '../../home/prayer_day_fixtures.dart';
import '../../notifications/presentation/alerts_test_harness.dart'
    show MemStorage;
import '../../surah/mushaf_bounds_fixture.dart';
import '../adhkar_fixture.dart';

export '../../../support/app_harness.dart';

class FakeCatalog extends Cubit<AdhkarCatalogState>
    implements AdhkarCatalogCubit {
  FakeCatalog([AdhkarCatalogState? state])
    : super(state ?? AdhkarCatalogLoaded(allAdhkar));

  var loads = 0;

  @override
  Future<void> load() async => loads++;

  void show(AdhkarCatalogState state) => emit(state);
}

class FakePrayerDay extends Cubit<PrayerDayState> implements PrayerDayCubit {
  FakePrayerDay() : super(const PrayerDayState());

  var reloads = 0;

  void at(DateTime now) => emit(
    PrayerDayState(
      day: PrayerDay(location: cairo, today: cairoTimes),
      moment: PrayerMoment.at(now, cairoTimes.timings),
    ),
  );

  void none() => emit(const PrayerDayState());

  void loading() => emit(const PrayerDayState(loading: true));

  void fail() => emit(const PrayerDayState(failure: NetworkFailure('')));

  @override
  Future<void> reload() async => reloads++;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeLocation extends Cubit<LocationState> implements LocationCubit {
  FakeLocation() : super(const LocationState(saved: cairo));

  var requests = 0;

  void show(Location? saved) => emit(LocationState(saved: saved));

  @override
  Future<LocationRequestResult> requestAndRefresh() async {
    requests++;
    return LocationRequestResult.openedSettings;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakePlayback extends Cubit<PlaybackState> implements PlaybackCubit {
  FakePlayback() : super(const PlaybackState());

  void play() => emit(const PlaybackState(isPlaying: true));

  @override
  Future<void> pause() async => emit(const PlaybackState());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class BundledMushafPages implements GetMushafPage {
  @override
  Future<Either<Failure, MushafPageEntity>> call(int pageNumber) async => Right(
    MushafPageEntity(pageNumber: pageNumber, ayahs: boundsOf(pageNumber)),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class AdhkarHarness {
  AdhkarHarness({DateTime? now}) : now = now ?? DateTime(2026, 12, 24, 16, 30) {
    HydratedBloc.storage = MemStorage();
    prayers.at(this.now);
  }

  DateTime now;
  final catalog = FakeCatalog();
  final prayers = FakePrayerDay();
  final location = FakeLocation();
  final playback = FakePlayback();
  final pushed = <({String path, Object? extra})>[];
  late final settings = SettingsCubit();
  late final prefs = AdhkarPrefsCubit();
  late final progress = AdhkarProgressCubit(clock: () => now);
  late GoRouter router;

  void showTime(DateTime time) {
    now = time;
    prayers.at(time);
  }

  Future<void> pump(
    WidgetTester tester,
    Widget home, {
    Size size = const Size(360, 740),
    double textScale = 1,
    String locale = 'ar',
    AppLook look = AppLook.light,
    MediaQueryData Function(MediaQueryData)? media,
  }) async {
    if (!sl.isRegistered<GetMushafPage>()) {
      sl.registerSingleton<GetMushafPage>(BundledMushafPages());
      addTearDown(() => sl.unregister<GetMushafPage>());
    }
    tester.useScreen(size);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    router = GoRouter(
      initialLocation: '/under/test',
      routes: [
        GoRoute(
          path: '/under',
          builder: (_, _) => const Scaffold(body: Text('under')),
          routes: [
            GoRoute(
              path: 'test',
              builder: (context, _) => media == null
                  ? home
                  : MediaQuery(
                      data: media(MediaQuery.of(context)),
                      child: home,
                    ),
            ),
          ],
        ),
        for (final path in [
          AppRouter.mushafPath,
          AppRouter.hadithPath,
          AppRouter.cityPath,
          AppRouter.adhkarPath,
          AppRouter.adhkarCategoryPath,
          AppRouter.adhkarReadingPath,
          AppRouter.adhkarSessionPath,
          AppRouter.adhkarFavouritesPath,
          AppRouter.adhkarSearchPath,
        ])
          GoRoute(
            path: path,
            builder: (_, state) {
              final visit = (path: path, extra: state.extra);
              if (pushed.isEmpty || pushed.last != visit) pushed.add(visit);
              return Scaffold(body: Text('at $path'));
            },
          ),
      ],
    );
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AdhkarCatalogCubit>.value(value: catalog),
          BlocProvider<PrayerDayCubit>.value(value: prayers),
          BlocProvider<LocationCubit>.value(value: location),
          BlocProvider<PlaybackCubit>.value(value: playback),
          BlocProvider.value(value: progress),
          BlocProvider.value(value: prefs),
          BlocProvider.value(value: settings),
        ],
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          theme: furqanTheme(FurqanColors.of(look)),
          locale: Locale(locale),
          supportedLocales: S.delegate.supportedLocales,
          localizationsDelegates: appDelegates,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }
}
