import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/feedback/notice.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/home/domain/entities/prayer_day.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_day_cubit.dart';
import 'package:quran_app/features/home/presentation/utils/location_reload.dart';
import 'package:quran_app/features/home/presentation/utils/place_wording.dart';
import 'package:quran_app/features/notifications/presentation/cubit/reliability_cubit.dart';
import 'package:quran_app/features/notifications/presentation/cubit/reliability_state.dart';
import 'package:quran_app/features/notifications/presentation/utils/allow_notifications.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';

String staleTitle(BuildContext context, PrayerDay day) {
  final s = PendingS.of(context);
  if (day.staleCause == StaleCause.method) return s.times_staleMethod;
  final place = day.timesPlace?.inLanguage(context);
  return place == null ? s.times_staleUnknown : s.times_staleTitle(place);
}

class TimesNotices extends StatelessWidget {
  const TimesNotices({super.key});

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final alertsOn = context.select(
      (SettingsCubit c) => c.state.settingsModel.usesNotifications,
    );
    final status = context.watch<ReliabilityCubit>().state;
    final (:day, :loading) = context.select(
      (PrayerDayCubit c) => (day: c.state.day, loading: c.state.loading),
    );
    final notices = [
      if (alertsOn && status.blocked)
        Notice(
          title: s.times_blockedTitle,
          message: s.times_blockedBody,
          tone: NoticeTone.error,
          icon: AppIcons.bellOff,
          action: Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 4),
            child: AppButton(
              s.times_allow,
              small: true,
              onPressed: () => allowNotifications(context),
            ),
          ),
        ),
      if (day != null && day.isStale)
        Notice(
          title: staleTitle(context, day),
          message: day.staleCause == StaleCause.method
              ? null
              : loading
              ? s.times_staleLoading
              : day.failure is NetworkFailure
              ? s.times_staleBody
              : s.times_staleBodyFailed,
          tone: NoticeTone.warning,
          icon: day.failure is NetworkFailure ? AppIcons.offline : null,
          action: loading
              ? null
              : Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 4),
                  child: AppButton(
                    s.common_retry,
                    small: true,
                    kind: AppButtonKind.outline,
                    onPressed: () => reloadPrayerTimes(context),
                  ),
                ),
        ),
      if (day != null && day.isOnAnotherClock)
        if (day.location.name?.inLanguage(context) case final place?)
          Notice(
            title: s.times_otherClock(place),
            message: s.times_otherClockBody(place),
            tone: NoticeTone.warning,
          ),
      if (alertsOn &&
          status.known?.exactAlarmsAllowed == false &&
          !status.blocked)
        Notice(
          title: s.times_exactDenied,
          tone: NoticeTone.warning,
          action: AppButton(
            s.times_fix,
            small: true,
            kind: AppButtonKind.text,
            onPressed: () => context.push(AppRouter.alertsReliabilityPath),
          ),
        ),
      if (alertsOn && status is ReliabilityUnavailable)
        AppText(
          s.times_statusUnknown,
          role: TextRole.caption,
          color: context.furqan.ink2,
        ),
    ];
    if (notices.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.gutter,
        vertical: 14,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: notices,
      ),
    );
  }
}
