import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/usecases/usecase.dart';
import 'package:quran_app/features/notifications/domain/entities/preview_sound.dart';
import 'package:quran_app/features/notifications/domain/usecases/preview_alert_sound.dart';
import 'package:quran_app/features/notifications/domain/usecases/stop_alert_preview.dart';
import 'package:quran_app/features/notifications/domain/usecases/watch_preview_ended.dart';

class SoundPreviewState extends Equatable {
  const SoundPreviewState({this.playing, this.failed});

  final PreviewSound? playing;
  final PreviewSound? failed;

  @override
  List<Object?> get props => [playing, failed];
}

class SoundPreviewCubit extends Cubit<SoundPreviewState> {
  SoundPreviewCubit(this._preview, this._stop, WatchPreviewEnded watchEnded)
    : super(const SoundPreviewState()) {
    _endedSub = watchEnded(NoParams()).listen(_onEnded);
  }

  final PreviewAlertSound _preview;
  final StopAlertPreview _stop;
  late final StreamSubscription<PreviewEnd> _endedSub;

  void _onEnded(PreviewEnd end) {
    if (isClosed || state.playing != end.sound) return;
    emit(SoundPreviewState(failed: end.failed ? end.sound : null));
  }

  Future<void> play(PreviewSound sound, PrayerName prayer) async {
    if (state.playing == sound) return stop();
    emit(SoundPreviewState(playing: sound));
    final result = await _preview(
      PreviewAlertSoundParams(sound: sound, prayer: prayer),
    );
    if (isClosed || result.isRight() || state.playing != sound) return;
    emit(SoundPreviewState(failed: sound));
  }

  Future<void> stop() async {
    if (state.playing != null) emit(const SoundPreviewState());
    await _stop(NoParams());
  }

  @override
  Future<void> close() async {
    await _endedSub.cancel();
    await _stop(NoParams());
    return super.close();
  }
}
