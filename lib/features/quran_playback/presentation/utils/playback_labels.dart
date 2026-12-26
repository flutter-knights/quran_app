import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/counted.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/prayer/prayer_wording.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/domain/entities/pause_cause.dart';
import 'package:quran_app/features/quran_playback/domain/entities/playback_failure.dart';
import 'package:quran_app/features/quran_playback/domain/entities/range_draft.dart';
import 'package:quran_app/features/quran_playback/domain/entities/reciter.dart';
import 'package:quran_app/features/quran_playback/domain/entities/repeat_pause.dart';
import 'package:quran_app/features/quran_playback/domain/entities/sleep_timer.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_state.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';

const playbackSpeeds = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];

typedef PlaybackStatus = ({String text, bool strong});

String reciterName(BuildContext context, Reciter reciter) =>
    reciter.nameIn(context.langCode);

String speedNumber(BuildContext context, double speed) {
  final raw = speed == speed.truncateToDouble() ? '${speed.toInt()}' : '$speed';
  return (context.isArabic ? raw.replaceAll('.', '٫') : raw).toLocalized(
    context,
  );
}

String speedLabel(BuildContext context, double speed) =>
    '${speedNumber(context, speed)}×';

String ayahPlace(BuildContext context, AyahIdentifier ayah) =>
    '${surahDisplayName(context, ayah.surah)} '
    '${ayah.realAyah.toLocalized(context)}';

String rangeLabel(
  BuildContext context,
  AyahIdentifier from,
  AyahIdentifier to,
) {
  final s = PendingS.of(context);
  if (from.surah != to.surah) {
    return s.player_fromPlaceTo(
      ayahPlace(context, from),
      ayahPlace(context, to),
    );
  }
  final start = from.realAyah.toLocalized(context);
  return to == RangeDraft.lastAyahOf(to.surah)
      ? s.player_fromAyahToEnd(start)
      : s.player_fromAyahTo(start, to.ayah.toLocalized(context));
}

String failureText(BuildContext context, PlaybackFailure? failure) {
  final s = PendingS.of(context);
  return switch (failure) {
    PlaybackFailure.offline => s.player_offline,
    PlaybackFailure.timeout => s.failure_timeout,
    PlaybackFailure.missing => s.failure_notFound,
    PlaybackFailure.server => s.failure_server,
    PlaybackFailure.unknown || null => s.failure_unexpected,
  };
}

String repeatSummary(BuildContext context, PlaybackState state) {
  final s = PendingS.of(context);
  String times(int count, RepeatTarget target) => state.endless == target
      ? s.player_endless
      : count == 1 && !context.isArabic
      ? s.player_once.toLowerCase()
      : count == 2
      ? s.player_twice
      : Counted.time.of(context, count);
  final each = times(state.eachAyahRepeat, RepeatTarget.eachAyah);
  final passage = times(state.rangeRepeat, RepeatTarget.range);
  final repeatsAyah =
      state.eachAyahRepeat > 1 || state.endless == RepeatTarget.eachAyah;
  final repeatsPassage =
      state.rangeRepeat > 1 || state.endless == RepeatTarget.range;
  return switch ((repeatsAyah, repeatsPassage)) {
    (false, false) => s.player_once,
    (true, false) => s.player_repeatAyah(each),
    (false, true) => s.player_repeatPassage(passage),
    (true, true) => s.player_repeatBoth(each, passage),
  };
}

String repeatPauseLabel(BuildContext context, RepeatPause pause) {
  final s = PendingS.of(context);
  return switch (pause) {
    RepeatPause.none => s.player_gapNone,
    RepeatPause.ayahLength => s.player_gapAyah,
    _ => Counted.second.of(context, pause.fixed!.inSeconds),
  };
}

String sleepTimerLabel(BuildContext context, SleepTimer? timer) {
  final s = PendingS.of(context);
  return switch (timer) {
    null => s.player_noTimer,
    SleepTimer.hour => s.player_oneHour,
    SleepTimer.endOfSurah => s.player_surahEnd,
    _ => Counted.minute.of(context, timer.length!.inMinutes),
  };
}

String? sleepStatus(BuildContext context, PlaybackState state) {
  final s = PendingS.of(context);
  if (state.sleepTimer == SleepTimer.endOfSurah) {
    return state.reachesSurahEnd ? s.player_sleepAtSurahEnd : null;
  }
  final length = state.sleepTimer?.length;
  if (length == null) return null;
  return s.player_sleepAt(
    PrayerWording.of(
      context,
      use24Hour: context
          .read<SettingsCubit>()
          .state
          .settingsModel
          .is24HourFormat,
    ).time(state.sleepAt ?? DateTime.now().add(length)),
  );
}

