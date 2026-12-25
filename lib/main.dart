import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/hive_config.dart';
import 'package:quran_app/config/hydrated_bloc_config.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/router/app_routes.dart';
import 'package:quran_app/config/router/now_playing_route.dart';
import 'package:quran_app/config/theme/app_theme.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/di/dependency_injection.dart';
import 'package:quran_app/core/notifications/prayer_notification_scheduler.dart';
import 'package:quran_app/features/adhkar/presentation/cubit/adhkar_catalog_cubit.dart';
import 'package:quran_app/features/adhkar/presentation/cubit/adhkar_prefs_cubit.dart';
import 'package:quran_app/features/adhkar/presentation/cubit/adhkar_progress_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/download_book_cubit.dart';
import 'package:quran_app/features/bookmarks/domain/usecases/migrate_places.dart';
import 'package:quran_app/features/bookmarks/presentation/cubit/fasil_cubit.dart';
import 'package:quran_app/features/bookmarks/presentation/cubit/saved_ayat_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/location_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_day_cubit.dart';
import 'package:quran_app/features/home/presentation/widgets/prayer_day_keeper.dart';
import 'package:quran_app/features/notifications/presentation/cubit/alerts_sync_cubit.dart';
import 'package:quran_app/features/notifications/presentation/cubit/reliability_cubit.dart';
import 'package:quran_app/features/notifications/presentation/pages/widgets/reload_status_on_sync.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/surah_download_listener.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:quran_app/features/surah/presentation/cubit/last_read/last_read_cubit.dart';
import 'package:quran_app/generated/l10n.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  runApp(const AppLoader());
}

class AppLoader extends StatefulWidget {
  const AppLoader({super.key});

  @override
  State<AppLoader> createState() => _AppLoaderState();
}

class _AppLoaderState extends State<AppLoader> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _initAll();
  }

  Future<void> _initAll() async {
    await initHydratedCubit();
    await initHive();
    await initGetIt();
    (await sl<MigratePlaces>()()).fold(
      (f) => debugPrint('MigratePlaces failed: ${f.message}'),
      (_) {},
    );
    if (!mounted) return;
    setState(() => _ready = true);

    // init() is non-interactive (timezone + channels only) — safe to run
    // unconditionally. It must NOT be gated on a location-permission poll:
    // a user who taps "Not now" on location leaves permission at `denied`,
    // which would spin a 300ms loop forever and never init the scheduler.
    try {
      await sl<PrayerNotificationScheduler>().init();
    } catch (e, st) {
      debugPrint('PrayerNotificationScheduler.init failed: $e\n$st');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: furqanTheme(FurqanColors.light),
        darkTheme: furqanTheme(FurqanColors.dark),
        home: const Scaffold(),
      );
    }
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => sl<SettingsCubit>()),
        BlocProvider(create: (_) => sl<FasilCubit>()),
        BlocProvider(create: (_) => sl<SavedAyatCubit>()),
        BlocProvider(create: (_) => sl<LastReadCubit>()),
        BlocProvider(create: (_) => sl<PlaybackCubit>()),
        BlocProvider(create: (_) => sl<DownloadBookCubit>()),
        BlocProvider(
          create: (_) =>
              sl<SurahDownloadCubit>()
                ..refresh(sl<PlaybackCubit>().state.reciter),
        ),
        BlocProvider(create: (_) => sl<AlertsSyncCubit>()),
        BlocProvider(
          create: (_) => sl<AdhkarCatalogCubit>()..load(),
          lazy: false,
        ),
        BlocProvider(create: (_) => sl<AdhkarProgressCubit>()),
        BlocProvider(create: (_) => sl<AdhkarPrefsCubit>()),
        BlocProvider(create: (_) => sl<LocationCubit>(), lazy: false),
        BlocProvider(create: (_) => sl<PrayerDayCubit>()),
        BlocProvider(create: (_) => sl<ReliabilityCubit>()),
      ],
      child: const PrayerDayKeeper(
        child: ReloadStatusOnSync(child: QuranApp()),
      ),
    );
  }
}

class QuranApp extends StatefulWidget {
  const QuranApp({super.key});

  @override
  State<QuranApp> createState() => _QuranAppState();
}

class _QuranAppState extends State<QuranApp> {
  late final GoRouter _router;
  late final StreamSubscription<bool> _notificationSub;

  @override
  void initState() {
    super.initState();
    // Read the already-hydrated settings once to pick the entry route, then
    // build the router a single time (kept out of the BlocBuilder below so
    // navigation state survives theme/locale changes). First run → splash
    // (which hands off to the landing); later runs → splash if enabled,
    // otherwise straight to home.
    final settings = context.read<SettingsCubit>().state.settingsModel;
    final initialLocation =
        settings.hasCompletedOnboarding && !settings.showSplashOnLaunch
        ? AppRouter.homePath
        : AppRouter.splashPath;
    _router = createRouter(initialLocation: initialLocation);
    final playback = context.read<PlaybackCubit>();
    _notificationSub = listenNowPlaying(
      AudioService.notificationClicked,
      _router,
      () => playback.state.nowPlaying,
    );
  }

  @override
  void dispose() {
    _notificationSub.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsCubit, SettingsState>(
      buildWhen: (p, c) =>
          p.settingsModel.theme != c.settingsModel.theme ||
          p.settingsModel.isArabic != c.settingsModel.isArabic,
      builder: (context, state) {
        final settings = state.settingsModel;
        return MaterialApp.router(
          debugShowCheckedModeBanner: false,
          title: 'Quran',
          theme: settings.theme.light,
          darkTheme: furqanTheme(FurqanColors.dark),
          themeMode: settings.theme.mode,
          locale: settings.isArabic ? const Locale('ar') : const Locale('en'),
          supportedLocales: S.delegate.supportedLocales,
          localizationsDelegates: const [
            S.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          routerConfig: _router,
          builder: (context, child) => AnnotatedRegion(
            value: systemBars(context.furqan),
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 2,
              child: SurahDownloadListener(child: child!),
            ),
          ),
        );
      },
    );
  }
}
