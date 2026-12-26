import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/di/service_locator.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/localization/counted.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_icon_button.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/layout/app_page.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_place.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_local_hadith_texts.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/hadith_places_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/hadith_text_size_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/kitab_reader_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_grades.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_names.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_routes.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/book_offline_view.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/filter_sheet.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/hadith_dock.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/hadith_scope.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/hadith_title.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/kitab_hadith.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/loading_stopped.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/text_size_panel.dart';

class KitabPage extends StatelessWidget {
  const KitabPage({
    super.key,
    required this.args,
    this.grades = showHadithGrades,
  });

  final KitabArgs args;
  final bool grades;

  @override
  Widget build(BuildContext context) {
    final book = sl<GetHadithBook>()(args.bookSlug);
    if (book == null) {
      return AppPage(
        title: hadithBookTitle(context, args.bookSlug),
        child: const SizedBox.shrink(),
      );
    }
    final kitabId = book.kitab(args.kitabId)?.id;
    return HadithScope(
      child: BlocProvider(
        create: (_) => KitabReaderCubit(book: book, loadTexts: sl())
          ..open(
            kitabId: kitabId,
            number: args.number,
            grade: canFilter(book, grades: grades) ? args.grade : null,
          ),
        child: _Reader(
          book: book,
          filter: (
            kitabId: kitabId,
            grade: canFilter(book, grades: grades) ? args.grade : null,
          ),
          grades: canFilter(book, grades: grades),
        ),
      ),
    );
  }
}

class _Reader extends StatefulWidget {
  const _Reader({
    required this.book,
    required this.filter,
    required this.grades,
  });

  final HadithBook book;
  final HadithFilter filter;
  final bool grades;

  @override
  State<_Reader> createState() => _ReaderState();
}

class _ReaderState extends State<_Reader> {
  static const _settle = Duration(milliseconds: 400);
  static const _centre = ValueKey('from here on');

  late final HadithPlacesCubit _places;
  late final KitabReaderCubit _cubit;
  final _seen = _Seen();
  final _view = GlobalKey();
  final _current = ValueNotifier<HadithEntry?>(null);
  late HadithFilter _filter = widget.filter;
  Timer? _saving;
  var _sizing = false;
  var _scrolled = false;

  HadithBook get book => widget.book;

  @override
  void initState() {
    super.initState();
    _places = context.read();
    _cubit = context.read();
  }

  @override
  void dispose() {
    if (_saving?.isActive ?? false) _save();
    _saving?.cancel();
    _current.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;
    if (notification is ScrollUpdateNotification) _scrolled = true;
    _look();
    if (_scrolled) {
      _saving?.cancel();
      _saving = Timer(_settle, _save);
    }
    return false;
  }

  void _look() {
    final view = _view.currentContext?.findRenderObject();
    if (view is! RenderBox || !view.hasSize) return;
    final top = _seen.firstBelow(view, AppSpace.s6);
    _current.value = _seen.headerIsVisible(view) || top == null
        ? null
        : _cubit.state.entries.elementAtOrNull(top);
  }

  void _save() {
    _saving?.cancel();
    final view = _view.currentContext?.findRenderObject();
    final top = view is RenderBox && view.attached
        ? _seen.firstBelow(view, AppSpace.s6)
        : _seen.last;
    final entry = top == null
        ? null
        : _cubit.state.entries.elementAtOrNull(top);
    if (entry == null) return;
    _places.keep(
      HadithPlace(
        bookSlug: book.slug,
        kitabId: entry.kitabId,
        number: entry.number,
      ),
    );
  }

