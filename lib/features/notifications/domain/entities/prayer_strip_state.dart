import 'package:equatable/equatable.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_cell.dart';

class PrayerStripState extends Equatable {
  const PrayerStripState({
    required this.cells,
    this.sunriseMinutes,
    required this.dateKey,
    required this.hijriDateLabel,
    required this.weekdayLabel,
    required this.localeCode,
  });

  final List<PrayerCell> cells;
  final int? sunriseMinutes;
  final String dateKey;
  final String hijriDateLabel;
  final String weekdayLabel;
  final String localeCode;

  Map<String, Object> toJson() => {
    'cells': [for (final cell in cells) cell.toJson()],
    'sunriseMinutes': ?sunriseMinutes,
    'dateKey': dateKey,
    'hijriDateLabel': hijriDateLabel,
    'weekdayLabel': weekdayLabel,
    'localeCode': localeCode,
  };

  @override
  List<Object?> get props => [
    cells,
    sunriseMinutes,
    dateKey,
    hijriDateLabel,
    weekdayLabel,
    localeCode,
  ];
}
