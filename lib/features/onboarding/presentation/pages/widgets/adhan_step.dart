import 'package:flutter/material.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_alert.dart';
import 'package:quran_app/features/notifications/domain/entities/system_settings_target.dart';
import 'package:quran_app/features/onboarding/presentation/pages/widgets/setup_parts.dart';
import 'package:quran_app/features/onboarding/presentation/pages/widgets/setup_step.dart';

enum AdhanStage { choice, blocked, exact, allowed }

class AdhanStep extends SetupStep {
  const AdhanStep({
    super.key,
    required this.stage,
    required this.sound,
    required this.hasPlace,
    required this.timesWait,
    required this.exactAllowed,
    required this.asking,
    required this.onChoose,
    required this.onTurnOn,
    required this.onFinish,
    required this.onSkip,
    required this.onOpenSettings,
  });

  final AdhanStage stage;
  final PrayerSound? sound;
  final bool hasPlace;
  final bool timesWait;
  final bool exactAllowed;
  final bool asking;
  final ValueChanged<PrayerSound?> onChoose;
  final VoidCallback onTurnOn;
  final VoidCallback onFinish;
  final VoidCallback onSkip;
  final ValueChanged<SystemSettingsTarget> onOpenSettings;

  bool get _isTone => sound == PrayerSound.tone;

  @override
  String lead(PendingS s) => stage == AdhanStage.exact
      ? _isTone
            ? s.setup_exactLeadTone
            : s.setup_exactLead
      : s.setup_adhanLead;

  @override
  Widget footer(PendingS s) => switch (stage) {
    AdhanStage.blocked => SetupActions(
      main: (s.setup_finish, onFinish),
      skip: (
        s.setup_openPhoneSettings,
        () => onOpenSettings(SystemSettingsTarget.notifications),
      ),
    ),
    AdhanStage.exact when !exactAllowed => SetupActions(
      main: (
        s.setup_openPhoneSettings,
        () => onOpenSettings(SystemSettingsTarget.exactAlarm),
      ),
      skip: (s.setup_exactSkip, onFinish),
    ),
    AdhanStage.exact ||
    AdhanStage.allowed => SetupActions(main: (s.setup_finish, onFinish)),
    AdhanStage.choice => SetupActions(
      loading: asking,
      main: switch (sound) {
        null => (s.setup_continue, onFinish),
        PrayerSound.adhan => (s.setup_turnOnAdhan, onTurnOn),
        _ => (s.setup_turnOnTone, onTurnOn),
      },
      skip: (s.setup_notNow, onSkip),
    ),
  };

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    if (stage == AdhanStage.exact) {
      return SetupRows(
        note: exactAllowed ? null : s.setup_exactNote,
        children: [
          _Permission(AppIcons.bell, s.rel_notifications, allowed: true),
          _Permission(AppIcons.clock, s.setup_exact, allowed: exactAllowed),
        ],
      );
    }
    final note = [
      if (!hasPlace) s.setup_needsPlace,
      if (timesWait) s.setup_timesWait,
      if (stage == AdhanStage.choice) s.setup_prompt,
    ].join(' ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (stage == AdhanStage.blocked)
          SetupNotice(
            title: s.setup_blocked,
            message: _isTone ? s.setup_blockedBodyTone : s.setup_blockedBody,
          ),
        Semantics(
          label: s.setup_adhanGroup,
          explicitChildNodes: true,
          child: SetupRows(
            note: sound == null || note.isEmpty ? null : note,
            children: [
              for (final (value, title, subtitle) in [
                (PrayerSound.adhan, s.alerts_sound_adhan, s.setup_adhanNote),
                (PrayerSound.tone, s.setup_tone, s.setup_toneNote),
                (null, s.alert_off, s.setup_noneNote),
              ])
                RadioRow(
                  title: title,
                  subtitle: subtitle,
                  selected: sound == value,
                  onTap: () => onChoose(value),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Permission extends StatelessWidget {
  const _Permission(this.icon, this.title, {required this.allowed});

  final AppIconData icon;
  final String title;
  final bool allowed;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    return AppRow(
      icon: icon,
      title: title,
      subtitle: allowed ? s.rel_allowed : s.setup_notAllowed,
      trailing: allowed ? const AppIcon(AppIcons.check) : null,
    );
  }
}
