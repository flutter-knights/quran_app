import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/paper_colors.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/di/service_locator.dart';
import 'package:quran_app/core/helper%20functions/basmala_helpers.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/feedback/state_view.dart';
import 'package:quran_app/core/widgets/line/fasil_flag.dart';
import 'package:quran_app/features/bookmarks/domain/entities/fasil_slot.dart';
import 'package:quran_app/features/bookmarks/domain/entities/place.dart';
import 'package:quran_app/features/bookmarks/presentation/cubit/fasil_cubit.dart';
import 'package:quran_app/features/bookmarks/presentation/cubit/fasil_state.dart';
import 'package:quran_app/features/bookmarks/presentation/cubit/saved_ayat_cubit.dart';
import 'package:quran_app/features/bookmarks/presentation/cubit/saved_ayat_state.dart';
import 'package:quran_app/features/bookmarks/presentation/utils/fasil_colors.dart';
import 'package:quran_app/features/bookmarks/presentation/utils/place_labels.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/domain/entities/range_draft.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_cubit.dart';
import 'package:quran_app/features/surah/domain/entities/ayah_bound_entity.dart';
import 'package:quran_app/features/surah/domain/entities/normalized_rect.dart';
import 'package:quran_app/features/surah/domain/usecases/get_mushaf_page.dart';
import 'package:quran_app/features/surah/presentation/cubit/mushaf/mushaf_cubit.dart';
import 'package:quran_app/features/surah/presentation/pages/mushaf/widgets/ayah_highlight_painter.dart';
import 'package:quran_app/features/surah/presentation/pages/mushaf/widgets/mushaf_page_ink.dart';
import 'package:quran_app/features/surah/presentation/pages/mushaf/widgets/range_grips.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_grid.dart';
import 'package:quran_app/features/surah/presentation/utils/page_crop.dart';
import 'package:quran_app/features/surah/presentation/utils/range_picking.dart';
import 'package:quran_app/features/surah/presentation/utils/reader_frame.dart';
import 'package:quran_app/features/surah/presentation/utils/reader_rules.dart';

class MushafPageView extends StatefulWidget {
  const MushafPageView({
    super.key,
    required this.pageNumber,
    required this.frame,
    required this.paper,
    required this.picking,
    required this.onHold,
    required this.onListenFrom,
    required this.onOpenMarkers,
    required this.onOpenPage,
  });

  final int pageNumber;
  final ReaderFrame frame;
  final PaperColors paper;
  final RangePicking picking;
  final ValueChanged<AyahIdentifier> onHold;
  final ValueChanged<AyahIdentifier> onListenFrom;
  final VoidCallback onOpenMarkers;
  final ValueChanged<int> onOpenPage;

  @override
  State<MushafPageView> createState() => _MushafPageViewState();
}

