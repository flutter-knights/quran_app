import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/features/quran_playback/domain/entities/pause_cause.dart';
import 'package:quran_app/features/quran_playback/domain/entities/range_draft.dart';
import 'package:quran_app/features/quran_playback/domain/entities/reciter.dart';
import 'package:quran_app/features/quran_playback/domain/entities/repeat_pause.dart';
import 'package:quran_app/features/quran_playback/domain/entities/sleep_timer.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_state.dart';
import 'package:quran_app/features/quran_playback/presentation/utils/playback_labels.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';

import '../player_harness.dart';

void main() {
  Future<BuildContext> context(
    WidgetTester tester, {
    String locale = 'ar',
    bool use24Hours = false,
  }) async {
    await tester.pumpApp(
      const Text('here'),
      locale: locale,
      above: (context, child) => BlocProvider<SettingsCubit>.value(
        value: FakePlaybackSettings(use24Hours: use24Hours),
        child: child!,
      ),
    );
    await tester.pumpAndSettle();
    return tester.element(find.text('here'));
  }

  final playing = listening();
  final timed = playing.copyWith(
    sleepTimer: SleepTimer.minutes30,
    sleepAt: DateTime(2026, 12, 25, 13, 20),
  );

  testWidgets('the most urgent thing is the one that is said', (tester) async {
    final here = await context(tester);
    String say(PlaybackState state) => playbackStatus(here, state).text;
    final all = timed.copyWith(
      isWaiting: true,
      isPaused: true,
      isRepeatPause: true,
      pauseCause: const PauseCause(PauseReason.headphones),
      failedNext: id(18, 11),
      error: 'x',
    );
    expect(say(all), 'إعادة المحاولة');
    expect(say(all.copyWith(clearError: true)), 'جارٍ تحميل الآية ١٠');
    final paused = all.copyWith(clearError: true, isWaiting: false);
    expect(say(paused), 'توقّفت التلاوة لفصل السمّاعة');
    final silent = playing.copyWith(isRepeatPause: true);
    expect(say(silent), 'مهلة للترديد');
    expect(say(silent.copyWith(isPaused: true)), 'متابعة');
    expect(
      say(playing.copyWith(isPlayingBasmala: true, currentAyah: id(18, 1))),
      'البسملة، ثم الآية ١',
    );
    expect(say(timed), 'تتوقف التلاوة عند ١:٢٠ م، بعد اكتمال الآية');
  });

  testWidgets('the time follows the chosen clock', (tester) async {
    final here = await context(tester, use24Hours: true);
    expect(playbackStatus(here, timed).text, contains('١٣:٢٠'));
  });

  testWidgets('the adhan is named with its prayer', (tester) async {
    final here = await context(tester);
    expect(
      pauseCauseLabel(here, const PauseCause.adhan(PrayerName.asr)),
      'توقّفت التلاوة لأذان العصر، والمتابعة من الموضع نفسه',
    );
  });

  testWidgets('repeat is summed up in one line', (tester) async {
    final here = await context(tester);
    String say(PlaybackState state) => repeatSummary(here, state);
    expect(say(playing), 'مرة واحدة');
    expect(say(playing.copyWith(eachAyahRepeat: 5)), 'الآية ٥ مرات');
    expect(say(playing.copyWith(rangeRepeat: 2)), 'المقطع مرتين');
    expect(
      say(playing.copyWith(eachAyahRepeat: 5, infiniteRepeat: true)),
      'الآية ٥ مرات، المقطع بلا توقف',
    );
  });

  testWidgets('totals use the right number form', (tester) async {
    final here = await context(tester);
    RangeDraft draft(int end, {int each = 1, int passage = 1}) => RangeDraft(
      start: id(18, 1),
      end: id(18, end),
      eachAyah: each,
      passage: passage,
    );
    expect(
      totalLabel(here, draft(4, each: 5, passage: 3)),
      '٤ آيات، ٦٠ تلاوة في المجموع',
    );
    expect(totalLabel(here, draft(2)), 'آيتان، تلاوتان في المجموع');
    expect(
      totalLabel(here, draft(1, each: 3)),
      'آية واحدة، ٣ تلاوات في المجموع',
    );
  });

  testWidgets('English reads the same places', (tester) async {
    final here = await context(tester, locale: 'en');
    expect(speedLabel(here, 1.25), '1.25×');
    expect(reciterName(here, Reciter.husaryMujawwad), contains('Mujawwad'));
    expect(playbackStatus(here, playing).text, 'To the end of the surah');
    expect(repeatPauseLabel(here, RepeatPause.threeSeconds), '3 seconds');
    expect(scopeLabel(here, listening(end: id(18, 13))), 'To ayah 13');
  });
}
