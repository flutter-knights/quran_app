import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/localization/day_wording.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/prayer/prayer_wording.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/feedback/app_skeleton.dart';
import 'package:quran_app/core/widgets/feedback/notice.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/layout/app_page.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/home/domain/entities/prayer_day.dart';
import 'package:quran_app/features/home/domain/entities/prayer_times.dart';
import 'package:quran_app/features/home/presentation/cubit/location_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_calendar_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_day_cubit.dart';
import 'package:quran_app/features/home/presentation/pages/times/widgets/month_grid.dart';
import 'package:quran_app/features/home/presentation/utils/place_wording.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';

class MonthPage extends StatelessWidget {
  const MonthPage({super.key});

  String _hijriMonths(BuildContext context, List<PrayerTimes> days) {
    final words = DayWording.of(context);
    final months = <(String, String)>{
      for (final day in days)
        (
          words.hijriMonth(ar: day.date.month, en: day.date.enMonth),
          words.digits(day.date.year),
        ),
    }.toList();
    if (months.isEmpty) return '';
    final s = PendingS.of(context);
    final (firstMonth, firstYear) = months.first;
    final (lastMonth, lastYear) = months.last;
    if (months.length == 1) return '$firstMonth $firstYear';
    return firstYear == lastYear
        ? '${s.month_and(firstMonth, lastMonth)} $lastYear'
        : s.month_and('$firstMonth $firstYear', '$lastMonth $lastYear');
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final words = DayWording.of(context);
    final calendar = context.watch<PrayerCalendarCubit>().state;
    final day = context.select((PrayerDayCubit c) => c.state.day);
    final place = context.select(
      (LocationCubit c) => c.state.saved?.shortName(context),
    );
    final stalePlace = day?.staleCause == StaleCause.place
        ? day?.timesPlace?.inLanguage(context)
        : null;
    final today = day?.today.day ?? DateTime.now();
    final days = calendar.from(
      today.day == 1 ? today : DateTime(today.year, today.month, today.day - 1),
    );
    final first = days.firstOrNull?.day ?? today;
    bool sameMonth(PrayerTimes times, DateTime month) =>
        times.day!.year == month.year && times.day!.month == month.month;
    final comma = Directionality.of(context) == TextDirection.rtl ? '، ' : ', ';
    return BlocListener<PrayerDayCubit, PrayerDayState>(
      listenWhen: (prev, curr) => prev.day != curr.day,
      listener: (context, _) => context.read<PrayerCalendarCubit>().refresh(),
      child: AppPage(
        title: words.monthAndYear(first),
        subtitle: stalePlace != null
            ? s.times_stalePlace(stalePlace)
            : [
                ?place,
                _hijriMonths(context, [
                  for (final times in days)
                    if (sameMonth(times, first)) times,
                ]),
              ].join(comma),
        child: LayoutBuilder(
          builder: (context, box) {
            final blocks =
                context.largeText ||
                box.maxWidth < MediaQuery.textScalerOf(context).scale(15) * 24;
            final entries = [
              for (final (i, times) in days.indexed) ...[
                if (i > 0 && !sameMonth(times, days[i - 1].day!)) times.day!,
                times,
              ],
            ];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!blocks) MonthHead(month: first),
                Expanded(
                  child: ListView.builder(
                    primary: true,
                    itemCount: entries.length + 1,
                    itemBuilder: (context, index) {
                      if (index == entries.length) {
                        return _MonthTail(key: ValueKey(entries.length));
                      }
                      return switch (entries[index]) {
                        final PrayerTimes times => _Day(times, asBlock: blocks),
                        final DateTime month => _MonthBreak(
                          title: words.monthAndYear(month),
                          hijri: _hijriMonths(context, [
                            for (final times in days)
                              if (sameMonth(times, month)) times,
                          ]),
                        ),
                        _ => const SizedBox.shrink(),
                      };
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Day extends StatelessWidget {
  const _Day(this.times, {required this.asBlock});

  final PrayerTimes times;
  final bool asBlock;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PrayerDayCubit>().state;
    final today = DateUtils.dateOnly(state.day?.today.day ?? DateTime.now());
    final day = times.day!;
    final wording = PrayerWording.of(
      context,
      use24Hour: context.select(
        (SettingsCubit c) => c.state.settingsModel.is24HourFormat,
      ),
    );
    final moment = state.moment;
    return MonthDay(
      times: times,
      wording: wording,
      asBlock: asBlock,
      past: day.isBefore(today),
      moment: day == today ? moment : null,
      nextFajr:
          moment != null &&
          moment.nextIsTomorrow &&
          day == DateTime(today.year, today.month, today.day + 1),
      onTap: () => context.pop(day),
    );
  }
}

class _MonthBreak extends StatelessWidget {
  const _MonthBreak({required this.title, required this.hijri});

  final String title;
  final String hijri;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.furqan.line, width: 2)),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            title,
            style: AppType.heading.copyWith(
              fontSize: 15,
              color: context.furqan.ink,
            ),
          ),
          AppText(hijri, role: TextRole.caption, color: context.furqan.ink2),
        ],
      ),
    ),
  );
}

class _MonthTail extends StatefulWidget {
  const _MonthTail({super.key});

  @override
  State<_MonthTail> createState() => _MonthTailState();
}

class _MonthTailState extends State<_MonthTail> {
  void _load() {
    final location = context.read<LocationCubit>().state.saved;
    if (location == null) return;
    final settings = context.read<SettingsCubit>().state.settingsModel;
    context.read<PrayerCalendarCubit>().loadNextMonth(
      location: location,
      method: settings.calculationMethod,
      school: settings.asrSchool,
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    return BlocBuilder<PrayerCalendarCubit, PrayerCalendarState>(
      builder: (context, state) {
        final failure = state.failure;
        final month = state.nextMonth;
        if (failure != null && month != null) {
          final name = DayWording.of(context).month(month);
          return Padding(
            padding: const EdgeInsets.all(AppSpace.gutter),
            child: Notice(
              title: failure is NetworkFailure
                  ? s.month_notLoaded(name)
                  : s.month_notLoadedOther(name),
              tone: NoticeTone.warning,
              icon: failure is NetworkFailure ? AppIcons.offline : null,
              action: Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 4),
                child: AppButton(
                  s.common_retry,
                  small: true,
                  kind: AppButtonKind.outline,
                  onPressed: _load,
                ),
              ),
            ),
          );
        }
        return AppSkeleton(
          child: Column(
            children: [
              for (var row = 0; row < 6; row++) ...[
                const RowDivider(),
                const SizedBox(
                  height: 48,
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 15),
                      child: Bone(height: 14),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
