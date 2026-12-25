import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/di/service_locator.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/prayer/prayer_wording.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_icon_button.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/feedback/notice.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/layout/app_sheet.dart';
import 'package:quran_app/core/widgets/line/ink_line.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_day_cubit.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_alert.dart';
import 'package:quran_app/features/notifications/domain/entities/preview_sound.dart';
import 'package:quran_app/features/notifications/presentation/cubit/reliability_cubit.dart';
import 'package:quran_app/features/notifications/presentation/cubit/sound_preview_cubit.dart';
import 'package:quran_app/features/notifications/presentation/pages/widgets/reminder_minutes.dart';
import 'package:quran_app/features/notifications/presentation/utils/allow_notifications.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';

class PrayerAlertSheet extends StatefulWidget {
  const PrayerAlertSheet({
    super.key,
    required this.prayer,
    this.friday = false,
  });

  final PrayerName prayer;
  final bool friday;

  static Future<void> show(
    BuildContext context,
    PrayerName prayer, {
    bool friday = false,
  }) => showAppSheet(
    context,
    builder: (_) => BlocProvider(
      create: (_) => sl<SoundPreviewCubit>(),
      child: PrayerAlertSheet(prayer: prayer, friday: friday),
    ),
  );

  @override
  State<PrayerAlertSheet> createState() => _PrayerAlertSheetState();
}

class _PrayerAlertSheetState extends State<PrayerAlertSheet> {
  bool _pickingReminderSound = false;
  Map<PrayerName, PrayerAlert>? _before;

  void _update(PrayerAlert alert) {
    if (_before != null) setState(() => _before = null);
    context.read<SettingsCubit>().updatePrayerAlert(widget.prayer, alert);
  }

  void _applyToAll(PrayerAlert alert) {
    final settings = context.read<SettingsCubit>();
    setState(() => _before = settings.state.settingsModel.prayerAlerts);
    settings.setPrayerAlerts({
      for (final prayer in alertPrayers) prayer: alert,
    });
  }

