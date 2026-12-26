part of 'ayah_share_cubit.dart';

enum ShareCardStatus { loading, ready, failed }

enum ShareTafsirStatus { idle, loading, ready, failed, offline }

enum ShareExport {
  idle,
  rendering,
  encoding,
  sharing,
  done,
  failed,
  storageFull,
}

enum ShareFormat { image, reel, text }

enum ReelWork { idle, loading, adding }

enum ReelIssue {
  none,
  audioFailed,
  renderFailed,
  encodeFailed,
  storageFull,
  interrupted,
}

final class AyahShareState extends Equatable {
  const AyahShareState({
    required this.paper,
    this.verse,
    this.status = ShareCardStatus.loading,
    this.includeTafsir = false,
    this.tafsirStatus = ShareTafsirStatus.idle,
    this.tafsir,
    this.tafsirNoRoom,
    this.cardBytes,
    this.frameBytes,
    this.renderId = 0,
    this.export = ShareExport.idle,
    this.format = ShareFormat.image,
    this.reciter,
    this.reelSegments = const [],
    this.reelWork = ReelWork.idle,
    this.next = ReelNext.measuring,
    this.nextAudio = const [],
    this.reelIssue = ReelIssue.none,
    this.encodeProgress = 0,
    this.sharePath,
  });

  final MushafPaper paper;
  final String? verse;
  final ShareCardStatus status;
  final bool includeTafsir;
  final ShareTafsirStatus tafsirStatus;
  final String? tafsir;
  final AyahIdentifier? tafsirNoRoom;
  final Uint8List? cardBytes;
  final Uint8List? frameBytes;
  final int renderId;
  final ShareExport export;
  final ShareFormat format;
  final Reciter? reciter;
  final List<ReelSegment> reelSegments;
  final ReelWork reelWork;
  final ReelNext next;
  final List<ReelAudio> nextAudio;
  final ReelIssue reelIssue;
  final double encodeProgress;
  final String? sharePath;

  bool get encoding => export == ShareExport.encoding;

  bool get locked => encoding || export == ShareExport.sharing;

  bool get busy =>
      locked || export == ShareExport.rendering || reelWork != ReelWork.idle;

  bool get prepareFailed => switch (reelIssue) {
    ReelIssue.encodeFailed ||
    ReelIssue.storageFull ||
    ReelIssue.interrupted => true,
    _ => false,
  };

  Uint8List? get preview => format == ShareFormat.reel ? frameBytes : cardBytes;

  bool get canShare =>
      status == ShareCardStatus.ready &&
      preview != null &&
      !busy &&
      (format == ShareFormat.image || reelSegments.isNotEmpty);

  int get reelCount => reelSegments.length;

  Duration get reelDuration => reelSegments.fold(
    Duration.zero,
    (sum, segment) => sum + segment.duration,
  );

  AyahIdentifier get lastAyah => reelSegments.last.ayah;

  AyahIdentifier get nextAyah =>
      AyahIdentifier(surah: lastAyah.surah, ayah: lastAyah.ayah + 1);

  ReelStop get stop => reelStop(
    last: lastAyah,
    count: reelCount,
    total: reelDuration,
    next: next,
    nextLength: nextAudio.duration,
  );

  bool get canAddAyah =>
      format == ShareFormat.reel &&
      !busy &&
      reelSegments.isNotEmpty &&
      (stop == ReelStop.none || stop == ReelStop.audioFailed);

  bool get canRemoveAyah =>
      format == ShareFormat.reel && !busy && reelCount > 1;

  AyahIdentifier? get tafsirMissing => reelSegments
      .skip(1)
      .where((segment) => segment.tafsir == null)
      .firstOrNull
      ?.ayah;

  AyahShareState copyWith({
    MushafPaper? paper,
    String? verse,
    ShareCardStatus? status,
    bool? includeTafsir,
    ShareTafsirStatus? tafsirStatus,
    String? tafsir,
    AyahIdentifier? Function()? tafsirNoRoom,
    Uint8List? cardBytes,
    Uint8List? frameBytes,
    int? renderId,
    ShareExport? export,
    ShareFormat? format,
    Reciter? reciter,
    List<ReelSegment>? reelSegments,
    ReelWork? reelWork,
    ReelNext? next,
    List<ReelAudio>? nextAudio,
    ReelIssue? reelIssue,
    double? encodeProgress,
    String? Function()? sharePath,
  }) => AyahShareState(
    paper: paper ?? this.paper,
    verse: verse ?? this.verse,
    status: status ?? this.status,
    includeTafsir: includeTafsir ?? this.includeTafsir,
    tafsirStatus: tafsirStatus ?? this.tafsirStatus,
    tafsir: tafsir ?? this.tafsir,
    tafsirNoRoom: tafsirNoRoom == null ? this.tafsirNoRoom : tafsirNoRoom(),
    cardBytes: cardBytes ?? this.cardBytes,
    frameBytes: frameBytes ?? this.frameBytes,
    renderId: renderId ?? this.renderId,
    export: export ?? this.export,
    format: format ?? this.format,
    reciter: reciter ?? this.reciter,
    reelSegments: reelSegments ?? this.reelSegments,
    reelWork: reelWork ?? this.reelWork,
    next: next ?? this.next,
    nextAudio: nextAudio ?? this.nextAudio,
    reelIssue: reelIssue ?? this.reelIssue,
    encodeProgress: encodeProgress ?? this.encodeProgress,
    sharePath: sharePath == null ? this.sharePath : sharePath(),
  );

  @override
  List<Object?> get props => [
    paper,
    verse,
    status,
    includeTafsir,
    tafsirStatus,
    tafsir,
    tafsirNoRoom,
    renderId,
    export,
    format,
    reciter,
    reelSegments,
    reelWork,
    next,
    nextAudio,
    reelIssue,
    encodeProgress,
    sharePath,
  ];
}
