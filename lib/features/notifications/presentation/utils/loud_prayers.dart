import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_alert.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';

bool ringsInSilent(PrayerAlert alert) =>
    alert.enabled &&
    alert.ringInSilent &&
    alert.sound == PrayerSound.adhan &&
    defaultTargetPlatform == TargetPlatform.android;

List<PrayerName> loudPrayers(BuildContext context) {
  final alerts = context
      .watch<SettingsCubit>()
      .state
      .settingsModel
      .prayerAlerts;
  return [
    for (final prayer in alertPrayers)
      if (alerts[prayer] case final alert? when ringsInSilent(alert)) prayer,
  ];
}
