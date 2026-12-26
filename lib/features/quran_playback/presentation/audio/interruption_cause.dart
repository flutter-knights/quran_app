import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/prayer/prayer_moment.dart';
import 'package:quran_app/features/quran_playback/domain/entities/pause_cause.dart';

const _adhanWindow = Duration(seconds: 90);

Future<PauseCause> findInterruptionCause({
  required PrayerMoment? moment,
  required DateTime now,
  required Future<bool> Function() inCall,
}) async {
  if (await inCall()) return const PauseCause(PauseReason.call);
  if (moment != null) {
    for (final (prayer, at) in [
      (moment.last, moment.lastAt),
      (moment.next, moment.nextAt),
    ]) {
      if (prayer != PrayerName.sunrise &&
          now.difference(at).abs() <= _adhanWindow) {
        return PauseCause.adhan(prayer);
      }
    }
  }
  return const PauseCause(PauseReason.otherSound);
}

Future<bool> isPhoneInCall() async {
  if (defaultTargetPlatform != TargetPlatform.android) return false;
  try {
    return const {
      AndroidAudioHardwareMode.ringtone,
      AndroidAudioHardwareMode.inCall,
      AndroidAudioHardwareMode.inCommunication,
    }.contains(await AndroidAudioManager().getMode());
  } catch (e) {
    debugPrint('audio mode unavailable: $e');
    return false;
  }
}
