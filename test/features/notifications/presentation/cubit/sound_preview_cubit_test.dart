import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/usecases/usecase.dart';
import 'package:quran_app/features/notifications/domain/entities/preview_sound.dart';
import 'package:quran_app/features/notifications/domain/usecases/preview_alert_sound.dart';
import 'package:quran_app/features/notifications/domain/usecases/stop_alert_preview.dart';
import 'package:quran_app/features/notifications/domain/usecases/watch_preview_ended.dart';
import 'package:quran_app/features/notifications/presentation/cubit/sound_preview_cubit.dart';

class _MockPreview extends Mock implements PreviewAlertSound {}

class _MockStop extends Mock implements StopAlertPreview {}

class _MockWatchEnded extends Mock implements WatchPreviewEnded {}

void main() {
  late _MockPreview preview;
  late _MockStop stop;
  late _MockWatchEnded watchEnded;
  late StreamController<PreviewEnd> ended;

  setUpAll(() {
    registerFallbackValue(NoParams());
    registerFallbackValue(
      const PreviewAlertSoundParams(
        sound: PreviewSound.tone,
        prayer: PrayerName.fajr,
      ),
    );
  });

  tearDown(() => ended.close());

  setUp(() {
    preview = _MockPreview();
    stop = _MockStop();
    watchEnded = _MockWatchEnded();
    ended = StreamController.broadcast();
    when(() => watchEnded(any())).thenAnswer((_) => ended.stream);
    when(() => preview(any())).thenAnswer((_) async => const Right(unit));
    when(() => stop(any())).thenAnswer((_) async => const Right(unit));
  });

  blocTest<SoundPreviewCubit, SoundPreviewState>(
    'play then play same stops',
    build: () => SoundPreviewCubit(preview, stop, watchEnded),
    act: (c) {
      c.play(PreviewSound.adhan, PrayerName.fajr);
      c.play(PreviewSound.adhan, PrayerName.fajr);
    },
    expect: () => const [
      SoundPreviewState(playing: PreviewSound.adhan),
      SoundPreviewState(),
    ],
    verify: (_) {
      final p =
          verify(() => preview(captureAny())).captured.single
              as PreviewAlertSoundParams;
      expect((p.sound, p.prayer), (PreviewSound.adhan, PrayerName.fajr));
      verify(() => stop(any())).called(greaterThanOrEqualTo(1));
    },
  );

  blocTest<SoundPreviewCubit, SoundPreviewState>(
    'playing another sound switches to it',
    build: () => SoundPreviewCubit(preview, stop, watchEnded),
    act: (c) {
      c.play(PreviewSound.adhan, PrayerName.dhuhr);
      c.play(PreviewSound.tone, PrayerName.dhuhr);
    },
    expect: () => const [
      SoundPreviewState(playing: PreviewSound.adhan),
      SoundPreviewState(playing: PreviewSound.tone),
    ],
  );

  blocTest<SoundPreviewCubit, SoundPreviewState>(
    'a preview that cannot play says so for its own sound',
    setUp: () => when(
      () => preview(any()),
    ).thenAnswer((_) async => const Left(UnknownFailure('no player'))),
    build: () => SoundPreviewCubit(preview, stop, watchEnded),
    act: (c) => c.play(PreviewSound.adhan, PrayerName.fajr),
    expect: () => const [
      SoundPreviewState(playing: PreviewSound.adhan),
      SoundPreviewState(failed: PreviewSound.adhan),
    ],
  );

  test('SoundPreviewCubit.close stops the preview', () async {
    final cubit = SoundPreviewCubit(preview, stop, watchEnded);
    await cubit.close();
    verify(() => stop(any())).called(1);
  });

  blocTest<SoundPreviewCubit, SoundPreviewState>(
    'a clip that ends by itself clears the playing sound',
    build: () => SoundPreviewCubit(preview, stop, watchEnded),
    act: (c) async {
      await c.play(PreviewSound.adhan, PrayerName.fajr);
      ended.add((sound: PreviewSound.adhan, failed: false));
    },
    expect: () => const [
      SoundPreviewState(playing: PreviewSound.adhan),
      SoundPreviewState(),
    ],
  );

  blocTest<SoundPreviewCubit, SoundPreviewState>(
    'an end event for another sound is ignored',
    build: () => SoundPreviewCubit(preview, stop, watchEnded),
    act: (c) async {
      await c.play(PreviewSound.tone, PrayerName.fajr);
      ended.add((sound: PreviewSound.adhan, failed: false));
    },
    expect: () => const [SoundPreviewState(playing: PreviewSound.tone)],
  );

  blocTest<SoundPreviewCubit, SoundPreviewState>(
    'a sound that breaks after it was accepted says so too',
    build: () => SoundPreviewCubit(preview, stop, watchEnded),
    act: (c) async {
      await c.play(PreviewSound.tone, PrayerName.fajr);
      ended.add((sound: PreviewSound.tone, failed: true));
    },
    expect: () => const [
      SoundPreviewState(playing: PreviewSound.tone),
      SoundPreviewState(failed: PreviewSound.tone),
    ],
  );

  test('close cancels the end subscription', () async {
    final cubit = SoundPreviewCubit(preview, stop, watchEnded);
    expect(ended.hasListener, isTrue);
    await cubit.close();
    expect(ended.hasListener, isFalse);
  });
}