String scopeLabel(BuildContext context, PlaybackState state) {
  final s = PendingS.of(context);
  final (start, end) = (state.rangeStart, state.rangeEnd);
  final sameSurah = end == null || state.displayedAyah?.surah == end.surah;
  if (end == null || (sameSurah && end == RangeDraft.lastAyahOf(end.surah))) {
    return s.player_toSurahEnd;
  }
  final wholePage = start != null && RangeDraft.isPage(start, end);
  if (wholePage) return s.player_toPageEnd;
  return sameSurah
      ? s.player_toAyah(end.ayah.toLocalized(context))
      : s.player_toPlace(ayahPlace(context, end));
}

String pauseCauseLabel(BuildContext context, PauseCause cause) {
  final s = PendingS.of(context);
  return switch (cause.reason) {
    PauseReason.adhan => s.player_stoppedAdhan(
      PrayerWording.of(context).nameOn(cause.prayer!, DateTime.now()),
    ),
    PauseReason.call => s.player_stoppedCall,
    PauseReason.otherSound => s.player_stoppedSound,
    PauseReason.headphones => s.player_stoppedHeadphones,
    PauseReason.timer => s.player_stoppedTimer,
  };
}

String repeatProgress(
  BuildContext context, {
  required int count,
  required int? total,
  bool passage = false,
}) {
  final s = PendingS.of(context);
  final done = count.toLocalized(context);
  if (total == null) {
    return passage
        ? s.player_passageTimeEndless(done)
        : s.player_ayahTimeEndless(done);
  }
  final all = total.toLocalized(context);
  return passage
      ? s.player_passageTime(done, all)
      : s.player_ayahTime(done, all);
}

PlaybackStatus playbackStatus(BuildContext context, PlaybackState state) {
  final s = PendingS.of(context);
  final ayah = state.displayedAyah;
  if (ayah == null) {
    return (text: sleepStatus(context, state) ?? '', strong: true);
  }
  if (state.error != null) return (text: s.common_retry, strong: true);
  if (state.isWaiting) {
    return (
      text: state.isSlow
          ? s.player_slow
          : s.player_fetching(ayah.realAyah.toLocalized(context)),
      strong: true,
    );
  }
  if (state.pauseCause case final cause? when state.isPaused) {
    return (text: pauseCauseLabel(context, cause), strong: true);
  }
  if (state.isRepeatPause && !state.isPaused) {
    return (text: s.player_repeatWait, strong: true);
  }
  if (state.isPlayingBasmala) {
    return (
      text: s.player_basmala(ayah.realAyah.toLocalized(context)),
      strong: true,
    );
  }
  if (state.failedNext case final next?) {
    return (
      text: s.player_nextFailed(next.realAyah.toLocalized(context)),
      strong: true,
    );
  }
  if (sleepStatus(context, state) case final sleep?) {
    return (text: sleep, strong: true);
  }
  if (state.isPaused) return (text: s.player_resume, strong: true);
  final endlessAyah = state.endless == RepeatTarget.eachAyah;
  if (state.eachAyahRepeat > 1 || endlessAyah) {
    return (
      text: repeatProgress(
        context,
        count: state.currentAyahPlayCount,
        total: endlessAyah ? null : state.eachAyahRepeat,
      ),
      strong: true,
    );
  }
  return (text: scopeLabel(context, state), strong: false);
}

String recitationsLabel(BuildContext context, int count) {
  final s = PendingS.of(context);
  if (count == 1) return s.player_recitationsOne;
  if (count == 2) return s.player_recitationsTwo;
  final digits = count.toLocalized(context);
  final few = count % 100 >= 3 && count % 100 <= 10;
  return few
      ? s.player_recitationsFew(digits)
      : s.player_recitationsMany(digits);
}

String totalLabel(BuildContext context, RangeDraft draft) {
  final s = PendingS.of(context);
  final ayat = Counted.ayah.of(context, draft.ayahCount);
  return switch (draft.endless) {
    RepeatTarget.eachAyah => s.player_totalEndlessAyah(ayat),
    RepeatTarget.range => s.player_totalEndlessPassage(ayat),
    null => s.player_total(ayat, recitationsLabel(context, draft.total!)),
  };
}

String miniPlayerPlace(BuildContext context, AyahIdentifier ayah) =>
    PendingS.of(context).player_place(
      surahDisplayName(context, ayah.surah),
      ayah.realAyah.toLocalized(context),
      RangeDraft.lastAyahOf(ayah.surah).ayah.toLocalized(context),
    );

String openPlayerLabel(BuildContext context, String place, String detail) =>
    joined(context, [PendingS.of(context).player_open, place, detail]);
