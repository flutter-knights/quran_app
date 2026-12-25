import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_icon_button.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/controls/app_tap.dart';
import 'package:quran_app/core/widgets/feedback/app_skeleton.dart';
import 'package:quran_app/core/widgets/feedback/state_view.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_cubit.dart';
import 'package:quran_app/features/surah/domain/entities/last_read.dart';
import 'package:quran_app/features/surah/domain/entities/surah_entity.dart';
import 'package:quran_app/features/surah/presentation/cubit/last_read/last_read_cubit.dart';
import 'package:quran_app/features/surah/presentation/cubit/surah/surah_cubit.dart';
import 'package:quran_app/features/surah/presentation/pages/surah_list/widgets/tab_scroll.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_args.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_index.dart';
import 'package:quran_app/features/surah/presentation/utils/surah_caption.dart';
import 'package:quran_app/features/surah/presentation/widgets/anchored_list.dart';
import 'package:quran_app/core/widgets/layout/ease_size.dart';
import 'package:quran_app/features/surah/presentation/widgets/continue_block.dart';

typedef _Item = ({int? juz, SurahEntity? surah});

List<_Item> _itemsOf(List<SurahEntity> surahs) {
  final items = <_Item>[];
  int? last;
  for (final surah in surahs) {
    final juz = MushafIndex.juzOf(AyahIdentifier(surah: surah.number, ayah: 1));
    if (juz != last) items.add((juz: juz, surah: null));
    items.add((juz: null, surah: surah));
    last = juz;
  }
  return items;
}

class SurahTab extends StatefulWidget {
  const SurahTab({super.key, required this.active});

  final bool active;

  @override
  State<SurahTab> createState() => _SurahTabState();
}

class _SurahTabState extends State<SurahTab>
    with AutomaticKeepAliveClientMixin, TabScroll {
  static const _linesFrom = 620.0;

  bool _folded = false;

  @override
  bool get wantKeepAlive => true;

  @override
  bool get active => widget.active;

  bool _onScroll(ScrollNotification notification) {
    if (notification is UserScrollNotification &&
        notification.direction != ScrollDirection.idle &&
        !_folded) {
      setState(() => _folded = true);
    } else if (notification is ScrollEndNotification &&
        _folded &&
        notification.metrics.pixels <= notification.metrics.minScrollExtent) {
      setState(() => _folded = false);
    }
    return false;
  }

  @override
  void onTop() {
    if (_folded) setState(() => _folded = false);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final state = context.watch<SurahCubit>().state;
    final current = context.select(
      (LastReadCubit c) => c.state == null ? null : surahOfLastRead(c.state),
    );
    if (state.failed) {
      final s = PendingS.of(context);
      return ListView(
        primary: false,
        children: [
          const ContinueBlock(),
          StateView(
            icon: AppIcons.storage,
            title: s.mushafTab_failed,
            message: s.mushafTab_failedBody,
            action: AppButton(
              s.common_retry,
              key: const ValueKey('surahs-retry'),
              kind: AppButtonKind.tonal,
              icon: AppIcons.refresh,
              onPressed: context.read<SurahCubit>().fetchSurahs,
            ),
          ),
        ],
      );
    }
    final short = MediaQuery.sizeOf(context).height < 500;
    final largeText = context.largeText && !short;
    Widget block({bool lines = true}) => EaseSize(
      child: ContinueBlock(folded: _folded || short, lines: lines),
    );
    if (state.loading) {
      return Column(
        children: [
          block(lines: !largeText),
          const Expanded(child: SkeletonRows(height: 60)),
        ],
      );
    }
    final items = _itemsOf(state.surahs);
    final at = items.indexWhere((i) => i.surah?.number == (current ?? 1));
    return LayoutBuilder(
      builder: (context, box) {
        final list = NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: AnchoredList(
            key: ValueKey('surahs-$current'),
            controller: scroll,
            count: items.length,
            anchor: math.max(0, at - 2),
            itemBuilder: (context, i) => switch (items[i]) {
              (juz: final juz?, surah: _) => _JuzHeading(juz),
              (juz: _, surah: final surah?) => _SurahRow(
                surah: surah,
                current: surah.number == current,
              ),
              _ => const SizedBox.shrink(),
            },
          ),
        );
        return Column(
          children: [
            if (largeText)
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: box.maxHeight * .68),
                child: SingleChildScrollView(
                  primary: false,
                  child: block(lines: box.maxHeight >= _linesFrom),
                ),
              )
            else
              block(),
            Expanded(child: list),
          ],
        );
      },
    );
  }
}

