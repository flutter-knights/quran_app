import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/router/now_playing_route.dart';
import 'package:quran_app/config/theme/app_theme.dart';
import 'package:quran_app/config/theme/paper_colors.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/constants/assets_dir.dart';
import 'package:quran_app/core/constants/leaf_tap_action.dart';
import 'package:quran_app/core/constants/mushaf_reading_mode.dart';
import 'package:quran_app/core/di/service_locator.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/utils/screen_wake.dart';
import 'package:quran_app/core/utils/uthmani_text.dart';
import 'package:quran_app/features/ayah_share/presentation/utils/ayah_share_text.dart';
import 'package:quran_app/features/ayah_share/presentation/widgets/ayah_share_sheet.dart';
import 'package:quran_app/features/bookmarks/domain/entities/fasil_slot.dart';
import 'package:quran_app/features/bookmarks/presentation/cubit/fasil_cubit.dart';
import 'package:quran_app/features/bookmarks/presentation/cubit/saved_ayat_cubit.dart';
import 'package:quran_app/features/bookmarks/presentation/pages/widgets/marker_sheet.dart';
import 'package:quran_app/features/bookmarks/presentation/pages/widgets/places_sheet.dart';
import 'package:quran_app/features/bookmarks/presentation/utils/fasil_colors.dart';
import 'package:quran_app/features/bookmarks/presentation/utils/place_actions.dart';
import 'package:quran_app/features/bookmarks/presentation/utils/place_labels.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/domain/entities/range_draft.dart';
import 'package:quran_app/features/quran_playback/domain/services/quran_meta_service.dart';
import 'package:quran_app/features/quran_playback/domain/services/quran_page_service.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_state.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_state.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/player_sheet.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:quran_app/features/surah/domain/entities/last_read.dart';
import 'package:quran_app/features/surah/presentation/cubit/last_read/last_read_cubit.dart';
import 'package:quran_app/features/surah/presentation/cubit/mushaf/mushaf_cubit.dart';
import 'package:quran_app/features/surah/presentation/cubit/mushaf/mushaf_state.dart';
import 'package:quran_app/features/surah/presentation/pages/mushaf/last_read_saver.dart';
import 'package:quran_app/features/surah/presentation/pages/mushaf/page_turn_tracker.dart';
import 'package:quran_app/features/surah/presentation/pages/mushaf/widgets/display_sheet.dart';
import 'package:quran_app/features/surah/presentation/pages/mushaf/widgets/index_sheet.dart';
import 'package:quran_app/features/surah/presentation/pages/mushaf/widgets/mushaf_page_view.dart';
import 'package:quran_app/features/surah/presentation/pages/mushaf/widgets/reader_head.dart';
import 'package:quran_app/features/surah/presentation/pages/mushaf/widgets/reader_slot.dart';
import 'package:quran_app/features/surah/presentation/utils/follow_playback.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_args.dart';
import 'package:quran_app/features/surah/presentation/utils/page_bounds.dart';
import 'package:quran_app/features/surah/presentation/utils/range_picking.dart';
import 'package:quran_app/features/surah/presentation/utils/reader_frame.dart';
import 'package:quran_app/features/surah/presentation/utils/reader_rules.dart';
import 'package:quran_app/features/surah/presentation/utils/slot_role.dart';
import 'package:quran_app/features/surah/presentation/utils/surah_caption.dart';
import 'package:quran_app/features/tafsir/presentation/cubit/tafsir_cubit.dart';
import 'package:quran_app/features/tafsir/presentation/widgets/tafsir_panel.dart';

class MushafPage extends StatefulWidget {
  const MushafPage({
    super.key,
    required this.args,
    this.screenWake = const ScreenWake(),
  });

  final MushafArgs args;
  final ScreenWake screenWake;

  @override
  State<MushafPage> createState() => _MushafPageState();
}

class _MushafPageState extends State<MushafPage> with WidgetsBindingObserver {
  static const _pageGap = 16.0;
  static const _noticeTime = Duration(seconds: 8);
  static const _artMemory = 130 << 20;

  late final MushafCubit _mushaf;
  late final PlaybackCubit _playback;
  late final LastReadCubit _lastRead;
  late final SettingsCubit _settings;
  late final TafsirCubit _tafsir;

  final _ground = GlobalKey();
  late final ValueNotifier<bool> _controls;
  final _tafsirOpen = ValueNotifier(false);
  final _notice = ValueNotifier<SlotNotice?>(null);
  final _picking = RangePicking();
  final _slotHeight = ValueNotifier(readerSlotHeight);
  final _sheetHeight = ValueNotifier(0.0);
  final _turns = PageTurnTracker();
  final _held = <int>{};

  PageController? _pages;
  ScrollController? _list;
  ReaderFrame? _frame;
  MushafReadingMode? _mode;

  late final LastReadSaver _saver;
  late final int _memoryBefore;
  late final List<StreamSubscription<void>> _subs;
  Timer? _noticeTimer;
  SlotNotice? _failed;
  int? _streamed;

  late final _router = GoRouter.of(context).routerDelegate;
  late final _route = GoRouterState.of(context).pageKey;

  BuildContext get _inner => _ground.currentContext ?? context;

  bool get _isShown =>
      _router.currentConfiguration.matches.last.pageKey == _route;

