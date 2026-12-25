import 'package:dartz/dartz.dart';

import '../../../../core/errors/failure.dart';
import '../entities/reciter.dart';
import '../entities/ayah_identifier.dart';
import '../entities/recitation_space.dart';

abstract class QuranPlaybackRepo {
  Stream<AyahIdentifier> get currentAyahStream;
  Stream<void> get onAudioCompleted;
  Stream<void> get refusedPlays;
  Future<Either<Failure, String>> prepareAyahAudio({
    required AyahIdentifier ayah,
    required Reciter reciter,
  });
  Future<void> preloadAyahs({
    required List<AyahIdentifier> ayahs,
    required Reciter reciter,
  });
  Stream<Either<Failure, double>> downloadSurah({
    required int surah,
    required Reciter reciter,
  });
  bool isSurahDownloaded({required int surah, required Reciter reciter});
  Future<Either<Failure, void>> deleteSurahDownload({
    required int surah,
    required Reciter reciter,
  });
  Future<Either<Failure, List<RecitationSpace>>> recitationSpaces();
  Future<Either<Failure, void>> deleteCachedAyat({
    required Reciter reciter,
    required Set<int> kept,
  });
  bool isAyahCached({required AyahIdentifier ayah, required Reciter reciter});
  Future<Either<Failure, void>> playPreparedAudio(String localPath);

  Future<Either<Failure, void>> playPreparedAudioSequence(
    List<String> localPaths, {
    void Function()? onAdvanceToFinalTrack,
  });
  Duration? get trackDuration;
  Future<Either<Failure, void>> playSilence(Duration length);
  void holdPlayback(bool hold);
  Future<void> pause();
  Future<void> resume();
  void notifyAyahChanged(AyahIdentifier ayah);
  Future<void> stop();
  Future<void> seek(Duration position);
  Future<void> setSpeed(double speed);
}
