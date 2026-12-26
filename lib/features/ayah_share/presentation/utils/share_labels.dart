import 'package:flutter/widgets.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/counted.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/features/ayah_share/domain/entities/reel_request.dart';
import 'package:quran_app/features/ayah_share/domain/entities/reel_stop.dart';
import 'package:quran_app/features/ayah_share/presentation/cubit/ayah_share_cubit.dart';

String secondsLabel(BuildContext context, Duration length) =>
    Counted.second.of(context, (length.inMilliseconds / 1000).ceil());

String percentLabel(BuildContext context, double value) {
  final digits = (value * 100).floor().toLocalized(context);
  return context.isArabic ? '$digits٪' : '$digits%';
}

String tafsirLine(BuildContext context, AyahShareState state) {
  final s = PendingS.of(context);
  final reel = state.format == ShareFormat.reel;
  final crowded = state.tafsirNoRoom?.ayah;
  final missing = state.tafsirMissing?.ayah;
  return switch (state.tafsirStatus) {
    ShareTafsirStatus.loading => s.share_tafsirLoading,
    ShareTafsirStatus.offline => s.share_tafsirOffline,
    ShareTafsirStatus.failed =>
      '${s.reader_tafsirFailed}. ${s.reader_tafsirServer}',
    _ when crowded != null && !state.includeTafsir => s.share_tafsirNoRoom,
    _ when crowded != null => s.share_tafsirNoRoomFor(
      crowded.toLocalized(context),
    ),
    _ when reel && state.includeTafsir && missing != null =>
      s.share_tafsirMissing(missing.toLocalized(context)),
    _ => reel ? s.share_tafsirVideo : s.share_tafsirImage,
  };
}

String? reelReason(BuildContext context, AyahShareState state) {
  final s = PendingS.of(context);
  if (state.reelIssue == ReelIssue.renderFailed) {
    return s.ayahShare_renderFailed;
  }
  if (state.reelIssue == ReelIssue.audioFailed) return s.ayahShare_audioFailed;
  final next = state.nextAyah.ayah.toLocalized(context);
  return switch (state.stop) {
    ReelStop.none => null,
    ReelStop.longVideo => s.share_longVideo,
    ReelStop.tenAyat => s.share_tenAyat,
    ReelStop.surahEnd => s.share_surahEnd(
      state.lastAyah.ayah.toLocalized(context),
    ),
    ReelStop.tooLong => s.share_tooLong(
      next,
      secondsLabel(context, state.nextAudio.duration),
    ),
    ReelStop.measuring => s.share_measuring(next),
    ReelStop.audioFailed => s.ayahShare_audioFailed,
  };
}
