import 'package:equatable/equatable.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_strip_state.dart';
import 'package:quran_app/features/notifications/domain/entities/strip_render_style.dart';

class PrayerStripWindow extends Equatable {
  const PrayerStripWindow({
    required this.days,
    this.style,
    this.nextTag = '',
    this.tomorrowTag = '',
    this.currentTag = '',
  });

  final List<PrayerStripState> days;
  final StripRenderStyle? style;
  final String nextTag;
  final String tomorrowTag;
  final String currentTag;

  Map<String, Object> toJson() => {
    'days': [for (final day in days) day.toJson()],
    'style': ?style?.toJson(),
    'nextTag': nextTag,
    'tomorrowTag': tomorrowTag,
    'currentTag': currentTag,
  };

  @override
  List<Object?> get props => [days, style, nextTag, tomorrowTag, currentTag];
}
