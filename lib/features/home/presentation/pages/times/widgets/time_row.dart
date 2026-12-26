import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/prayer/prayer_moment.dart';
import 'package:quran_app/core/prayer/prayer_wording.dart';
import 'package:quran_app/core/widgets/controls/app_tap.dart';
import 'package:quran_app/core/widgets/line/ink_line.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/core/widgets/type/big_name.dart';
import 'package:quran_app/features/home/presentation/pages/times/widgets/prayer_time_text.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_alert.dart';
import 'package:quran_app/features/notifications/presentation/widgets/alert_mark.dart';

class TimeRow extends StatelessWidget {
  const TimeRow({
    super.key,
    required this.name,
    required this.prayer,
    required this.at,
    required this.wording,
    this.alert,
    this.delivered = true,
    this.past = false,
    this.about = false,
    this.minHeight = 56,
    this.onTap,
  });

  final String name;
  final PrayerName prayer;
  final DateTime at;
  final PrayerWording wording;
  final PrayerAlert? alert;
  final bool delivered;
  final bool past;
  final bool about;
  final double minHeight;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final s = PendingS.of(context);
    final stacked =
        context.largeText ||
        about && MediaQuery.textScalerOf(context).scale(10) > 10;
    final title = Text(
      name,
      style: AppType.heading.copyWith(
        color: past ? c.ink2 : c.ink,
        fontWeight: past ? FontWeight.w500 : FontWeight.w700,
      ),
    );
    final time = PrayerTimeText(at, wording: wording, past: past, about: about);
    final mark = switch (alert) {
      final alert? => AlertMark(alert, delivered: delivered, dim: past),
      null when prayer == PrayerName.sunrise => AppText(
        s.times_fajrEnd,
        role: TextRole.caption,
        color: c.ink2,
      ),
      null => const SizedBox.shrink(),
    };
    return Semantics(
      container: true,
      button: onTap != null,
      label: [
        name,
        if (about) s.times_about(wording.time(at)) else wording.time(at),
        if (alert case final alert?)
          alertWording(s, alert, delivered: delivered).$2
        else if (prayer == PrayerName.sunrise)
          s.times_fajrEnd,
      ].join(wording.arabic ? '، ' : ', '),
      onTap: onTap,
      excludeSemantics: true,
      child: AppTap(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: minHeight),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: AppSpace.gutter,
              vertical: stacked ? 14 : 6,
            ),
            child: stacked
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      title,
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        spacing: 12,
                        children: [
                          time,
                          Flexible(child: mark),
                        ],
                      ),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(child: title),
                      SizedBox(width: about ? 128 : 88, child: time),
                      SizedBox(
                        width: 92,
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: mark,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class OpenTimeRow extends StatelessWidget {
  const OpenTimeRow({
    super.key,
    required this.moment,
    required this.at,
    required this.wording,
    required this.alert,
    required this.onTap,
    this.delivered = true,
    this.place,
  });

  final PrayerMoment moment;
  final DateTime at;
  final PrayerWording wording;
  final PrayerAlert alert;
  final bool delivered;
  final String? place;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final s = PendingS.of(context);
    final name = wording.big(moment);
    final phrase = wording.shortPhrase(moment, place: place);
    final time = PrayerTimeText(at, wording: wording);
    final mark = AlertMark(alert, delivered: delivered);
    final ends = [
      wording.nameOn(moment.from, at),
      wording.nameOn(moment.to, moment.changesAt),
    ];
    return Semantics(
      container: true,
      button: true,
      label: [
        [
          if (moment.current == null) name else s.times_now(name),
          wording.time(at),
          alertWording(s, alert, delivered: delivered).$2,
        ].join(wording.arabic ? '، ' : ', '),
        phrase,
      ].join('. '),
      onTap: onTap,
      excludeSemantics: true,
      child: AppTap(
        color: c.sunken,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpace.gutter,
            context.largeText ? 12 : 8,
            AppSpace.gutter,
            context.largeText ? 18 : 12,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (context.largeText) ...[
                BigName(name),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  spacing: 12,
                  children: [
                    time,
                    Flexible(child: mark),
                  ],
                ),
                const SizedBox(height: 4),
              ] else
                Row(
                  children: [
                    Expanded(child: BigName(name)),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 4,
                      children: [time, mark],
                    ),
                  ],
                ),
              AppText(phrase, role: TextRole.row),
              const SizedBox(height: 4),
              InkLine(
                at: moment.progress,
                ticks: const [.004, .996],
                lite: true,
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final end in ends)
                    Flexible(
                      child: AppText(
                        end,
                        role: TextRole.caption,
                        color: c.ink2,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
