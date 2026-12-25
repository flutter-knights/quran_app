import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_alert.dart';

(AppIconData, String) alertWording(
  PendingS s,
  PrayerAlert alert, {
  bool delivered = true,
}) => !alert.enabled
    ? (AppIcons.bellOff, s.alert_off)
    : !delivered
    ? (AppIcons.bellOff, s.alert_undelivered)
    : switch (alert.sound) {
        PrayerSound.adhan => (AppIcons.adhan, s.alert_adhan),
        PrayerSound.tone => (AppIcons.tone, s.alert_tone),
        PrayerSound.vibrate => (AppIcons.vibrate, s.alert_vibrate),
        PrayerSound.silent => (AppIcons.mute, s.alert_silent),
      };

String alertSentence(PendingS s, PrayerAlert alert, {bool delivered = true}) {
  final (_, label) = alertWording(s, alert, delivered: delivered);
  return alert.enabled ? s.today_alertIs(label) : label;
}

class AlertMark extends StatelessWidget {
  const AlertMark(
    this.alert, {
    super.key,
    this.delivered = true,
    this.dim = false,
    this.compact = false,
  });

  final PrayerAlert alert;
  final bool delivered;
  final bool dim;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final (icon, label) = alertWording(
      PendingS.of(context),
      alert,
      delivered: delivered,
    );
    final off = !alert.enabled || !delivered;
    final color = dim || off ? context.furqan.ink2 : context.furqan.ink;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: compact ? 4 : 6,
      children: [
        AppIcon(icon, size: compact ? 18 : 20, color: color),
        Flexible(
          child: Text(
            label,
            style: AppType.caption.copyWith(
              fontSize: compact ? 14 : 15,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}
