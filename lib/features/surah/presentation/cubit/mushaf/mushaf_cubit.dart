import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../quran_playback/domain/entities/ayah_identifier.dart';
import '../../../../quran_playback/domain/services/quran_page_service.dart';
import '../../../domain/entities/ayah_bound_entity.dart';
import '../../../domain/usecases/get_mushaf_page.dart';
import '../../utils/mushaf_args.dart';
import '../../utils/follow_playback.dart';
import 'mushaf_state.dart';

class MushafCubit extends Cubit<MushafState> {
  MushafCubit({
    required MushafArgs args,
    required ValueNotifier<AyahIdentifier?> currentAyahNotifier,
    required QuranPageService pageService,
    required GetMushafPage getMushafPage,
  }) : _notifier = currentAyahNotifier,
       _pageService = pageService,
       _getMushafPage = getMushafPage,
       super(MushafState.initial(args)) {
    _notifier.addListener(_onPlayingAyahChanged);
    _onPlayingAyahChanged();
    final page = playingPage;
    if (page != null && page != state.currentPage) stopFollow();
    _loadPageAyahs(args.page);
  }

  final ValueNotifier<AyahIdentifier?> _notifier;
  final QuranPageService _pageService;
  final GetMushafPage _getMushafPage;
  AyahIdentifier? _followTarget;

  @visibleForTesting
  ValueNotifier<AyahIdentifier?> get debugNotifier => _notifier;

  AyahIdentifier? get playingTarget => _followTarget ?? state.playingAyah;

  int? get playingPage {
    final playing = playingTarget;
    if (playing == null) return null;
    return _pageService.getPageForAyah(playing.surah, playing.realAyah);
  }

  void setPage(int page, {required bool byUser}) {
    if (page == state.currentPage) return;
    if (byUser) {
      _turnByUser(page);
      return;
    }
    emit(
      state.copyWith(
        currentPage: page,
        pageAyahs: const [],
        clearJumpFrom: page == state.jumpFrom,
      ),
    );
    _loadPageAyahs(page);
  }

  Future<List<AyahBoundEntity>> boundsFor(int page) async {
    if (page == state.currentPage && state.pageAyahs.isNotEmpty) {
      return state.pageAyahs;
    }
    final result = await _getMushafPage(page);
    return result.fold((_) => const [], (entity) => entity.ayahs);
  }

  void jumpTo(int page, {AyahIdentifier? focus}) {
    final f = focus == null || focus.ayah == 0 ? null : focus;
    if (page != state.currentPage || f == null && state.jumpFrom != null) {
      final origin = state.jumpFrom ?? state.currentPage;
      _turnByUser(page, origin: page == origin ? null : origin);
    }
    if (f != null) emit(state.copyWith(selectedAyah: f, selectedByJump: true));
  }

  void stay() {
    if (state.jumpFrom != null) emit(state.copyWith(clearJumpFrom: true));
  }

  void stepTo(AyahIdentifier ayah, {required int page}) {
    if (page == state.currentPage) {
      select(ayah);
      return;
    }
    emit(
      state.copyWith(
        currentPage: page,
        pageAyahs: const [],
        selectedAyah: ayah,
        clearJumpFrom: true,
        followPlayback: followAfterManualTurn(
          followPlayback: state.followPlayback,
          newPage: page,
          playingPage: playingPage,
        ),
      ),
    );
    _loadPageAyahs(page);
  }

  void _turnByUser(int page, {int? origin}) {
    emit(
      state.copyWith(
        currentPage: page,
        pageAyahs: const [],
        clearSelected: true,
        jumpFrom: origin,
        clearJumpFrom: origin == null,
        followPlayback: followAfterManualTurn(
          followPlayback: state.followPlayback,
          newPage: page,
          playingPage: playingPage,
        ),
      ),
    );
    _loadPageAyahs(page);
  }

  Future<void> _loadPageAyahs(int page) async {
    final result = await _getMushafPage(page);
    if (isClosed || state.currentPage != page) return;
    result.fold((_) {}, (entity) {
      if (entity.ayahs.isEmpty && state.pageAyahs.isEmpty) return;
      emit(state.copyWith(pageAyahs: entity.ayahs));
    });
  }

  void select(AyahIdentifier ayah) =>
      emit(state.copyWith(selectedAyah: ayah, selectedByJump: false));

  void clearSelection() {
    if (state.selectedAyah == null) return;
    emit(state.copyWith(clearSelected: true));
  }

  void resumeFollow() => emit(state.copyWith(followPlayback: true));

  void stopFollow({bool keepSelection = false}) {
    if (!state.followPlayback) return;
    emit(
      state.copyWith(
        followPlayback: false,
        clearSelected:
            !keepSelection && state.selectedAyah == state.playingAyah,
      ),
    );
  }

  void followFrom(AyahIdentifier start) {
    _followTarget = start;
    emit(state.copyWith(followPlayback: true));
  }

  void awaitAyah(AyahIdentifier? ayah) => _followTarget = ayah;

  Future<void> reloadPageAyahs() => _loadPageAyahs(state.currentPage);

  void _onPlayingAyahChanged() {
    final asked = _followTarget != null;
    _followTarget = null;
    final next = _notifier.value;
    final prevPlaying = state.playingAyah;
    if (next == null) {
      if (state.playingAyah != null) emit(state.copyWith(clearPlaying: true));
      return;
    }
    final goesAlong =
        state.followPlayback &&
        state.selectedAyah != null &&
        state.selectedAyah == prevPlaying;
    if (goesAlong) {
      emit(state.copyWith(playingAyah: next, selectedAyah: next));
    } else if (prevPlaying != next) {
      emit(
        state.copyWith(
          playingAyah: next,
          followPlayback: prevPlaying == null && !asked ? true : null,
        ),
      );
    }
  }

  @override
  Future<void> close() {
    _notifier.removeListener(_onPlayingAyahChanged);
    return super.close();
  }
}
