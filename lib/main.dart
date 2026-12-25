import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/app_licences.dart';
import 'package:quran_app/config/router/alert_route.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/router/app_routes.dart';
import 'package:quran_app/config/router/now_playing_route.dart';
import 'package:quran_app/config/startup.dart';
import 'package:quran_app/config/theme/app_theme.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/di/dependency_injection.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/notifications/prayer_notification_scheduler.dart';
import 'package:quran_app/core/usecases/usecase.dart';
import 'package:quran_app/features/adhkar/presentation/cubit/adhkar_catalog_cubit.dart';
import 'package:quran_app/features/adhkar/presentation/cubit/adhkar_prefs_cubit.dart';
import 'package:quran_app/features/adhkar/presentation/cubit/adhkar_progress_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/download_book_cubit.dart';
import 'package:quran_app/features/bookmarks/presentation/cubit/fasil_cubit.dart';
import 'package:quran_app/features/bookmarks/presentation/cubit/saved_ayat_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/location_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_day_cubit.dart';
import 'package:quran_app/features/home/presentation/widgets/prayer_day_keeper.dart';
import 'package:quran_app/features/notifications/domain/entities/alert_destination.dart';
import 'package:quran_app/features/notifications/domain/usecases/watch_opened_alerts.dart';
import 'package:quran_app/features/notifications/presentation/cubit/alerts_sync_cubit.dart';
import 'package:quran_app/features/notifications/presentation/cubit/reliability_cubit.dart';
import 'package:quran_app/features/notifications/presentation/pages/widgets/reload_status_on_sync.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/surah_download_listener.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:quran_app/features/splash/presentation/pages/app_start.dart';
import 'package:quran_app/features/surah/presentation/cubit/last_read/last_read_cubit.dart';
import 'package:quran_app/generated/l10n.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(appLicences);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  runApp(
    AppStart(
      open: openAppData,
      isStorageFull: isStorageFull,
      builder: (_) => const AppScope(),
    ),
  );
}

class AppScope extends StatefulWidget {
  const AppScope({super.key});

  @override
  State<AppScope> createState() => _AppScopeState();
}

class _AppScopeState extends State<AppScope> {
  @override
  void initState() {
    super.initState();
    _startScheduler();
  }

  Future<void> _startScheduler() async {
    try {
      await sl<PrayerNotificationScheduler>().init();
    } catch (e, st) {
      debugPrint('PrayerNotificationScheduler.init failed: $e\n$st');
    }
  }

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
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
    child: const PrayerDayKeeper(child: ReloadStatusOnSync(child: QuranApp())),
  );
}

class QuranApp extends StatefulWidget {
  const QuranApp({super.key});

  @override
  State<QuranApp> createState() => _QuranAppState();
}

class _QuranAppState extends State<QuranApp> {
  late final GoRouter _router;
  late final StreamSubscription<bool> _notificationSub;
  late final StreamSubscription<AlertDestination> _alertSub;

  @override
  void initState() {
    super.initState();
    final settings = context.read<SettingsCubit>().state.settingsModel;
    _router = createRouter(
      initialLocation: settings.hasCompletedOnboarding
          ? AppRouter.homePath
          : AppRouter.onboardingPath,
    );
    final playback = context.read<PlaybackCubit>();
    _notificationSub = listenNowPlaying(
      AudioService.notificationClicked,
      _router,
      () => playback.state.nowPlaying,
    );
    _alertSub = sl<WatchOpenedAlerts>()(NoParams()).listen(_openAlert);
  }

  Future<void> _openAlert(AlertDestination destination) async {
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    final settings = context.read<SettingsCubit>().state.settingsModel;
    if (settings.hasCompletedOnboarding) openAlert(_router, destination);
  }

  @override
  void dispose() {
    _notificationSub.cancel();
    _alertSub.cancel();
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
          onGenerateTitle: (context) => PendingS.of(context).strip_appName,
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
