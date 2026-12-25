import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:dartz/dartz.dart' show Either;
import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/paper_colors.dart';
import 'package:quran_app/core/constants/mushaf_paper.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/utils/screen_wake.dart';
import 'package:quran_app/core/utils/uthmani_text.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_failures.dart';
import 'package:quran_app/features/ayah_share/domain/entities/reel_request.dart';
import 'package:quran_app/features/ayah_share/domain/entities/reel_segment.dart';
import 'package:quran_app/features/ayah_share/domain/entities/reel_stop.dart';
import 'package:quran_app/features/ayah_share/domain/entities/share_card_content.dart';
import 'package:quran_app/features/ayah_share/domain/usecases/compose_ayah_reel.dart';
import 'package:quran_app/features/ayah_share/domain/usecases/get_share_card_content.dart';
import 'package:quran_app/features/ayah_share/domain/usecases/prepare_ayah_audio.dart';
import 'package:quran_app/features/ayah_share/domain/usecases/save_share_card.dart';
import 'package:quran_app/features/ayah_share/presentation/utils/ayah_share_text.dart';
import 'package:quran_app/features/ayah_share/presentation/utils/reel_frame_painter.dart';
import 'package:quran_app/features/ayah_share/presentation/utils/share_card_renderer.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/domain/entities/reciter.dart';
import 'package:quran_app/features/tafsir/domain/entities/tafsir.dart';
import 'package:quran_app/features/tafsir/domain/usecases/get_ayah_tafsir.dart';

part 'ayah_share_state.dart';

class AyahShareCubit extends Cubit<AyahShareState> {
  AyahShareCubit({
    required this.ayah,
    required MushafPaper paper,
    required GetShareCardContent getContent,
    required ShareCardRenderer renderer,
    required GetAyahTafsir getTafsir,
    required PrepareAyahAudio prepareAudio,
    required ReelFramePainter framePainter,
    required ComposeAyahReel composeReel,
    required SaveShareCard saveCard,
    Future<String> Function(int surah, int ayah) loadVerse = uthmaniText,
    ScreenWake screenWake = const ScreenWake(),
  }) : _getContent = getContent,
       _renderer = renderer,
       _getTafsir = getTafsir,
       _prepareAudio = prepareAudio,
       _framePainter = framePainter,
       _composeReel = composeReel,
       _saveCard = saveCard,
       _loadVerse = loadVerse,
       _wake = screenWake,
       super(AyahShareState(paper: paper));

  final AyahIdentifier ayah;
  final GetShareCardContent _getContent;
  final ShareCardRenderer _renderer;
  final GetAyahTafsir _getTafsir;
  final PrepareAyahAudio _prepareAudio;
  final ReelFramePainter _framePainter;
  final ComposeAyahReel _composeReel;
  final SaveShareCard _saveCard;
  final Future<String> Function(int surah, int ayah) _loadVerse;
  final ScreenWake _wake;
  final _segmentCrops = <AyahIdentifier, ShareCardCrops>{};
  ShareCardContent? _content;
  ShareCardCrops? _crops;
  Reciter? _voice;
  CancelToken? _token;
  var _audioGeneration = 0;
  var _encodeGeneration = 0;
  var _shareGeneration = 0;
  var _renderGeneration = 0;
  var _composeDeferred = false;

  String get _footer =>
      reelFooter(state.reciter!, ayah, math.max(1, state.reelCount));

  Future<void> load() =>
      Future.wait([_loadCard(), if (state.verse == null) _loadText()]);

  Future<void> _loadText() async {
    final verse = await _loadVerse(ayah.surah, ayah.ayah);
    if (!isClosed) emit(state.copyWith(verse: verse));
  }

  Future<void> _loadCard() async {
    _renderGeneration++;
    _crops?.dispose();
    _crops = null;
    emit(state.copyWith(status: ShareCardStatus.loading));
    final rendered = await _renderAyah(ayah);
    if (isClosed) {
      rendered?.$2.dispose();
      return;
    }
    if (rendered == null) {
      emit(state.copyWith(status: ShareCardStatus.failed));
      return;
    }
    _crops?.dispose();
    _content = rendered.$1;
    _crops = rendered.$2;
    await (state.format == ShareFormat.reel ? _openReel() : _compose());
  }

  Future<(ShareCardContent, ShareCardCrops)?> _renderAyah(
    AyahIdentifier ayah,
  ) async {
    final content = (await _getContent(ayah)).toOption().toNullable();
    if (content == null) return null;
    try {
      return (content, await _renderer.prepare(content));
    } catch (_) {
      return null;
    }
  }

