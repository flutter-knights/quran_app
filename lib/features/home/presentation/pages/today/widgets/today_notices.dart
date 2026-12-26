import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/feedback/notice.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/features/home/domain/entities/prayer_day.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_day_cubit.dart';
import 'package:quran_app/features/home/presentation/utils/location_reload.dart';
import 'package:quran_app/features/home/presentation/utils/place_wording.dart';
import 'package:quran_app/features/notifications/domain/entities/system_settings_target.dart';
import 'package:quran_app/features/notifications/presentation/cubit/reliability_cubit.dart';
import 'package:quran_app/features/notifications/presentation/utils/allow_notifications.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';

class _Retry extends StatelessWidget {
  const _Retry();

  @override
  Widget build(BuildContext context) => Transform.translate(
    offset: Offset(
      Directionality.of(context) == TextDirection.rtl ? 12 : -12,
      4,
    ),
    child: AppButton(
      PendingS.of(context).common_retry,
      kind: AppButtonKind.text,
      small: true,
      onPressed: () => reloadPrayerTimes(context),
    ),
  );
}

class NoTimesNotice extends StatelessWidget {
  const NoTimesNotice({super.key, required this.failure});

  final Failure failure;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        12,
        AppSpace.gutter,
        4,
      ),
      child: Notice(
        title: s.times_loadFailed,
        message: switch (failure) {
          NetworkFailure() => s.today_offlineBody,
          TimeoutFailure() => s.today_slowBody,
          _ => failure.message,
        },
        tone: NoticeTone.warning,
        icon: failure is NetworkFailure ? AppIcons.offline : null,
        action: const _Retry(),
      ),
    );
  }
}

class TodayNotices extends StatelessWidget {
  const TodayNotices({super.key});

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final (:day, :loading) = context.select(
      (PrayerDayCubit c) => (day: c.state.day, loading: c.state.loading),
    );
    final (hintWanted, alerts) = context.select((SettingsCubit c) {
      final settings = c.state.settingsModel;
      return (
        settings.usesNotifications && !settings.notificationHintDismissed,
        settings.prayerAlerts,
      );
    });
    final reliability = context.watch<ReliabilityCubit>();
    final blocked = reliability.state.blocked;
    final channel = reliability.state.known?.blockedAmong(alerts.values);
    final place = day?.timesPlace?.inLanguage(context);
    final notices = [
      if (day != null && day.isStale)
        Notice(
          title: day.staleCause == StaleCause.method
              ? s.today_staleMethod
              : place == null
              ? s.times_staleUnknown
              : s.times_staleTitle(place),
          message: loading
              ? s.today_updating
              : day.failure is NetworkFailure
              ? s.today_notUpdatedOffline
              : s.today_notUpdated,
          tone: NoticeTone.warning,
          icon: day.failure is NetworkFailure ? AppIcons.offline : null,
          action: loading ? null : const _Retry(),
        ),
      if (day != null && day.isOnAnotherClock)
        if (day.location.name?.inLanguage(context) case final place?)
          Notice(title: s.times_otherClock(place), tone: NoticeTone.warning),
      if ((blocked || channel != null) && hintWanted)
        Notice(
          title: blocked || channel == null
              ? s.today_blocked
              : s.state_blockedTitle(channel.name),
          icon: AppIcons.bellOff,
          onClose: context.read<SettingsCubit>().dismissNotificationHint,
          action: AppButton(
            blocked ? s.today_allow : s.rel_openSettings,
            kind: AppButtonKind.text,
            small: true,
            onPressed: blocked
                ? () => allowNotifications(context)
                : () => reliability.openSettings(
                    SystemSettingsTarget.channel,
                    channel: channel?.id,
                  ),
          ),
        ),
    ];
    if (notices.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        12,
        AppSpace.gutter,
        4,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: notices,
      ),
    );
  }
}
