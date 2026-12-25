import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/localization/day_wording.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/prayer/prayer_moment.dart';
import 'package:quran_app/core/prayer/prayer_wording.dart';
import 'package:quran_app/core/widgets/feedback/app_skeleton.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/line/brand_mark.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/home/domain/entities/prayer_times.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_day_cubit.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_alert.dart';
import 'package:quran_app/features/notifications/domain/entities/strip_style.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';

class StripPreview extends StatelessWidget {
  const StripPreview({super.key, required this.style, required this.on});

  final StripStyle style;
  final bool on;

  static const _sample = {
    PrayerName.fajr: '05:15',
    PrayerName.sunrise: '06:48',
    PrayerName.dhuhr: '11:55',
    PrayerName.asr: '14:43',
    PrayerName.maghrib: '17:02',
    PrayerName.isha: '18:25',
  };

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final c = context.furqan;
    final PrayerDayState(:day, :moment, :loading) = context
        .watch<PrayerDayCubit>()
        .state;
    final waiting = loading && day == null;
    final sample = day == null;
    final shown = moment ?? PrayerMoment.at(DateTime.now(), _sample)!;
    return ColoredBox(
      color: c.sunken,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.gutter,
          14,
          AppSpace.gutter,
          16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Semantics(
              container: true,
              image: true,
              label: s.strip_preview,
              excludeSemantics: true,
              child: AnimatedOpacity(
                duration: context.motion.change,
                opacity: on ? 1 : .45,
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.15,
                  child: AppSkeleton(
                    enabled: waiting,
                    child: _Notification(
                      style: style,
                      moment: shown,
                      timings: day?.today.timings ?? _sample,
                      date: day?.today.date,
                    ),
                  ),
                ),
              ),
            ),
            if (!on || (sample && !waiting))
              AppText(
                on ? s.strip_sample : s.strip_off,
                role: TextRole.caption,
                weight: FontWeight.w600,
                color: c.ink2,
              ),
          ],
        ),
      ),
    );
  }
}

class _Notification extends StatelessWidget {
  const _Notification({
    required this.style,
    required this.moment,
    required this.timings,
    required this.date,
  });

