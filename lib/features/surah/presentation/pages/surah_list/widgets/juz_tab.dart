import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_icon_button.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/controls/app_tap.dart';
import 'package:quran_app/core/widgets/icons/app_icons.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/bookmarks/presentation/utils/place_labels.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/surah/domain/entities/last_read.dart';
import 'package:quran_app/features/surah/presentation/cubit/last_read/last_read_cubit.dart';
import 'package:quran_app/features/surah/presentation/pages/surah_list/widgets/tab_scroll.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_args.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_index.dart';
import 'package:quran_app/core/widgets/layout/ease_size.dart';

int? _quarterOf(LastRead? last) => last == null
    ? null
    : last.ayah == null
    ? MushafIndex.quarters.lastIndexWhere((q) => q.page <= last.page)
    : MushafIndex.quarterOf(
        AyahIdentifier(surah: last.ayah!.surah, ayah: last.ayah!.realAyah),
      );

int? _juzOf(LastRead? last) => switch (_quarterOf(last)) {
  null => null,
  final quarter => quarter ~/ quartersPerJuz + 1,
};

class JuzTab extends StatefulWidget {
  const JuzTab({super.key, required this.active});

  final bool active;

  @override
  State<JuzTab> createState() => _JuzTabState();
}

class _JuzTabState extends State<JuzTab>
    with AutomaticKeepAliveClientMixin, TabScroll {
  late int? _reading = _juzOf(context.read<LastReadCubit>().state);
  late int? _open = _reading;
  final _row = GlobalKey();

  @override
  bool get wantKeepAlive => true;

  @override
  bool get active => widget.active;

  @override
  void initState() {
    super.initState();
    _toReading();
  }

  void _toReading() => WidgetsBinding.instance.addPostFrameCallback((_) {
    final row = _row.currentContext?.findRenderObject();
    if (row != null) scroll.position.ensureVisible(row);
  });

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final last = context.watch<LastReadCubit>().state;
    final reading = _quarterOf(last);
    return BlocListener<LastReadCubit, LastRead?>(
      listenWhen: (_, last) => _juzOf(last) != _reading,
      listener: (_, last) {
        setState(() => _open = _reading = _juzOf(last));
        _toReading();
      },
      child: SingleChildScrollView(
        key: ValueKey('juz-list-$_reading'),
        controller: scroll,
        primary: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var juz = 1; juz <= 30; juz++) ...[
              _JuzRow(
                key: juz == _reading ? _row : null,
                juz: juz,
                open: _open == juz,
                onToggle: () =>
                    setState(() => _open = _open == juz ? null : juz),
              ),
              const RowDivider(),
              EaseSize(
                child: _open == juz
                    ? _Quarters(juz: juz, reading: reading, last: last)
                    : const SizedBox(width: double.infinity),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _JuzRow extends StatelessWidget {
  const _JuzRow({
    super.key,
    required this.juz,
    required this.open,
    required this.onToggle,
  });

  final int juz;
  final bool open;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final c = context.furqan;
    final start = MushafIndex.juzStart(juz);
    final number = juz.toLocalized(context);
    final title = s.head_juz(number);
    final caption = s.mushafTab_span(
      ayahPlace(context, start.start),
      ayahPlace(context, MushafIndex.juzEnd(juz)),
      start.page.toLocalized(context),
    );
    void go() => context.push(
      AppRouter.mushafPath,
      extra: MushafArgs(page: start.page, origin: MushafOrigin.jump),
    );
    return ColoredBox(
      color: open ? c.sunken : Colors.transparent,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              container: true,
              button: true,
              label: joined(context, [title, caption]),
              excludeSemantics: true,
              onTap: go,
              child: AppTap(
                key: ValueKey('juz-$juz'),
                onTap: go,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 64),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(20, 6, 0, 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AppText(title, role: TextRole.heading),
                        AppText(caption, role: TextRole.caption, color: c.ink2),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          MergeSemantics(
            child: Semantics(
              expanded: open,
              child: AppIconButton(
                open ? AppIcons.up : AppIcons.down,
                key: ValueKey('juz-toggle-$juz'),
                label: s.mushafTab_openJuz(number),
                onPressed: onToggle,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
    );
  }
}

class _Quarters extends StatelessWidget {
  const _Quarters({
    required this.juz,
    required this.reading,
    required this.last,
  });

  final int juz;
  final int? reading;
  final LastRead? last;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final c = context.furqan;
    final first = (juz - 1) * quartersPerJuz;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.sunken,
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 2, 0, 8),
        child: Column(
          children: [
            for (var i = first; i < first + quartersPerJuz; i++)
              _QuarterRow(
                quarter: MushafIndex.quarters[i],
                hizbStart: i % 4 == 0,
                label: switch (i % 4) {
                  0 => s.reader_hizb((i ~/ 4 + 1).toLocalized(context)),
                  1 => s.mushafTab_quarter,
                  2 => s.mushafTab_half,
                  _ => s.mushafTab_three,
                },
                reading: i != reading
                    ? null
                    : last?.ayah == null
                    ? s.mushaf_pageNumber(last!.page.toLocalized(context))
                    : ayahPlace(context, last!.ayah!),
              ),
          ],
        ),
      ),
    );
  }
}

class _QuarterRow extends StatelessWidget {
  const _QuarterRow({
    required this.quarter,
    required this.hizbStart,
    required this.label,
    required this.reading,
  });

  final Quarter quarter;
  final bool hizbStart;
  final String label;
  final String? reading;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final c = context.furqan;
    final place = ayahPlace(context, quarter.start);
    final page = s.mushaf_pageNumber(quarter.page.toLocalized(context));
    final here = reading == null ? null : s.mushafTab_here(reading!);
    void go() => context.push(
      AppRouter.mushafPath,
      extra: MushafArgs.focus(quarter.start),
    );
    final name = AppText(
      label,
      weight: hizbStart ? FontWeight.w700 : FontWeight.w500,
      color: hizbStart ? c.ink : c.ink2,
    );
    final start = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        AppText(place, weight: FontWeight.w600),
        if (here != null) AppText(here, role: TextRole.caption, color: c.ink2),
      ],
    );
    final at = AppText(page, color: c.ink2);
    return Semantics(
      button: true,
      label: joined(context, [label, place, here, page]),
      excludeSemantics: true,
      onTap: go,
      child: AppTap(
        key: ValueKey('quarter-${quarter.start.surah}:${quarter.start.ayah}'),
        onTap: go,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.gutter,
              vertical: 4,
            ),
            child: context.largeText
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [name, start, at],
                  )
                : Row(
                    spacing: 12,
                    children: [
                      SizedBox(width: 96, child: name),
                      Expanded(child: start),
                      at,
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
