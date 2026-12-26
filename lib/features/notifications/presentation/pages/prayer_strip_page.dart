import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/controls/app_segmented.dart';
import 'package:quran_app/core/widgets/controls/setting_row.dart';
import 'package:quran_app/core/widgets/feedback/notice.dart';
import 'package:quran_app/core/widgets/layout/app_page.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/notifications/domain/entities/strip_style.dart';
import 'package:quran_app/features/notifications/domain/entities/system_settings_target.dart';
import 'package:quran_app/features/notifications/presentation/cubit/reliability_cubit.dart';
import 'package:quran_app/features/notifications/presentation/pages/widgets/strip_preview.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';

class PrayerStripPage extends StatelessWidget {
  const PrayerStripPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final cubit = context.watch<SettingsCubit>();
    final settings = cubit.state.settingsModel;
    final (on, style) = (settings.isPrayerStripPinned, settings.stripStyle);
    final (allowed, blocked) = context.select((ReliabilityCubit c) {
      final known = c.state.known;
      return (known?.notificationsEnabled ?? true, known?.blockedStripChannel);
    });
    return AppPage(
      title: s.alerts_strip,
      child: ListView(
        primary: true,
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          StripPreview(style: style, on: on),
          if (on && (!allowed || blocked != null))
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.gutter,
                12,
                AppSpace.gutter,
                4,
              ),
              child: Notice(
                title: allowed ? s.strip_blocked : s.strip_notShown,
                tone: NoticeTone.warning,
                action: allowed
                    ? AppButton(
                        s.rel_openSettings,
                        kind: AppButtonKind.text,
                        onPressed: () =>
                            context.read<ReliabilityCubit>().openSettings(
                              SystemSettingsTarget.channel,
                              channel: blocked,
                            ),
                      )
                    : AppButton(
                        s.rel_title,
                        kind: AppButtonKind.text,
                        onPressed: () =>
                            context.push(AppRouter.alertsReliabilityPath),
                      ),
              ),
            ),
          RowGroup(
            children: [
              SettingSwitch(
                title: s.strip_show,
                subtitle: s.strip_showSub,
                value: on,
                onChanged: cubit.updatePrayerStripPinned,
              ),
              SettingSwitch(
                title: s.strip_wide,
                subtitle: s.strip_wideSub,
                value: style.expanded,
                onChanged: on
                    ? (value) => cubit.updateStripStyle(
                        style.copyWith(expanded: value),
                      )
                    : null,
              ),
              SettingSwitch(
                title: s.strip_timer,
                subtitle: s.strip_timerSub,
                value: style.showCountdown,
                onChanged: on
                    ? (value) => cubit.updateStripStyle(
                        style.copyWith(showCountdown: value),
                      )
                    : null,
              ),
            ],
          ),
          const RowGap(),
          SectionHeading(s.strip_look, top: 18),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
            child: AppSegmented(
              label: s.strip_look,
              options: [
                (StripLook.system, s.strip_lookSystem),
                (StripLook.light, s.theme_light),
                (StripLook.dark, s.theme_dark),
              ],
              selected: style.look,
              onChanged: on
                  ? (StripLook look) =>
                        cubit.updateStripStyle(style.copyWith(look: look))
                  : null,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              12,
              AppSpace.gutter,
              0,
            ),
            child: AppText(s.strip_lookNote, color: context.furqan.ink2),
          ),
        ],
      ),
    );
  }
}
