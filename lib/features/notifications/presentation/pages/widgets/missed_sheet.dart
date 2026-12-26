import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/counted.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/prayer/prayer_wording.dart';
import 'package:quran_app/core/widgets/layout/app_sheet.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/notifications/domain/entities/reliability_status.dart';
import 'package:quran_app/features/notifications/domain/services/alerts_prompt_picker.dart';
import 'package:quran_app/features/notifications/presentation/pages/widgets/alerts_sheet_actions.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';

class MissedSheet extends StatelessWidget {
  const MissedSheet({
    super.key,
    required this.kind,
    required this.alert,
    required this.isXiaomi,
    required this.onFix,
  });

  final AlertsPrompt kind;
  final MissedAlert alert;
  final bool isXiaomi;
  final VoidCallback onFix;

  static Future<bool> show(
    BuildContext context, {
    required AlertsPrompt kind,
    required MissedAlert alert,
    required bool isXiaomi,
  }) async {
    var fixing = false;
    await showAppSheet(
      context,
      builder: (_) => MissedSheet(
        kind: kind,
        alert: alert,
        isXiaomi: isXiaomi,
        onFix: () {
          fixing = true;
          context.push(AppRouter.alertsReliabilityPath);
        },
      ),
    );
    return fixing;
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final wording = PrayerWording.of(
      context,
      use24Hour: context.select(
        (SettingsCubit c) => c.state.settingsModel.is24HourFormat,
      ),
    );
    final name = wording.nameOn(alert.prayer, alert.at);
    return AppSheet(
      title: switch (kind) {
        AlertsPrompt.late when alert.lateMinutes > 0 => s.missed_lateBy(
          name,
          Counted.minute.of(context, alert.lateMinutes),
        ),
        AlertsPrompt.late => s.late_title(name),
        _ => s.missed_name(name),
      },
      closable: false,
      footer: AlertsSheetActions(label: s.missed_fixNow, onPressed: onFix),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.gutter,
          0,
          AppSpace.gutter,
          6,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            AppText(
              '${s.missed_due(wording.time(alert.at))}\n'
              '${isXiaomi ? s.missed_reasonXiaomi : s.missed_reason}',
            ),
            AppText(s.missed_where, color: context.furqan.ink2),
          ],
        ),
      ),
    );
  }
}