  void _undo() {
    context.read<SettingsCubit>().setPrayerAlerts(_before!);
    setState(() => _before = null);
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final ios = defaultTargetPlatform == TargetPlatform.iOS;
    final settings = context.select((SettingsCubit c) => c.state.settingsModel);
    final alert = settings.prayerAlerts[widget.prayer] ?? const PrayerAlert();
    final wording = PrayerWording.of(
      context,
      use24Hour: settings.is24HourFormat,
    );
    final name = wording.name(widget.prayer, friday: widget.friday);
    final at = context.select(
      (PrayerDayCubit c) => c.state.day?.today.at(widget.prayer),
    );
    return AppSheet(
      title: _pickingReminderSound
          ? s.alert_reminderSound
          : s.alert_title(name),
      onBack: _pickingReminderSound
          ? () => setState(() => _pickingReminderSound = false)
          : null,
      child: _pickingReminderSound
          ? _ReminderSounds(
              alert: alert,
              prayer: widget.prayer,
              onPick: _update,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.friday && widget.prayer == PrayerName.dhuhr)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.gutter,
                      0,
                      AppSpace.gutter,
                      8,
                    ),
                    child: AppText(
                      s.alert_fridayReach,
                      role: TextRole.caption,
                      color: context.furqan.ink2,
                    ),
                  ),
                if (context.watch<ReliabilityCubit>().state.blocked)
                  const _BlockedNotice(),
                if (at != null && alert.enabled)
                  _Moments(at: at, name: name, alert: alert, wording: wording),
                SwitchRow(
                  title: s.alert_atTime,
                  subtitle: alert.enabled
                      ? s.alert_atTimeOn(name)
                      : s.alert_atTimeOff(name),
                  value: alert.enabled,
                  onChanged: (on) {
                    _update(alert.copyWith(enabled: on));
                    if (!on) context.read<SoundPreviewCubit>().stop();
                  },
                ),
                if (!alert.enabled)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.gutter,
                      6,
                      AppSpace.gutter,
                      14,
                    ),
                    child: Notice(
                      title: s.alert_restOff,
                      message: s.alert_restOffBody,
                    ),
                  ),
                const RowDivider(),
                _Sounds(alert: alert, prayer: widget.prayer, onPick: _update),
                if (!ios) ...[
                  const RowDivider(),
                  SwitchRow(
                    title: s.alert_inSilent,
                    subtitle: alert.sound == PrayerSound.adhan
                        ? s.alert_inSilentBody
                        : s.alert_adhanOnly,
                    value:
                        alert.ringInSilent && alert.sound == PrayerSound.adhan,
                    onChanged: alert.enabled && alert.sound == PrayerSound.adhan
                        ? (on) => _update(alert.copyWith(ringInSilent: on))
                        : null,
                  ),
                ],
                const RowDivider(),
                SwitchRow(
                  title: s.alert_reminder,
                  subtitle: !alert.reminderEnabled
                      ? null
                      : at == null || !alert.enabled
                      ? s.alert_reminderBefore(
                          name,
                          wording.before(alert.reminderMinutes),
                        )
                      : s.alert_reminderAt(
                          name,
                          wording.before(alert.reminderMinutes),
                          wording.time(
                            at.subtract(
                              Duration(minutes: alert.reminderMinutes),
                            ),
                          ),
                        ),
                  live: alert.reminderEnabled,
                  value: alert.reminderEnabled,
                  onChanged: alert.enabled
                      ? (on) => _update(alert.copyWith(reminderEnabled: on))
                      : null,
                ),
                if (alert.reminderEnabled) ...[
                  ReminderMinutes(
                    minutes: alert.reminderMinutes,
                    onChanged: alert.enabled
                        ? (minutes) =>
                              _update(alert.copyWith(reminderMinutes: minutes))
                        : null,
                  ),
                  AppRow(
                    title: s.alert_reminderSound,
                    value: reminderSoundName(s, alert.reminderSound, ios: ios),
                    chevron: true,
                    enabled: alert.enabled,
                    onTap: () => setState(() => _pickingReminderSound = true),
                  ),
                ],
                if (alert.enabled || _before != null) ...[
                  const RowDivider(),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: _before == null
                        ? Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: AppButton(
                              s.alert_applyAll,
                              kind: AppButtonKind.text,
                              onPressed: () => _applyToAll(alert),
                            ),
                          )
                        : Row(
                            children: [
                              const SizedBox(width: 12),
                              Expanded(
                                child: Semantics(
                                  liveRegion: true,
                                  child: AppText(s.alert_appliedAll),
                                ),
                              ),
                              AppButton(
                                s.common_undo,
                                kind: AppButtonKind.text,
                                onPressed: _undo,
                              ),
                            ],
                          ),
                  ),
                ],
              ],
            ),
    );
  }
}

String reminderSoundName(
  PendingS s,
  ReminderSound sound, {
  required bool ios,
}) => switch (sound) {
  ReminderSound.tone => s.alert_tone,
  ReminderSound.vibrate => ios ? s.alert_silent : s.alert_vibrate,
  ReminderSound.silent => s.alert_silent,
};

class _BlockedNotice extends StatelessWidget {
  const _BlockedNotice();

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        0,
        AppSpace.gutter,
        12,
      ),
      child: Notice(
        title: s.times_blockedTitle,
        tone: NoticeTone.error,
        icon: AppIcons.bellOff,
        action: Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 4),
          child: AppButton(
            s.times_allow,
            small: true,
            kind: AppButtonKind.outline,
            onPressed: () => allowNotifications(context),
          ),
        ),
      ),
    );
  }
}

class _Moments extends StatelessWidget {
  const _Moments({
    required this.at,
    required this.name,
    required this.alert,
    required this.wording,
  });