  @override
  void initState() {
    super.initState();
    _mushaf = context.read();
    _playback = context.read();
    _lastRead = context.read();
    _settings = context.read();
    _tafsir = context.read();
    _controls = ValueNotifier(_playback.state.nowPlaying == null);
    if (widget.args.draft case final draft?) _picking.begin(draft);
    _picking.addListener(_hush);
    _onAsked();
    final PlaybackState(
      :currentAyah,
      :requestedAyah,
      :rangeStart,
      :isLoading,
      :error,
    ) = _playback.state;
    final starting =
        (isLoading || error != null) &&
        requestedAyah == rangeStart &&
        currentAyah != requestedAyah;
    final reciting = [
      if (!starting) currentAyah,
      requestedAyah,
    ].nonNulls.map(_pageOf);
    if (reciting.contains(_mushaf.state.currentPage)) {
      _mushaf.resumeFollow();
    } else if (reciting.isNotEmpty) {
      _mushaf.stopFollow(keepSelection: true);
    }
    if (_settings.state.settingsModel.keepScreenOn) {
      widget.screenWake.hold(this, on: true);
    }
    final cache = PaintingBinding.instance.imageCache;
    _memoryBefore = cache.maximumSizeBytes;
    cache.maximumSizeBytes = math.max(_memoryBefore, _artMemory);
    _saver = LastReadSaver(
      readCurrent: _currentPlace,
      readStored: () => _lastRead.state,
      persist: (v) => _lastRead.save(v).catchError((_) {}),
      guarded:
          widget.args.origin == MushafOrigin.jump && _lastRead.state != null,
    )..schedule();
    _subs = [
      nowPlayingResume.stream.listen((_) {
        if (!_isShown) return;
        _mushaf.clearSelection();
        _endPick();
        _goToVoice();
      }),
      _playback.stream.listen((_) => _onAsked()),
      _mushaf.stream.map((s) => s.currentPage).distinct().listen((page) {
        if (mounted) _keepNear(page);
      }),
      _mushaf.stream
          .map((s) => s.followPlayback ? null : s.currentPage)
          .distinct()
          .listen((away) {
            if (away != null && _playback.state.isActive) {
              _controls.value = false;
            }
          }),
    ];
    _router.addListener(_onRoute);
    WidgetsBinding.instance
      ..addObserver(this)
      ..addPostFrameCallback((_) {
        if (mounted) _keepNear(_mushaf.state.currentPage);
      });
  }

