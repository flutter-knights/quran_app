import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/router/app_router.dart';
import '../../../../config/theme/theme_context.dart';
import '../../../../core/helper functions/locale_helpers.dart';
import '../../../../core/localization/pending_s.dart';
import '../../../../core/utils/screen_wake.dart';
import '../../../../core/widgets/controls/app_icon_button.dart';
import '../../../../core/widgets/icons/app_icon.dart';
import '../../../../core/widgets/layout/app_page.dart';
import '../../../../generated/l10n.dart';
import '../../../home/presentation/cubit/prayer_day_cubit.dart';
import '../../../quran_playback/presentation/cubit/playback/playback_cubit.dart';
import '../../domain/entities/adhkar_category.dart';
import '../../domain/entities/dhikr.dart';
import '../../domain/entities/set_progress.dart';
import '../../domain/usecases/due_sets.dart';
import '../cubit/adhkar_catalog_cubit.dart';
import '../cubit/adhkar_prefs_cubit.dart';
import '../cubit/adhkar_progress_cubit.dart';
import '../utils/adhkar_args.dart';
import '../utils/adhkar_labels.dart';
import '../utils/adhkar_moment_context.dart';
import '../utils/session_wake.dart';
import '../utils/settle_gate.dart';
import 'widgets/adhkar_catalog_view.dart';
import 'widgets/count_zone.dart';
import 'widgets/dhikr_view.dart';
import 'widgets/reading_options_sheet.dart';
import 'widgets/session_end.dart';
import 'widgets/session_tools.dart';
import 'widgets/set_bars.dart';
import 'widgets/set_list_sheet.dart';
import 'widgets/source_sheet.dart';
import 'package:quran_app/features/settings/presentation/utils/haptics.dart';

class AdhkarSessionPage extends StatelessWidget {
  const AdhkarSessionPage({
    super.key,
    required this.args,
    this.screenWake = const ScreenWake(),
  });

  final AdhkarSessionArgs args;
  final ScreenWake screenWake;

  @override
  Widget build(BuildContext context) => AdhkarCatalogView(
    builder: (_, catalog) => Scaffold(
      body: _Session(
        catalog: catalog,
        category: catalog.category(args.id),
        args: args,
        screenWake: screenWake,
      ),
    ),
  );
}

class _Session extends StatefulWidget {
  const _Session({
    required this.catalog,
    required this.category,
    required this.args,
    required this.screenWake,
  });

  final AdhkarCatalogLoaded catalog;
  final AdhkarCategory category;
  final AdhkarSessionArgs args;
  final ScreenWake screenWake;

  @override
  State<_Session> createState() => _SessionState();
}

class _SessionState extends State<_Session> {
  final _gate = SettleGate();
  final _endKey = GlobalKey();
  late final _textKeys = {for (final dhikr in _items) dhikr: GlobalKey()};
  late final _progress = context.read<AdhkarProgressCubit>();
  late final _wake = SessionWake(widget.screenWake);
  late final AppLifecycleListener _lifecycle;
  late final PageController _pager;
  late int _page;
  int? _target;
  bool _endsNext = false;
  String? _autoMovedTo;
  bool _afterTap = false;
  String _spoken = '';

  AdhkarCategoryId get _id => widget.category.id;
  List<Dhikr> get _items => widget.category.items;
  SetProgress? get _saved => _progress.state[_id];

  bool _isComplete(Dhikr dhikr) => _saved?.isComplete(dhikr) ?? false;

  int get _nextPage => _endsNext ? _items.length : _page + 1;

