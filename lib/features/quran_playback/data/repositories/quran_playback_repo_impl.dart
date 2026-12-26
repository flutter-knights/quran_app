import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'dart:isolate';

import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:just_audio/just_audio.dart';
import 'package:quran/quran.dart' as quran;

import '../../../../core/errors/failure.dart';
import '../../../../core/helper functions/basmala_helpers.dart';
import '../../../../core/utils/dio_error_handler.dart';
import '../../domain/entities/ayah_identifier.dart';
import '../../domain/entities/recitation_space.dart';
import '../../domain/repositories/quran_playback_repo.dart';
import '../datasources/local/quran_playback_local_data_source.dart';
import '../datasources/remote/quran_playback_remote_data_source.dart';
import '../../domain/entities/reciter.dart';
import '../utils/recitation_files.dart';
import '../utils/silent_wav.dart';

class QuranPlaybackRepoImpl extends QuranPlaybackRepo {
  final AudioPlayer player;
  final QuranPlaybackRemoteDataSource remote;
  final QuranPlaybackLocalDataSource local;
  final Directory dir;
  final Directory _tempDir;
  File? _silence;

  QuranPlaybackRepoImpl({
    required this.player,
    required this.remote,
    required this.local,
    required this.dir,
    Directory? tempDir,
  }) : _tempDir = tempDir ?? Directory.systemTemp;

  final _ayahController = StreamController<AyahIdentifier>.broadcast();

  final int _maxConcurrentDownloads = 2;
  int _activeDownloads = 0;
  final Queue<Future<void> Function()> _preloadQueue = Queue();
  final Queue<({String batch, Future<void> Function() run})> _batchQueue =
      Queue();

  final Map<String, Future<String>> _inFlightDownloads = {};

  @override
  Stream<AyahIdentifier> get currentAyahStream => _ayahController.stream;

  @override
  Stream<void> get onAudioCompleted => player.playerStateStream
      .where((s) => s.processingState == ProcessingState.completed)
      .map((_) {});

  @override
  Stream<void> get refusedPlays => player.playingStream
      .where((playing) => !playing && _wantsSound && !player.playing)
      .map((_) {});