class _JuzHeading extends StatelessWidget {
  const _JuzHeading(this.juz);

  final int juz;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 9, 20, 3),
    child: Text(
      PendingS.of(context).head_juz(juz.toLocalized(context)),
      semanticsLabel: PendingS.of(context).head_juz(juz.toLocalized(context)),
      style: AppType.heading.copyWith(
        fontSize: AppType.label.fontSize,
        color: context.furqan.ink2,
      ),
    ),
  );
}

class _SurahRow extends StatelessWidget {
  const _SurahRow({required this.surah, required this.current});

  final SurahEntity surah;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final c = context.furqan;
    final number = surah.number;
    final name = surahDisplayName(context, number);
    final playing = context.select((PlaybackCubit p) {
      final at = p.state.displayedAyah;
      return at?.surah == number ? at!.realAyah : null;
    });
    final sounding = context.select((PlaybackCubit p) => p.state.isSounding);
    final last = current ? context.watch<LastReadCubit>().state : null;
    final count = quran.getVerseCount(number);
    final caption = switch ((playing, last)) {
      (final ayah?, _) when sounding => s.mushafTab_reciting(
        ayah.toLocalized(context),
      ),
      (final ayah?, _) => s.mushafTab_recitingAt(ayah.toLocalized(context)),
      (_, LastRead(:final ayah?)) => s.mushafTab_place(
        ayah.realAyah.toLocalized(context),
        count.toLocalized(context),
      ),
      (_, LastRead(:final page)) => s.mushafTab_placePage(
        page.toLocalized(context),
      ),
      _ => s.places_pageOf(
        surahCaption(context, number),
        surah.pageNumber.toLocalized(context),
      ),
    };
    void open() => context.push(
      AppRouter.mushafPath,
      extra: MushafArgs(
        page: surah.pageNumber,
        openedSurah: number,
        origin: MushafOrigin.jump,
      ),
    );
    return Column(
      children: [
        ColoredBox(
          color: current || playing != null ? c.sunken : Colors.transparent,
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  container: true,
                  button: true,
                  selected: current ? true : null,
                  label: joined(context, [
                    number.toLocalized(context),
                    name,
                    caption,
                  ]),
                  excludeSemantics: true,
                  onTap: open,
                  child: AppTap(
                    key: ValueKey('surah-$number'),
                    onTap: open,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 60),
                      child: Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          20,
                          4,
                          0,
                          4,
                        ),
                        child: Row(
                          spacing: 14,
                          children: [
                            ConstrainedBox(
                              constraints: const BoxConstraints(minWidth: 30),
                              child: AppText(
                                number.toLocalized(context),
                                role: TextRole.row,
                                color: c.ink2,
                                align: TextAlign.center,
                              ),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  AppText(name, role: TextRole.heading),
                                  Row(
                                    spacing: 7,
                                    children: [
                                      if (playing != null)
                                        Container(
                                          width: 9,
                                          height: 9,
                                          decoration: BoxDecoration(
                                            color: sounding ? c.now : c.ink,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      Expanded(
                                        child: AppText(
                                          caption,
                                          role: TextRole.caption,
                                          color: playing == null
                                              ? c.ink2
                                              : c.ink,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (playing == null)
                AppIconButton(
                  AppIcons.play,
                  key: ValueKey('surah-play-$number'),
                  label: s.mushafTab_play(name),
                  onPressed: () => context.read<PlaybackCubit>().playRange(
                    start: AyahIdentifier(surah: number, ayah: 1),
                    end: AyahIdentifier(surah: number, ayah: count),
                  ),
                )
              else
                const SizedBox(width: 48),
              const SizedBox(width: 8),
            ],
          ),
        ),
        const RowDivider(),
      ],
    );
  }
}