  @override
  void initState() {
    super.initState();
    final lastPrayerAt = context.readAdhkarMoment()?.lastPrayerAt;
    _progress.open(widget.category, lastPrayerAt: lastPrayerAt);
    final status = _progress.statusOf(
      widget.category,
      lastPrayerAt: lastPrayerAt,
    );
    final asked = _items.indexWhere((d) => d.id == widget.args.dhikrId);
    _page = asked >= 0
        ? asked
        : status is SetFinished
        ? _items.length
        : _saved?.positionIn(_items) ?? 0;
    if (_page == _items.length) _gate.settle(fixedBeforeButtons, _open);
    _pager = PageController(initialPage: _page);
    _wake.touched();
    _lifecycle = AppLifecycleListener(
      onHide: () {
        setState(_gate.cancel);
        _wake.release();
      },
      onResume: () {
        _progress.expireStale();
        _wake.touched();
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _gate.dispose();
    _wake.release();
    _pager.dispose();
    super.dispose();
  }

  void _buzz(AsyncCallback pulse) => buzz(context, pulse);

  void _tap() {
    _wake.touched();
    final dhikr = _items[_page];
    if (_isComplete(dhikr)) {
      _afterTap = true;
      _goTo(_nextPage);
      return;
    }
    final step = _progress.count(_id, dhikr);
    if (step == CountStep.none) return;
    _autoMovedTo = null;
    if (step != CountStep.last) {
      _buzz(
        step == CountStep.tenth
            ? HapticFeedback.mediumImpact
            : HapticFeedback.lightImpact,
      );
      return;
    }
    _buzz(HapticFeedback.heavyImpact);
    if (_items.every(_isComplete)) {
      _progress.finish(_id);
      _endsNext = true;
    }
    final next = _nextPage < _items.length ? _items[_nextPage] : null;
    setState(() {
      _spoken = PendingS.of(context).adhkar_complete;
      _gate.settle(
        settleAfter(
          dhikr,
          next,
          nextComplete: next != null && _isComplete(next),
        ),
        _settled,
      );
    });
  }

  void _settled() {
    final moves =
        context.read<AdhkarPrefsCubit>().state.autoAdvance &&
        !MediaQuery.accessibleNavigationOf(context);
    if (!moves) return setState(_gate.ready);
    final next = _nextPage;
    _autoMovedTo = next < _items.length ? _items[next].id : null;
    _goTo(next);
  }

  void _undo() {
    _buzz(HapticFeedback.selectionClick);
    final dhikr = _items[_page];
    final wasMovedHere = _autoMovedTo == dhikr.id;
    _autoMovedTo = null;
    _endsNext = false;
    _spoken = '';
    if ((_saved?.countOf(dhikr) ?? 0) > 0) {
      _progress.undo(_id, dhikr);
      _goTo(_page);
    } else if (wasMovedHere) {
      _progress.undo(_id, _items[_page - 1]);
      _goTo(_page - 1);
    }
  }

  void _goTo(int page) {
    _gate.hold();
    _target = page;
    if (_pager.page == page) return _rest();
    if (context.motion.reduced || (page - _page).abs() > 1) {
      _pager.jumpToPage(page);
    } else {
      _pager.animateToPage(
        page,
        duration: context.motion.page,
        curve: AppMotion.standard,
      );
    }
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.horizontal) return false;
    final dragged = switch (notification) {
      ScrollStartNotification(:final dragDetails) => dragDetails != null,
      ScrollUpdateNotification(:final dragDetails) =>
        dragDetails != null && _target != null,
      _ => false,
    };
    if (dragged) {
      setState(() {
        _gate.hold();
        _target = null;
        _autoMovedTo = null;
        _afterTap = false;
      });
    } else if (notification is ScrollEndNotification) {
      _rest();
    }
    return false;
  }

  void _rest() {
    final at = _pager.page!;
    final page = at.round();
    if ((at - page).abs() > 0.01) return;
    final target = _target;
    _target = null;
    if (target != null && target != page) return _jumpLater(target);
    final moved = page != _page;
    final byTap = _afterTap;
    _afterTap = false;
    page == _items.length ? _reachEnd() : _progress.moveTo(_id, _items[page]);
    setState(() {
      _page = page;
      if (page == _items.length) {
        _gate.settle(fixedBeforeButtons, _open);
      } else if (moved && byTap) {
        _gate.settle(quietAfterTouches, _open);
      } else {
        _gate.ready();
      }
      if (moved) {
        _spoken = _arrivalWords(page);
        _endsNext = false;
      }
    });
    if (!moved) return;
    _focusPage();
    if (page < _items.length && _autoMovedTo == _items[page].id) {
      _buzz(_pulseTwice);
    }
  }

  void _jumpLater(int page) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _pager.jumpToPage(page);
      });

  void _focusPage() {
    if (!MediaQuery.accessibleNavigationOf(context)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final text = _page == _items.length ? _endKey : _textKeys[_items[_page]];
      text?.currentContext?.findRenderObject()?.sendSemanticsEvent(
        const FocusSemanticEvent(),
      );
    });
  }

  Future<void> _focusAfterSheet() async {
    if (!MediaQuery.accessibleNavigationOf(context)) return;
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (mounted) setState(_focusPage);
  }

  void _open() => setState(_gate.ready);

  void _reachEnd() {
    if (_saved?.endsSet(_items) ?? true) _progress.finish(_id);
  }

  String _arrivalWords(int page) {
    if (page == _items.length) {
      final left = _saved?.leftIn(_items).length ?? 0;
      return left == 0
          ? PendingS.of(context).adhkar_endTitle
          : leftLabel(context, left);
    }
    return spokenList(context, [
      placeLabel(context, _id, page + 1, _items.length),
      _items[page].title.of(context.langCode),
    ]);
  }

  Future<void> _pulseTwice() async {
    await HapticFeedback.lightImpact();
    await Future<void>.delayed(const Duration(milliseconds: 90));
    await HapticFeedback.lightImpact();
  }

  void _pause() => setState(_gate.cancel);

  bool get _isCovered => !(ModalRoute.isCurrentOf(context) ?? true);

  Future<void> _openList() async {
    if (_isCovered) return;
    _pause();
    final index = await SetListSheet.show(context, widget.category, _page);
    if (index != null && mounted) {
      _autoMovedTo = null;
      _goTo(index);
      await _focusAfterSheet();
    }
  }

  Future<void> _openOptions(Dhikr dhikr) async {
    if (_isCovered) return;
    _pause();
    final restarts = await ReadingOptionsSheet.show(
      context,
      dhikr: dhikr,
      counting: true,
      canRestart: _saved?.isCountedIn(_items) ?? false,
    );
    if (restarts ?? false) await _restart();
  }

  Future<void> _restart() async {
    if (!mounted) return;
    _progress.restart(_id);
    await _focusAfterSheet();
  }

  void _startOver() {
    _autoMovedTo = null;
    _endsNext = false;
    _afterTap = false;
    _goTo(0);
  }

  void _backToHub() =>
      widget.args.fromHub ? context.pop() : context.go(AppRouter.adhkarPath);

  void _openSource(Dhikr dhikr) {
    if (_isCovered) return;
    _pause();
    SourceSheet.show(context, dhikr);
  }

  @override
  Widget build(BuildContext context) {
    final progress = context.select((AdhkarProgressCubit c) => c.state[_id]);
    final next = progress?.endsSet(_items) ?? true
        ? dueSets(
            widget.catalog.categories,
            _progress.state,
            context.select((PrayerDayCubit c) => c.state.moment),
          ).where((set) => set.isDue && set.id != _id).firstOrNull
        : null;
    final shape = _SessionShape.of(context, _items, progress);
    return BlocListener<AdhkarProgressCubit, AdhkarProgressState>(
      listenWhen: (before, now) => before[_id] != null && now[_id] == null,
      listener: (_, _) => _startOver(),
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => _wake.touched(),
        child: Stack(
          children: [
            PositionedDirectional(
              top: shape.safe.top,
              bottom: 0,
              start: shape.startInset,
              end: shape.side ? shape.zoneWidth + _SessionShape.deadBand : 0,
              child: _reading(context, shape, progress),
            ),
            PositionedDirectional(
              top: shape.side ? 0 : null,
              bottom: 0,
              start: shape.side ? null : 0,
              end: 0,
              width: shape.side ? shape.zoneWidth : null,
              child: AnimatedBuilder(
                animation: _pager,
                builder: (context, _) => _hand(context, shape, progress, next),
              ),
            ),
            PositionedDirectional(
              bottom: 0,
              end: 0,
              width: 1,
              height: 1,
              child: IgnorePointer(
                child: Semantics(
                  container: true,
                  liveRegion: true,
                  label: _spoken,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  double get _at => _pager.hasClients && _pager.position.haveDimensions
      ? _pager.page!
      : _page.toDouble();

  Widget _reading(
    BuildContext context,
    _SessionShape shape,
    SetProgress? progress,
  ) {
    final atEnd = _page == _items.length;
    final done = progress?.endsSet(_items) ?? true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TopBar(
          title: atEnd ? null : widget.category.title.of(context.langCode),
          subtitle: atEnd
              ? null
              : placeLabel(context, _id, _page + 1, _items.length),
          actions: [
            if (context.select((PlaybackCubit c) => c.state.canPause))
              AppIconButton(
                AppIcons.pause,
                label: S.of(context).playback_pause,
                onPressed: context.read<PlaybackCubit>().pause,
              ),
            Listener(
              onPointerDown: (_) => _pause(),
              child: AppIconButton(
                AppIcons.list,
                label: PendingS.of(context).adhkar_list,
                onPressed: _openList,
              ),
            ),
            if (!atEnd)
              Listener(
                onPointerDown: (_) => _pause(),
                child: AppIconButton(
                  AppIcons.sliders,
                  label: PendingS.of(context).adhkar_options,
                  onPressed: () => _openOptions(_items[_page]),
                ),
              ),
          ],
        ),
        SetBars(
          filled: [
            for (final dhikr in _items)
              atEnd && done || (progress?.isComplete(dhikr) ?? false),
          ],
          current: atEnd ? null : _page,
        ),
        Expanded(
          child: NotificationListener(
            onNotification: _onScroll,
            child: PageView.builder(
              controller: _pager,
              itemCount: _items.length + 1,
              itemBuilder: (context, index) => Padding(
                padding: EdgeInsets.only(bottom: shape.handHeight(index)),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppSpace.contentWidth,
                    ),
                    child: index == _items.length
                        ? SessionEnd(
                            titleKey: _endKey,
                            category: widget.category,
                            progress: progress,
                            onGoTo: (dhikr) => _goTo(_items.indexOf(dhikr)),
                          )
                        : _dhikr(context, _items[index]),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (shape.side)
          SizedBox(
            height: SessionTools.height + shape.safe.bottom,
            child: atEnd ? null : _tools(context, _items[_page]),
          ),
      ],
    );
  }

  Widget _dhikr(BuildContext context, Dhikr dhikr) => DhikrView(
    dhikr: dhikr,
    textKey: _textKeys[dhikr],
    centered: true,
    reserved: context.largeText ? AppSpace.target : 0,
    afterWords: [
      if (context.largeText)
        Center(
          child: SourceLink(dhikr: dhikr, onTap: () => _openSource(dhikr)),
        ),
    ],
  );

  Widget _tools(BuildContext context, Dhikr dhikr) {
    final here = _items[_page.clamp(0, _items.length - 1)];
    return Listener(
      onPointerDown: (_) => _pause(),
      child: SessionTools(
        dhikr: dhikr,
        onSource: () => _openSource(dhikr),
        onUndo:
            _page < _items.length &&
                ((_saved?.countOf(here) ?? 0) > 0 || _autoMovedTo == here.id)
            ? _undo
            : null,
      ),
    );
  }

  Widget _hand(
    BuildContext context,
    _SessionShape shape,
    SetProgress? progress,
    DueSet? next,
  ) {
    final at = _at;
    final counting = (_items.length - at).clamp(0.0, 1.0);
    final shown = at.round().clamp(0, _items.length - 1);
    final dhikr = _items[shown];
    final zone = Column(
      children: [
        if (!shape.side) ...[
          _tools(context, dhikr),
          const SizedBox(height: _SessionShape.deadBand),
        ],
        Expanded(
          child: CountZone(
            dhikr: dhikr,
            count: progress?.countOf(dhikr) ?? 0,
            next: !_endsNext && shown + 1 < _items.length
                ? _items[shown + 1]
                : null,
            gate: _gate,
            onTap: _tap,
            side: shape.side,
            inset: shape.zoneInset(context),
          ),
        ),
      ],
    );
    return SizedBox(
      height: shape.side ? null : shape.handHeightAt(at),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (counting < 1)
            Opacity(
              opacity: 1 - counting,
              child: Padding(
                padding: shape.zoneInset(context),
                child: SessionEndButtons(
                  finished: progress?.endsSet(_items) ?? true,
                  active: _page == _items.length && _gate.accepting,
                  centered: shape.side,
                  next: next?.category,
                  onStartNext: () => context.pushReplacement(
                    AppRouter.adhkarSessionPath,
                    extra: AdhkarSessionArgs(
                      id: next!.id,
                      fromHub: widget.args.fromHub,
                    ),
                  ),
                  onFinishRest: () =>
                      _goTo(progress?.firstIncompleteIn(_items) ?? 0),
                  onBackToHub: _backToHub,
                  onRestart: _restart,
                ),
              ),
            ),
          if (counting > 0)
            IgnorePointer(
              ignoring: counting < 1,
              child: Opacity(opacity: counting, child: zone),
            ),
        ],
      ),
    );
  }
}

class _SessionShape {
  const _SessionShape({
    required this.side,
    required this.safe,
    required this.startInset,
    required this.endInset,
    required this.zoneWidth,
    required this.heights,
  });

  factory _SessionShape.of(
    BuildContext context,
    List<Dhikr> items,
    SetProgress? progress,
  ) {
    final size = MediaQuery.sizeOf(context);
    final safe = MediaQuery.paddingOf(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final side =
        size.width > size.height &&
        (size.width >= AppSpace.wide || size.height < _short);
    final endInset = rtl ? safe.left : safe.right;
    final above = SessionTools.height + deadBand;
    final zone = size.height * CountZone.share;
    final done = progress?.endsSet(items) ?? true;
    return _SessionShape(
      side: side,
      safe: safe,
      startInset: rtl ? safe.right : safe.left,
      endInset: endInset,
      zoneWidth: math.min(size.width * CountZone.share, _sideWidth + endInset),
      heights: [
        for (final dhikr in items)
          above + (dhikr.count == 1 ? CountZone.barHeight + safe.bottom : zone),
        done ? zone : zone * _endShare,
      ],
    );
  }

  static const deadBand = 12.0;
  static const _short = 500.0;
  static const _sideWidth = 380.0;
  static const _endShare = .8;

  final bool side;
  final EdgeInsets safe;
  final double startInset;
  final double endInset;
  final double zoneWidth;
  final List<double> heights;

  EdgeInsets zoneInset(BuildContext context) => side
      ? EdgeInsetsDirectional.fromSTEB(
          0,
          safe.top,
          endInset,
          safe.bottom,
        ).resolve(Directionality.of(context))
      : EdgeInsets.only(bottom: safe.bottom);

  double handHeight(int page) => side ? 0 : heights[page];

  double handHeightAt(double at) {
    final from = at.floor().clamp(0, heights.length - 1);
    final to = at.ceil().clamp(0, heights.length - 1);
    return lerpDouble(heights[from], heights[to], at - from)!;
  }
}
