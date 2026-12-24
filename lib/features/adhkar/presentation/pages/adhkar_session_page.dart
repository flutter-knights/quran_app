import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../config/router/app_router.dart';
import '../../../../config/theme/color_scheme.dart';
import '../../../../config/theme/typography_styles.dart';
import '../../../../core/helper functions/locale_helpers.dart';
import '../../../../core/localization/pending_s.dart';
import '../../../../core/utils/screen_wake.dart';
import '../../../../core/widgets/design/app_screen_app_bar.dart';
import '../../domain/entities/adhkar_category.dart';
import '../../domain/entities/dhikr.dart';
import '../../domain/entities/set_progress.dart';
import '../cubit/adhkar_catalog_cubit.dart';
import '../cubit/adhkar_prefs_cubit.dart';
import '../cubit/adhkar_progress_cubit.dart';
import '../utils/adhkar_args.dart';
import '../utils/adhkar_labels.dart';
import '../utils/session_wake.dart';
import '../utils/settle_gate.dart';
import 'widgets/adhkar_catalog_view.dart';
import 'widgets/bar_action.dart';
import 'widgets/counting_zone.dart';
import 'widgets/dhikr_leaf.dart';
import 'widgets/reading_options_sheet.dart';
import 'widgets/session_end.dart';
import 'widgets/set_list_sheet.dart';
import 'widgets/set_row.dart';
import 'widgets/source_row.dart';

class AdhkarSessionPage extends StatelessWidget {
  const AdhkarSessionPage({
    super.key,
    required this.args,
    this.screenWake = const ScreenWake(),
  });

