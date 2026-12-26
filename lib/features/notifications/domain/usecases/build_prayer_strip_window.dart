import 'dart:math';

import 'package:quran_app/features/home/domain/entities/prayer_times.dart';
import 'package:quran_app/features/notifications/domain/builders/prayer_strip_state_builder.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_strip_state.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_strip_window.dart';
import 'package:quran_app/features/notifications/domain/entities/strip_render_style.dart';

class BuildPrayerStripWindowParams {
  const BuildPrayerStripWindowParams({
    required this.localeCode,
    required this.use24Hour,
    this.now,
    this.days = 7,
    required this.cachedDays,
    this.nextInLabel,
    this.nextTag = '',
    this.tomorrowTag = '',
    this.currentTag = '',
    this.style,
  });

  final String localeCode;
  final bool use24Hour;
  final DateTime? now;
  final int days;
  final List<PrayerTimes> cachedDays;
  final String Function(String prayerLabel)? nextInLabel;
  final String nextTag;
  final String tomorrowTag;
  final String currentTag;
  final StripRenderStyle? style;
}

class BuildPrayerStripWindow {
  Future<PrayerStripWindow?> call(BuildPrayerStripWindowParams params) async {
    final now = params.now ?? DateTime.now();
    final states = <PrayerStripState>[];
    for (var i = 0; i < min(params.days, params.cachedDays.length); i++) {
      final state = PrayerStripStateBuilder.build(
        prayerTimes: params.cachedDays[i],
        day: DateTime(now.year, now.month, now.day + i),
        localeCode: params.localeCode,
        use24Hour: params.use24Hour,
        nextInLabel: params.nextInLabel,
      );
      if (state == null) break;
      states.add(state);
    }
    if (states.isEmpty) return null;
    return PrayerStripWindow(
      days: states,
      style: params.style,
      nextTag: params.nextTag,
      tomorrowTag: params.tomorrowTag,
      currentTag: params.currentTag,
    );
  }
}
