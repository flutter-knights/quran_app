import 'package:equatable/equatable.dart';

import '../../../domain/entities/playback_failure.dart';
import '../../../domain/entities/reciter.dart';

sealed class SurahDownloadStatus extends Equatable {
  const SurahDownloadStatus();

  @override
  List<Object?> get props => [];
}

final class SurahNotDownloaded extends SurahDownloadStatus {
  const SurahNotDownloaded();
}

final class SurahDownloading extends SurahDownloadStatus {
  const SurahDownloading(this.progress);

  final double progress;

  @override
  List<Object?> get props => [progress];
}

final class SurahDownloaded extends SurahDownloadStatus {
  const SurahDownloaded();
}

final class SurahDownloadFailed extends SurahDownloadStatus {
  const SurahDownloadFailed([this.failure = PlaybackFailure.unknown]);

  final PlaybackFailure failure;

  @override
  List<Object?> get props => [failure];
}

class SurahDownloadState extends Equatable {
  const SurahDownloadState({this.statuses = const {}});

  final Map<String, SurahDownloadStatus> statuses;

  SurahDownloadStatus of(Reciter reciter, int surah) =>
      statuses[reciter.downloadKey(surah)] ?? const SurahNotDownloaded();

  int downloadedCount(Reciter reciter) => [
    for (var surah = 1; surah <= 114; surah++)
      if (of(reciter, surah) is SurahDownloaded) surah,
  ].length;

  @override
  List<Object?> get props => [statuses];
}
