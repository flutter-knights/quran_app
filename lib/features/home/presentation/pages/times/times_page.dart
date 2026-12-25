import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/localization/day_wording.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/prayer/prayer_moment.dart';
import 'package:quran_app/core/prayer/prayer_wording.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_chip.dart';
import 'package:quran_app/core/widgets/controls/app_icon_button.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/feedback/app_skeleton.dart';
import 'package:quran_app/core/widgets/feedback/notice.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/layout/app_page.dart';
import 'package:quran_app/features/home/domain/entities/prayer_day.dart';
import 'package:quran_app/features/home/domain/entities/prayer_times.dart';
import 'package:quran_app/features/home/presentation/cubit/location_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_calendar_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_day_cubit.dart';
import 'package:quran_app/features/home/presentation/pages/times/widgets/time_row.dart';
import 'package:quran_app/features/home/presentation/pages/times/widgets/times_foot.dart';
import 'package:quran_app/features/home/presentation/pages/times/widgets/times_notices.dart';
import 'package:quran_app/features/home/presentation/pages/times/widgets/times_without_location.dart';
import 'package:quran_app/features/home/presentation/utils/location_reload.dart';
import 'package:quran_app/features/home/presentation/utils/place_wording.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_alert.dart';
import 'package:quran_app/features/notifications/presentation/cubit/reliability_cubit.dart';
import 'package:quran_app/features/notifications/presentation/pages/widgets/prayer_alert_sheet.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';

class TimesPage extends StatefulWidget {
  const TimesPage({super.key, this.day});

  final DateTime? day;

  @override
  State<TimesPage> createState() => _TimesPageState();
}

class _TimesPageState extends State<TimesPage> {
  late DateTime? _picked = widget.day;

  void _pick(DateTime? day) {
    final today = context.read<PrayerDayCubit>().state.day?.today.day;
    setState(() => _picked = day == today ? null : day);
  }

  Future<void> _openMonth() async {
    final day = await context.push<DateTime>(AppRouter.timesMonthPath);
    if (day != null && mounted) _pick(day);
  }

  void _swipe(DragEndDetails details, List<PrayerTimes> days, DateTime shown) {
    final velocity = details.primaryVelocity ?? 0;
    if (velocity.abs() < 250) return;
    final forward =
        (velocity > 0) == (Directionality.of(context) == TextDirection.rtl);
    final index = days.indexWhere((d) => d.day == shown);
    final next = index + (forward ? 1 : -1);
    if (index < 0 || next < 0 || next >= days.length) return;
    _pick(days[next].day);
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final words = DayWording.of(context);
    final known = context.select((LocationCubit c) => c.state.saved != null);
    final state = context.watch<PrayerDayCubit>().state;
    final today = DateUtils.dateOnly(state.day?.today.day ?? DateTime.now());
    final days = context.watch<PrayerCalendarCubit>().state.from(
      _picked == null || _picked!.isAfter(today) ? today : _picked!,
    );
    final shown =
        days.where((d) => d.day == _picked).firstOrNull ?? state.day?.today;
    final day = shown?.day ?? today;
    final hijri = shown?.date;
    return BlocListener<PrayerDayCubit, PrayerDayState>(
      listenWhen: (prev, curr) => prev.day != curr.day,
      listener: (context, _) => context.read<PrayerCalendarCubit>().refresh(),
      child: AppPage(
        title: s.times_title,
        subtitle: [
          if (hijri != null)
            words.hijri(
              day: hijri.day,
              monthAr: hijri.month,
              monthEn: hijri.enMonth,
              year: hijri.year,
            ),
          words.date(day),
        ].join(PrayerWording.of(context).arabic ? '، ' : ', '),
        actions: [
          if (days.isNotEmpty)
            AppIconButton(
              AppIcons.calendar,
              label: s.times_monthButton,
              onPressed: _openMonth,
            ),
        ],
        child: !known && state.day == null
            ? const TimesWithoutLocation()
            : shown == null
            ? _TimesNotReady(state: state)
            : GestureDetector(
                onHorizontalDragEnd: (details) => _swipe(details, days, day),
                child: _DayView(
                  days: days,
                  times: shown,
                  state: state,
                  isToday: day == today,
                  onPick: _pick,
                ),
              ),
      ),
    );
  }
}

class _DayView extends StatelessWidget {
  const _DayView({
    required this.days,
    required this.times,
    required this.state,
    required this.isToday,
    required this.onPick,
  });