  final StripStyle style;
  final PrayerMoment moment;
  final Map<PrayerName, String> timings;
  final Date? date;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final night = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final shade = night ? FurqanColors.dark : FurqanColors.light;
    final area = switch (style.look) {
      StripLook.system => shade,
      StripLook.light => FurqanColors.light,
      StripLook.dark => FurqanColors.dark,
    };
    final wording = PrayerWording.of(
      context,
      use24Hour: context.select(
        (SettingsCubit c) => c.state.settingsModel.is24HourFormat,
      ),
    );
    final head = AppType.caption.copyWith(height: 1.4, color: shade.ink2);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      decoration: BoxDecoration(
        color: shade.raised,
        borderRadius: BorderRadius.circular(AppRadius.r4),
        border: Border.all(color: shade.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 36),
            child: Row(
              spacing: 7,
              children: [
                Container(
                  width: 20,
                  height: 20,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: shade.solid,
                  ),
                  child: ColorFiltered(
                    colorFilter: ColorFilter.mode(
                      shade.onSolid,
                      BlendMode.srcIn,
                    ),
                    child: const BrandMark(size: 14),
                  ),
                ),
                Text(
                  s.strip_appName,
                  style: head.copyWith(
                    fontWeight: FontWeight.w600,
                    color: shade.ink,
                  ),
                ),
                Expanded(
                  child: style.showCountdown
                      ? _Countdown(moment, wording: wording, style: head)
                      : const SizedBox.shrink(),
                ),
                AppIcon(
                  style.expanded ? AppIcons.up : AppIcons.down,
                  size: 20,
                  color: shade.ink2,
                ),
              ],
            ),
          ),
          AnimatedSize(
            duration: context.motion.change,
            alignment: Alignment.topCenter,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(
                style.expanded ? AppRadius.r3 : AppRadius.r2,
              ),
              child: ColoredBox(
                color: area.page,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (style.expanded) _dates(context, area, wording),
                    SizedBox(
                      height: style.expanded ? 90 : 48,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final prayer in alertPrayers)
                            Expanded(
                              child: _Cell(
                                name: wording.nameOn(prayer, moment.now),
                                at: prayerTimeOn(moment.now, timings[prayer]),
                                wording: wording,
                                current: prayer == moment.current,
                                expanded: style.expanded,
                                colors: area,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dates(
    BuildContext context,
    FurqanColors area,
    PrayerWording wording,
  ) {
    final words = DayWording.of(context);
    final date = this.date;
    final style = AppType.caption.copyWith(
      height: 1.5,
      fontWeight: FontWeight.w600,
    );
    final weekday = words.weekday(moment.now);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 12,
        children: [
          Text(
            date == null
                ? weekday
                : '${PendingS.of(context).today_weekday(weekday)} '
                      '${words.digits(int.tryParse(date.day) ?? date.day)} '
                      '${words.hijriMonth(ar: date.month, en: date.enMonth)}',
            style: style.copyWith(color: area.ink),
          ),
          Text(
            PendingS.of(context).strip_nextLine(
              [
                wording.nameOn(moment.next, moment.nextAt),
                if (moment.nextIsTomorrow) PendingS.of(context).strip_tomorrow,
              ].join(' '),
              wording.time(moment.nextAt),
            ),
            style: style.copyWith(color: area.ink2),
          ),
        ],
      ),
    );
  }
}

class _Countdown extends StatefulWidget {
  const _Countdown(this.moment, {required this.wording, required this.style});

  final PrayerMoment moment;
  final PrayerWording wording;
  final TextStyle style;

  @override
  State<_Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<_Countdown> {
  late final _timer = Timer.periodic(
    const Duration(seconds: 1),
    (_) => setState(() => _ticks++),
  );
  int _ticks = 0;

  @override
  void initState() {
    super.initState();
    _timer;
  }

  @override
  void didUpdateWidget(_Countdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.moment != widget.moment) _ticks = 0;
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.moment.remaining.inSeconds - _ticks;
    final seconds = left < 0 ? 0 : left;
    String two(int n) => '$n'.padLeft(2, '0');
    final clock = widget.wording.digits(
      '${seconds ~/ 3600}:${two(seconds ~/ 60 % 60)}:${two(seconds % 60)}',
    );
    final name = widget.wording.nameOn(
      widget.moment.next,
      widget.moment.nextAt,
    );
    return Text(
      '${PendingS.of(context).strip_nextIn(name)} $clock',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: widget.style,
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.name,
    required this.at,
    required this.wording,
    required this.current,
    required this.expanded,
    required this.colors,
  });

  final String name;
  final DateTime? at;
  final PrayerWording wording;
  final bool current;
  final bool expanded;
  final FurqanColors colors;

  @override
  Widget build(BuildContext context) {
    final color = current ? colors.ink : colors.ink2;
    final style = AppType.caption.copyWith(
      fontSize: expanded ? 15 : 14,
      height: expanded ? 22 / 15 : 19 / 14,
      fontWeight: current ? FontWeight.w700 : FontWeight.w500,
      color: color,
    );
    final at = this.at;
    return Column(
      children: [
        SizedBox(height: expanded ? 2 : 3),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.topCenter,
            child: Column(
              children: [
                Text(
                  name,
                  style: expanded
                      ? style.copyWith(
                          fontSize: 16,
                          height: 26 / 16,
                          fontWeight: FontWeight.w700,
                        )
                      : style,
                ),
                if (at != null) Text(wording.clock(at), style: style),
                if (expanded && at != null && !wording.use24Hour)
                  Text(
                    wording.marker(at),
                    style: style.copyWith(fontSize: 13, height: 18 / 13),
                  ),
              ],
            ),
          ),
        ),
        Container(
          height: current ? 6 : 2,
          color: current ? colors.solid : colors.lineStrong,
        ),
      ],
    );
  }
}
