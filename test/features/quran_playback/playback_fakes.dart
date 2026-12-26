import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/domain/entities/reciter.dart';
import 'package:quran_app/features/quran_playback/domain/repositories/quran_playback_repo.dart';
import 'package:quran_app/features/settings/data/models/settings_model.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';

AyahIdentifier id(int surah, int ayah) =>
    AyahIdentifier(surah: surah, ayah: ayah);

class FakePlaybackRepo implements QuranPlaybackRepo {
  final _ayahs = StreamController<AyahIdentifier>.broadcast(sync: true);
  final _completed = StreamController<void>.broadcast(sync: true);
  final log = <String>[];
  final cached = <AyahIdentifier>{};
  final failures = <AyahIdentifier, Failure>{};
  final fetches = <AyahIdentifier, Completer<void>>{};
  final downloaded = <String>{};
  final downloads = <String, StreamController<Either<Failure, double>>>{};
  var allCached = true;
  var held = false;

  @override
  Duration? trackDuration = const Duration(seconds: 8);

  Future<void> complete() async {
    _completed.add(null);
    await settle();
  }

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  @override
  Stream<AyahIdentifier> get currentAyahStream => _ayahs.stream;

  @override
  Stream<void> get onAudioCompleted => _completed.stream;

  @override
  bool isAyahCached({required AyahIdentifier ayah, required Reciter reciter}) =>
      allCached || cached.contains(ayah);

  @override
  Future<Either<Failure, String>> prepareAyahAudio({
    required AyahIdentifier ayah,
    required Reciter reciter,
  }) async {
    await fetches[ayah]?.future;
    final failure = failures[ayah];
    return failure == null
        ? Right('${reciter.name}/${ayah.surah}:${ayah.ayah}')
        : Left(failure);
  }

  @override
  Future<void> preloadAyahs({
    required List<AyahIdentifier> ayahs,
    required Reciter reciter,
  }) async {}

  @override
  Future<Either<Failure, void>> playPreparedAudio(String localPath) async {
    log.add('play $localPath');
    return const Right(null);
  }

  @override
  Future<Either<Failure, void>> playPreparedAudioSequence(
    List<String> localPaths, {
    void Function()? onAdvanceToFinalTrack,
  }) async {
    log.add('play ${localPaths.join(' + ')}');
    onAdvanceToFinalTrack?.call();
    return const Right(null);
  }

  @override
  Future<Either<Failure, void>> playSilence(Duration length) async {
    log.add('silence ${length.inMilliseconds}');
    return const Right(null);
  }

  @override
  void holdPlayback(bool hold) => held = hold;

  @override
  void notifyAyahChanged(AyahIdentifier ayah) => _ayahs.add(ayah);

  @override
  Future<void> pause() async => log.add('pause');

  @override
  Future<void> resume() async => log.add('resume');

  @override
  Future<void> stop() async => log.add('stop');

  @override
  Future<void> seek(Duration position) async =>
      log.add('seek ${position.inSeconds}');

  @override
  Future<void> setSpeed(double speed) async {}

  @override
  bool isSurahDownloaded({required int surah, required Reciter reciter}) =>
      downloaded.contains(reciter.downloadKey(surah));

  @override
  Stream<Either<Failure, double>> downloadSurah({
    required int surah,
    required Reciter reciter,
  }) => (downloads[reciter.downloadKey(surah)] = StreamController(
    sync: true,
  )).stream;

  @override
  Future<Either<Failure, void>> deleteSurahDownload({
    required int surah,
    required Reciter reciter,
  }) async {
    downloaded.remove(reciter.downloadKey(surah));
    return const Right(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakePlaybackSettings extends Cubit<SettingsState>
    implements SettingsCubit {
  FakePlaybackSettings({
    bool use24Hours = false,
    double speed = 1,
    Reciter reciter = Reciter.alafasy,
  }) : super(
         SettingsState(
           SettingsModel(
             isFormat12Hours: use24Hours,
             isArabic: true,
             playbackSpeed: speed,
             defaultReciter: reciter,
           ),
         ),
       );

  @override
  void updatePlaybackSpeed(double speed) =>
      emit(SettingsState(state.settingsModel.copyWith(playbackSpeed: speed)));

  @override
  void updateDefaultReciter(Reciter reciter) => emit(
    SettingsState(state.settingsModel.copyWith(defaultReciter: reciter)),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