  final DateTime at;
  final String name;
  final PrayerAlert alert;
  final PrayerWording wording;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final minutes = alert.effectiveReminderMinutes;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        2,
        AppSpace.gutter,
        10,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          InkLine(lite: true, ticks: [if (minutes != null) .004, .996]),
          Row(
            mainAxisAlignment: minutes == null
                ? MainAxisAlignment.end
                : MainAxisAlignment.spaceBetween,
            spacing: 12,
            children: [
              if (minutes != null)
                Flexible(
                  child: AppText(
                    s.alert_momentReminder(
                      wording.time(at.subtract(Duration(minutes: minutes))),
                    ),
                    role: TextRole.caption,
                    color: context.furqan.ink2,
                  ),
                ),
              Flexible(
                child: AppText(
                  '$name ${wording.time(at)}',
                  role: TextRole.caption,
                  color: context.furqan.ink2,
                  align: TextAlign.end,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Sounds extends StatelessWidget {
  const _Sounds({
    required this.alert,
    required this.prayer,
    required this.onPick,
  });

  final PrayerAlert alert;
  final PrayerName prayer;
  final ValueChanged<PrayerAlert> onPick;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final ios = defaultTargetPlatform == TargetPlatform.iOS;
    final chosen = ios && alert.sound == PrayerSound.vibrate
        ? PrayerSound.silent
        : alert.sound;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: s.alert_soundGroup,
      child: Column(
        children: [
          for (final (sound, title, body, preview) in [
            (
              PrayerSound.adhan,
              s.alert_adhan,
              ios
                  ? s.alert_adhanClip
                  : prayer == PrayerName.fajr
                  ? s.alert_fajrAdhan
                  : null,
              PreviewSound.adhan,
            ),
            (
              PrayerSound.tone,
              s.alert_tone,
              s.alert_toneBody,
              PreviewSound.tone,
            ),
            if (!ios) (PrayerSound.vibrate, s.alert_vibrate, null, null),
            (PrayerSound.silent, s.alert_silent, s.alert_silentBody, null),
          ])
            SoundChoice(
              title: title,
              subtitle: body,
              preview: ios || !alert.enabled ? null : preview,
              prayer: prayer,
              selected: sound == chosen,
              onTap: alert.enabled
                  ? () => onPick(alert.copyWith(sound: sound))
                  : null,
            ),
        ],
      ),
    );
  }
}

class _ReminderSounds extends StatelessWidget {
  const _ReminderSounds({
    required this.alert,
    required this.prayer,
    required this.onPick,
  });

  final PrayerAlert alert;
  final PrayerName prayer;
  final ValueChanged<PrayerAlert> onPick;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final ios = defaultTargetPlatform == TargetPlatform.iOS;
    final chosen = ios && alert.reminderSound == ReminderSound.vibrate
        ? ReminderSound.silent
        : alert.reminderSound;
    return Column(
      children: [
        for (final sound in ReminderSound.values)
          if (!ios || sound != ReminderSound.vibrate)
            SoundChoice(
              title: reminderSoundName(s, sound, ios: ios),
              subtitle: switch (sound) {
                ReminderSound.tone => s.alert_toneBody,
                ReminderSound.silent => s.alert_silentBody,
                ReminderSound.vibrate => null,
              },
              preview: !ios && sound == ReminderSound.tone
                  ? PreviewSound.tone
                  : null,
              prayer: prayer,
              selected: sound == chosen,
              onTap: () => onPick(alert.copyWith(reminderSound: sound)),
            ),
      ],
    );
  }
}

class SoundChoice extends StatelessWidget {
  const SoundChoice({
    super.key,
    required this.title,
    required this.subtitle,
    required this.preview,
    required this.prayer,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String? subtitle;
  final PreviewSound? preview;
  final PrayerName prayer;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final sound = preview;
    if (sound == null) {
      return RadioRow(
        title: title,
        subtitle: subtitle,
        selected: selected,
        onTap: onTap,
      );
    }
    final state = context.watch<SoundPreviewCubit>().state;
    final playing = state.playing == sound;
    return Row(
      children: [
        Expanded(
          child: RadioRow(
            title: title,
            subtitle: playing
                ? s.alert_previewing
                : state.failed == sound
                ? s.alert_previewFailed
                : subtitle,
            selected: selected,
            onTap: onTap,
          ),
        ),
        AppIconButton(
          playing ? AppIcons.stop : AppIcons.play,
          tonal: true,
          label: playing ? s.alert_previewStop : s.alert_preview(title),
          onPressed: () =>
              context.read<SoundPreviewCubit>().play(sound, prayer),
        ),
        const SizedBox(width: AppSpace.gutter),
      ],
    );
  }
}
