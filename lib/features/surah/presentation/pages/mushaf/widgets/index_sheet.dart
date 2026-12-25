import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/controls/search_field.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/layout/app_sheet.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/bookmarks/domain/entities/fasil_slot.dart';
import 'package:quran_app/features/bookmarks/presentation/cubit/fasil_cubit.dart';
import 'package:quran_app/features/bookmarks/presentation/utils/fasil_colors.dart';
import 'package:quran_app/features/bookmarks/presentation/utils/place_labels.dart';
import 'package:quran_app/features/surah/presentation/pages/mushaf/widgets/mushaf_line.dart';
import 'package:quran_app/features/surah/presentation/utils/menu_query.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_index.dart';
import 'package:quran_app/features/surah/presentation/utils/surah_caption.dart';
import 'package:quran_app/features/surah/presentation/widgets/anchored_list.dart';

sealed class IndexTarget {
  const IndexTarget();
}

final class IndexPage extends IndexTarget {
  const IndexPage(this.page);

  final int page;
}

final class IndexSearch extends IndexTarget {
  const IndexSearch(this.query);

  final String query;
}

abstract final class IndexSheet {
  static Future<IndexTarget?> show(
    BuildContext context, {
    required int page,
    int? surah,
  }) => showAppSheet(
    context,
    builder: (context) => AppSheet(
      title: PendingS.of(context).reader_index,
      scrolls: false,
      child: SizedBox(
        height: 630,
        child: IndexBody(
          page: page,
          surah: surah,
          onChosen: (target) => Navigator.pop(context, target),
        ),
      ),
    ),
  );
}

class IndexBody extends StatefulWidget {
  const IndexBody({
    super.key,
    required this.page,
    this.surah,
    required this.onChosen,
  });

  final int page;
  final int? surah;
  final ValueChanged<IndexTarget> onChosen;

  @override
  State<IndexBody> createState() => _IndexBodyState();
}

class _IndexBodyState extends State<IndexBody> {
  final _query = TextEditingController();
  final _stay = GlobalKey();
  int? _pick;
  bool _dragging = false;

  @override
  void didUpdateWidget(IndexBody old) {
    super.didUpdateWidget(old);
    if (old.page != widget.page) _pick = null;
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  int get _surah => widget.surah ?? MushafIndex.surahOn(widget.page);

  int _surahAt(int page) =>
      page == widget.page ? _surah : MushafIndex.surahOn(page);

  void _go(int page) {
    FocusManager.instance.primaryFocus?.unfocus();
    widget.onChosen(IndexPage(page));
  }

  void _cancel() => setState(() {
    _dragging = false;
    _pick = null;
  });

  void _release(Offset at) {
    if (!_dragging) return;
    final box = _stay.currentContext?.findRenderObject() as RenderBox?;
    final over =
        box != null && (box.localToGlobal(Offset.zero) & box.size).contains(at);
    final pick = _pick;
    setState(() => _dragging = false);
    if (over || pick == null || pick == widget.page) return _cancel();
    _go(pick);
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final page = _pick ?? widget.page;
    final query = resolveMenuQuery(_query.text);
    final target = query is MenuQueryTarget ? query.page : null;
    final go = target ?? (_dragging ? null : _pick);
    return LayoutBuilder(
      builder: (context, box) {
        final tight = box.maxHeight < 300;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!tight || _dragging) ...[
              const SizedBox(height: 8),
              _label(context, page),
              MushafLine(
                page: page,
                flags: _flags(context),
                spoken: (page) => joined(context, [
                  _place(context, page),
                  s.head_juz(MushafIndex.juzOn(page).toLocalized(context)),
                ]),
                onMove: (page) => setState(() {
                  _dragging = true;
                  _pick = page;
                }),
                onRelease: _release,
                onStep: (page) => setState(() => _pick = page),
              ),
            ],
            if (_dragging)
              Expanded(
                child: Center(
                  child: AppButton(
                    s.index_stay(widget.page.toLocalized(context)),
                    key: _stay,
                    kind: AppButtonKind.tonal,
                    onPressed: _cancel,
                  ),
                ),
              )
            else ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
                child: Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: SearchField(
                        controller: _query,
                        hint: s.index_field,
                        onChanged: (_) => setState(() {}),
                        onSubmitted: (_) {
                          if (target != null) _go(target);
                        },
                      ),
                    ),
                    AppButton(
                      s.menu_go,
                      key: const ValueKey('index-go'),
                      small: true,
                      onPressed: go == null ? null : () => _go(go),
                    ),
                  ],
                ),
              ),
              Expanded(child: _below(context, query)),
            ],
          ],
        );
      },
    );
  }

  String _place(BuildContext context, int page) =>
      PendingS.of(context).index_surahLine(
        surahDisplayName(context, _surahAt(page)),
        page.toLocalized(context),
      );

  Widget _label(BuildContext context, int page) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
    child: Semantics(
      liveRegion: _dragging,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        spacing: 12,
        children: [
          Expanded(
            child: AppText(
              _place(context, page),
              key: const ValueKey('index-live'),
              role: TextRole.row,
              weight: FontWeight.w700,
            ),
          ),
          AppText(
            PendingS.of(
              context,
            ).head_juz(MushafIndex.juzOn(page).toLocalized(context)),
            weight: FontWeight.w600,
            color: context.furqan.ink2,
          ),
        ],
      ),
    ),
  );

  List<LineFlag> _flags(BuildContext context) {
    final state = context.watch<FasilCubit>().state;
    final c = context.furqan;
    return [
      for (final slot in FasilSlot.values)
        if (state.slots[slot] case final place?)
          (
            name: flagName(markerName(context, state, slot)),
            page: place.page,
            color: slot.color(c),
            onColor: slot.onColor(c),
            onTap: () => _go(place.page),
          ),
    ];
  }

  Widget _below(BuildContext context, MenuQuery query) {
    final s = PendingS.of(context);
    if (query case MenuQueryTarget(:final page, :final surah, :final juz)) {
      return Align(
        alignment: Alignment.topCenter,
        child: AppRow(
          key: const ValueKey('index-match'),
          title: s.index_match(
            surahDisplayName(context, surah),
            page.toLocalized(context),
            juz.toLocalized(context),
          ),
          chevron: true,
          onTap: () => _go(page),
        ),
      );
    }
    if (query is MenuQueryNone && _query.text.trim().isNotEmpty) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        child: Column(
          spacing: 12,
          children: [
            Semantics(
              liveRegion: true,
              child: AppText(s.index_noSurah, role: TextRole.label),
            ),
            AppButton(
              s.index_searchQuran,
              key: const ValueKey('index-search'),
              kind: AppButtonKind.tonal,
              icon: AppIcons.search,
              onPressed: () => widget.onChosen(IndexSearch(_query.text.trim())),
            ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (query is MenuQueryOutOfRange)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
            child: Semantics(
              liveRegion: true,
              child: AppText(
                s.index_range,
                role: TextRole.caption,
                weight: FontWeight.w600,
                color: context.furqan.bad,
              ),
            ),
          ),
        Expanded(
          child: _Lists(page: widget.page, surah: _surah, onPage: _go),
        ),
      ],
    );
  }
}

