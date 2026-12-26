import 'package:equatable/equatable.dart';
import 'package:quran_app/core/constants/prayer_name.dart';

enum PauseReason { adhan, call, otherSound, headphones, timer }

class PauseCause extends Equatable {
  const PauseCause(this.reason) : prayer = null;

  const PauseCause.adhan(PrayerName this.prayer) : reason = PauseReason.adhan;

  final PauseReason reason;
  final PrayerName? prayer;

  @override
  List<Object?> get props => [reason, prayer];
}