  void setPaper(MushafPaper paper) {
    if (paper == state.paper || state.encoding) return;
    emit(state.copyWith(paper: paper, reelIssue: ReelIssue.none));
    _compose();
  }

  void setIncludeTafsir(bool on) {
    if (state.status != ShareCardStatus.ready ||
        on == state.includeTafsir ||
        state.encoding) {
      return;
    }
    if (!on) _token?.cancel();
    emit(
      state.copyWith(
        includeTafsir: on,
        tafsirNoRoom: () => null,
        reelIssue: ReelIssue.none,
        tafsirStatus: state.tafsirStatus != ShareTafsirStatus.loading
            ? null
            : state.tafsir == null
            ? ShareTafsirStatus.idle
            : ShareTafsirStatus.ready,
      ),
    );
    if (on && (state.tafsir == null || state.tafsirMissing != null)) {
      _loadTafsir();
    } else if (state.tafsir != null) {
      _compose();
    }
  }

  void retryTafsir() {
    if (state.locked) return;
    state.includeTafsir ? _loadTafsir() : setIncludeTafsir(true);
  }

  Future<void> selectReel(Reciter reciter) async {
    if (state.locked ||
        (state.format == ShareFormat.reel && state.reciter == reciter)) {
      return;
    }
    emit(
      state.copyWith(
        format: ShareFormat.reel,
        reciter: reciter,
        reelWork: ReelWork.idle,
        reelIssue: ReelIssue.none,
        tafsirNoRoom: () => null,
      ),
    );
    if (_crops != null) await _openReel();
  }

  void selectImage() => _leaveReel(ShareFormat.image);

  void selectText() => _leaveReel(ShareFormat.text);

  void _leaveReel(ShareFormat format) {
    if (state.locked || state.format == format) return;
    _audioGeneration++;
    emit(
      state.copyWith(
        format: format,
        reelWork: ReelWork.idle,
        reelIssue: ReelIssue.none,
        tafsirNoRoom: () => null,
      ),
    );
    if (format == ShareFormat.image) _compose();
  }

  Future<void> _openReel() => Future.wait([
    _compose(),
    if (state.reciter == _voice) _measureNext() else _voiceRange(),
  ]);

  Future<void> _voiceRange() async {
    final generation = ++_audioGeneration;
    final reciter = state.reciter!;
    final range = state.reelSegments.isEmpty
        ? [ReelSegment(content: _content!, audio: const [])]
        : state.reelSegments;
    emit(state.copyWith(reelWork: ReelWork.loading));
    final voiced = <ReelSegment>[];
    var total = Duration.zero;
    for (final segment in range) {
      final audio = (await _prepareAudio(
        segment.ayah,
        reciter,
      )).toOption().toNullable();
      if (isClosed || generation != _audioGeneration) return;
      if (audio == null) {
        emit(
          state.copyWith(
            format: _voice == null ? ShareFormat.image : null,
            reciter: _voice,
            reelWork: ReelWork.idle,
            reelIssue: ReelIssue.audioFailed,
          ),
        );
        await Future.wait([
          _compose(),
          if (_voice != null && state.next == ReelNext.measuring)
            _measureNext(),
        ]);
        return;
      }
      total += audio.duration;
      if (voiced.isNotEmpty && total > reelMaxDuration) break;
      voiced.add(segment.withAudio(audio));
    }
    _voice = reciter;
    for (final dropped in range.skip(voiced.length)) {
      _segmentCrops.remove(dropped.ayah)?.dispose();
    }
    emit(state.copyWith(reelSegments: voiced, reelWork: ReelWork.idle));
    await Future.wait([
      if (voiced.length < range.length) _compose(),
      _measureNext(),
    ]);
  }

  Future<bool> _measureNext() async {
    final generation = ++_audioGeneration;
    emit(state.copyWith(next: ReelNext.measuring));
    if (state.stop != ReelStop.measuring) return false;
    final audio = (await _prepareAudio(
      state.nextAyah,
      state.reciter!,
    )).toOption().toNullable();
    if (isClosed || generation != _audioGeneration) return false;
    emit(
      state.copyWith(
        next: audio == null ? ReelNext.failed : ReelNext.ready,
        nextAudio: audio,
      ),
    );
    return audio != null;
  }

