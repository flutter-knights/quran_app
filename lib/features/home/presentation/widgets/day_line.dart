import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/prayer/prayer_moment.dart';
import 'package:quran_app/core/prayer/prayer_wording.dart';
import 'package:quran_app/core/widgets/feedback/app_skeleton.dart';
import 'package:quran_app/core/widgets/line/ink_line.dart';
import 'package:quran_app/features/home/domain/entities/prayer_times.dart';

class DayLine extends StatelessWidget {
  const DayLine({
    super.key,
    required this.day,
    this.times,
    this.moment,
    this.wording,
    this.loading = false,
  });

  final DateTime day;
  final PrayerTimes? times;
  final PrayerMoment? moment;
  final PrayerWording? wording;
  final bool loading;

  static final ticks = [
    for (final p in PrayerName.values)
      (p.index + .5) / PrayerName.values.length,
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final words = wording ?? PrayerWording.of(context);
    return ExcludeSemantics(
      child: Column(
        children: [
          InkLine(at: moment?.dayFraction, ticks: ticks),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final prayer in PrayerName.values)
                Expanded(
                  child: Builder(
                    builder: (context) {
                      final now = moment?.current == prayer;
                      final at = times?.at(prayer);
                      return DefaultTextStyle.merge(
                        textAlign: TextAlign.center,
                        style: AppType.tab.copyWith(
                          fontSize: words.arabic ? 15 : 14,
                          height: 1.45,
                          color: now ? c.ink : c.ink2,
                          fontWeight: now ? FontWeight.w700 : FontWeight.w600,
                        ),
                        child: Column(
                          children: [
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                words.nameOn(prayer, day),
                                maxLines: 1,
                              ),
                            ),
                            if (loading)
                              const Padding(
                                padding: EdgeInsets.fromLTRB(0, 6, 0, 5),
                                child: AppSkeleton(
                                  child: Bone(width: 36, height: 12),
                                ),
                              )
                            else if (at != null)
                              Text(
                                words.clock(at),
                                maxLines: 1,
                                style: TextStyle(
                                  fontWeight: now
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
