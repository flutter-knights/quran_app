import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/prayer/prayer_wording.dart';
import 'package:quran_app/core/widgets/controls/app_icon_button.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/layout/app_page.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/daily_hadith_block.dart';
import 'package:quran_app/features/home/presentation/cubit/location_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_day_cubit.dart';
import 'package:quran_app/features/home/presentation/pages/today/widgets/due_adhkar.dart';
import 'package:quran_app/features/home/presentation/pages/today/widgets/fold_stretch.dart';
import 'package:quran_app/features/home/presentation/pages/today/widgets/hifz_row.dart';
import 'package:quran_app/features/home/presentation/pages/today/widgets/prayer_block.dart';
import 'package:quran_app/features/home/presentation/pages/today/widgets/reading_block.dart';
import 'package:quran_app/features/home/presentation/pages/today/widgets/today_bar.dart';
import 'package:quran_app/features/home/presentation/pages/today/widgets/today_notices.dart';
import 'package:quran_app/features/home/presentation/pages/today/widgets/waiting_times.dart';
import 'package:quran_app/features/home/presentation/widgets/location_sheet.dart';
import 'package:quran_app/features/notifications/presentation/pages/widgets/alerts_prompt_gate.dart';

class TodayPage extends StatelessWidget {
  const TodayPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final located = context.select((LocationCubit c) => c.state.saved != null);
    return AlertsPromptGate(
      child: _PrayerAnnouncer(
        child: AppPage(
          root: true,
          titleWidget: const TodayTitle(),
          actions: [
            if (located)
              AppIconButton(
                AppIcons.qibla,
                label: s.times_qibla,
                onPressed: () => context.push(AppRouter.qiblaPath),
              ),
            AppIconButton(
              AppIcons.search,
              label: s.common_search,
              onPressed: () => context.push(AppRouter.searchPath),
            ),
            AppIconButton(
              AppIcons.settings,
              label: s.common_settings,
              onPressed: () => context.push(AppRouter.settingsPath),
            ),
          ],
          child: const _TodayBody(),
        ),
      ),
    );
  }
}

class _PrayerAnnouncer extends StatelessWidget {
  const _PrayerAnnouncer({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      BlocListener<PrayerDayCubit, PrayerDayState>(
        listenWhen: (prev, curr) =>
            prev.moment != null &&
            curr.moment?.current != null &&
            prev.moment?.current != curr.moment?.current,
        listener: (context, state) => SemanticsService.sendAnnouncement(
          View.of(context),
          PendingS.of(
            context,
          ).today_now(PrayerWording.of(context).big(state.moment!)),
          Directionality.of(context),
        ),
        child: child,
      );
}

class _TodayBody extends StatefulWidget {
  const _TodayBody();

  @override
  State<_TodayBody> createState() => _TodayBodyState();
}

class _TodayBodyState extends State<_TodayBody> {
  final _region = GlobalKey();
  bool _banded = false;

  bool _onScroll(double pixels) {
    final height = _region.currentContext?.size?.height;
    final banded = height != null && pixels > height - PrayerBand.height;
    if (banded != _banded) setState(() => _banded = banded);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final PrayerDayState(:day, :moment, :failure, :loading) = context
        .watch<PrayerDayCubit>()
        .state;
    final LocationState(:saved, :finding) = context
        .watch<LocationCubit>()
        .state;
    final hasTimes = day != null && moment != null;
    final failed = !hasTimes && saved != null && failure != null && !loading;
    final placeless = !hasTimes && saved == null && !finding;
    return Stack(
      children: [
        NotificationListener<ScrollUpdateNotification>(
          onNotification: (notification) => notification.depth == 0
              ? _onScroll(notification.metrics.pixels)
              : false,
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              primary: true,
              child: FoldStretch(
                height: box.maxHeight,
                blocks: [
                  if (hasTimes)
                    (
                      gaps: context.largeText ? 1 : 2,
                      child: KeyedSubtree(
                        key: _region,
                        child: PrayerBlock(times: day.today, moment: moment),
                      ),
                    )
                  else if (placeless)
                    (
                      gaps: 0,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: context.furqan.line),
                          ),
                        ),
                        child: AppRow(
                          title: s.today_times,
                          subtitle: s.today_timesNeedPlace,
                          icon: AppIcons.location,
                          chevron: true,
                          onTap: () => showLocationSheet(context),
                        ),
                      ),
                    )
                  else if (failed)
                    (gaps: 0, child: NoTimesNotice(failure: failure))
                  else
                    (gaps: 0, child: WaitingTimes(finding: saved == null)),
                  (gaps: 0, child: const TodayNotices()),
                  (gaps: 1, child: const DueAdhkar()),
                  (
                    gaps: placeless || failed ? 1 : 3,
                    child: ReadingBlock(leads: placeless || failed),
                  ),
                  (gaps: 0, child: const HifzRow()),
                  (gaps: 0, child: const DailyHadithBlock()),
                ],
              ),
            ),
          ),
        ),
        if (hasTimes && _banded)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: PrayerBand(moment: moment),
          ),
      ],
    );
  }
}
