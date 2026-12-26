import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/errors/failure.dart';
import '../../../domain/entities/playback_failure.dart';
import '../../../domain/entities/reciter.dart';
import '../../../domain/repositories/quran_playback_repo.dart';
import 'surah_download_state.dart';

class SurahDownloadCubit extends Cubit<SurahDownloadState> {
  SurahDownloadCubit({required this.repository})
    : super(const SurahDownloadState());

  final QuranPlaybackRepo repository;
  final _subscriptions =
      <String, StreamSubscription<Either<Failure, double>>>{};
  final _deleting = <String>{};
  final _viewers = <Object, bool Function(Reciter reciter, int surah)>{};

  void addViewer(
    Object viewer,
    bool Function(Reciter reciter, int surah) shows,
  ) => _viewers[viewer] = shows;

  void removeViewer(Object viewer) => _viewers.remove(viewer);

  bool isInView(Reciter reciter, int surah) =>
      _viewers.values.any((shows) => shows(reciter, surah));

  void refreshSurah(int surah) =>
      _refresh([for (final reciter in Reciter.values) (reciter, surah)]);

  void refresh(Reciter reciter) =>
      _refresh([for (var surah = 1; surah <= 114; surah++) (reciter, surah)]);

  void _refresh(List<(Reciter, int)> downloads) {
    final statuses = {...state.statuses};
    for (final (reciter, surah) in downloads) {
      final key = reciter.downloadKey(surah);
      final current = statuses[key];
      if (current is SurahDownloading || current is SurahDownloadFailed) {
        continue;
      }
      statuses[key] =
          repository.isSurahDownloaded(surah: surah, reciter: reciter)
          ? const SurahDownloaded()
          : const SurahNotDownloaded();
    }
    if (!isClosed) emit(SurahDownloadState(statuses: statuses));
  }

  void download(Reciter reciter, int surah) {
    final key = reciter.downloadKey(surah);
    if (state.statuses[key] is SurahDownloading || _deleting.contains(key)) {
      return;
    }
    _set(key, const SurahDownloading(0));
    _subscriptions[key] = repository
        .downloadSurah(surah: surah, reciter: reciter)
        .listen(
          (result) => result.fold((failure) {
            _drop(key);
            _set(key, SurahDownloadFailed(PlaybackFailure.of(failure)));
          }, (progress) => _set(key, SurahDownloading(progress))),
          onDone: () {
            if (_subscriptions.remove(key) != null) {
              _set(key, const SurahDownloaded());
            }
          },
        );
  }

  Future<void> cancel(Reciter reciter, int surah) async {
    final key = reciter.downloadKey(surah);
    final subscription = _subscriptions.remove(key);
    if (subscription == null) return;
    await subscription.cancel();
    _set(key, const SurahNotDownloaded());
  }

  Future<bool> delete(Reciter reciter, int surah) async {
    final key = reciter.downloadKey(surah);
    _deleting.add(key);
    try {
      final subscription = _subscriptions.remove(key);
      await subscription?.cancel();
      final result = await repository.deleteSurahDownload(
        surah: surah,
        reciter: reciter,
      );
      if (result.isRight() || subscription != null) {
        _set(key, const SurahNotDownloaded());
      }
      return result.isRight();
    } finally {
      _deleting.remove(key);
    }
  }

  void _drop(String key) {
    final subscription = _subscriptions.remove(key);
    if (subscription != null) unawaited(subscription.cancel());
  }

  void _set(String key, SurahDownloadStatus status) {
    if (isClosed) return;
    emit(SurahDownloadState(statuses: {...state.statuses, key: status}));
  }

  @override
  Future<void> close() async {
    await Future.wait(_subscriptions.values.map((s) => s.cancel()));
    _subscriptions.clear();
    return super.close();
  }
}