  void _keepInView() {
    final view = _view.currentContext?.findRenderObject();
    if (view is! RenderBox || !view.hasSize) return;
    final at = _seen.firstBelow(view, AppSpace.s6);
    final before = at == null ? null : _seen.rectOf(at, view);
    if (before == null || _seen.headerIsVisible(view)) return;
    final entry = _cubit.state.entries.elementAtOrNull(at!);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !view.attached) return;
      final now = _seen.rectOf(at, view);
      if (now == null) return _reopen(number: entry?.number);
      final scroll = PrimaryScrollController.maybeOf(context);
      if (scroll == null || !scroll.hasClients) return;
      final read = before.top < 0 ? before.top / before.height : 0;
      final top = before.top < 0 ? read * now.height : before.top;
      final position = scroll.position;
      position.jumpTo(
        (position.pixels + now.top - top).clamp(
          position.minScrollExtent,
          position.maxScrollExtent,
        ),
      );
    });
  }

  void _choose(HadithFilter filter) {
    final reading = filter.kitabId == _filter.kitabId ? _current.value : null;
    setState(() => _filter = filter);
    _reopen(number: reading?.number);
  }

  void _reopen({String? number}) {
    _scrolled = false;
    _current.value = null;
    _cubit.open(kitabId: _filter.kitabId, number: number, grade: _filter.grade);
  }

  Future<void> _openHadith(HadithEntry entry) async {
    if (_scrolled) _save();
    await context.push(
      AppRouter.hadithPath,
      extra: HadithArgs(
        bookSlug: book.slug,
        number: entry.number,
        hadith: _cubit.state.texts[entry.number],
        grade: _filter.grade,
        reading: true,
      ),
    );
    if (!mounted) return;
    final place = _places.state.byBook[book.slug];
    if (place == null || place.number == entry.number) return;
    final last = book.entryOf(place.number);
    if (last == null || book.positionOf(last) == book.positionOf(entry)) return;
    final before =
        _cubit.state.isEmpty ||
        book.positionOf(last) < book.positionOf(_cubit.state.entries.first);
    if (before) {
      setState(() => _filter = (kitabId: last.kitabId, grade: _filter.grade));
    }
    _reopen(number: last.number);
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final offline = context.select(
      (KitabReaderCubit cubit) => _isUnavailable(cubit.state),
    );
    return PopScope(
      canPop: !_sizing || offline,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) setState(() => _sizing = false);
      },
      child: BlocBuilder<KitabReaderCubit, KitabReaderState>(
        builder: (context, state) {
          return ValueListenableBuilder(
            valueListenable: _current,
            builder: (context, current, child) => AppPage(
              title: switch (current) {
                null => null,
                final entry => switch (book.kitabOf(entry)) {
                  null => null,
                  final kitab => kitabLabel(context, kitab),
                },
              },
              subtitle: current == null
                  ? null
                  : s.hadith_join(
                      hadithBookTitle(context, book.slug),
                      hadithInline(context, current.number),
                    ),
              actions: [
                if (widget.grades && !offline) ...[
                  AppIconButton(
                    AppIcons.search,
                    label: s.common_search,
                    onPressed: () => searchHadith(context, book.slug),
                  ),
                  AppIconButton(
                    AppIcons.textSize,
                    label: s.hadith_textSize,
                    onPressed: () => setState(() => _sizing = !_sizing),
                  ),
                ],
              ],
              bottom: offline
                  ? null
                  : _sizing
                  ? TextSizePanel(
                      onClose: () => setState(() => _sizing = false),
                    )
                  : _dock(context),
              child: child!,
            ),
            child: offline
                ? BookOfflineView(
                    book: book,
                    failure: state.failure!,
                    onRetry: _cubit.loadNext,
                  )
                : NotificationListener<ScrollMetricsNotification>(
                    onNotification: (_) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) _look();
                      });
                      return false;
                    },
                    child: NotificationListener<ScrollNotification>(
                      onNotification: _onScroll,
                      child: BlocListener<HadithTextSizeCubit, HadithTextSize>(
                        listener: (_, _) => _keepInView(),
                        child: KeyedSubtree(key: _view, child: _text(state)),
                      ),
                    ),
                  ),
          );
        },
      ),
    );
  }

  bool _isUnavailable(KitabReaderState state) =>
      !state.hasTexts &&
      state.failure is NetworkFailure &&
      !sl<GetLocalHadithTexts>().anyOf(book.slug);

  Widget _dock(BuildContext context) {
    final s = PendingS.of(context);
    if (widget.grades) {
      return HadithDock(
        child: Row(
          spacing: 8,
          children: [
            Expanded(
              child: GradeChips(
                book: book,
                filter: _filter,
                onChanged: _choose,
              ),
            ),
            AppIconButton(
              AppIcons.sliders,
              label: s.hadith_filter,
              tonal: true,
              onPressed: () => showFilterSheet(
                context,
                book: book,
                filter: _filter,
                onChanged: _choose,
              ),
            ),
          ],
        ),
      );
    }
    return HadithDock(
      quiet: true,
      padding: const EdgeInsets.fromLTRB(14, 2, 14, 0),
      child: DockActions(
        children: [
          DockAction(
            icon: AppIcons.list,
            label: s.hadith_contents,
            onTap: () => openHadithContents(context, book.slug),
          ),
          DockAction(
            icon: AppIcons.search,
            label: s.common_search,
            onTap: () => searchHadith(context, book.slug),
          ),
          DockAction(
            icon: AppIcons.textSize,
            label: s.hadith_textSize,
            onTap: () => setState(() => _sizing = true),
          ),
        ],
      ),
    );
  }

  Widget _text(KitabReaderState state) {
    final KitabReaderState(:anchor, :start, :end) = state;
    if (!state.hasTexts) return _withoutTexts(state);
    final fromStart = anchor == 0;
    return CustomScrollView(
      key: ValueKey(state.opening),
      primary: true,
      center: _centre,
      slivers: [
        SliverList.builder(
          itemCount: fromStart ? 0 : anchor - start + 1,
          itemBuilder: (context, index) => index < anchor - start
              ? _hadith(state, anchor - 1 - index)
              : _before(state),
        ),
        SliverList.builder(
          key: _centre,
          itemCount: (fromStart ? 1 : 0) + end - anchor + 1,
          itemBuilder: (context, index) {
            final at = anchor + index - (fromStart ? 1 : 0);
            if (at < anchor) return _header(state);
            return at < end ? _hadith(state, at) : _after(state);
          },
        ),
      ],
    );
  }

  Widget _withoutTexts(KitabReaderState state) {
    final s = PendingS.of(context);
    return ListView(
      primary: true,
      children: [
        _header(state),
        if (state.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s7),
            child: Column(
              spacing: 4,
              children: [
                AppText(s.hadith_filterEmpty),
                AppButton(
                  s.hadith_clearFilter,
                  kind: AppButtonKind.text,
                  onPressed: () =>
                      _choose((kitabId: _filter.kitabId, grade: null)),
                ),
              ],
            ),
          )
        else if (state.failure case final failure?)
          LoadingStopped(
            title: s.hadith_loadFailed,
            message: failure.message,
            failure: failure,
            onRetry: _cubit.loadNext,
          )
        else
          for (var i = 0; i < 4; i++) KitabHadithSkeleton(lines: 5 - i % 2),
      ],
    );
  }

  Widget _header(KitabReaderState state) {
    final kitab = book.kitab(_filter.kitabId);
    final title = hadithBookTitle(context, book.slug);
    return _SeenHeader(
      seen: _seen,
      child: kitab == null
          ? HadithTitle.book(
              title,
              lines: [
                joined(context, [
                  Counted.book.of(context, book.kutub.length),
                  countedHadith(
                    context,
                    book.countOf(grade: state.grade),
                    state.grade,
                  ),
                ]),
              ],
            )
          : HadithTitle(
              kitabName(context, kitab),
              label: kitabLabel(context, kitab),
              lines: [
                if (kitab.number == 0)
                  joined(context, [title, _count(kitab, state)])
                else
                  PendingS.of(context).hadith_kitabLine(
                    title,
                    digits(context, kitab.number),
                    _count(kitab, state),
                  ),
              ],
            ),
    );
  }

  String _count(Kitab kitab, KitabReaderState state) {
    final all = Counted.hadith.of(context, kitab.count);
    if (state.grade == null) return all;
    final shown = kitab.countOf(state.grade);
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    return PendingS.of(context).hadith_shownOf(
      arabic ? Counted.hadith.of(context, shown) : '$shown',
      arabic ? digits(context, kitab.count) : all,
    );
  }

  Widget _hadith(KitabReaderState state, int at) {
    final entry = state.entries[at];
    final opens = at > 0 && state.entries[at - 1].kitabId != entry.kitabId;
    return _SeenHadith(
      key: ValueKey(entry.number),
      seen: _seen,
      index: at,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (opens)
            if (book.kitabOf(entry) case final kitab?)
              _KitabBreak(
                name: kitabLabel(context, kitab),
                count: _count(kitab, state),
              ),
          KitabHadith(
            entry: entry,
            text: state.texts[entry.number]?.arabicHadith,
            grade: widget.grades && entry.grade != null
                ? gradeName(context, entry.grade)
                : null,
            divided: at > 0 && !opens,
            onTap: () => _openHadith(entry),
          ),
        ],
      ),
    );
  }

  Widget _before(KitabReaderState state) {
    final s = PendingS.of(context);
    if (state.reachedStart) return _header(state);
    if (state.failureBefore case final failure?) {
      return LoadingStopped(
        title: s.hadith_loadStoppedBefore(
          firstNumber(context, state.entries[state.start].number),
        ),
        message: '${failure.message} ${s.hadith_loadKept}',
        failure: failure,
        onRetry: _cubit.loadBefore,
      );
    }
    return _WhenSeen(
      key: ValueKey('before ${state.start}'),
      onSeen: _cubit.loadBefore,
      child: const KitabHadithSkeleton(),
    );
  }

  Widget _after(KitabReaderState state) {
    final s = PendingS.of(context);
    if (state.reachedEnd) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s7),
        child: AppText(
          s.hadith_bookEnd(hadithBookTitle(context, book.slug)),
          align: TextAlign.center,
          color: context.furqan.ink2,
        ),
      );
    }
    if (state.failure case final failure?) {
      return LoadingStopped(
        title: s.hadith_loadStopped(
          digits(context, state.entries[state.end - 1].numbers.last),
        ),
        message: '${failure.message} ${s.hadith_loadKept}',
        failure: failure,
        onRetry: _cubit.loadNext,
      );
    }
    return _WhenSeen(
      key: ValueKey('after ${state.end}'),
      onSeen: _cubit.loadNext,
      child: const KitabHadithSkeleton(),
    );
  }
}