  LastRead _currentPlace() {
    final s = _mushaf.state;
    final selected = s.selectedAyah;
    final playing = _playback.state.currentAyah;
    final playingHere = playing != null && _pageOf(playing) == s.currentPage;
    final stored = _lastRead.state;
    return LastRead(
      page: selected == null ? s.currentPage : _pageOf(selected),
      ayah:
          selected ??
          (playingHere ? playing : null) ??
          (stored?.page == s.currentPage ? stored?.ayah : null),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _saver.flush();
    } else if (state == AppLifecycleState.resumed) {
      if (_tafsir.state case TafsirFailed(offline: true)) _tafsir.retry();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router.removeListener(_onRoute);
    _saver
      ..flush()
      ..dispose();
    for (final sub in _subs) {
      sub.cancel();
    }
    _noticeTimer?.cancel();
    _pages?.dispose();
    _list?.dispose();
    _controls.dispose();
    _tafsirOpen.dispose();
    _notice.dispose();
    _picking.dispose();
    _slotHeight.dispose();
    _sheetHeight.dispose();
    PaintingBinding.instance.imageCache.maximumSizeBytes = _memoryBefore;
    widget.screenWake.hold(this, on: false);
    super.dispose();
  }

  int _pageOf(AyahIdentifier ayah) =>
      sl<QuranPageService>().getPageForAyah(ayah.surah, ayah.realAyah);

  List<ImageProvider> _artOf(int page) => [
    AssetImage(AssetsDir.mushafPage(page)),
    AssetImage(AssetsDir.mushafPageAccent(page)),
  ];

  void _keepNear(int page) {
    for (final far in _held.where((p) => (p - page).abs() > 1).toList()) {
      _held.remove(far);
      for (final art in _artOf(far)) {
        art.evict();
      }
    }
    for (final near in [page, page + 1, page - 1]) {
      if (near < 1 || near > 604 || !_held.add(near)) continue;
      if (near == page) continue;
      for (final art in _artOf(near)) {
        precacheImage(art, context, onError: (_, _) {});
      }
    }
  }

  MushafReadingMode _modeOf(BuildContext context, MushafReadingMode chosen) =>
      MediaQuery.orientationOf(context) == Orientation.landscape
      ? MushafReadingMode.scroll
      : chosen;

  double _extentOf(ReaderFrame frame) => frame.page.height + _pageGap;

  double _offsetOf(int page) => (page - 1) * _extentOf(_frame!);

  void _bind(MushafReadingMode mode, ReaderFrame frame) {
    final page = _mode == null ? widget.args.page : _mushaf.state.currentPage;
    final sameList = _frame?.page.height == frame.page.height;
    final changed = _mode != mode;
    _frame = frame;
    _mode = mode;
    if (mode == MushafReadingMode.scroll && (changed || !sameList)) {
      _retire(_list);
      _list = ScrollController(initialScrollOffset: _offsetOf(page))
        ..addListener(_onScroll);
      WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
    } else if (mode == MushafReadingMode.page && changed) {
      _retire(_pages);
      _pages = PageController(initialPage: page - 1);
    }
  }

  void _retire(ChangeNotifier? old) {
    if (old == null) return;
    old.removeListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  void _onScroll() {
    final list = _list!;
    if (!list.hasClients) return;
    final page =
        ((list.offset + list.position.viewportDimension / 2) ~/
                    _extentOf(_frame!) +
                1)
            .clamp(1, 604);
    if (page != _mushaf.state.currentPage) _setPageFromView(page);
  }

  void _setPageFromView(int page) {
    final manual = _turns.isManual(page);
    if (manual) {
      _saver
        ..onManualTurn()
        ..schedule();
    }
    _mushaf.setPage(page, byUser: manual);
  }

  Future<void> _moveTo(int page, {required bool animate}) async {
    final duration = _inner.motion.page;
    final moves = animate && duration > Duration.zero;
    if (_mode == MushafReadingMode.page) {
      final pages = _pages;
      if (pages == null || !pages.hasClients) return;
      if (!moves) return pages.jumpToPage(page - 1);
      await pages.animateToPage(
        page - 1,
        duration: duration,
        curve: AppMotion.standard,
      );
    } else {
      final list = _list;
      if (list == null || !list.hasClients) return;
      final to = _offsetOf(page);
      if (!moves) return list.jumpTo(to);
      await list.animateTo(to, duration: duration, curve: AppMotion.standard);
    }
  }

  void _guided(int page, {bool animate = false}) {
    final turn = _turns.begin(page);
    _moveTo(page, animate: animate).whenComplete(() => _land(turn));
  }

  void _land(int turn) => WidgetsBinding.instance.addPostFrameCallback((_) {
    _turns.end(turn);
    _reveal();
  });

  void _turnTo(int page) {
    if (page >= 1 && page <= 604) _moveTo(page, animate: true);
  }

  void _jump(int page, {AyahIdentifier? focus}) {
    _saver.onJump();
    final turn = _turns.begin(page);
    _mushaf.jumpTo(page, focus: focus);
    _moveTo(page, animate: false);
    _land(turn);
  }

  void _follow({bool returning = false, bool asked = false}) {
    final state = _mushaf.state;
    final selected = state.selectedAyah;
    final waits =
        !_isShown ||
        _picking.value != null ||
        selected != null && !_isAtVoice(selected);
    if (waits) return;
    final reciting = _mushaf.playingPage;
    if (reciting == state.currentPage) return _mushaf.resumeFollow();
    final heard = state.playingAyah;
    final target = nextFollowAction(
      followPlayback: state.followPlayback,
      currentPage: state.currentPage,
      playingPage: _playback.state.error == null || asked
          ? reciting
          : heard == null
          ? null
          : _pageOf(heard),
    );
    if (target == null) return;
    _guided(target, animate: !returning && !asked);
    if (!returning) _saver.schedule();
  }

  void _goToVoice() {
    _mushaf.resumeFollow();
    if (_playback.state.error != null) _follow(asked: true);
  }

  bool _isAtVoice(AyahIdentifier ayah) =>
      ayah == _mushaf.state.playingAyah && _pageOf(ayah) == _mushaf.playingPage;

  void _onRoute() {
    if (_isShown) _follow(returning: true);
  }

  void _onAsked() => _mushaf.awaitAyah(_playback.state.requestedAyah);

  void _onNewRecitation() {
    if (!_isShown) _mushaf.stopFollow();
  }

  void _onSelection(MushafState state) {
    final selected = state.selectedAyah;
    if (selected == null) {
      _tafsirOpen.value = false;
      _tafsir.cancel();
      return;
    }
    if (_isShown) _saver.schedule();
    if (selected.ayah == 0) {
      _tafsirOpen.value = false;
      _tafsir.cancel();
    }
    if (_tafsirOpen.value) _tafsir.load(selected);
    if (_isAtVoice(selected)) _mushaf.resumeFollow();
  }

  void _onPlayback(PlaybackState state) =>
      _controls.value = state.nowPlaying == null;

  void _onFailure(PlaybackState state) {
    if (state.error == null) {
      if (_failed != null && _notice.value == _failed) _hush();
      return;
    }
    _controls.value = false;
    final stays =
        _notice.value != null && MediaQuery.accessibleNavigationOf(context);
    final isSaid =
        _picking.value == null && _mushaf.state.selectedAyah == null && !stays;
    if (isSaid || !_isShown) return;
    final s = PendingS.of(context);
    _say(
      _failed = SlotNotice(
        s.reader_audioFailed(
          state.displayedAyah?.realAyah.toLocalized(context) ?? '',
        ),
        actionLabel: s.common_retry,
        onAction: () {
          _hush();
          _playback.retry();
        },
      ),
    );
  }

  void _onStreamed(PlaybackState state) {
    if (state.error == null) _streamed = state.skipOrigin?.surah ?? _streamed;
  }

  Future<void> _reveal() async {
    final frame = _frame;
    if (_mode != MushafReadingMode.scroll || frame == null) return;
    AyahIdentifier? target() {
      final state = _mushaf.state;
      return state.selectedAyah ??
          (state.followPlayback && _picking.value == null
              ? state.playingAyah
              : null);
    }

    final ayah = target();
    if (ayah == null || ayah.ayah == 0) return;
    final page = _pageOf(ayah);
    if (_mushaf.state.selectedAyah == null &&
        page != _mushaf.state.currentPage) {
      return;
    }
    final span = gridSpanOf(await _mushaf.boundsFor(page), ayah);
    final list = _list;
    if (!mounted ||
        span == null ||
        list == null ||
        !list.hasClients ||
        frame != _frame ||
        target() != ayah) {
      return;
    }
    final at = list.position.pixels;
    final visible = list.position.viewportDimension - _cover(_inner, frame);
    final top = _offsetOf(page) + frame.lineTop(span.first);
    final bottom = _offsetOf(page) + frame.lineTop(span.last + 1);
    final to = math.min(top, math.max(at, bottom - visible));
    if ((to - at).abs() < 1) return;
    final turn = _turns.begin(_mushaf.state.currentPage);
    final duration = _inner.motion.open;
    if (duration == Duration.zero) {
      list.jumpTo(to);
    } else {
      await list.animateTo(to, duration: duration, curve: AppMotion.standard);
    }
    _turns.end(turn);
  }

  bool _isLow(BuildContext context) =>
      MediaQuery.orientationOf(context) == Orientation.landscape;

  double _dock(BuildContext context) => _isLow(context)
      ? 0
      : readerSlotHeight + MediaQuery.paddingOf(context).bottom;

  double _sheetCover(BuildContext context) =>
      _sheetHeight.value - _dock(context);

  int _extraLines(ReaderFrame frame) =>
      frame.linesUnder(_slotHeight.value - readerSlotHeight);

  double _slotCover(BuildContext context) => _isLow(context)
      ? _slotHeight.value + MediaQuery.paddingOf(context).bottom
      : _slotHeight.value - readerSlotHeight;

  double _panelHeight(BuildContext context, ReaderFrame frame) {
    final slot = _slotCover(context);
    if (_mode == MushafReadingMode.page) {
      return frame.coverOf(tafsirLines + _extraLines(frame)) - slot;
    }
    final room = frame.area.height - slot;
    final lines =
        ((room - math.min(tafsirLines * frame.pitch, room * .7)) / frame.pitch)
            .floor();
    return room - math.max(1, lines) * frame.pitch;
  }

  double _cover(BuildContext context, ReaderFrame frame) => math.max(
    _slotCover(context) +
        (_tafsirOpen.value ? _panelHeight(context, frame) : 0),
    _sheetCover(context),
  );

  int _coveredLines(BuildContext context, ReaderFrame frame) => math.max(
    _extraLines(frame) + (_tafsirOpen.value ? tafsirLines : 0),
    frame.linesUnder(_sheetCover(context)),
  );

  void _onSlotHeight(double height) {
    if (!mounted || _slotHeight.value == height) return;
    _slotHeight.value = height;
    _reveal();
  }

  void _say(SlotNotice notice) {
    if (!mounted) return;
    _noticeTimer?.cancel();
    _notice.value = notice;
    if (!MediaQuery.accessibleNavigationOf(context)) {
      _noticeTimer = Timer(_noticeTime, _hush);
    }
  }

  void _hush() {
    _noticeTimer?.cancel();
    if (mounted) _notice.value = null;
  }

  void _sayUndo(String message, VoidCallback onUndo) {
    if (!mounted) return;
    _say(
      SlotNotice(
        message,
        actionLabel: PendingS.of(context).common_undo,
        onAction: () {
          _hush();
          onUndo();
        },
      ),
    );
  }

  void _sayFailed(VoidCallback onRetry, {bool undoing = false}) {
    if (!mounted) return;
    final s = PendingS.of(context);
    _say(
      SlotNotice(
        undoing ? s.places_notUndone : s.reader_writeFailed,
        actionLabel: s.common_retry,
        onAction: () {
          _hush();
          onRetry();
        },
      ),
    );
  }

  void _back() {
    if (_picking.value != null) {
      _endPick();
    } else if (_tafsirOpen.value) {
      _tafsirOpen.value = false;
      _tafsir.cancel();
    } else {
      _mushaf.clearSelection();
    }
  }

  void _leave() {
    if (_picking.value != null ||
        _tafsirOpen.value ||
        _mushaf.state.selectedAyah != null) {
      _back();
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRouter.homePath);
    }
  }

  void _onTap() {
    if (_picking.value != null) return _hush();
    final state = _mushaf.state;
    if (state.selectedAyah != null) {
      _mushaf.clearSelection();
    } else if (_notice.value != null) {
      _hush();
    } else {
      _mushaf.stay();
      if (state.jumpFrom == null || _playback.state.isActive) {
        _controls.value = !_controls.value;
      }
    }
  }

  bool _onDrag(ScrollStartNotification notification) {
    if (notification.dragDetails != null) _controls.value = false;
    return false;
  }

  void _endHint() {
    if (_settings.state.settingsModel.hintSeen) return;
    _controls.value = !_playback.state.isActive;
    _settings.markHintSeen();
  }

  void _onHold(AyahIdentifier ayah) {
    _endHint();
    _hush();
    if (ayah.ayah > 0 &&
        _settings.state.settingsModel.tapAction == LeafTapAction.meaning) {
      _openTafsir(ayah);
    }
  }

  void _openTafsir(AyahIdentifier ayah) {
    _tafsirOpen.value = true;
    _tafsir.load(ayah);
    _reveal();
  }

  void _onTafsir() {
    final selected = _mushaf.state.selectedAyah;
    if (_tafsirOpen.value || selected == null) return _back();
    _openTafsir(selected);
  }

  void _step(AyahIdentifier to) {
    final page = _pageOf(to);
    if (page == _mushaf.state.currentPage) {
      return _mushaf.stepTo(to, page: page);
    }
    _saver.onManualTurn();
    final turn = _turns.begin(page);
    _mushaf.stepTo(to, page: page);
    _moveTo(page, animate: false);
    _land(turn);
  }

  void _play(AyahIdentifier start, AyahIdentifier end) {
    _mushaf
      ..followFrom(start)
      ..clearSelection();
    _controls.value = false;
    _hush();
    _playback.playRange(start: start, end: end);
  }

  ({AyahIdentifier start, AyahIdentifier end})? get _range {
    final state = _mushaf.state;
    return listenRange(
      selected:
          state.selectedAyah ??
          sl<QuranPageService>().getFirstAyahOfPage(state.currentPage),
      ayahs: state.pageAyahs,
    );
  }

  void _listen() {
    final range = _range;
    if (range != null) _play(range.start, range.end);
  }

  void _listenFrom(AyahIdentifier ayah) {
    final range = listenRange(selected: ayah, ayahs: const [])!;
    _play(range.start, range.end);
  }

  void _listenSurah(int surah) => _play(
    AyahIdentifier(surah: surah, ayah: 1),
    AyahIdentifier(surah: surah, ayah: quran.getVerseCount(surah)),
  );

  void _listenPage() {
    final range = pagePlaybackRange(_mushaf.state.pageAyahs);
    if (range != null) _play(range.start, range.end);
  }

  void _followNew() {
    final next = _playback.state.requestedAyah;
    next == null ? _mushaf.resumeFollow() : _mushaf.followFrom(next);
  }

  void _openPlayer({RangeDraft? draft}) {
    final range = _playback.state.nowPlaying == null ? _range : null;
    showPlayerSheet(
      _inner,
      onNewPlay: _followNew,
      from: draft?.start ?? range?.start,
      to: draft?.end ?? range?.end,
      onChooseOnPage: _beginPick,
    );
  }

  void _beginPick(RangeDraft draft) {
    _hush();
    _picking.begin(draft);
    _mushaf.clearSelection();
  }

  void _endPick() {
    _picking.end();
    _follow();
  }

  void _applyPick() {
    final draft = _picking.value!.draft;
    final waiting = _playback.state.nowPlaying == null;
    if (_playback.applyRange(draft)) _followNew();
    _endPick();
    if (waiting) _openPlayer(draft: draft);
  }

  void _skip(int delta) {
    delta > 0 ? _playback.skipNext() : _playback.skipPrevious();
    _followNew();
  }

  void _download(int surah) {
    context.read<SurahDownloadCubit>().download(_playback.state.reciter, surah);
    _settings.markDownloadHintSeen();
  }

  Future<void> _openIndex() async {
    final state = _mushaf.state;
    final target = await IndexSheet.show(
      _inner,
      page: state.currentPage,
      surah: state.runningSurah,
    );
    if (!mounted) return;
    switch (target) {
      case IndexPage(:final page):
        _jump(page);
      case IndexSearch(:final query):
        context.push(AppRouter.searchPath, extra: query);
      case null:
        break;
    }
  }

  Future<void> _openPlaces() async {
    final open = await PlacesSheet.show(_inner);
    if (mounted && open != null) _jump(open.page, focus: open.ayah);
  }

  Future<void> _openMarkers(MarkerTarget target) async {
    var open = target is MarkerAyahTarget;
    final choice = await MarkerSheet.show(
      _inner,
      target: target,
      onHeight: (height) {
        if (!mounted || !open) return;
        _sheetHeight.value = height;
        _reveal();
      },
    );
    open = false;
    if (!mounted) return;
    _sheetHeight.value = 0;
    switch (choice) {
      case MarkerGo(:final place):
        _jump(place.page, focus: place.ayah);
      case MarkerPut(:final slot, :final ayah):
        await putMarker(context, slot, ayah, _voice);
      case MarkerClear(:final slot):
        await clearMarker(context, slot, _voice);
      case null:
        break;
    }
  }

  void _markAyah() {
    final selected = _mushaf.state.selectedAyah;
    if (selected != null && selected.ayah > 0) {
      _openMarkers(MarkerAyahTarget(selected, _pageOf(selected)));
    }
  }

  void _markPage() {
    final page = _mushaf.state.currentPage;
    final first = sl<QuranPageService>().getFirstAyahOfPage(page);
    if (first != null) _openMarkers(MarkerPageTarget(page, first));
  }

  void _tapFlag() {
    final selected = _mushaf.state.selectedAyah;
    _openMarkers(
      selected == null || selected.ayah == 0
          ? const MarkerBrowse()
          : MarkerAyahTarget(selected, _pageOf(selected)),
    );
  }

  PlaceVoice get _voice => (done: _sayUndo, failed: _sayFailed);

  void _toggleSaved() {
    final ayah = _mushaf.state.selectedAyah;
    if (ayah != null && ayah.ayah > 0) toggleSaved(context, ayah, _voice);
  }

  void _share() {
    final ayah = _mushaf.state.selectedAyah;
    if (ayah != null) AyahShareSheet.show(_inner, ayah: ayah);
  }

  Future<void> _copy() async {
    final ayah = _mushaf.state.selectedAyah;
    if (ayah == null) return;
    final text = await uthmaniText(ayah.surah, ayah.realAyah);
    if (!mounted) return;
    await Clipboard.setData(
      ClipboardData(text: ayahShareText(context, ayah, text)),
    );
  }

  late final _actions = SlotActions(
    onListen: _listen,
    onListenSurah: _listenSurah,
    onListenPage: _listenPage,
    onIndex: _openIndex,
    onPlaces: _openPlaces,
    onDisplay: () => DisplaySheet.show(_inner, page: _mushaf.state.currentPage),
    onTafsir: _onTafsir,
    onMarker: _markAyah,
    onSave: _toggleSaved,
    onShare: _share,
    onCopy: _copy,
    onPlayer: _openPlayer,
    onSkip: _skip,
    onFollow: _goToVoice,
    onReturn: _jump,
    onStay: _mushaf.stay,
    onHintSeen: _endHint,
    onDownload: _download,
    onDownloadHintSeen: _settings.markDownloadHintSeen,
    onPickApply: _applyPick,
    onPickCancel: _endPick,
    onHush: _hush,
  );

  @override
  Widget build(BuildContext context) {
    final (chosen, paper) = context.select(
      (SettingsCubit c) => (
        c.state.settingsModel.readingMode,
        c.state.settingsModel.mushafPaper.resolve(context.furqan.look),
      ),
    );
    final mode = _modeOf(context, chosen);
    return AnnotatedRegion(
      value: systemBars(paper.colors.controls),
      child: Theme(
        data: furqanTheme(paper.colors.controls),
        child: _Listeners(
          onFollow: _follow,
          onSelection: _onSelection,
          onPlayback: _onPlayback,
          onStreamed: _onStreamed,
          onFailure: _onFailure,
          onNewRecitation: _onNewRecitation,
          onReveal: _reveal,
          onKeepAwake: (on) => widget.screenWake.hold(this, on: on),
          child: _BackScope(
            picking: _picking,
            onBack: _back,
            child: _Dimmed(
              child: Scaffold(
                backgroundColor: paper.colors.background,
                resizeToAvoidBottomInset: false,
                body: SafeArea(
                  key: _ground,
                  bottom: false,
                  child:
                      MediaQuery.sizeOf(context).shortestSide >= AppSpace.wide
                      ? Row(
                          children: [
                            SizedBox(
                              width: 320,
                              child: ColoredBox(
                                color: paper.colors.controls.page,
                                child: SafeArea(
                                  top: false,
                                  child: _IndexPane(
                                    onPage: _jump,
                                    onSearch: (query) => context.push(
                                      AppRouter.searchPath,
                                      extra: query,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(child: _reader(mode, paper.colors)),
                          ],
                        )
                      : _reader(mode, paper.colors),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _reader(MushafReadingMode mode, PaperColors paper) => LayoutBuilder(
    builder: (context, box) {
      final head = ReaderHead.heightOf(context);
      final area = Size(
        box.maxWidth,
        math.max(0, box.maxHeight - head - _dock(context)),
      );
      final frame = mode == MushafReadingMode.page
          ? ReaderFrame.page(area)
          : ReaderFrame.scroll(area);
      _bind(mode, frame);
      return Stack(
        children: [
          Positioned(
            top: head,
            left: 0,
            right: 0,
            height: area.height,
            child: _reading(context, mode, frame, paper),
          ),
          Positioned.fill(
            child: ListenableBuilder(
              listenable: Listenable.merge([
                _controls,
                _tafsirOpen,
                _notice,
                _picking,
                _slotHeight,
              ]),
              builder: (context, _) => _chrome(context, frame, paper, head),
            ),
          ),
        ],
      );
    },
  );

  Widget _reading(
    BuildContext context,
    MushafReadingMode mode,
    ReaderFrame frame,
    PaperColors paper,
  ) {
    Widget page(int number) => MushafPageView(
      key: ValueKey(number),
      pageNumber: number,
      frame: frame,
      paper: paper,
      picking: _picking,
      onHold: _onHold,
      onListenFrom: _listenFrom,
      onOpenMarkers: _tapFlag,
      onOpenPage: _turnTo,
    );
    final s = PendingS.of(context);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      customSemanticsActions: {
        CustomSemanticsAction(label: s.foot_nextPage): () =>
            _turnTo(_mushaf.state.currentPage + 1),
        CustomSemanticsAction(label: s.foot_previousPage): () =>
            _turnTo(_mushaf.state.currentPage - 1),
      },
      child: NotificationListener<ScrollStartNotification>(
        onNotification: _onDrag,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          excludeFromSemantics: true,
          onTap: _onTap,
          child: mode == MushafReadingMode.page
              ? _Slide(
                  frame: frame,
                  covers: Listenable.merge([
                    _tafsirOpen,
                    _slotHeight,
                    _sheetHeight,
                  ]),
                  picking: _picking,
                  coveredLines: () => _coveredLines(context, frame),
                  child: Directionality(
                    textDirection: TextDirection.rtl,
                    child: PageView.builder(
                      key: const ValueKey('reader-pages'),
                      controller: _pages,
                      itemCount: 604,
                      onPageChanged: (i) => _setPageFromView(i + 1),
                      itemBuilder: (_, i) => Padding(
                        padding: EdgeInsets.only(top: frame.top),
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: page(i + 1),
                        ),
                      ),
                    ),
                  ),
                )
              : ClipRect(
                  child: ListenableBuilder(
                    listenable: Listenable.merge([
                      _tafsirOpen,
                      _slotHeight,
                      _sheetHeight,
                    ]),
                    builder: (context, _) => ListView.builder(
                      key: ValueKey(('reader-list', frame.page.height)),
                      controller: _list,
                      padding: EdgeInsets.only(bottom: _cover(context, frame)),
                      itemCount: 604,
                      itemExtent: _extentOf(frame),
                      itemBuilder: (_, i) => Align(
                        alignment: Alignment.topCenter,
                        child: page(i + 1),
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _chrome(
    BuildContext context,
    ReaderFrame frame,
    PaperColors paper,
    double headHeight,
  ) {
    final s = PendingS.of(context);
    final c = context.furqan;
    final low = _isLow(context);
    final spoken = MediaQuery.accessibleNavigationOf(context);
    final state = context.watch<MushafCubit>().state;
    final playing = context.select((PlaybackCubit p) => p.state.displayedAyah);
    final (hintSeen, downloadHintSeen) = context.select(
      (SettingsCubit c) => (
        c.state.settingsModel.hintSeen,
        c.state.settingsModel.downloadHintSeen,
      ),
    );
    final reciter = context.select((PlaybackCubit p) => p.state.reciter);
    final kept = context.select(
      (SurahDownloadCubit d) => switch (_streamed) {
        final surah? =>
          d.state.of(reciter, surah) is SurahDownloaded ||
              d.state.of(reciter, surah) is SurahDownloading,
        null => false,
      },
    );
    final fawasil = context.watch<FasilCubit>().state;
    final selected = state.selectedAyah;
    final saved = context.select(
      (SavedAyatCubit c) => selected != null && c.state.contains(selected),
    );
    final page = state.currentPage;
    final meta = sl<QuranMetaService>().getPageMeta(page);
    final playingPage = playing == null ? null : _pageOf(playing);
    final role = slotRole(
      picking: _picking.value != null,
      notice: _notice.value != null,
      selected: selected,
      playing: playing,
      playingPage: playingPage,
      following: state.followPlayback,
      jumpFrom: state.jumpFrom,
      selectedByJump: state.selectedByJump,
      streamedSurah: downloadHintSeen || kept ? null : _streamed,
      hintSeen: hintSeen,
      controls: _controls.value || (spoken && playing == null),
    );
    final surah = surahDisplayName(
      context,
      state.runningSurah ?? state.openedSurah ?? meta.surah,
    );
    final number = page.toLocalized(context);
    final hizb = meta.hizb.toLocalized(context);
    final place = s.reader_pageHizb(number, hizb);
    final ayahPage = selected == null ? page : _pageOf(selected);
    final ayahAt = s.reader_pageHizb(
      ayahPage.toLocalized(context),
      sl<QuranMetaService>().getPageMeta(ayahPage).hizb.toLocalized(context),
    );
    final panelOpen = _tafsirOpen.value && selected != null;
    final marked = [
      for (final slot in FasilSlot.values)
        if (fawasil.slots[slot]?.page == page) slot,
    ];
    final (title, subtitle) = switch (selected) {
      null when low => (
        s.reader_placeWide(surah, number, meta.juz.toLocalized(context), hizb),
        null,
      ),
      null => (
        s.reader_place(surah, meta.juz.toLocalized(context)),
        role.raised ? place : null,
      ),
      AyahIdentifier(surah: final at, ayah: 0) => (
        s.mushaf_surahTitle(surahDisplayName(context, at)),
        surahCaption(context, at),
      ),
      final ayah => (
        ayahTitle(context, ayah),
        quran.isSajdahVerse(ayah.surah, ayah.ayah)
            ? joined(context, [ayahAt, s.leaf_sajda])
            : ayahAt,
      ),
    };
    final raised = role.raised || !low;
    return Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: headHeight,
          child: ColoredBox(
            color: paper.background,
            child: ReaderHead(
              title: title,
              subtitle: subtitle,
              note: paper.note,
              onBack: _leave,
              onIndex: _openIndex,
              onSearch: () => context.push(AppRouter.searchPath),
              onClose: selected == null || panelOpen
                  ? null
                  : _mushaf.clearSelection,
              marker: panelOpen
                  ? null
                  : (
                      label: marked.isEmpty
                          ? s.reader_pageMarker
                          : s.reader_pageMarkerOn(
                              joined(
                                context,
                                marked.map(
                                  (m) => markerName(context, fawasil, m),
                                ),
                              ),
                            ),
                      filled: marked.isNotEmpty,
                      onTap: _markPage,
                    ),
              turns: spoken
                  ? (
                      previous: page > 1 ? () => _turnTo(page - 1) : null,
                      next: page < 604 ? () => _turnTo(page + 1) : null,
                    )
                  : null,
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(end: panelOpen ? 1 : 0),
                duration: panelOpen
                    ? context.motion.open
                    : context.motion.close,
                curve: AppMotion.enter,
                builder: (context, t, child) => t == 0
                    ? const SizedBox.shrink()
                    : ClipRect(
                        child: Align(
                          alignment: Alignment.topCenter,
                          heightFactor: t,
                          child: child,
                        ),
                      ),
                child: SizedBox(
                  height: _panelHeight(context, frame),
                  child: panelOpen
                      ? _panel(selected, compact: low)
                      : ColoredBox(color: c.raised),
                ),
              ),
              if (raised)
                ReaderSlot(
                  role: role,
                  rest: (
                    page: page,
                    hizb: meta.hizb,
                    marker: marked.isEmpty
                        ? null
                        : s.reader_marker(
                            markerName(context, fawasil, marked.first),
                          ),
                    markerColor: marked.isEmpty ? null : marked.first.color(c),
                  ),
                  note: paper.note,
                  actions: _actions,
                  frame: _mode == MushafReadingMode.page ? frame : null,
                  notice: _notice.value,
                  pick: _picking.value,
                  saved: saved,
                  tafsirOpen: panelOpen,
                  onHeight: _onSlotHeight,
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _panel(AyahIdentifier ayah, {required bool compact}) {
    TafsirStep? step(int delta) {
      final to = adjacentAyah(ayah, delta);
      return to == null ? null : (ayah: to, onTap: () => _step(to));
    }

    return TafsirPanel(
      ayah: ayah,
      previous: step(-1),
      next: step(1),
      compact: compact,
      onClose: _back,
    );
  }
}

class _IndexPane extends StatelessWidget {
  const _IndexPane({required this.onPage, required this.onSearch});

  final ValueChanged<int> onPage;
  final ValueChanged<String> onSearch;

  @override
  Widget build(BuildContext context) {
    final (page, surah) = context.select(
      (MushafCubit c) => (c.state.currentPage, c.state.runningSurah),
    );
    return IndexBody(
      page: page,
      surah: surah,
      onChosen: (target) => switch (target) {
        IndexPage(:final page) => onPage(page),
        IndexSearch(:final query) => onSearch(query),
      },
    );
  }
}

class _Listeners extends StatelessWidget {
  const _Listeners({
    required this.onFollow,
    required this.onSelection,
    required this.onPlayback,
    required this.onStreamed,
    required this.onFailure,
    required this.onNewRecitation,
    required this.onReveal,
    required this.onKeepAwake,
    required this.child,
  });

  final VoidCallback onFollow;
  final ValueChanged<MushafState> onSelection;
  final ValueChanged<PlaybackState> onPlayback;
  final ValueChanged<PlaybackState> onStreamed;
  final ValueChanged<PlaybackState> onFailure;
  final VoidCallback onNewRecitation;
  final VoidCallback onReveal;
  final ValueChanged<bool> onKeepAwake;
  final Widget child;

  @override
  Widget build(BuildContext context) => MultiBlocListener(
    listeners: [
      BlocListener<MushafCubit, MushafState>(
        listenWhen: (a, b) =>
            a.playingAyah != b.playingAyah ||
            a.selectedAyah != b.selectedAyah ||
            (!a.followPlayback && b.followPlayback),
        listener: (_, _) => onFollow(),
      ),
      BlocListener<MushafCubit, MushafState>(
        listenWhen: (a, b) => a.selectedAyah != b.selectedAyah,
        listener: (_, state) => onSelection(state),
      ),
      BlocListener<MushafCubit, MushafState>(
        listenWhen: (a, b) =>
            (b.selectedAyah ?? b.playingAyah) !=
            (a.selectedAyah ?? a.playingAyah),
        listener: (_, _) => onReveal(),
      ),
      BlocListener<PlaybackCubit, PlaybackState>(
        listenWhen: (a, b) => (a.nowPlaying == null) != (b.nowPlaying == null),
        listener: (_, state) => onPlayback(state),
      ),
      BlocListener<PlaybackCubit, PlaybackState>(
        listenWhen: (a, b) =>
            b.playedFromNetwork &&
            (!a.playedFromNetwork ||
                (a.nowPlaying == null) != (b.nowPlaying == null)),
        listener: (_, state) => onStreamed(state),
      ),
      BlocListener<PlaybackCubit, PlaybackState>(
        listenWhen: (a, b) => (a.error == null) != (b.error == null),
        listener: (_, state) => onFailure(state),
      ),
      BlocListener<PlaybackCubit, PlaybackState>(
        listenWhen: startsRecitation,
        listener: (_, _) => onNewRecitation(),
      ),
      BlocListener<SettingsCubit, SettingsState>(
        listenWhen: (a, b) =>
            a.settingsModel.keepScreenOn != b.settingsModel.keepScreenOn,
        listener: (_, state) => onKeepAwake(state.settingsModel.keepScreenOn),
      ),
    ],
    child: child,
  );
}

class _BackScope extends StatelessWidget {
  const _BackScope({
    required this.picking,
    required this.onBack,
    required this.child,
  });

  final RangePicking picking;
  final VoidCallback onBack;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final selected = context.select(
      (MushafCubit c) => c.state.selectedAyah != null,
    );
    return ListenableBuilder(
      listenable: picking,
      builder: (context, child) => PopScope(
        canPop: !selected && picking.value == null,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) onBack();
        },
        child: child!,
      ),
      child: child,
    );
  }
}

class _Slide extends StatelessWidget {
  const _Slide({
    required this.frame,
    required this.covers,
    required this.picking,
    required this.coveredLines,
    required this.child,
  });

  final ReaderFrame frame;
  final Listenable covers;
  final RangePicking picking;
  final int Function() coveredLines;
  final Widget child;

  int _lines(MushafState state) {
    if (picking.value != null) return 0;
    final ayah =
        state.selectedAyah ?? (state.followPlayback ? state.playingAyah : null);
    final covered = coveredLines();
    if (ayah == null || covered == 0) return 0;
    final span = gridSpanOf(state.pageAyahs, ayah);
    if (span != null) {
      return slideLines(first: span.first, last: span.last, covered: covered);
    }
    if (ayah.ayah != 0) return 0;
    for (final title in surahTitles(state.currentPage, state.pageAyahs)) {
      if (title.surah != ayah.surah) continue;
      return slideLines(first: title.line, last: title.line, covered: covered);
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([covers, picking]),
    builder: (context, child) => BlocSelector<MushafCubit, MushafState, int>(
      selector: (state) => _lines(state),
      builder: (context, lines) => TweenAnimationBuilder<double>(
        tween: Tween(end: lines.toDouble()),
        duration: context.motion.open,
        curve: AppMotion.enter,
        builder: (context, t, child) => ClipRect(
          clipper: _LineClipper(
            t <= 0
                ? 0
                : frame.top + math.min(1, t) * (frame.lineTop(1) - frame.pitch),
          ),
          child: Transform.translate(
            offset: Offset(0, -t * frame.pitch),
            child: child,
          ),
        ),
        child: child,
      ),
    ),
    child: child,
  );
}

class _LineClipper extends CustomClipper<Rect> {
  const _LineClipper(this.top);

  final double top;

  @override
  Rect getClip(Size size) => Rect.fromLTRB(0, top, size.width, size.height);

  @override
  bool shouldReclip(_LineClipper old) => old.top != top;
}

class _Dimmed extends StatelessWidget {
  const _Dimmed({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      child,
      Positioned.fill(
        child: IgnorePointer(
          child: BlocSelector<SettingsCubit, SettingsState, double>(
            selector: (s) => s.settingsModel.pageBrightness,
            builder: (context, brightness) => brightness >= 1
                ? const SizedBox.shrink()
                : ColoredBox(
                    key: const ValueKey('reader-brightness-scrim'),
                    color: Colors.black.withValues(alpha: 1 - brightness),
                  ),
          ),
        ),
      ),
    ],
  );
}
