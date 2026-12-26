import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/layout/app_sheet.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/notifications/presentation/pages/widgets/alerts_sheet_actions.dart';

class UpgradeSheet extends StatelessWidget {
  const UpgradeSheet({
    super.key,
    required this.exactAlarmsAllowed,
    required this.onReview,
  });

  final bool exactAlarmsAllowed;
  final VoidCallback onReview;

  static Future<void> show(
    BuildContext context, {
    required bool exactAlarmsAllowed,
  }) => showAppSheet(
    context,
    builder: (_) => UpgradeSheet(
      exactAlarmsAllowed: exactAlarmsAllowed,
      onReview: () {
        final router = GoRouter.of(context);
        router.push(AppRouter.notificationsPath);
        if (!exactAlarmsAllowed) router.push(AppRouter.alertsReliabilityPath);
      },
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    return AppSheet(
      title: s.upg_title,
      closable: false,
      footer: AlertsSheetActions(label: s.upg_review, onPressed: onReview),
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
            if (defaultTargetPlatform != TargetPlatform.iOS)
              AppText(s.upg_silentNow),
            AppText(s.upg_reminder),
            if (!exactAlarmsAllowed) AppText(s.upg_exactAlarms),
          ],
        ),
      ),
    );
  }
}