class _KitabBreak extends StatelessWidget {
  const _KitabBreak({required this.name, required this.count});

  final String name;
  final String count;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpace.gutter,
      AppSpace.s7,
      AppSpace.gutter,
      8,
    ),
    child: MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(name, role: TextRole.title, heading: true),
          AppText(count, role: TextRole.caption, color: context.furqan.ink2),
        ],
      ),
    ),
  );
}

class _WhenSeen extends StatefulWidget {
  const _WhenSeen({super.key, required this.onSeen, required this.child});

  final VoidCallback onSeen;
  final Widget child;

  @override
  State<_WhenSeen> createState() => _WhenSeenState();
}

class _WhenSeenState extends State<_WhenSeen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onSeen();
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _Seen {
  final _hadith = <_SeenHadithState>{};
  _SeenHeaderState? _header;
  int? last;

  Rect? _rect(State state, RenderBox view) {
    if (!state.mounted) return null;
    final box = state.context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero, ancestor: view) & box.size;
  }

  Rect? rectOf(int index, RenderBox view) {
    for (final state in _hadith) {
      if (state.widget.index == index) return _rect(state, view);
    }
    return null;
  }

  int? firstBelow(RenderBox view, double line) {
    int? first;
    for (final state in _hadith) {
      final bottom = _rect(state, view)?.bottom;
      if (bottom == null || bottom <= line) continue;
      final index = state.widget.index;
      if (first == null || index < first) first = index;
    }
    return last = first ?? last;
  }

  bool headerIsVisible(RenderBox view) {
    final header = _header;
    final bottom = header == null ? null : _rect(header, view)?.bottom;
    return bottom != null && bottom > AppSpace.s6;
  }
}

class _SeenHadith extends StatefulWidget {
  const _SeenHadith({
    super.key,
    required this.seen,
    required this.index,
    required this.child,
  });

  final _Seen seen;
  final int index;
  final Widget child;

  @override
  State<_SeenHadith> createState() => _SeenHadithState();
}

class _SeenHadithState extends State<_SeenHadith> {
  @override
  void initState() {
    super.initState();
    widget.seen._hadith.add(this);
  }

  @override
  void dispose() {
    widget.seen._hadith.remove(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _SeenHeader extends StatefulWidget {
  const _SeenHeader({required this.seen, required this.child});

  final _Seen seen;
  final Widget child;

  @override
  State<_SeenHeader> createState() => _SeenHeaderState();
}

class _SeenHeaderState extends State<_SeenHeader> {
  @override
  void initState() {
    super.initState();
    widget.seen._header = this;
  }

  @override
  void dispose() {
    if (widget.seen._header == this) widget.seen._header = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
