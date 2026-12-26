import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/prayer/prayer_moment.dart';
import 'package:quran_app/core/prayer/prayer_wording.dart';
import 'package:quran_app/core/widgets/controls/app_tap.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/line/ink_line.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/core/widgets/type/big_name.dart';
import 'package:quran_app/features/home/domain/entities/prayer_times.dart';
import 'package:quran_app/features/home/presentation/pages/today/widgets/fold_stretch.dart';
import 'package:quran_app/features/home/presentation/pages/today/widgets/upright_day.dart';
import 'package:quran_app/features/home/presentation/widgets/day_line.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_alert.dart';
import 'package:quran_app/features/notifications/presentation/cubit/reliability_cubit.dart';
import 'package:quran_app/features/notifications/presentation/widgets/alert_mark.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';

PrayerWording todayWording(BuildContext context) => PrayerWording.of(
  context,
  use24Hour: context.select(
    (SettingsCubit c) => c.state.settingsModel.is24HourFormat,
  ),
);

String prayerSentence(
  BuildContext context,
  PrayerMoment moment,
  PrayerWording wording, {
  String? alert,
}) {
  final s = PendingS.of(context);
  final comma = wording.arabic ? '، ' : ', ';
  return [
    s.today_times,
    if (moment.current != null) s.today_now(wording.big(moment)),
    [
      [wording.phrase(moment), ?wording.followUp(moment)].join('. '),
      ?alert,
    ].join(comma),
  ].join('. ');
}

class PrayerBlock extends StatelessWidget {
  const PrayerBlock({super.key, required this.times, required this.moment});

  final PrayerTimes times;
  final PrayerMoment moment;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final s = PendingS.of(context);
    final wording = todayWording(context);
    final gap = FoldGap.of(context);
    final alert =
        context.select(
          (SettingsCubit c) =>
              c.state.settingsModel.prayerAlerts[moment.justBegan
                  ? moment.lead
                  : moment.next],
        ) ??
        const PrayerAlert();
    final delivered = context.select(
      (ReliabilityCubit c) => c.state.delivers(alert.sound),
    );
    final mark = AlertMark(alert, delivered: delivered, compact: true);
    final followUp = wording.followUp(moment);
    void open() => context.push(AppRouter.timesPath);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          link: true,
          label: prayerSentence(
            context,
            moment,
            wording,
            alert: alertSentence(s, alert, delivered: delivered),
          ),
          onTap: open,
          excludeSemantics: true,
          child: AppTap(
            onTap: open,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpace.gutter,
                    gap,
                    AppSpace.gutter,
                    0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      BigName(wording.big(moment)),
                      Row(
                        spacing: 8,
                        children: [
                          Expanded(
                            child: Wrap(
                              alignment: followUp == null
                                  ? WrapAlignment.spaceBetween
                                  : WrapAlignment.start,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 10,
                              children: [
                                AppText(
                                  wording.phrase(moment),
                                  role: TextRole.row,
                                ),
                                if (followUp != null)
                                  AppText(
                                    followUp,
                                    role: TextRole.caption,
                                    color: c.ink2,
                                  ),
                                mark,
                              ],
                            ),
                          ),
                          const AppIcon(AppIcons.forward, size: 20),
                        ],
                      ),
                    ],
                  ),
                ),
                if (!context.largeText) ...[
                  SizedBox(height: 4 + gap),
                  DayLine(
                    day: times.day!,
                    times: times,
                    moment: moment,
                    wording: wording,
                  ),
                ],
              ],
            ),
          ),
        ),
        if (context.largeText)
          UprightDay(times: times, moment: moment, wording: wording),
      ],
    );
  }
}

class PrayerBand extends StatelessWidget {
  const PrayerBand({super.key, required this.moment});

  final PrayerMoment moment;

  static const height = 78.0;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final wording = todayWording(context);
    void open() => context.push(AppRouter.timesPath);
    final end = moment.endsAt == null
        ? '${wording.nameOn(moment.next, moment.nextAt)} '
              '${wording.time(moment.nextAt)}'
        : '${wording.nameOn(PrayerName.sunrise, moment.now)} '
              '${wording.time(moment.endsAt!)}';
    return Semantics(
      container: true,
      link: true,
      label: prayerSentence(context, moment, wording),
      onTap: open,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.line)),
        ),
        child: AppTap(
          color: c.sunken,
          onTap: open,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              6,
              AppSpace.gutter,
              8,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  spacing: 8,
                  children: [
                    Text(
                      wording.nameOn(moment.from, moment.now),
                      textScaler: MediaQuery.textScalerOf(
                        context,
                      ).clamp(maxScaleFactor: 1.3),
                      style: AppType.title.copyWith(
                        fontSize: 26,
                        height: 1.5,
                        fontWeight: FontWeight.w800,
                        color: c.ink,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        wording.after(moment.untilChange),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.caption.copyWith(color: c.ink2),
                      ),
                    ),
                    Flexible(child: AppText(end, role: TextRole.row)),
                  ],
                ),
                InkLine(at: moment.progress, ticks: const [0, 1], lite: true),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