class _MushafPageViewState extends State<MushafPageView> {
  List<AyahBoundEntity>? _ayahs;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final result = await sl<GetMushafPage>()(widget.pageNumber);
    if (!mounted) return;
    setState(
      () => result.fold((_) => _failed = true, (page) => _ayahs = page.ayahs),
    );
  }

  void _retry() {
    final cubit = context.read<MushafCubit>();
    if (widget.pageNumber == cubit.state.currentPage) cubit.reloadPageAyahs();
    setState(() => _failed = false);
    _load();
  }

  AyahIdentifier? _hit(Offset at, Size page) {
    final x = at.dx / page.width;
    final y = at.dy / page.height;
    final ayahs = _ayahs ?? const [];
    for (final bound in ayahs) {
      for (final r in bound.lines) {
        if (x >= r.x && x <= r.x + r.w && y >= r.y && y <= r.y + r.h) {
          return bound.ayah;
        }
      }
    }
    for (final title in surahTitles(widget.pageNumber, ayahs)) {
      final band = gridBand(title.line);
      final row = y * mushafPageSize.height;
      if (row >= band.top && row <= band.bottom) {
        return AyahIdentifier(surah: title.surah, ayah: 0);
      }
    }
    return null;
  }

  void _hold(AyahIdentifier ayah) {
    if (widget.picking.value != null) return widget.picking.touch(ayah);
    context.read<MushafCubit>().select(ayah);
    widget.onHold(ayah);
  }

  @override
  Widget build(BuildContext context) {
    final frame = widget.frame;
    final page = frame.page;
    if (_failed) {
      return SizedBox(
        height: page.height,
        child: _PageFailed(
          page: widget.pageNumber,
          onRetry: _retry,
          onOpenPage: widget.onOpenPage,
        ),
      );
    }
    final ayahs = _ayahs;
    final left = (frame.area.width - page.width) / 2;
    final art = PageCrop.window.pageRectIn(page);
    return SizedBox(
      width: frame.area.width,
      height: page.height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: left,
            top: 0,
            width: page.width,
            height: page.height,
            child: ClipRect(
              child: Stack(
                children: [
                  if (ayahs != null)
                    Positioned.fromRect(
                      rect: art,
                      child: _Washes(
                        ayahs: ayahs,
                        paper: widget.paper,
                        picking: widget.picking,
                      ),
                    ),
                  Positioned.fromRect(
                    rect: art,
                    child: MushafPageInk(
                      page: widget.pageNumber,
                      colors: widget.paper,
                      onFailed: () => setState(() => _failed = true),
                    ),
                  ),
                  if (ayahs != null) ...[
                    Positioned.fromRect(
                      rect: art,
                      child: ValueListenableBuilder(
                        valueListenable: widget.picking,
                        builder: (context, pick, _) {
                          void at(Offset place) {
                            final hit = _hit(place, art.size);
                            if (hit != null) _hold(hit);
                          }

                          return GestureDetector(
                            behavior: HitTestBehavior.translucent,
                            excludeFromSemantics: true,
                            onTapUp: pick == null
                                ? null
                                : (details) => at(details.localPosition),
                            onLongPressStart: (details) =>
                                at(details.localPosition),
                          );
                        },
                      ),
                    ),
                    Positioned.fromRect(
                      rect: art,
                      child: _AyahNodes(
                        page: widget.pageNumber,
                        ayahs: ayahs,
                        size: art.size,
                        picking: widget.picking,
                        onHold: _hold,
                        onListenFrom: widget.onListenFrom,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (ayahs != null) ...[
            _Marks(
              page: widget.pageNumber,
              ayahs: ayahs,
              frame: frame,
              right: left + page.width,
            ),
            _Flags(
              page: widget.pageNumber,
              ayahs: ayahs,
              frame: frame,
              left: left,
              onTap: widget.onOpenMarkers,
            ),
            Positioned.fill(
              child: RangeGrips(
                picking: widget.picking,
                ayahs: ayahs,
                page: page,
                left: left,
                ayahAt: (global) {
                  final box = context.findRenderObject()! as RenderBox;
                  final at = box.globalToLocal(global) - Offset(left, 0);
                  return _hit(at - art.topLeft, art.size);
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Washes extends StatefulWidget {
  const _Washes({
    required this.ayahs,
    required this.paper,
    required this.picking,
  });

  final List<AyahBoundEntity> ayahs;
  final PaperColors paper;
  final RangePicking picking;

  @override
  State<_Washes> createState() => _WashesState();
}

class _WashesState extends State<_Washes> with SingleTickerProviderStateMixin {
  late final _change = AnimationController(vsync: this, value: 1);
  AyahWash _shown = (recited: null, selected: null, range: null);
  AyahWash _before = (recited: null, selected: null, range: null);

  @override
  void dispose() {
    _change.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.picking,
    builder: (context, _) {
      final (recited, selected) = context.select(
        (MushafCubit c) => (c.state.playingAyah, c.state.selectedAyah),
      );
      final wash = (
        recited: recited,
        selected: selected,
        range: widget.picking.value?.draft,
      );
      if (wash != _shown) {
        _before = _shown;
        _shown = wash;
        _change
          ..duration = context.motion.change
          ..forward(from: 0);
      }
      return AnimatedBuilder(
        animation: _change,
        builder: (_, _) => CustomPaint(
          painter: AyahHighlightPainter(
            ayahs: widget.ayahs,
            wash: _shown,
            previous: _before,
            played: widget.paper.played,
            selected: widget.paper.selected,
            progress: _change.value,
          ),
        ),
      );
    },
  );
}

double _centerOf(NormalizedRect line, ReaderFrame frame) =>
    PageCrop.window.toBoxY(line.y + line.h / 2, frame.page.height);

class _Marks extends StatelessWidget {
  const _Marks({
    required this.page,
    required this.ayahs,
    required this.frame,
    required this.right,
  });

  final int page;
  final List<AyahBoundEntity> ayahs;
  final ReaderFrame frame;
  final double right;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final playing = context.select((MushafCubit m) => m.state.playingAyah);
    final recited = playing == null ? null : firstLineOf(ayahs, playing);
    final sounding = context.select((PlaybackCubit p) => p.state.isSounding);
    return Positioned.fill(
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: BlocSelector<SavedAyatCubit, SavedAyatState, List<Place>>(
            selector: (s) => s.items,
            builder: (context, saved) => Stack(
              clipBehavior: Clip.none,
              children: [
                for (final place in saved)
                  if (place.page == page)
                    if (firstLineOf(ayahs, place.ayah) case final line?)
                      Positioned(
                        key: ValueKey(
                          'saved-${place.ayah.surah}:${place.ayah.ayah}',
                        ),
                        left: right + 6,
                        top:
                            _centerOf(line, frame) +
                            (place.ayah == playing ? 8 : -6),
                        child: AppIcon(
                          AppIcons.save,
                          size: 12,
                          filled: true,
                          color: c.ink,
                        ),
                      ),
                if (recited != null)
                  Positioned(
                    key: const ValueKey('now-dot'),
                    left: right + 7,
                    top: _centerOf(recited, frame) - 5.5,
                    width: 11,
                    height: 11,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: sounding ? c.now : c.ink,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Flags extends StatelessWidget {
  const _Flags({
    required this.page,
    required this.ayahs,
    required this.frame,
    required this.left,
    required this.onTap,
  });

  final int page;
  final List<AyahBoundEntity> ayahs;
  final ReaderFrame frame;
  final double left;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) =>
      BlocSelector<FasilCubit, FasilState, Map<FasilSlot, Place>>(
        selector: (s) => s.slots,
        builder: (context, slots) {
          final c = context.furqan;
          final s = PendingS.of(context);
          final byAyah = <AyahIdentifier, List<Place>>{};
          for (final slot in FasilSlot.values) {
            final place = slots[slot];
            if (place != null && place.page == page) {
              byAyah.putIfAbsent(place.ayah, () => []).add(place);
            }
          }
          final grow = (frame.pitch / 43).clamp(1.0, 1.45);
          return Positioned.fill(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (final MapEntry(key: ayah, value: places) in byAyah.entries)
                  if (firstLineOf(ayahs, ayah) case final line?)
                    Positioned(
                      key: ValueKey('flag-${ayah.surah}:${ayah.ayah}'),
                      left: left - readerMargin * grow,
                      top: _centerOf(line, frame) - 24,
                      child: Semantics(
                        button: true,
                        label: joined(
                          context,
                          places.map(
                            (p) => s.reader_marker(
                              markerName(
                                context,
                                context.read<FasilCubit>().state,
                                p.slot!,
                              ),
                            ),
                          ),
                        ),
                        excludeSemantics: true,
                        onTap: onTap,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: onTap,
                          child: SizedBox(
                            width: 48,
                            height: 48,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 2,
                              children: [
                                for (final place in places)
                                  SizedBox(
                                    height: places.length == 1
                                        ? 22
                                        : 44 / places.length - 2,
                                    child: FittedBox(
                                      fit: BoxFit.fill,
                                      child: FasilFlag.margin(
                                        color: place.slot!.color(c),
                                        direction: TextDirection.ltr,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
              ],
            ),
          );
        },
      );
}

class _AyahNodes extends StatelessWidget {
  const _AyahNodes({
    required this.page,
    required this.ayahs,
    required this.size,
    required this.picking,
    required this.onHold,
    required this.onListenFrom,
  });

  final int page;
  final List<AyahBoundEntity> ayahs;
  final Size size;
  final RangePicking picking;
  final ValueChanged<AyahIdentifier> onHold;
  final ValueChanged<AyahIdentifier> onListenFrom;

  Rect _around(List<NormalizedRect> lines) => lines
      .map(
        (l) => Rect.fromLTWH(
          l.x * size.width,
          l.y * size.height,
          l.w * size.width,
          l.h * size.height,
        ),
      )
      .reduce((a, b) => a.expandToInclude(b));

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final (selected, playing) = context.select(
      (MushafCubit m) => (m.state.selectedAyah, m.state.playingAyah),
    );
    final saved = context.select((SavedAyatCubit m) => m.state.items);
    final sounding = context.select((PlaybackCubit p) => p.state.isSounding);
    return ValueListenableBuilder(
      valueListenable: picking,
      builder: (context, pick, _) => pick == null
          ? _nodes(context, s, selected, playing, sounding, saved)
          : _choices(context, s, pick.draft),
    );
  }

  Widget _choices(BuildContext context, PendingS s, RangeDraft draft) => Stack(
    children: [
      for (final (i, bound) in ayahs.indexed)
        if (bound.ayah.ayah > 0 && bound.lines.isNotEmpty)
          Positioned.fromRect(
            rect: _around(bound.lines),
            child: Semantics(
              container: true,
              button: true,
              selected: draft.contains(bound.ayah),
              sortKey: OrdinalSortKey(i.toDouble()),
              label: joined(context, [
                s.reader_ayah(bound.ayah.ayah.toLocalized(context)),
                if (bound.ayah == draft.start) s.player_passageStart,
                if (bound.ayah == draft.end) s.player_passageEnd,
                if (draft.contains(bound.ayah) &&
                    bound.ayah != draft.start &&
                    bound.ayah != draft.end)
                  s.pick_inside,
              ]),
              onTap: () => onHold(bound.ayah),
              child: const SizedBox.expand(),
            ),
          ),
    ],
  );

  Widget _nodes(
    BuildContext context,
    PendingS s,
    AyahIdentifier? selected,
    AyahIdentifier? playing,
    bool sounding,
    List<Place> saved,
  ) {
    return Stack(
      children: [
        for (final title in surahTitles(page, ayahs))
          Positioned(
            left: 0,
            right: 0,
            top: gridBand(title.line).top / mushafPageSize.height * size.height,
            height: mushafLineHeight / mushafPageSize.height * size.height,
            child: Semantics(
              button: true,
              label: s.mushaf_surahTitle(
                surahDisplayName(context, title.surah),
              ),
              onTap: () => onHold(AyahIdentifier(surah: title.surah, ayah: 0)),
              child: const SizedBox.expand(),
            ),
          ),
        for (final (i, bound) in ayahs.indexed)
          if (bound.ayah.ayah > 0 && bound.lines.isNotEmpty)
            Positioned.fromRect(
              rect: _around(bound.lines),
              child: Semantics(
                container: true,
                button: true,
                selected: bound.ayah == selected ? true : null,
                sortKey: OrdinalSortKey(i.toDouble()),
                label: joined(context, [
                  verseWithoutBasmala(bound.ayah.surah, bound.ayah.ayah),
                  bound.ayah == playing && !sounding
                      ? s.mushafTab_recitingAt(
                          bound.ayah.ayah.toLocalized(context),
                        )
                      : s.reader_ayah(bound.ayah.ayah.toLocalized(context)),
                  if (bound.ayah == playing && sounding) s.reader_nowRecited,
                  if (saved.any((p) => p.ayah == bound.ayah)) s.leaf_saved,
                ]),
                onTap: () => onHold(bound.ayah),
                customSemanticsActions: {
                  CustomSemanticsAction(label: s.leaf_listenFromHere): () =>
                      onListenFrom(bound.ayah),
                },
                child: const SizedBox.expand(),
              ),
            ),
      ],
    );
  }
}

class _PageFailed extends StatelessWidget {
  const _PageFailed({
    required this.page,
    required this.onRetry,
    required this.onOpenPage,
  });

  final int page;
  final VoidCallback onRetry;
  final ValueChanged<int> onOpenPage;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final marked = context.select(
      (FasilCubit c) => FasilSlot.values
          .map((slot) => c.state.slots[slot])
          .where((place) => place?.page == page)
          .firstOrNull,
    );
    Widget go(int page, String label) => Expanded(
      child: AppButton(
        s.mushaf_pageNumber(page.toLocalized(context)),
        kind: AppButtonKind.outline,
        small: true,
        semanticsLabel: joined(context, [
          label,
          s.mushaf_pageNumber(page.toLocalized(context)),
        ]),
        onPressed: () => onOpenPage(page),
      ),
    );
    return StateView(
      icon: AppIcons.error,
      title: s.reader_pageFailed(page.toLocalized(context)),
      message: marked == null
          ? s.reader_pageFailedBody
          : s.reader_pageFailedMarker(
              markerName(
                context,
                context.read<FasilCubit>().state,
                marked.slot!,
              ),
            ),
      action: AppButton(
        s.common_retry,
        icon: AppIcons.refresh,
        small: true,
        onPressed: onRetry,
      ),
      secondary: Padding(
        padding: const EdgeInsets.only(top: AppSpace.s2),
        child: SizedBox(
          width: 260,
          child: Row(
            spacing: AppSpace.s2,
            children: [
              if (page > 1) go(page - 1, s.foot_previousPage),
              if (page < 604) go(page + 1, s.foot_nextPage),
            ],
          ),
        ),
      ),
    );
  }
}
