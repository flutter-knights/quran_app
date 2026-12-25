import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/controls/app_tap.dart';
import 'package:quran_app/core/widgets/controls/setting_row.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/notifications/domain/entities/system_settings_target.dart';
import 'package:quran_app/features/notifications/presentation/pages/widgets/alert_steps.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';

class HandChecks extends StatelessWidget {
  const HandChecks({super.key});

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final cubit = context.watch<SettingsCubit>();
    final settings = cubit.state.settingsModel;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(s.rel_xiaomiSection, top: 18),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.gutter,
            0,
            AppSpace.gutter,
            12,
          ),
          child: AppText(s.state_byHand, color: context.furqan.ink2),
        ),
        const RowDivider(),
        RowGroup(
          children: [
            _HandCheck(
              title: s.state_autostart,
              body: s.rel_autostartSub,
              confirmed: settings.xiaomiAutostartConfirmed,
              onChanged: (value) => cubit.confirmXiaomi(autostart: value),
              target: SystemSettingsTarget.autostart,
            ),
            _HandCheck(
              title: s.state_powerSaving,
              body: s.state_powerSavingSub,
              confirmed: settings.xiaomiBatteryConfirmed,
              onChanged: (value) => cubit.confirmXiaomi(battery: value),
              target: SystemSettingsTarget.xiaomiBattery,
            ),
            _HandCheck(
              title: s.rel_lockApp,
              body: s.state_lockSub,
              confirmed: settings.xiaomiLockConfirmed,
              onChanged: (value) => cubit.confirmXiaomi(lock: value),
            ),
          ],
        ),
      ],
    );
  }
}

class _HandCheck extends StatelessWidget {
  const _HandCheck({
    required this.title,
    required this.body,
    required this.confirmed,
    required this.onChanged,
    this.target,
  });

  final String title;
  final String body;
  final bool confirmed;
  final ValueChanged<bool> onChanged;
  final SystemSettingsTarget? target;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final c = context.furqan;
    return Row(
      children: [
        Expanded(
          child: MergeSemantics(
            child: Semantics(
              checked: confirmed,
              child: AppTap(
                onTap: () => onChanged(!confirmed),
                child: Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    AppSpace.gutter,
                    12,
                    target == null ? AppSpace.gutter : 4,
                    12,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 14,
                    children: [
                      AnimatedContainer(
                        duration: context.motion.change,
                        width: 24,
                        height: 24,
                        margin: const EdgeInsets.only(top: 1),
                        decoration: BoxDecoration(
                          color: confirmed ? c.solid : null,
                          borderRadius: BorderRadius.circular(6),
                          border: confirmed
                              ? null
                              : Border.all(color: c.lineStrong, width: 2),
                        ),
                        child: confirmed
                            ? AppIcon(
                                AppIcons.check,
                                size: 18,
                                color: c.onSolid,
                              )
                            : null,
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: SettingRow.titleStyle.copyWith(
                                color: c.ink,
                              ),
                            ),
                            AppText(
                              body,
                              role: TextRole.caption,
                              color: c.ink2,
                            ),
                            AppText(
                              confirmed
                                  ? s.state_confirmed
                                  : s.state_notConfirmed,
                              role: TextRole.caption,
                              weight: FontWeight.w700,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (target case final target?)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: AppButton(
              s.state_open,
              kind: AppButtonKind.text,
              semanticsLabel: s.state_openNamed(title),
              onPressed: () => openPhoneSetting(context, target),
            ),
          ),
      ],
    );
  }
}
