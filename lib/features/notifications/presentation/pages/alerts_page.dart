import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/prayer/prayer_wording.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/controls/app_tap.dart';
import 'package:quran_app/core/widgets/controls/setting_row.dart';
import 'package:quran_app/core/widgets/feedback/app_skeleton.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/layout/app_page.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_day_cubit.dart';
import 'package:quran_app/features/home/presentation/pages/times/widgets/prayer_time_text.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_alert.dart';
import 'package:quran_app/features/notifications/presentation/cubit/alerts_sync_cubit.dart';
import 'package:quran_app/features/notifications/presentation/pages/widgets/prayer_alert_sheet.dart';
import 'package:quran_app/features/notifications/presentation/utils/alerts_summary.dart';
import 'package:quran_app/features/notifications/presentation/utils/loud_prayers.dart';
import 'package:quran_app/features/notifications/presentation/widgets/alert_mark.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:quran_app/features/settings/presentation/utils/settings_labels.dart';

class AlertsPage extends StatelessWidget {
  const AlertsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final settings = context.watch<SettingsCubit>().state.settingsModel;
    return AppPage(
      title: s.set_alerts,
      child: ListView(
        primary: true,
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          const _StatusRow(),
          const RowGap(),
          Semantics(
            container: true,
            explicitChildNodes: true,
            label: s.alerts_prayersSection,
            child: RowGroup(
              children: [for (final prayer in alertPrayers) _PrayerRow(prayer)],
            ),
          ),
          const _SilentNote(),
          RowGroup(
            children: [
              if (defaultTargetPlatform == TargetPlatform.android)
                SettingRow(
                  title: s.alerts_strip,
                  value: !settings.isPrayerStripPinned
                      ? s.alerts_stripRow_off
                      : settings.stripStyle.expanded
                      ? s.alerts_stripRow_onExpanded
                      : s.alerts_stripRow_on,
                  onTap: () => context.push(AppRouter.prayerStripPath),
                ),
              SettingRow(
                title: s.set_method,
                subtitle: methodSummary(context),
                onTap: () => context.push(AppRouter.methodPath),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow();

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final s = PendingS.of(context);
    final verdict = alertsVerdict(context);
    final text = verdictText(context, verdict);
    if (text == null) {
      return const AppSkeleton(
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: AppSpace.gutter,
            vertical: 18,
          ),
          child: Row(
            spacing: 14,
            children: [Bone.square(size: 28), Bone.text(width: 160)],
          ),
        ),
      );
    }
    final (icon, color) = switch (verdict) {
      AlertsVerdict.ok => (AppIcons.done, c.ok),
      AlertsVerdict.allOff => (AppIcons.bellOff, c.ink2),
      _ => (AppIcons.warn, c.warn),
    };
    final failed = verdict == AlertsVerdict.syncFailed;
    return SettingRow(
      title: text,
      subtitle: failed ? s.common_retry : null,
      lead: AppIcon(icon, size: 28, color: color),
      minHeight: 64,
      liveRegion: true,
      chevron: !failed,
      onTap: failed
          ? context.read<AlertsSyncCubit>().requestSync
          : () => context.push(AppRouter.alertsReliabilityPath),
    );
  }
}

class _PrayerRow extends StatelessWidget {
  const _PrayerRow(this.prayer);

  final PrayerName prayer;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final s = PendingS.of(context);
    final (alert, use24Hour) = context.select(
      (SettingsCubit c) => (
        c.state.settingsModel.prayerAlerts[prayer] ?? const PrayerAlert(),
        c.state.settingsModel.is24HourFormat,
      ),
    );
    final at = context.select(
      (PrayerDayCubit c) => c.state.day?.today.at(prayer),
    );
    final wording = PrayerWording.of(context, use24Hour: use24Hour);
    final name = wording.name(prayer, friday: false);
    final below = [
      if (prayer == PrayerName.dhuhr) s.alerts_withJumuah,
      if (ringsInSilent(alert)) s.alerts_sheet_ringInSilent,
      if (alert.effectiveReminderMinutes case final minutes?)
        s.alerts_reminderBefore(wording.before(minutes)),
    ];
    final title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(name, role: TextRole.heading),
        for (final line in below)
          AppText(line, role: TextRole.caption, color: c.ink2),
      ],
    );
    final time = at == null ? null : PrayerTimeText(at, wording: wording);
    final mark = AlertMark(alert);
    final width = MediaQuery.sizeOf(context).width;
    final scale = MediaQuery.textScalerOf(context).scale(15) / 15;
    final narrow = width < 380;
    final timeWidth = (narrow ? 76 : 84) * scale;
    final markWidth = (narrow ? 86 : 90) * scale;
    final stacked =
        context.largeText || width - timeWidth - markWidth < 130 * scale;
    return Semantics(
      button: true,
      label: joined(context, [
        name,
        if (at != null) wording.time(at),
        alertWording(s, alert).$2,
        ...below,
      ]),
      excludeSemantics: true,
      onTap: () => PrayerAlertSheet.show(context, prayer),
      child: AppTap(
        onTap: () => PrayerAlertSheet.show(context, prayer),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 58),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.gutter,
              vertical: 6,
            ),
            child: stacked
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      title,
                      Wrap(spacing: 16, children: [?time, mark]),
                    ],
                  )
                : Row(
                    spacing: narrow ? 6 : 8,
                    children: [
                      Expanded(child: title),
                      if (time != null) SizedBox(width: timeWidth, child: time),
                      SizedBox(width: markWidth, child: mark),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _SilentNote extends StatelessWidget {
  const _SilentNote();

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final s = PendingS.of(context);
    final loud = loudPrayers(context);
    final text = defaultTargetPlatform == TargetPlatform.iOS
        ? s.alerts_iosTruth
        : switch (loud.length) {
            0 => s.alerts_followsSilent,
            5 => s.alerts_ringsAll,
            1 => s.alerts_followsSilentOne(
              PrayerWording.of(context).names(loud),
            ),
            _ => s.alerts_followsSilentMany(
              PrayerWording.of(context).names(loud),
            ),
          };
    return ColoredBox(
      color: c.sunken,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.gutter,
          vertical: 12,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            AppIcon(AppIcons.mute, color: c.ink),
            Expanded(child: AppText(text, weight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}
