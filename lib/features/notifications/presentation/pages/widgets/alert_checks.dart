import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/prayer/prayer_wording.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/controls/setting_row.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_day_cubit.dart';
import 'package:quran_app/features/notifications/domain/entities/reliability_status.dart';
import 'package:quran_app/features/notifications/domain/entities/system_settings_target.dart';
import 'package:quran_app/features/notifications/domain/services/next_alert.dart';
import 'package:quran_app/features/notifications/presentation/pages/widgets/alert_steps.dart';
import 'package:quran_app/features/notifications/presentation/utils/loud_prayers.dart';
import 'package:quran_app/features/notifications/presentation/widgets/alert_mark.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';

class AlertChecks extends StatelessWidget {
  const AlertChecks(this.status, {super.key, required this.blocked});

  final ReliabilityStatus status;
  final bool blocked;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final loud = loudPrayers(context);
    return RowGroup(
      children: [
        if (!blocked) const _Next(),
        if (status.notificationsEnabled)
          _Check(title: s.rel_notifications, body: s.rel_allowed),
        if (defaultTargetPlatform == TargetPlatform.android) ...[
          if (status.exactAlarmsAllowed)
            _Check(title: s.rel_exactAlarms, body: s.rel_allowed),
          if (status.batteryUnrestricted)
            _Check(title: s.state_battery, body: s.rel_batteryUnrestricted)
          else if (!status.batteryMatters)
            SettingRow(
              title: s.state_battery,
              subtitle: s.rel_batteryRestricted,
              mark: AppIcon(AppIcons.warn, color: context.furqan.warn),
              onTap: () =>
                  openPhoneSetting(context, SystemSettingsTarget.battery),
            ),
          SettingRow(
            title: s.state_silentRow,
            subtitle: loud.isEmpty
                ? s.state_silentRowSub
                : s.state_silentRowExcept(
                    PrayerWording.of(context).names(loud),
                  ),
          ),
        ] else ...[
          SettingRow(title: s.alerts_sound_adhan, subtitle: s.state_iosClip),
          SettingRow(title: s.state_iosSilent, subtitle: s.state_iosSilentSub),
        ],
      ],
    );
  }
}

class _Check extends StatelessWidget {
  const _Check({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final ok = context.furqan.ok;
    return SettingRow(
      title: title,
      subtitle: body,
      mark: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          AppIcon(AppIcons.check, size: 20, color: ok),
          Flexible(
            child: AppText(
              PendingS.of(context).state_works,
              weight: FontWeight.w600,
              color: ok,
            ),
          ),
        ],
      ),
    );
  }
}

class _Next extends StatelessWidget {
  const _Next();

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final settings = context.watch<SettingsCubit>().state.settingsModel;
    final day = context.watch<PrayerDayCubit>().state.day;
    if (day == null) return const SizedBox.shrink();
    final now = DateTime.now();
    final next = nextAlert(
      now: now,
      today: day.today.timings,
      tomorrow: day.tomorrow?.timings,
      alerts: settings.prayerAlerts,
    );
    if (next == null) return const SizedBox.shrink();
    final wording = PrayerWording.of(
      context,
      use24Hour: settings.is24HourFormat,
    );
    final name = wording.nameOn(next.prayer, next.at);
    final time = wording.time(next.at);
    return SettingRow(
      title: s.state_next,
      subtitle: next.at.day == now.day
          ? '$name $time'
          : s.state_nextTomorrow(name, time),
      mark: AlertMark(next.alert),
    );
  }
}
