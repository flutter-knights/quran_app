import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/localization/day_wording.dart';
import 'package:quran_app/core/prayer/prayer_moment.dart';
import 'package:quran_app/core/prayer/prayer_wording.dart';
import 'package:quran_app/core/widgets/controls/app_tap.dart';
import 'package:quran_app/core/widgets/line/ink_line.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/core/widgets/type/big_name.dart';
import 'package:quran_app/features/home/domain/entities/prayer_times.dart';

const _padding = 12.0;
const _dateFlex = 80;
const _hijriFlex = 22;
const _timeFlex = 48;
const _flexSum = _dateFlex + _hijriFlex + 6 * _timeFlex;

class _Grid extends StatelessWidget {
  const _Grid({required this.date, required this.hijri, required this.times});

  final Widget date;
  final Widget hijri;
  final List<Widget> times;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(start: _padding),
    child: Row(
      children: [
        Expanded(flex: _dateFlex, child: date),
        Expanded(
          flex: _hijriFlex,
          child: Center(child: hijri),
        ),
        for (final time in times)
          Expanded(
            flex: _timeFlex,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: time,
              ),
            ),
          ),
      ],
    ),
  );
}

class _Fit extends StatelessWidget {
  const _Fit(this.text, {required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(text, maxLines: 1, style: style),
  );
}

class MonthHead extends StatelessWidget {
  const MonthHead({super.key, required this.month});

  final DateTime month;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final words = DayWording.of(context);
    final wording = PrayerWording.of(context);
    final style = AppType.tab.copyWith(
      fontWeight: FontWeight.w600,
      color: c.ink2,
    );
    return ExcludeSemantics(
      child: Container(
        height: 40,
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.line, width: 2)),
        ),
        child: _Grid(
          date: Align(
            alignment: AlignmentDirectional.centerStart,
            child: _Fit(words.month(month), style: style),
          ),
          hijri: _Fit(wording.arabic ? 'هـ' : 'AH', style: style),
          times: [
            for (final prayer in PrayerName.values)
              _Fit(wording.name(prayer, friday: false), style: style),
          ],
        ),
      ),
    );
  }
}

class MonthDay extends StatelessWidget {
  const MonthDay({
    super.key,
    required this.times,
    required this.wording,
    required this.onTap,
    this.asBlock = false,
    this.past = false,
    this.nextFajr = false,
    this.moment,
  });

  final PrayerTimes times;
  final PrayerWording wording;
  final bool asBlock;
  final bool past;
  final bool nextFajr;
  final PrayerMoment? moment;
  final VoidCallback onTap;

  static double _tick(PrayerName prayer, double width) =>
      (_padding +
          (_dateFlex + _hijriFlex + (prayer.index + .5) * _timeFlex) *
              (width - _padding) /
              _flexSum) /
      width;

  static double _position(PrayerMoment moment, double width) {
    final from = moment.from == PrayerName.isha && !moment.nextIsTomorrow
        ? 0.0
        : _tick(moment.from, width);
    final to = moment.nextIsTomorrow ? 1.0 : _tick(moment.to, width);
    return from + (to - from) * moment.progress;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final words = DayWording.of(context);
    final day = times.day!;
    final friday = day.weekday == DateTime.friday;
    final hijriDay = words.digits(int.tryParse(times.date.day) ?? '');
    final hijriMonth = words.hijriMonth(
      ar: times.date.month,
      en: times.date.enMonth,
    );
    final comma = wording.arabic ? '، ' : ', ';
    final open = moment;
    final color = past ? c.ink2 : c.ink;
    final style = AppType.caption.copyWith(fontSize: 15, color: color);
    final weight = open != null ? FontWeight.w700 : FontWeight.w500;
    final cells = [
      for (final prayer in PrayerName.values)
        if (times.at(prayer) case final at?)
          (
            wording.name(prayer, friday: friday),
            wording.clock(at),
            style.copyWith(
              fontWeight: weight,
              color: prayer == PrayerName.sunrise ? c.ink2 : color,
              decoration: nextFajr && prayer == PrayerName.fajr
                  ? TextDecoration.underline
                  : null,
            ),
          )
        else
          (wording.name(prayer, friday: friday), '', style),
    ];
    final table = _Grid(
      date: Align(
        alignment: AlignmentDirectional.centerStart,
        child: _Fit(
          words.shortChip(day),
          style: style.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      hijri: _Fit(hijriDay, style: style.copyWith(color: c.ink2)),
      times: [
        for (final (i, (name, time, style)) in cells.indexed)
          friday && i == PrayerName.dhuhr.index
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _Fit(time, style: style),
                    _Fit(
                      name,
                      style: AppType.tab.copyWith(height: 1.2, color: c.ink2),
                    ),
                  ],
                )
              : _Fit(time, style: style),
      ],
    );
    final block = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.gutter,
        vertical: 14,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          AppText(
            [words.dayAndMonth(day), '$hijriDay $hijriMonth'].join(comma),
            role: TextRole.row,
            color: color,
          ),
          for (var i = 0; i < cells.length; i += 2)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                for (final (name, time, style) in cells.sublist(i, i + 2))
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        text: '$name ',
                        style: AppType.caption.copyWith(color: c.ink2),
                        children: [TextSpan(text: time, style: style)],
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
    return Semantics(
      container: true,
      button: true,
      selected: open != null,
      label:
          '${words.dayAndMonth(day)}$comma$hijriDay $hijriMonth. '
          '${[for (final (name, time, _) in cells) '$name $time'].join(comma)}'
          '${open == null ? '' : '. ${wording.shortPhrase(open)}'}',
      onTap: onTap,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: open == null ? null : c.sunken,
          border: Border(top: BorderSide(color: c.line)),
        ),
        child: AppTap(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (asBlock)
                block
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: table,
                ),
              if (open != null) ...[
                if (!asBlock)
                  LayoutBuilder(
                    builder: (context, box) => InkLine(
                      at: _position(open, box.maxWidth),
                      ticks: [
                        for (final prayer in PrayerName.values)
                          _tick(prayer, box.maxWidth),
                      ],
                      lite: true,
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.gutter,
                    0,
                    AppSpace.gutter,
                    14,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      BigName(wording.big(open)),
                      AppText(
                        open.nextIsTomorrow
                            ? wording.phrase(open)
                            : wording.shortPhrase(open),
                        role: TextRole.row,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
