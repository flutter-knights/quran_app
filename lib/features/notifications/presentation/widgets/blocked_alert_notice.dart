import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/feedback/notice.dart';
import 'package:quran_app/core/widgets/icons/app_icons.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_alert.dart';
import 'package:quran_app/features/notifications/domain/entities/system_settings_target.dart';
import 'package:quran_app/features/notifications/presentation/cubit/reliability_cubit.dart';
import 'package:quran_app/features/notifications/presentation/utils/allow_notifications.dart';

class BlockedAlertNotice extends StatelessWidget {
  const BlockedAlertNotice({
    super.key,
    required this.alerts,
    this.explained = false,
    this.padding = EdgeInsets.zero,
  });

  final Iterable<PrayerAlert> alerts;
  final bool explained;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final cubit = context.watch<ReliabilityCubit>();
    final channel = cubit.state.blocked
        ? null
        : cubit.state.known?.blockedAmong(alerts);
    if (!cubit.state.blocked && channel == null) return const SizedBox.shrink();
    final (title, why, action, run) = channel == null
        ? (
            s.times_blockedTitle,
            s.times_blockedBody,
            s.times_allow,
            () => allowNotifications(context),
          )
        : (
            s.state_blockedTitle(channel.name),
            s.state_blockedHow(channel.name),
            s.rel_openSettings,
            () => cubit.openSettings(
              SystemSettingsTarget.channel,
              channel: channel.id,
            ),
          );
    return Padding(
      padding: padding,
      child: Notice(
        title: title,
        message: explained ? why : null,
        tone: NoticeTone.error,
        icon: AppIcons.bellOff,
        action: Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 4),
          child: AppButton(
            action,
            small: true,
            kind: explained ? AppButtonKind.solid : AppButtonKind.outline,
            onPressed: run,
          ),
        ),
      ),
    );
  }
}