  Future<void> addAyah() async {
    if (!state.canAddAyah) return;
    if (state.next == ReelNext.failed && !await _measureNext()) return;
    if (!state.canAddAyah || state.stop != ReelStop.none) return;
    final generation = ++_audioGeneration;
    final audio = state.nextAudio;
    emit(
      state.copyWith(
        reelWork: ReelWork.adding,
        reelIssue: ReelIssue.none,
        tafsirNoRoom: () => null,
      ),
    );
    final rendered = await _renderAyah(state.nextAyah);
    if (isClosed || generation != _audioGeneration) {
      rendered?.$2.dispose();
      return;
    }
    if (rendered == null) {
      emit(
        state.copyWith(
          reelWork: ReelWork.idle,
          reelIssue: ReelIssue.renderFailed,
        ),
      );
      return;
    }
    final (content, crops) = rendered;
    _segmentCrops[content.ayah] = crops;
    emit(
      state.copyWith(
        reelSegments: [
          ...state.reelSegments,
          ReelSegment(content: content, audio: audio),
        ],
        reelWork: ReelWork.idle,
        next: ReelNext.measuring,
      ),
    );
    await Future.wait([
      _compose(),
      _measureNext(),
      if (state.includeTafsir) _loadTafsir(),
    ]);
  }

  void removeAyah() {
    if (!state.canRemoveAyah) return;
    _audioGeneration++;
    final removed = state.reelSegments.last;
    _segmentCrops.remove(removed.ayah)?.dispose();
    emit(
      state.copyWith(
        reelSegments: state.reelSegments.sublist(0, state.reelCount - 1),
        next: ReelNext.ready,
        nextAudio: removed.audio,
        reelIssue: ReelIssue.none,
        tafsirNoRoom: () => null,
      ),
    );
    _compose();
  }

  Future<void> requestShare() async {
    if (!state.canShare) return;
    await (state.format == ShareFormat.image ? _shareCard() : _encode());
  }

  Future<void> _shareCard() async {
    final generation = ++_shareGeneration;
    emit(state.copyWith(export: ShareExport.sharing, sharePath: () => null));
    final saved = await _saveCard(
      state.cardBytes!,
      'ayah_${ayah.surah}_${ayah.ayah}.png',
    );
    final path = saved.toOption().toNullable();
    if (isClosed ||
        generation != _shareGeneration ||
        state.export != ShareExport.sharing) {
      if (path != null) _composeReel.discard(path);
      return;
    }
    if (path == null) {
      _settle(
        state.copyWith(
          export: _storageFull(saved)
              ? ShareExport.storageFull
              : ShareExport.failed,
        ),
      );
      return;
    }
    emit(state.copyWith(sharePath: () => path));
  }

  bool _storageFull(Either<Failure, String> result) =>
      result.fold((failure) => failure is StorageFullFailure, (_) => false);

  void cancelEncode() => _stopEncode(ReelIssue.none);

  void interruptEncode() => _stopEncode(ReelIssue.interrupted);

  void _stopEncode(ReelIssue issue) {
    if (!state.encoding) return;
    _encodeGeneration++;
    _composeReel.cancel();
    _wake.hold(this, on: false);
    _endEncode(issue);
  }

  void _endEncode(ReelIssue issue) => _settle(
    state.copyWith(
      export: ShareExport.idle,
      encodeProgress: 0,
      reelIssue: issue,
    ),
  );

  Future<void> _encode() async {
    final generation = ++_encodeGeneration;
    emit(
      state.copyWith(
        export: ShareExport.encoding,
        encodeProgress: 0,
        reelIssue: ReelIssue.none,
        sharePath: () => null,
      ),
    );
    final shared = state;
    final footer = _footer;
    StreamSubscription<double>? progress;
    bool stale() => isClosed || generation != _encodeGeneration;

    try {
      progress = _composeReel.progress.listen((value) {
        if (!stale()) emit(state.copyWith(encodeProgress: value));
      });
      await _wake.hold(this, on: true);
      final clips = <ReelClip>[];
      for (final segment in shared.reelSegments) {
        if (stale()) return;
        final first = segment.ayah == ayah;
        final frame = await _framePainter.paint(
          first ? _crops! : _segmentCrops[segment.ayah]!,
          colors: shared.paper.colors,
          footer: footer,
          tafsir: !shared.includeTafsir
              ? null
              : first
              ? shared.tafsir
              : segment.tafsir,
        );
        clips.add(ReelClip(frame: frame, audio: segment.audio));
      }
      if (stale()) return;
      final result = await _composeReel(ReelRequest(first: ayah, clips: clips));
      final path = result.toOption().toNullable();
      if (stale()) {
        if (path != null) _composeReel.discard(path);
        return;
      }
      if (path == null) {
        _endEncode(
          _storageFull(result) ? ReelIssue.storageFull : ReelIssue.encodeFailed,
        );
        return;
      }
      emit(state.copyWith(export: ShareExport.sharing, sharePath: () => path));
    } catch (_) {
      if (!stale()) _endEncode(ReelIssue.encodeFailed);
    } finally {
      await progress?.cancel();
      if (generation == _encodeGeneration) await _wake.hold(this, on: false);
    }
  }

