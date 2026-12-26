import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';

class ReelAudio extends Equatable {
  const ReelAudio({required this.path, required this.duration});

  final String path;
  final Duration duration;

  @override
  List<Object> get props => [path, duration];
}

extension ReelAudioLength on List<ReelAudio> {
  Duration get duration =>
      fold(Duration.zero, (sum, track) => sum + track.duration);
}

class ReelClip extends Equatable {
  const ReelClip({required this.frame, required this.audio});

  final Uint8List frame;
  final List<ReelAudio> audio;

  Duration get duration => audio.duration;

  @override
  List<Object> get props => [frame, audio];
}

class ReelRequest extends Equatable {
  const ReelRequest({required this.first, required this.clips});

  final AyahIdentifier first;
  final List<ReelClip> clips;

  String get fileName {
    final base = 'ayah_${first.surah}_${first.ayah}';
    return clips.length == 1
        ? '$base.mp4'
        : '$base-${first.ayah + clips.length - 1}.mp4';
  }

  @override
  List<Object> get props => [first, clips];
}