  final AdhkarSessionArgs args;
  final ScreenWake screenWake;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.colorScheme.surface,
    body: SafeArea(
      bottom: false,
      child: AdhkarCatalogView(
        builder: (_, catalog) => _Session(
          catalog: catalog,
          category: catalog.category(args.id),
          args: args,
          screenWake: screenWake,
        ),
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
    final lastPrayerAt = widget.args.moment?.lastPrayerAt;
    _progress.open(widget.category, lastPrayerAt: lastPrayerAt);
    final status = _progress.statusOf(
      widget.category,
      lastPrayerAt: lastPrayerAt,
    );
    _page = status is SetFinished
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

  void _tap() {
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
      step == CountStep.tenth
          ? HapticFeedback.mediumImpact()
          : HapticFeedback.lightImpact();
      return;
    }
    HapticFeedback.heavyImpact();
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
    HapticFeedback.selectionClick();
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
    if (MediaQuery.disableAnimationsOf(context) || (page - _page).abs() > 1) {
      _pager.jumpToPage(page);
    } else {
      _pager.animateToPage(
        page,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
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
    if (page < _items.length && _autoMovedTo == _items[page].id) _pulseTwice();
  }

  void _jumpLater(int page) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _pager.jumpToPage(page);
      });

  void _focusPage() {
    if (!MediaQuery.accessibleNavigationOf(context)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final text = _page == _items.length
          ? _endKey
          : GlobalObjectKey(_items[_page]);
      text.currentContext?.findRenderObject()?.sendSemanticsEvent(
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
      final s = PendingS.of(context);
      return _saved?.finishedAt != null
          ? s.adhkar_endTitle
          : s.adhkar_endReached;
    }
    return spokenList(context, [
      positionLabel(context, page + 1, _items.length),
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

  Future<void> _openOptions() async {
    if (_isCovered) return;
    _pause();
    if (await ReadingOptionsSheet.show(context) ?? false) await _restart();
  }

  Future<void> _restart() async {
    if (!mounted) return;
    if (_saved?.isCountedIn(_items) ?? false) {
      final sure = await showDialog<bool>(
        context: context,
        builder: (_) => const _RestartDialog(),
      );
      if (sure != true) return;
    }
    _progress.restart(_id);
    if (mounted) await _focusAfterSheet();
  }

  void _startOver() {
    _autoMovedTo = null;
    _endsNext = false;
    _afterTap = false;
    _goTo(0);
  }

  void _backToHub() => widget.args.fromHub
      ? context.pop()
      : context.pushReplacement(AppRouter.adhkarPath);

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final atEnd = _page == _items.length;
    return BlocListener<AdhkarProgressCubit, AdhkarProgressState>(
      listenWhen: (before, now) => before[_id] != null && now[_id] == null,
      listener: (_, _) => _startOver(),
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => _wake.touched(),
        child: Column(
          children: [
            AppScreenAppBar(
              title: widget.category.title.of(context.langCode),
              label: atEnd
                  ? null
                  : positionLabel(context, _page + 1, _items.length),
              trailing: Listener(
                onPointerDown: (_) => _pause(),
                child: Row(
                  spacing: 8,
                  children: [
                    BarAction(
                      icon: context.isArabic
                          ? HugeIcons.strokeRoundedRightToLeftListBullet
                          : HugeIcons.strokeRoundedLeftToRightListBullet,
                      label: s.adhkar_list,
                      onPressed: _openList,
                    ),
                    BarAction(
                      icon: HugeIcons.strokeRoundedTextFont,
                      label: s.adhkar_options,
                      onPressed: _openOptions,
                    ),
                  ],
                ),
              ),
            ),
            Expanded(child: LayoutBuilder(builder: _body)),
          ],
        ),
      ),
    );
  }

  Widget _body(BuildContext context, BoxConstraints box) {
    final screen = MediaQuery.sizeOf(context);
    final sideBySide = screen.width > screen.height && screen.height < 500;
    final foot = MediaQuery.paddingOf(context).bottom;
    final zone = ((box.maxHeight - foot) * 0.3).clamp(96.0, 184.0);
    final hand = sideBySide ? box.maxWidth * 0.4 : zone + 56 + foot;
    return Stack(
      children: [
        Positioned.fill(
          child: NotificationListener(
            onNotification: _onScroll,
            child: PageView.builder(
              controller: _pager,
              itemCount: _items.length + 1,
              itemBuilder: (context, index) => index == _items.length
                  ? BlocBuilder<AdhkarProgressCubit, AdhkarProgressState>(
                      buildWhen: (before, now) => before[_id] != now[_id],
                      builder: (context, state) => _end(context, state[_id]),
                    )
                  : Padding(
                      padding: sideBySide
                          ? EdgeInsetsDirectional.only(end: hand, bottom: foot)
                          : EdgeInsets.only(bottom: hand),
                      child: DhikrLeaf(
                        dhikr: _items[index],
                        textKey: GlobalObjectKey(_items[index]),
                      ),
                    ),
            ),
          ),
        ),
        PositionedDirectional(
          top: sideBySide ? 0 : null,
          bottom: 0,
          end: 0,
          start: sideBySide ? null : 0,
          width: sideBySide ? hand : null,
          height: sideBySide ? null : hand,
          child: AnimatedBuilder(
            animation: _pager,
            builder: (context, hand) {
              final at = _pager.position.haveDimensions
                  ? _pager.page!
                  : _page.toDouble();
              final shown = (_items.length - at).clamp(0.0, 1.0);
              return shown == 0
                  ? const SizedBox.shrink()
                  : IgnorePointer(
                      ignoring: shown < 1,
                      child: Opacity(opacity: shown, child: hand),
                    );
            },
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: DhikrLeaf.maxTextScale,
              child: _hand(context),
            ),
          ),
        ),
        PositionedDirectional(
          bottom: 0,
          end: 0,
          width: 1,
          height: 1,
          child: IgnorePointer(
            child: Semantics(container: true, liveRegion: true, label: _spoken),
          ),
        ),
      ],
    );
  }

  Widget _hand(BuildContext context) {
    final dhikr = _items[_page.clamp(0, _items.length - 1)];
    return ColoredBox(
      color: context.colorScheme.surface,
      child: BlocBuilder<AdhkarProgressCubit, AdhkarProgressState>(
        buildWhen: (before, now) => before[_id] != now[_id],
        builder: (context, state) {
          final count = state[_id]?.countOf(dhikr) ?? 0;
          return Column(
            children: [
              SizedBox(
                height: 48,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 20, end: 8),
                  child: Semantics(
                    container: true,
                    explicitChildNodes: true,
                    child: SourceRow(
                      dhikr: dhikr,
                      onOpenSource: _pause,
                      onUndo: count > 0 || _autoMovedTo == dhikr.id
                          ? _undo
                          : null,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: CountingZone(
                  dhikr: dhikr,
                  count: count,
                  gate: _gate,
                  onTap: _tap,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _end(BuildContext context, SetProgress? progress) => SessionEnd(
    titleKey: _endKey,
    finished: progress?.endsSet(_items) ?? true,
    active: _page == _items.length && _gate.accepting,
    setTitle: widget.category.title.of(context.langCode),
    nextSet: _nextSet(context),
    onFinishRest: () => _goTo(progress?.firstIncompleteIn(_items) ?? 0),
    onBackToHub: _backToHub,
    onRestart: _restart,
  );

  Widget? _nextSet(BuildContext context) {
    final AdhkarSessionArgs(:moment, :fromHub) = widget.args;
    final id = moment?.currentSet;
    if (id == null || id == _id) return null;
    final category = widget.catalog.category(id);
    final status = _progress.statusOf(category);
    if (status is SetFinished) return null;
    return Material(
      color: context.colorScheme.surfaceContainer,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: SetRow(
          category: category,
          status: status,
          idle: PendingS.of(context).adhkar_now,
          onTap: () => context.pushReplacement(
            AppRouter.adhkarSessionPath,
            extra: AdhkarSessionArgs(id: id, moment: moment, fromHub: fromHub),
          ),
        ),
      ),
    );
  }
}

class _RestartDialog extends StatelessWidget {
  const _RestartDialog();

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    return AlertDialog(
      title: Text(s.adhkar_restart, style: TS.bold16),
      content: Text(s.adhkar_restartBody, style: TS.regular14),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(s.places_cancel, style: TS.bold14),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(s.adhkar_restart, style: TS.bold14),
        ),
      ],
    );
  }
}
