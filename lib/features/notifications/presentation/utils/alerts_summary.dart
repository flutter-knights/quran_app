import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/core/localization/counted.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_day_cubit.dart';
import 'package:quran_app/features/notifications/domain/entities/reliability_status.dart';
import 'package:quran_app/features/notifications/domain/services/alert_health.dart';
import 'package:quran_app/features/notifications/presentation/cubit/alerts_sync_cubit.dart';
import 'package:quran_app/features/notifications/presentation/cubit/reliability_cubit.dart';
import 'package:quran_app/features/notifications/presentation/cubit/reliability_state.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';

enum AlertsVerdict {
  loading,
  allOff,
  unknown,
  noTimes,
  off,
  syncFailed,
  attention,
  ok,
}

int enabledAlerts(BuildContext context) => context.select(
  (SettingsCubit c) => c.state.settingsModel.enabledAlertCount,
);

List<AlertStep> stepsFor(BuildContext context, ReliabilityStatus status) =>
    alertSteps(
      status: status,
      anyEnabled: enabledAlerts(context) > 0,
      hasTimes: context.select((PrayerDayCubit c) => c.state.day != null),
      now: DateTime.now(),
      android: defaultTargetPlatform == TargetPlatform.android,
    );

AlertsVerdict alertsVerdict(BuildContext context) {
  if (enabledAlerts(context) == 0) return AlertsVerdict.allOff;
  final reliability = context.watch<ReliabilityCubit>().state;
  final (hasTimes, waiting) = context.select(
    (PrayerDayCubit c) =>
        (c.state.day != null, c.state.day == null && c.state.loading),
  );
  final syncFailed = context.select((AlertsSyncCubit c) => c.state.failed);
  if (reliability is ReliabilityLoading || waiting) {
    return AlertsVerdict.loading;
  }
  final status = reliability.known;
  if (status == null) return AlertsVerdict.unknown;
  if (!status.notificationsEnabled) return AlertsVerdict.off;
  if (!hasTimes) return AlertsVerdict.noTimes;
  if (syncFailed) return AlertsVerdict.syncFailed;
  final health = alertHealth(
    status,
    stepsFor(context, status),
    anyEnabled: true,
  );
  return health == AlertHealth.ok ? AlertsVerdict.ok : AlertsVerdict.attention;
}

String? verdictText(BuildContext context, AlertsVerdict verdict) {
  final s = PendingS.of(context);
  return switch (verdict) {
    AlertsVerdict.loading => null,
    AlertsVerdict.allOff => s.alerts_enabledCount(0),
    AlertsVerdict.unknown => s.alerts_statusUnknown,
    AlertsVerdict.noTimes => s.alerts_statusNoTimes,
    AlertsVerdict.off => s.alerts_status_off,
    AlertsVerdict.syncFailed => s.alerts_syncFailed,
    AlertsVerdict.attention => s.alerts_status_attention,
    AlertsVerdict.ok => s.state_ok,
  };
}

String? alertsSummary(BuildContext context) {
  final verdict = alertsVerdict(context);
  return verdict == AlertsVerdict.ok
      ? PendingS.of(
          context,
        ).set_alertsWorking(Counted.prayer.of(context, enabledAlerts(context)))
      : verdictText(context, verdict);
}