  final List<PrayerTimes> days;
  final PrayerTimes times;
  final PrayerDayState state;
  final bool isToday;
  final ValueChanged<DateTime> onPick;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => CustomScrollView(
      primary: true,
      slivers: [
        SliverList.list(
          children: [
            if (days.length > 1)
              _DayStrip(days: days, shown: times.day!, onPick: onPick),
            const RowDivider(),
            const TimesNotices(),
            ..._rows(context, box.maxHeight),
          ],
        ),
        const SliverFillRemaining(
          hasScrollBody: false,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [TimesFoot()],
          ),
        ),
      ],
    ),
  );

  List<Widget> _rows(BuildContext context, double height) {
    final settings = context.select((SettingsCubit c) => c.state.settingsModel);
    final wording = PrayerWording.of(
      context,
      use24Hour: settings.is24HourFormat,
    );
    final delivered = !context.watch<ReliabilityCubit>().state.blocked;
    final moment = isToday ? state.moment : null;
    final date = times.day!;
    final friday = date.weekday == DateTime.friday;
    final beforeFajr =
        moment != null &&
        moment.current == PrayerName.isha &&
        !moment.nextIsTomorrow;
    final minHeight = ((height - 330) / 5).clamp(54.0, 68.0);
    PrayerAlert alertOf(PrayerName prayer) =>
        settings.prayerAlerts[prayer] ?? const PrayerAlert();
    void open(PrayerName prayer) =>
        PrayerAlertSheet.show(context, prayer, friday: friday);

    Widget opened(PrayerMoment moment, DateTime at) => OpenTimeRow(
      moment: moment,
      at: at,
      wording: wording,
      alert: alertOf(moment.lead),
      delivered: delivered,
      place: state.day?.staleCause == StaleCause.place
          ? state.day?.timesPlace?.inLanguage(context)
          : null,
      onTap: () => open(moment.lead),
    );

    final rows = [
      if (beforeFajr) opened(moment, moment.lastAt),
      for (final prayer in PrayerName.values)
        if (times.at(prayer) case final at?)
          if (moment != null && !beforeFajr && moment.lead == prayer)
            opened(moment, at)
          else
            TimeRow(
              name: wording.name(prayer, friday: friday),
              prayer: prayer,
              at: at,
              wording: wording,
              minHeight: minHeight,
              past: moment != null && !at.isAfter(moment.now),
              alert: prayer == PrayerName.sunrise ? null : alertOf(prayer),
              delivered: delivered,
              onTap: prayer == PrayerName.sunrise ? null : () => open(prayer),
            ),
      if (moment != null && moment.nextIsTomorrow)
        TimeRow(
          name: state.day?.tomorrow == null
              ? PendingS.of(
                  context,
                ).times_fajrAbout(wording.clock(moment.nextAt))
              : PendingS.of(context).prayer_fajrTomorrow,
          prayer: PrayerName.fajr,
          at: moment.nextAt,
          wording: wording,
          minHeight: minHeight,
          alert: alertOf(PrayerName.fajr),
          delivered: delivered,
          onTap: () => open(PrayerName.fajr),
        ),
    ];
    return [
      for (final (i, row) in rows.indexed) ...[
        if (i > 0 && row is TimeRow && rows[i - 1] is TimeRow)
          const RowDivider(),
        row,
      ],
    ];
  }
}

class _DayStrip extends StatelessWidget {
  const _DayStrip({
    required this.days,
    required this.shown,
    required this.onPick,
  });

  final List<PrayerTimes> days;
  final DateTime shown;
  final ValueChanged<DateTime> onPick;

  @override
  Widget build(BuildContext context) {
    final words = DayWording.of(context);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: PendingS.of(context).times_dayGroup,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(
          AppSpace.gutter,
          4,
          AppSpace.gutter,
          8,
        ),
        child: Row(
          spacing: 8,
          children: [
            for (final times in days)
              AppChip(
                words.chip(times.day!),
                selected: times.day == shown,
                onTap: () => onPick(times.day!),
              ),
          ],
        ),
      ),
    );
  }
}

class _TimesNotReady extends StatelessWidget {
  const _TimesNotReady({required this.state});

  final PrayerDayState state;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final wording = PrayerWording.of(context);
    final failure = state.failure;
    final friday =
        (state.day?.today.day ?? DateTime.now()).weekday == DateTime.friday;
    return ListView(
      primary: true,
      children: [
        if (failure != null)
          Padding(
            padding: const EdgeInsets.all(AppSpace.gutter),
            child: Notice(
              title: failure is NetworkFailure
                  ? s.times_loadFailedOffline
                  : s.times_loadFailed,
              message: failure is NetworkFailure ? null : failure.message,
              tone: NoticeTone.warning,
              icon: failure is NetworkFailure ? AppIcons.offline : null,
              action: Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 4),
                child: AppButton(
                  s.common_retry,
                  small: true,
                  kind: AppButtonKind.outline,
                  onPressed: () => reloadPrayerTimes(context),
                ),
              ),
            ),
          ),
        RowGroup(
          children: [
            for (final prayer in PrayerName.values)
              AppRow(
                title: wording.name(prayer, friday: friday),
                kufic: true,
                trailing: failure == null
                    ? const AppSkeleton(child: Bone(width: 64, height: 18))
                    : null,
              ),
          ],
        ),
      ],
    );
  }
}
