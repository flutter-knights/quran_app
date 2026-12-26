import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/prayer/prayer_wording.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/controls/app_segmented.dart';
import 'package:quran_app/core/widgets/controls/setting_row.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/layout/app_page.dart';
import 'package:quran_app/core/widgets/line/ink_line.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/core/widgets/type/big_name.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_day_cubit.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_alert.dart';
import 'package:quran_app/features/notifications/presentation/cubit/reliability_cubit.dart';
import 'package:quran_app/features/notifications/presentation/cubit/reliability_state.dart';
import 'package:quran_app/features/notifications/presentation/cubit/test_adhan_cubit.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';

class TestAdhanPage extends StatefulWidget {
  const TestAdhanPage({super.key});

  @override
  State<TestAdhanPage> createState() => _TestAdhanPageState();
}

class _TestAdhanPageState extends State<TestAdhanPage> {
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final next = context.read<PrayerDayCubit>().state.moment?.next;
    _start(next ?? PrayerName.dhuhr);
  }

  PrayerAlert _alert(PrayerName prayer) => PrayerAlert(
    sound:
        context
            .read<SettingsCubit>()
            .state
            .settingsModel
            .prayerAlerts[prayer]
            ?.sound ??
        PrayerSound.adhan,
    ringInSilent:
        context
            .read<SettingsCubit>()
            .state
            .settingsModel
            .prayerAlerts[prayer]
            ?.ringInSilent ??
        false,
  );

  void _start(PrayerName prayer) {
    final alert = _alert(prayer);
    final status = context.read<ReliabilityCubit>().state.known;
    context.read<TestAdhanCubit>().start(
      prayer,
      alert: alert,
      localeCode: context.langCode,
      blocked: status?.blocks(alert.sound) ?? false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final state = context.watch<TestAdhanCubit>().state;
    final wording = PrayerWording.of(context);
    final exact = context.select(
      (ReliabilityCubit c) => c.state.known?.exactAlarmsAllowed ?? true,
    );
    return BlocListener<ReliabilityCubit, ReliabilityState>(
      listener: (context, reliability) {
        final status = reliability.known;
        if (status == null ||
            !status.notificationsEnabled ||
            status.blockedChannelOf(_alert(state.prayer).sound) != null) {
          return;
        }
        context.read<TestAdhanCubit>().unblock();
      },
      child: AppPage(
        title: s.state_test,
        bottom: SafeArea(
          minimum: const EdgeInsets.only(bottom: 16),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              12,
              AppSpace.gutter,
              0,
            ),
            child: switch (state.phase) {
              TestAdhanPhase.waiting => AppButton(
                s.test_cancel,
                expand: true,
                kind: AppButtonKind.outline,
                onPressed: context.read<TestAdhanCubit>().stop,
              ),
              TestAdhanPhase.sounding => AppButton(
                s.test_stop,
                expand: true,
                icon: AppIcons.stop,
                onPressed: context.read<TestAdhanCubit>().stop,
              ),
              _ => AppButton(
                state.phase == TestAdhanPhase.failed ||
                        state.phase == TestAdhanPhase.missing
                    ? s.common_retry
                    : s.test_again,
                expand: true,
                kind: AppButtonKind.outline,
                onPressed: () => _start(state.prayer),
              ),
            },
          ),
        ),
        child: ListView(
          primary: true,
          padding: const EdgeInsets.only(bottom: 16),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.gutter,
                6,
                AppSpace.gutter,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    s.test_soundOf,
                    role: TextRole.label,
                    color: context.furqan.ink2,
                  ),
                  BigName(wording.name(state.prayer, friday: false)),
                  const SizedBox(height: 4),
                  _Progress(state, alert: _alert(state.prayer)),
                  if (!exact && state.phase != TestAdhanPhase.blocked)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: AppText(s.test_exact, color: context.furqan.ink2),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.gutter,
                18,
                AppSpace.gutter,
                22,
              ),
              child: AppSegmented(
                label: s.test_group,
                options: [
                  for (final prayer in alertPrayers)
                    (prayer, wording.name(prayer, friday: false)),
                ],
                selected: state.prayer,
                onChanged: _start,
              ),
            ),
            const RowGap(),
            SectionHeading(s.test_noSound, top: 18),
            for (final (icon, tip) in [
              (AppIcons.mute, s.test_tipSilent),
              (AppIcons.volume, s.test_tipVolume),
              (AppIcons.moon, s.test_tipDnd),
            ])
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.gutter,
                  0,
                  AppSpace.gutter,
                  8,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 10,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: AppIcon(icon, size: 20),
                    ),
                    Expanded(child: AppText(tip)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress(this.state, {required this.alert});

  final TestAdhanState state;
  final PrayerAlert alert;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final wording = PrayerWording.of(context);
    final status = context.watch<ReliabilityCubit>().state.known;
    final channel = status?.notificationsEnabled == true
        ? status!.blockedChannelOf(alert.sound)
        : null;
    final sound = switch (alert.sound) {
      PrayerSound.adhan =>
        defaultTargetPlatform == TargetPlatform.iOS
            ? s.test_clip
            : s.alert_adhan,
      PrayerSound.tone => s.alert_tone,
      PrayerSound.vibrate => s.alert_vibrate,
      PrayerSound.silent => s.alert_silent,
    };
    String arrives(int seconds) =>
        s.test_arrives(sound, s.prayer_after(wording.seconds(seconds)));
    final text = switch (state.phase) {
      TestAdhanPhase.waiting => arrives(
        state.secondsLeft < 1 ? 1 : state.secondsLeft,
      ),
      TestAdhanPhase.sounding => s.test_playing,
      TestAdhanPhase.arrived => s.test_arrived,
      TestAdhanPhase.missing => s.test_missing,
      TestAdhanPhase.cancelled => s.test_cancelled,
      TestAdhanPhase.blocked =>
        channel == null ? s.test_blocked : s.state_blockedTitle(channel.name),
      TestAdhanPhase.failed => s.test_failed,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Semantics(
          liveRegion: true,
          container: true,
          label: state.isWaiting ? arrives(TestAdhanCubit.seconds) : text,
          excludeSemantics: true,
          child: AppText(text, role: TextRole.heading),
        ),
        SegmentLine(
          count: TestAdhanCubit.seconds,
          height: 8,
          done: switch (state.phase) {
            TestAdhanPhase.waiting =>
              TestAdhanCubit.seconds - state.secondsLeft,
            TestAdhanPhase.sounding ||
            TestAdhanPhase.missing ||
            TestAdhanPhase.arrived => TestAdhanCubit.seconds,
            _ => 0,
          },
        ),
      ],
    );
  }
}
