import 'package:equatable/equatable.dart';
import 'package:quran_app/features/ayah_share/domain/entities/reel_request.dart';
import 'package:quran_app/features/ayah_share/domain/entities/share_card_content.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';

const reelMaxAyat = 10;
const reelMaxDuration = Duration(seconds: 60);
const reelWidth = 1080.0;
const reelHeight = 1920.0;

class ReelSegment extends Equatable {
  const ReelSegment({required this.content, required this.audio, this.tafsir});

  final ShareCardContent content;
  final List<ReelAudio> audio;
  final String? tafsir;

  AyahIdentifier get ayah => content.ayah;
  Duration get duration => audio.duration;

  ReelSegment withTafsir(String tafsir) =>
      ReelSegment(content: content, audio: audio, tafsir: tafsir);

  ReelSegment withAudio(List<ReelAudio> audio) =>
      ReelSegment(content: content, audio: audio, tafsir: tafsir);

  @override
  List<Object?> get props => [content, audio, tafsir];
}
