import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/prayer/prayer_moment.dart';
import 'package:quran_app/core/prayer/prayer_wording.dart';
import 'package:quran_app/core/widgets/controls/app_tap.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/features/home/domain/entities/prayer_times.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_alert.dart';
import 'package:quran_app/features/notifications/presentation/cubit/reliability_cubit.dart';
import 'package:quran_app/features/notifications/presentation/pages/widgets/prayer_alert_sheet.dart';
import 'package:quran_app/features/notifications/presentation/widgets/alert_mark.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';

class UprightDay extends StatelessWidget {
  const UprightDay({
    super.key,
    required this.times,
    required this.moment,
    required this.wording,
  });

  final PrayerTimes times;
  final PrayerMoment moment;
  final PrayerWording wording;

  static const _rowHeight = 64.0;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final s = PendingS.of(context);
    final alerts = context.select(
      (SettingsCubit c) => c.state.settingsModel.prayerAlerts,
    );
    final reliability = context.watch<ReliabilityCubit>().state;
    final friday = times.day!.weekday == DateTime.friday;
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 6),
      child: CustomPaint(
        painter: _UprightLinePainter(
          at: moment.dayFraction,
          ink: c.ink,
          thin: c.lineStrong,
          now: c.now,
          rtl: Directionality.of(context) == TextDirection.rtl,
        ),
        child: Column(
          children: [
            for (final prayer in PrayerName.values)
              if (times.at(prayer) case final at?)
                Builder(
                  builder: (context) {
                    final name = wording.name(prayer, friday: friday);
                    final alert = prayer == PrayerName.sunrise
                        ? null
                        : alerts[prayer] ?? const PrayerAlert();
                    final delivered =
                        alert == null || reliability.delivers(alert.sound);
                    final (icon, label) = alert == null
                        ? (null, null)
                        : alertWording(s, alert, delivered: delivered);
                    final current = moment.current == prayer;
                    final open = alert == null
                        ? null
                        : () => PrayerAlertSheet.show(
                            context,
                            prayer,
                            friday: friday,
                          );
                    return Semantics(
                      container: true,
                      button: open != null,
                      selected: current,
                      label: [
                        '$name ${wording.time(at)}',
                        if (alert != null)
                          alertSentence(s, alert, delivered: delivered),
                      ].join(wording.arabic ? '، ' : ', '),
                      onTap: open,
                      excludeSemantics: true,
                      child: AppTap(
                        onTap: open,
                        child: SizedBox(
                          height: _rowHeight,
                          child: Padding(
                            padding: const EdgeInsetsDirectional.only(
                              start: 56,
                              end: AppSpace.gutter,
                            ),
                            child: Row(
                              spacing: 14,
                              children: [
                                Expanded(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: AlignmentDirectional.centerStart,
                                    child: Text(
                                      name,
                                      style: AppType.heading.copyWith(
                                        fontSize: 17,
                                        color: c.ink,
                                        fontWeight: current
                                            ? FontWeight.w800
                                            : FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                                ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 124,
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      wording.time(at),
                                      style: AppType.row.copyWith(
                                        fontSize: 16,
                                        color: c.ink,
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: 24,
                                  child: icon == null
                                      ? null
                                      : AppIcon(icon, color: c.ink),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
          ],
        ),
      ),
    );
  }
}

class _UprightLinePainter extends CustomPainter {
  const _UprightLinePainter({
    required this.at,
    required this.ink,
    required this.thin,
    required this.now,
    required this.rtl,
  });

  final double at;
  final Color ink;
  final Color thin;
  final Color now;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    void bar(double start, double top, double width, double height, Color c) =>
        canvas.drawRect(
          Rect.fromLTWH(
            rtl ? size.width - start - width : start,
            top,
            width,
            height,
          ),
          Paint()..color = c,
        );
    final reached = size.height * at.clamp(0.0, 1.0);
    bar(23, 0, 3, size.height, thin);
    bar(20, 0, 9, reached, ink);
    const count = 6;
    for (var i = 0; i < count; i++) {
      final center = size.height * (i + .5) / count;
      center <= reached
          ? bar(23, center - 4.5, 20, 9, ink)
          : bar(23, center - 1.5, 16, 3, thin);
    }
    canvas.drawCircle(
      Offset(rtl ? size.width - 24.5 : 24.5, reached),
      7.5,
      Paint()..color = now,
    );
  }

  @override
  bool shouldRepaint(_UprightLinePainter old) =>
      at != old.at ||
      ink != old.ink ||
      thin != old.thin ||
      now != old.now ||
      rtl != old.rtl;
}