class _Lists extends StatelessWidget {
  const _Lists({required this.page, required this.surah, required this.onPage});

  final int page;
  final int surah;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final juz = MushafIndex.juzOn(page);
    String at(int page) => s.mushaf_pageNumber(page.toLocalized(context));
    String value(int page, {required bool current}) =>
        current ? joined(context, [s.index_current, at(page)]) : at(page);
    return DefaultTabController(
      length: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TabBar(
            tabs: [
              Tab(text: s.index_surahs),
              Tab(text: s.index_juz),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                AnchoredList(
                  key: ValueKey('index-surahs-$surah'),
                  count: 114,
                  anchor: math.max(0, surah - 3),
                  fills: true,
                  itemBuilder: (context, i) {
                    final first = quran.getPageNumber(i + 1, 1);
                    return Column(
                      children: [
                        AppRow(
                          key: ValueKey('index-surah-${i + 1}'),
                          number: (i + 1).toLocalized(context),
                          title: surahDisplayName(context, i + 1),
                          subtitle: surahCaption(context, i + 1),
                          kufic: true,
                          selected: surah == i + 1,
                          value: value(first, current: surah == i + 1),
                          onTap: () => onPage(first),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpace.gutter,
                            vertical: 6,
                          ),
                        ),
                        const RowDivider(inset: AppSpace.gutter),
                      ],
                    );
                  },
                ),
                AnchoredList(
                  key: ValueKey('index-juz-list-$juz'),
                  count: 30,
                  anchor: math.max(0, juz - 3),
                  fills: true,
                  itemBuilder: (context, i) {
                    final start = MushafIndex.juzStart(i + 1);
                    return Column(
                      children: [
                        AppRow(
                          key: ValueKey('index-juz-${i + 1}'),
                          title: s.head_juz((i + 1).toLocalized(context)),
                          subtitle: ayahPlace(context, start.start),
                          kufic: true,
                          selected: juz == i + 1,
                          value: value(start.page, current: juz == i + 1),
                          onTap: () => onPage(start.page),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpace.gutter,
                            vertical: 6,
                          ),
                        ),
                        const RowDivider(inset: AppSpace.gutter),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
