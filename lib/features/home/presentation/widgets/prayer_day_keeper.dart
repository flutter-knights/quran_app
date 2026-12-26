import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/core/di/service_locator.dart';
import 'package:quran_app/features/home/domain/entities/prayer_day.dart';
import 'package:quran_app/features/home/domain/usecases/pre_cache_prayer_times.dart';
import 'package:quran_app/features/home/presentation/cubit/location_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_day_cubit.dart';
import 'package:quran_app/features/home/presentation/utils/location_reload.dart';
import 'package:quran_app/features/notifications/presentation/cubit/alerts_sync_cubit.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';

class PrayerDayKeeper extends StatefulWidget {
  const PrayerDayKeeper({super.key, required this.child});

  final Widget child;

  @override
  State<PrayerDayKeeper> createState() => _PrayerDayKeeperState();
}

class _PrayerDayKeeperState extends State<PrayerDayKeeper> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        reloadPrayerTimes(context);
        _sync();
      },
    );
    reloadPrayerTimes(context);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _sync() {
    if (context
        .read<SettingsCubit>()
        .state
        .settingsModel
        .hasCompletedOnboarding) {
      context.read<AlertsSyncCubit>().requestSync();
    }
  }

  Future<void> _keepMonths(PrayerDay day) async {
    if (day.isStale) return;
    final settings = context.read<SettingsCubit>().state.settingsModel;
    final fetched = await sl<PreCachePrayerTimes>()(
      PreCachePrayerTimesParams(
        location: day.location,
        method: settings.calculationMethod,
        school: settings.asrSchool,
      ),
    );
    if (!fetched || !mounted) return;
    _sync();
    if (day.tomorrow == null) reloadPrayerTimes(context);
  }

  @override
  Widget build(BuildContext context) => MultiBlocListener(
    listeners: [
      BlocListener<LocationCubit, LocationState>(
        listenWhen: (prev, curr) =>
            locationReloadNeeded(prev.saved, curr.saved),
        listener: (context, _) => reloadPrayerTimes(context),
      ),
      BlocListener<PrayerDayCubit, PrayerDayState>(
        listenWhen: (prev, curr) => curr.day != null && prev.day != curr.day,
        listener: (context, state) {
          _sync();
          unawaited(_keepMonths(state.day!));
        },
      ),
      BlocListener<SettingsCubit, SettingsState>(
        listenWhen: (prev, curr) =>
            prev.settingsModel.hasCompletedOnboarding !=
                curr.settingsModel.hasCompletedOnboarding ||
            AlertsSyncCubit.needsSync(prev.settingsModel, curr.settingsModel),
        listener: (_, _) => _sync(),
      ),
      BlocListener<SettingsCubit, SettingsState>(
        listenWhen: (prev, curr) => AlertsSyncCubit.needsStripRefresh(
          prev.settingsModel,
          curr.settingsModel,
        ),
        listener: (context, _) =>
            context.read<AlertsSyncCubit>().requestStripRefresh(),
      ),
      BlocListener<SettingsCubit, SettingsState>(
        listenWhen: (prev, curr) =>
            prev.settingsModel.calculationMethod !=
                curr.settingsModel.calculationMethod ||
            prev.settingsModel.asrSchool != curr.settingsModel.asrSchool,
        listener: (context, _) => reloadPrayerTimes(context),
      ),
    ],
    child: widget.child,
  );
}