  void shareFinished({required bool ok}) {
    if (state.export != ShareExport.sharing) return;
    if (state.sharePath case final path?) _composeReel.discard(path);
    if (isClosed) return;
    _settle(
      state.copyWith(
        export: ok ? ShareExport.done : ShareExport.failed,
        sharePath: () => null,
      ),
    );
  }

  Future<void> _loadTafsir() async {
    _token?.cancel();
    final token = _token = CancelToken();
    emit(state.copyWith(tafsirStatus: ShareTafsirStatus.loading));
    var body = state.tafsir;
    if (body == null) {
      final result = await _tafsirOf(_content!, token);
      if (isClosed || token != _token || token.isCancelled) return;
      final failure = result.fold((failure) => failure, (_) => null);
      if (failure != null) {
        emit(
          state.copyWith(
            includeTafsir: false,
            tafsirStatus: failure is NetworkFailure
                ? ShareTafsirStatus.offline
                : ShareTafsirStatus.failed,
          ),
        );
        return;
      }
      body = result.toOption().toNullable()!.body;
    }
    final missing = [
      for (final segment in state.reelSegments.skip(1))
        if (segment.tafsir == null) segment.content,
    ];
    final bodies = await Future.wait([
      for (final content in missing) _tafsirOf(content, token),
    ]);
    if (isClosed || token != _token || token.isCancelled) return;
    final fetched = {
      for (final (i, content) in missing.indexed)
        content.ayah: bodies[i].toOption().toNullable()?.body,
    };
    emit(
      state.copyWith(
        tafsir: body,
        tafsirStatus: ShareTafsirStatus.ready,
        reelSegments: [
          for (final segment in state.reelSegments)
            if (fetched[segment.ayah] case final body?)
              segment.withTafsir(body)
            else
              segment,
        ],
      ),
    );
    await _compose();
  }

  Future<Either<Failure, Tafsir>> _tafsirOf(
    ShareCardContent content,
    CancelToken token,
  ) => _getTafsir(
    surah: content.ayah.surah,
    ayah: content.ayah.ayah,
    page: content.page,
    cancelToken: token,
  );

  void _checkRoom() {
    if (!state.includeTafsir || state.tafsir == null) return;
    final bodies = {
      ayah: state.tafsir!,
      for (final segment in state.reelSegments.skip(1))
        segment.ayah: ?segment.tafsir,
    };
    final crowded = [
      for (final MapEntry(key: ayah, value: body) in bodies.entries)
        if (!_framePainter.tafsirFits(
          _segmentCrops[ayah] ?? _crops!,
          footer: _footer,
          tafsir: body,
        ))
          ayah,
    ];
    emit(
      state.copyWith(
        includeTafsir: crowded.length < bodies.length,
        tafsirNoRoom: () => crowded.firstOrNull,
      ),
    );
  }

  Future<void> _compose() async {
    final crops = _crops;
    if (crops == null) return;
    if (state.locked) {
      _composeDeferred = true;
      return;
    }
    _composeDeferred = false;
    final generation = ++_renderGeneration;
    final reel = state.format == ShareFormat.reel;
    if (reel) _checkRoom();
    if (state.preview != null) {
      emit(state.copyWith(export: ShareExport.rendering));
    }
    final colors = state.paper.colors;
    final tafsir = state.includeTafsir ? state.tafsir : null;
    try {
      final bytes = await (reel
          ? _framePainter.paint(
              crops,
              colors: colors,
              footer: _footer,
              tafsir: tafsir,
            )
          : _renderer.compose(crops, colors: colors, tafsir: tafsir));
      if (isClosed || generation != _renderGeneration) return;
      emit(
        state.copyWith(
          status: ShareCardStatus.ready,
          cardBytes: reel ? null : bytes,
          frameBytes: reel ? bytes : null,
          renderId: state.renderId + 1,
          export: ShareExport.idle,
        ),
      );
    } catch (_) {
      if (isClosed || generation != _renderGeneration) return;
      if (tafsir != null) {
        emit(state.copyWith(includeTafsir: false, tafsirNoRoom: () => ayah));
        return _compose();
      }
      emit(
        state.copyWith(
          status: ShareCardStatus.failed,
          export: ShareExport.idle,
        ),
      );
    }
  }

  void _settle(AyahShareState next) {
    emit(next);
    if (_composeDeferred) _compose();
  }

  @override
  Future<void> close() {
    _token?.cancel();
    _composeReel.cancel();
    for (final crops in [?_crops, ..._segmentCrops.values]) {
      crops.dispose();
    }
    return super.close();
  }
}
