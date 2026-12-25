import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/counted.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/prayer/prayer_wording.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/setting_row.dart';
import 'package:quran_app/core/widgets/feedback/app_skeleton.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/layout/app_page.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/notifications/data/services/ios_alert_plan.dart';
import 'package:quran_app/features/notifications/domain/entities/reliability_status.dart';
import 'package:quran_app/features/notifications/domain/services/alert_health.dart';
import 'package:quran_app/features/notifications/presentation/cubit/reliability_cubit.dart';
import 'package:quran_app/features/notifications/presentation/cubit/reliability_state.dart';
import 'package:quran_app/features/notifications/presentation/pages/widgets/alert_checks.dart';
import 'package:quran_app/features/notifications/presentation/pages/widgets/alert_steps.dart';
import 'package:quran_app/features/notifications/presentation/pages/widgets/hand_checks.dart';
import 'package:quran_app/features/notifications/presentation/utils/alerts_summary.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';

class AlertStatusPage extends StatelessWidget {
  const AlertStatusPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final state = context.watch<ReliabilityCubit>().state;
    final status = state.known;
    final steps = status == null
        ? const <AlertStep>[]
        : stepsFor(context, status);
    final health = status == null
        ? null
        : alertHealth(status, steps, anyEnabled: enabledAlerts(context) > 0);
    final top = switch (state) {
      ReliabilityLoading() => const _Loading(),
      ReliabilityUnavailable() => _Verdict(
        text: s.alerts_statusUnknown,
        icon: AppIcons.warn,
        color: context.furqan.warn,
      ),
      ReliabilityLoaded(:final status) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _HealthVerdict(status, health!, steps.length),
          if (steps.isNotEmpty) AlertSteps(steps),
          const RowGap(),
          if (status.isXiaomi && health != AlertHealth.blocked) ...[
            const HandChecks(),
            const RowGap(),
          ],
          AlertChecks(status, blocked: health == AlertHealth.blocked),
        ],
      ),
    };
    return AppPage(
      title: s.rel_title,
      child: CustomScrollView(
        primary: true,
        slivers: [
          SliverToBoxAdapter(child: top),
          SliverFillRemaining(
            hasScrollBody: false,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.gutter,
                  12,
                  AppSpace.gutter,
                  16,
                ),
                child: AppButton(
                  s.state_test,
                  expand: true,
                  kind: steps.isEmpty
                      ? AppButtonKind.solid
                      : AppButtonKind.outline,
                  onPressed: () => context.push(AppRouter.testAdhanPath),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HealthVerdict extends StatelessWidget {
  const _HealthVerdict(this.status, this.health, this.steps);

  final ReliabilityStatus status;
  final AlertHealth health;
  final int steps;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final c = context.furqan;
    final settings = context.watch<SettingsCubit>().state.settingsModel;
    final wording = PrayerWording.of(
      context,
      use24Hour: settings.is24HourFormat,
    );
    final android = defaultTargetPlatform == TargetPlatform.android;
    final perDay = settings.prayerAlerts.values.fold(
      0,
      (sum, alert) =>
          sum +
          (alert.enabled ? 1 : 0) +
          (alert.effectiveReminderMinutes == null ? 0 : 1),
    );
    return _Verdict(
      icon: switch (health) {
        AlertHealth.ok => AppIcons.done,
        AlertHealth.off => AppIcons.bellOff,
        _ => AppIcons.warn,
      },
      color: switch (health) {
        AlertHealth.ok => c.ok,
        AlertHealth.off => c.ink2,
        _ => c.warn,
      },
      text: switch (health) {
        AlertHealth.ok => s.state_ok,
        AlertHealth.off => s.alerts_enabledCount(0),
        AlertHealth.needsAction => s.state_needsFix,
        AlertHealth.mayBeLate => s.state_mayBeLate,
        AlertHealth.stopped => s.state_stopped,
        AlertHealth.blocked => s.state_wontArrive,
      },
      notes: [
        for (final alert in status.missed)
          '${s.missed_name(wording.nameOn(alert.prayer, alert.at))}. '
              '${s.missed_due(wording.time(alert.at))}',
        for (final alert in status.late)
          if (alert.lateMinutes > 0)
            s.missed_lateBy(
              wording.nameOn(alert.prayer, alert.at),
              Counted.minute.of(context, alert.lateMinutes),
            )
          else
            s.late_title(wording.nameOn(alert.prayer, alert.at)),
      ],
      body: switch (health) {
        AlertHealth.ok when android => s.state_okBody,
        AlertHealth.ok => s.state_okBodyIos(
          Counted.day.of(context, iosDayCount(perDay)),
        ),
        AlertHealth.blocked => s.state_offBody,
        AlertHealth.needsAction || AlertHealth.mayBeLate => switch (steps) {
          0 => null,
          1 => s.state_fixOne,
          2 => s.state_fixTwo,
          _ => s.state_fixMany,
        },
        AlertHealth.off || AlertHealth.stopped => null,
      },
    );
  }
}

class _Verdict extends StatelessWidget {
  const _Verdict({
    required this.text,
    required this.icon,
    required this.color,
    this.notes = const [],
    this.body,
  });

  final String text;
  final AppIconData icon;
  final Color color;
  final List<String> notes;
  final String? body;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpace.gutter,
      10,
      AppSpace.gutter,
      18,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Semantics(
          liveRegion: true,
          container: true,
          child: Row(
            spacing: 12,
            children: [
              AppIcon(icon, size: 32, color: color),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    text,
                    textScaler: MediaQuery.textScalerOf(
                      context,
                    ).clamp(maxScaleFactor: TextRole.display.maxScale),
                    style: AppType.display.scaled(
                      (MediaQuery.sizeOf(context).width / 390).clamp(.9, 1),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        for (final note in notes) AppText(note, weight: FontWeight.w700),
        if (body case final body?) AppText(body),
      ],
    ),
  );
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const AppSkeleton(
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: AppSpace.gutter, vertical: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Row(
            spacing: 12,
            children: [
              Bone.square(size: 32),
              Bone.text(width: 220, fontSize: 34),
            ],
          ),
          Bone.multiText(lines: 2),
          SizedBox(height: 10),
          Bone.text(width: 140, fontSize: 17),
          Bone.text(width: 200),
          SizedBox(height: 6),
          Bone.text(width: 120, fontSize: 17),
          Bone.text(width: 180),
        ],
      ),
    ),
  );
}
