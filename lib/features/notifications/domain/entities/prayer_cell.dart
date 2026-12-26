import 'package:equatable/equatable.dart';

class PrayerCell extends Equatable {
  const PrayerCell({
    required this.label,
    required this.timeFormatted,
    String? timeFull,
    required this.minutes,
    this.nextLabel = '',
  }) : timeFull = timeFull ?? timeFormatted;

  final String label;
  final String timeFormatted;
  final String timeFull;
  final int minutes;
  final String nextLabel;

  Map<String, Object> toJson() => {
    'label': label,
    'time': timeFormatted,
    'timeFull': timeFull,
    'minutes': minutes,
    'nextLabel': nextLabel,
  };

  @override
  List<Object?> get props => [
    label,
    timeFormatted,
    timeFull,
    minutes,
    nextLabel,
  ];
}