  @override
  Future<Either<Failure, String>> prepareAyahAudio({
    required AyahIdentifier ayah,
    required Reciter reciter,
  }) async {
    final url = reciter.getAyahUrl(ayah.surah, ayah.ayah);

    try {
      final cachedPath = _cachedPath(url, ayah, reciter);
      if (cachedPath != null) return Right(cachedPath);

      if (_inFlightDownloads.containsKey(url)) {
        final path = await _inFlightDownloads[url]!;
        return Right(path);
      }

      final filePath = _ayahFilePath(ayah, reciter);

      final file = File(filePath);
      final future = () async {
        await file.parent.create(recursive: true);
        return remote.downloadAudio(url, filePath);
      }();
      _inFlightDownloads[url] = future;

      try {
        final downloadedPath = await future;
        local.cacheAudioMetadata(url, downloadedPath);
        return Right(downloadedPath);
      } catch (_) {
        if (file.existsSync()) file.deleteSync();
        rethrow;
      } finally {
        _inFlightDownloads.remove(url);
      }
    } on DioException catch (e) {
      return left(DioErrorHandler.handle(e));
    } catch (e) {
      return left(UnknownFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> playPreparedAudio(String localPath) async {
    try {
      await player.setFilePath(localPath);
      if (_held) return const Right(null);
      await _play();
      return const Right(null);
    } catch (e) {
      return left(UnknownFailure(e.toString()));
    }
  }

  @override
  Duration? get trackDuration => player.duration;

  @override
  Future<Either<Failure, void>> playSilence(Duration length) async {
    try {
      final previous = _silence;
      final file = File(
        '${_tempDir.path}/repeat_pause_${length.inMilliseconds}.wav',
      );
      if (previous?.path != file.path && (previous?.existsSync() ?? false)) {
        previous!.deleteSync();
      }
      if (!file.existsSync()) await file.writeAsBytes(silentWav(length));
      _silence = file;
      await player.setFilePath(file.path);
      if (!_held) unawaited(_play());
      return const Right(null);
    } catch (e) {
      return left(UnknownFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> playPreparedAudioSequence(
    List<String> localPaths, {
    void Function()? onAdvanceToFinalTrack,
  }) async {
    if (localPaths.isEmpty) {
      return left(UnknownFailure('empty audio sequence'));
    }
    if (localPaths.length == 1) {
      return playPreparedAudio(localPaths.first);
    }
    try {
      await _sequenceIndexSub?.cancel();
      _sequenceIndexSub = null;

      await player.setAudioSources([
        for (final p in localPaths) AudioSource.file(p),
      ]);

      if (onAdvanceToFinalTrack != null) {
        final lastIndex = localPaths.length - 1;
        var sawNonFinal = false;
        _sequenceIndexSub = player.currentIndexStream.listen((i) {
          if (i == null) return;
          if (i != lastIndex) {
            sawNonFinal = true;
            return;
          }
          if (!sawNonFinal) return;
          onAdvanceToFinalTrack();
          _sequenceIndexSub?.cancel();
          _sequenceIndexSub = null;
        });
      }

      if (_held) return const Right(null);
      await _play();
      return const Right(null);
    } catch (e) {
      return left(UnknownFailure(e.toString()));
    }
  }

  StreamSubscription<int?>? _sequenceIndexSub;
  var _held = false;
  var _wantsSound = false;

  Future<void> _play() async {
    _wantsSound = true;
    try {
      await player.play();
    } catch (_) {
      await player.pause();
    }
  }

  @override
  void holdPlayback(bool hold) => _held = hold;

  @override
  Future<void> stop() async {
    _wantsSound = false;
    await _sequenceIndexSub?.cancel();
    _sequenceIndexSub = null;
    await player.stop();
  }

  @override
  Future<void> pause() {
    _wantsSound = false;
    return player.pause();
  }

  @override
  Future<void> resume() => _play();

  @override
  void notifyAyahChanged(AyahIdentifier ayah) {
    if (!_ayahController.isClosed) {
      _ayahController.add(ayah);
    }
  }

  @override
  Future<void> preloadAyahs({
    required List<AyahIdentifier> ayahs,
    required Reciter reciter,
  }) async {
    for (final ayah in ayahs) {
      final url = reciter.getAyahUrl(ayah.surah, ayah.ayah);

      if (local.getCachedLocalPath(url) != null ||
          _inFlightDownloads.containsKey(url)) {
        continue;
      }

      _preloadQueue.add(() async {
        await prepareAyahAudio(ayah: ayah, reciter: reciter);
      });

      unawaited(_runNextDownload());
    }
  }

  Future<void> _runNextDownload() async {
    while (_activeDownloads < _maxConcurrentDownloads) {
      final Future<void> Function() task;
      if (_preloadQueue.isNotEmpty) {
        task = _preloadQueue.removeFirst();
      } else if (_batchQueue.isNotEmpty) {
        task = _batchQueue.removeFirst().run;
      } else {
        return;
      }
      _activeDownloads++;
      unawaited(
        task().whenComplete(() {
          _activeDownloads--;
          unawaited(_runNextDownload());
        }),
      );
    }
  }

  @override
  bool isAyahCached({required AyahIdentifier ayah, required Reciter reciter}) =>
      _cachedPath(reciter.getAyahUrl(ayah.surah, ayah.ayah), ayah, reciter) !=
      null;

  String? _cachedPath(String url, AyahIdentifier ayah, Reciter reciter) {
    final stored = local.getCachedLocalPath(url);
    if (stored == null) return null;
    if (File(stored).existsSync()) return stored;
    final rebased = _ayahFilePath(ayah, reciter);
    if (!File(rebased).existsSync()) return null;
    unawaited(local.cacheAudioMetadata(url, rebased));
    return rebased;
  }

  String _ayahFilePath(AyahIdentifier ayah, Reciter reciter) =>
      '${dir.path}/${reciter.folderName}/${ayah.surah}/${ayah.ayah}.mp3';

  @override
  bool isSurahDownloaded({required int surah, required Reciter reciter}) =>
      local.isSurahDownloaded(reciter.downloadKey(surah));

  @override
  Stream<Either<Failure, double>> downloadSurah({
    required int surah,
    required Reciter reciter,
  }) {
    final controller = StreamController<Either<Failure, double>>();
    final batch = reciter.downloadKey(surah);
    var cancelled = false;

    controller.onCancel = () {
      cancelled = true;
      _batchQueue.removeWhere((t) => t.batch == batch);
    };
    controller.onListen = () {
      final ayat = [
        if (surahHasBasmala(surah)) const AyahIdentifier(surah: 1, ayah: 1),
        for (var a = 1; a <= quran.getVerseCount(surah); a++)
          AyahIdentifier(surah: surah, ayah: a),
      ];
      final missing = [
        for (final a in ayat)
          if (!isAyahCached(ayah: a, reciter: reciter)) a,
      ];
      final total = ayat.length;
      var done = total - missing.length;
      var settled = 0;
      Failure? firstFailure;

      void emit(Either<Failure, double> event) {
        if (!cancelled) controller.add(event);
      }

      Future<void> settle() async {
        if (++settled < missing.length) return;
        if (firstFailure != null) {
          emit(Left(firstFailure!));
          await controller.close();
        }
      }

      Future<void> finish() async {
        try {
          if (!cancelled) await local.markSurahDownloaded(batch);
          emit(const Right(1.0));
        } catch (e) {
          emit(Left(Failure.fromException(e)));
        }
        await controller.close();
      }

      if (missing.isEmpty) {
        unawaited(finish());
        return;
      }
      if (done > 0) emit(Right(done / total));
      for (final a in missing) {
        _batchQueue.add((
          batch: batch,
          run: () async {
            final result = await prepareAyahAudio(ayah: a, reciter: reciter);
            await result.fold(
              (failure) async {
                firstFailure ??= failure;
                await settle();
              },
              (_) async {
                done++;
                if (done == total) return finish();
                emit(Right(done / total));
                await settle();
              },
            );
          },
        ));
      }
      unawaited(_runNextDownload());
    };
    return controller.stream;
  }

  @override
  Future<Either<Failure, void>> deleteSurahDownload({
    required int surah,
    required Reciter reciter,
  }) async {
    try {
      await _deleteAyat(surah, reciter, from: surah == 1 ? 2 : 1);
      await local.clearSurahDownloaded(reciter.downloadKey(surah));
      return const Right(null);
    } catch (e) {
      return left(Failure.fromException(e));
    }
  }

  Future<void> _deleteAyat(
    int surah,
    Reciter reciter, {
    required int from,
  }) async {
    for (var a = from; a <= quran.getVerseCount(surah); a++) {
      final url = reciter.getAyahUrl(surah, a);
      final paths = {
        ?local.getCachedLocalPath(url),
        _ayahFilePath(AyahIdentifier(surah: surah, ayah: a), reciter),
      };
      for (final path in paths) {
        final file = File(path);
        if (file.existsSync()) await file.delete();
      }
      await local.removeCachedPath(url);
    }
  }

  @override
  Future<Either<Failure, List<RecitationSpace>>> recitationSpaces() async {
    try {
      final root = dir.path;
      final measured = await Isolate.run(() => measureRecitations(root));
      return Right([
        for (final reciter in Reciter.values)
          if (measured[reciter.folderName] case final surahs?)
            if (_space(reciter, surahs) case final space when space.total > 0)
              space,
      ]);
    } catch (e) {
      return left(Failure.fromException(e));
    }
  }

  static RecitationSpace _space(
    Reciter reciter,
    Map<int, Map<int, int>> surahs,
  ) => RecitationSpace(
    reciter: reciter,
    basmala: surahs[1]?[1] ?? 0,
    surahs: {
      for (final MapEntry(key: surah, value: ayat) in surahs.entries)
        if (ayat.entries
                .where((ayah) => surah != 1 || ayah.key != 1)
                .fold(0, (sum, ayah) => sum + ayah.value)
            case final bytes when bytes > 0)
          surah: bytes,
    },
  );

  @override
  Future<Either<Failure, void>> deleteCachedAyat({
    required Reciter reciter,
    required Set<int> kept,
  }) async {
    try {
      final surahs = [
        for (var surah = 1; surah <= quran.totalSurahCount; surah++)
          if (!kept.contains(surah) &&
              !isSurahDownloaded(surah: surah, reciter: reciter))
            surah,
      ];
      final keepsBasmala = surahs.length < quran.totalSurahCount;
      for (final surah in surahs) {
        await _deleteAyat(
          surah,
          reciter,
          from: surah == 1 && keepsBasmala ? 2 : 1,
        );
      }
      return const Right(null);
    } catch (e) {
      return left(Failure.fromException(e));
    }
  }

  @override
  Future<void> seek(Duration position) => player.seek(position);

  @override
  Future<void> setSpeed(double speed) => player.setSpeed(speed);
}
