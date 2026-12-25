import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/di/service_locator.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_chip.dart';
import 'package:quran_app/core/widgets/controls/app_icon_button.dart';
import 'package:quran_app/core/widgets/feedback/app_snack.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/layout/app_page.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_bookmark.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_place.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_hadith_book.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/hadith_bookmark_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/hadith_page_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/hadith_places_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/hadith_text_size_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_grades.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_names.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_routes.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/hadith_dock.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/hadith_scope.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/hadith_text.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/kitab_line.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/hadith_lines.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/step_button.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/text_size_panel.dart';
import 'package:share_plus/share_plus.dart';

class HadithPage extends StatelessWidget {
  const HadithPage({
    super.key,
    required this.args,
    this.grades = showHadithGrades,
  });

  final HadithArgs args;
  final bool grades;

  @override
  Widget build(BuildContext context) => HadithScope(
    child: BlocProvider(
      create: (_) => HadithPageCubit(
        bookSlug: args.bookSlug,
        book: sl<GetHadithBook>()(args.bookSlug),
        getHadith: sl(),
        number: args.number,
        hadith: args.hadith,
        grade: grades ? args.grade : null,
      )..load(),
      child: _Hadith(reading: args.reading, grades: grades),
    ),
  );
}

class _Hadith extends StatefulWidget {
  const _Hadith({required this.reading, required this.grades});

  final bool reading;
  final bool grades;

  @override
  State<_Hadith> createState() => _HadithState();
}

typedef _Shape = ({
  String number,
  bool written,
  bool whole,
  double width,
  double line,
});

class _HadithState extends State<_Hadith> {
  static const _swipe = 300.0;
  static const _lineHeight = 58.0;

  late final _cubit = context.read<HadithPageCubit>();
  var _sizing = false;
  var _translating = false;
  double? _read;
  _Shape? _shape;
  var _returns = false;

  HadithBook? get book => _cubit.book;

  @override
  void initState() {
    super.initState();
    _keepPlace(_cubit.state);
  }

  void _keepPlace(HadithPageState state) {
    final entry = state.entry;
    if (!widget.reading || entry == null) return;
    context.read<HadithPlacesCubit>().keep(
      HadithPlace(
        bookSlug: _cubit.bookSlug,
        kitabId: entry.kitabId,
        number: entry.number,
      ),
    );
  }

  void _onSwipe(DragEndDetails details) {
    final speed = details.primaryVelocity ?? 0;
    if (speed.abs() < _swipe) return;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    speed > 0 == rtl ? _cubit.goNext() : _cubit.goPrevious();
  }

  double _extentOf(ScrollMetrics it) =>
      it.maxScrollExtent + it.viewportDimension;

  bool _onScroll(ScrollUpdateNotification it) {
    final metrics = it.metrics;
    if (metrics.axis == Axis.vertical) {
      _read = math.max(0, metrics.pixels) / _extentOf(metrics);
    }
    return false;
  }

  bool _onMetrics(ScrollMetricsNotification it) {
    final metrics = it.metrics;
    if (!_returns || metrics.axis != Axis.vertical) return false;
    _returns = false;
    Scrollable.of(it.context).position.jumpTo(
      math.min(_read! * _extentOf(metrics), metrics.maxScrollExtent),
    );
    return false;
  }

  Key _keyOf(_Shape shape) {
    if (shape != _shape) {
      final isSameText =
          shape.number == _shape?.number && shape.written == _shape?.written;
      if (!isSameText) _read = null;
      _returns = _read != null;
      _shape = shape;
    }
    return ValueKey(shape);
  }

  String _position(String book, int index, int count) {
    final s = PendingS.of(context);
    final (at, all) = (digits(context, index), digits(context, count));
    return context.largeText
        ? s.hadith_positionShort(at, all)
        : s.hadith_positionLine(book, at, all);
  }

  bool _isEnlarged(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(1) > 1.1;

  bool _isTight(BuildContext context) =>
      context.lowScreen ||
      _isEnlarged(context) &&
          MediaQuery.sizeOf(context).height <
              (_stacksSteps(context) ? 1000 : 700);

  bool _showsTranslation(HadithPageState state) =>
      _translating &&
      state.missed == null &&
      (state.hadith?.englishHadith.trim() ?? '').isNotEmpty;

  void _onState(HadithPageState state) {
    _keepPlace(state);
    if (_sizing && (state.movingTo ?? state.missed) != null) {
      setState(() => _sizing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final translation = context.select(
      (HadithPageCubit cubit) => _showsTranslation(cubit.state),
    );
    return PopScope(
      canPop: !_sizing && !translation,
      onPopInvokedWithResult: (popped, _) {
        if (popped) return;
        setState(() => _sizing ? _sizing = false : _translating = false);
      },
      child: BlocConsumer<HadithPageCubit, HadithPageState>(
        listenWhen: (before, now) =>
            before.number != now.number ||
            before.movingTo != now.movingTo ||
            before.missed != now.missed,
        listener: (_, state) => _onState(state),
        builder: (context, state) {
          final entry = state.entry;
          final kitab = entry == null ? null : book?.kitabOf(entry);
          final entries = kitab == null
              ? const <HadithEntry>[]
              : book!.entriesOf(kitabId: kitab.id);
          final index = entry == null ? -1 : entries.indexOf(entry);
          final title = hadithBookTitle(context, _cubit.bookSlug);
          return LayoutBuilder(
            builder: (context, box) => AppPage(
              title: kitab == null ? title : kitabLabel(context, kitab),
              subtitle: index < 0
                  ? null
                  : _position(title, index + 1, entries.length),
              actions: [
                AppIconButton(
                  AppIcons.list,
                  label: s.hadith_bookContents,
                  onPressed: () => openHadithContents(context, _cubit.bookSlug),
                ),
                AppIconButton(
                  AppIcons.textSize,
                  label: s.hadith_textSize,
                  onPressed: () => setState(() => _sizing = !_sizing),
                ),
              ],
              bottom: _sizing
                  ? ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: context.lowScreen
                            ? box.maxHeight * .4
                            : double.infinity,
                      ),
                      child: TextSizePanel(
                        onClose: () => setState(() => _sizing = false),
                      ),
                    )
                  : _bottom(state, box.maxHeight),
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onHorizontalDragEnd: _onSwipe,
                child: NotificationListener<ScrollMetricsNotification>(
                  onNotification: _onMetrics,
                  child: NotificationListener<ScrollUpdateNotification>(
                    onNotification: _onScroll,
                    child: _body(state, kitab, entries, index),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _body(
    HadithPageState state,
    Kitab? kitab,
    List<HadithEntry> entries,
    int index,
  ) {
    final grade = widget.grades ? state.entry?.grade : null;
    final heading = _Heading(
      number: state.entry?.number ?? state.number,
      grade: grade == null ? null : gradeName(context, grade),
      book: context.largeText
          ? hadithBookTitle(context, _cubit.bookSlug)
          : null,
    );
    final line = index < 0 || kitab == null
        ? null
        : KitabLine(kitab: kitab, entries: entries, index: index);
    final textLine = hadithLine(context);
    final text = _Text(state: state, onRetry: _cubit.load);
    final written = state.hadith?.arabicHadith.trim() ?? '';
    final tight = _isTight(context);
    return LayoutBuilder(
      builder: (context, box) {
        final scaler = MediaQuery.textScalerOf(context);
        final room =
            box.maxHeight -
            scaler.scale(
              AppType.title.fontSize! * 2 +
                  (context.largeText ? AppType.caption.fontSize! * 1.6 : 0),
            );
        final withLine = line != null && room - _lineHeight >= 2 * textLine;
        final whole = tight || room < textLine;
        final key = _keyOf((
          number: state.number,
          written: written.isNotEmpty,
          whole: whole,
          width: box.maxWidth,
          line: textLine,
        ));
        if (whole) {
          return SingleChildScrollView(
            key: key,
            primary: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!context.lowScreen) ?line,
                heading,
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.gutter,
                  ),
                  child: text,
                ),
                if (tight)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
                    child: _Steps(state),
                  ),
              ],
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (withLine) line,
            heading,
            Expanded(
              key: const ValueKey('text'),
              child: written.isEmpty
                  ? SingleChildScrollView(
                      key: key,
                      primary: false,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.gutter,
                      ),
                      child: text,
                    )
                  : HadithLines(written, key: key),
            ),
          ],
        );
      },
    );
  }

  Widget _bottom(HadithPageState state, double height) {
    final s = PendingS.of(context);
    final hadith = state.hadith;
    final english = hadith?.englishHadith.trim() ?? '';
    final tight = _isTight(context);
    final showsTranslation = _showsTranslation(state);
    final dock = _Dock(
      state: state,
      steps: !tight,
      actions: showsTranslation || tight && state.missed != null
          ? null
          : _Actions(
              state: state,
              onTranslate: english.isEmpty
                  ? null
                  : () {
                      if (state.missed != null) _cubit.forgetMissed();
                      setState(() => _translating = true);
                    },
            ),
    );
    if (!showsTranslation) return dock;
    final alone = tight && state.movingTo == null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight:
                height *
                (tight
                    ? .4
                    : _isEnlarged(context)
                    ? .3
                    : .45),
          ),
          child: LowerPanel(
            title: s.hadith_translationTitle,
            quietTitle: true,
            last: alone,
            closeLabel: s.hadith_hideTranslation,
            onClose: () => setState(() => _translating = false),
            child: _Translation(
              key: ValueKey(state.number),
              narrator: hadith!.englishNarrator.trim(),
              text: english,
            ),
          ),
        ),
        if (!alone) dock,
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading({
    required this.number,
    required this.grade,
    required this.book,
  });

  final String number;
  final String? grade;
  final String? book;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpace.gutter, 0, AppSpace.gutter, 2),
    child: Row(
      spacing: 12,
      children: [
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  hadithLabel(context, number),
                  role: TextRole.title,
                  heading: true,
                ),
                if (book case final book?)
                  AppText(
                    book,
                    role: TextRole.caption,
                    color: context.furqan.ink2,
                  ),
              ],
            ),
          ),
        ),
        if (grade case final grade?) AppTag(grade, outlined: true),
      ],
    ),
  );
}

class _Text extends StatelessWidget {
  const _Text({required this.state, required this.onRetry});

  final HadithPageState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    if (state.hadith case final hadith?) {
      return hadith.arabicHadith.trim().isEmpty
          ? _Note(s.hadith_textMissing)
          : HadithText(hadith.arabicHadith);
    }
    if (state.failure case final failure?) {
      return Semantics(
        liveRegion: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Note(s.hadith_textUnavailable, cause: failure.message),
            AppButton(
              s.common_retry,
              kind: AppButtonKind.outline,
              onPressed: onRetry,
            ),
          ],
        ),
      );
    }
    return state.loading
        ? const HadithTextSkeleton(lines: 6)
        : _Note(s.hadith_textMissing);
  }
}

class _Note extends StatelessWidget {
  const _Note(this.title, {this.cause});

  final String title;
  final String? cause;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        AppText(title, role: TextRole.row),
        if (cause case final cause?) AppText(cause, color: context.furqan.ink2),
      ],
    ),
  );
}

class _Translation extends StatelessWidget {
  const _Translation({super.key, required this.narrator, required this.text});

  final String narrator;
  final String text;

  static final _arabic = RegExp('[\u0600-\u06FF]');

  @override
  Widget build(BuildContext context) {
    final factor = context.select((HadithTextSizeCubit c) => c.state.factor);
    final style = AppType.body
        .scaled(17 / 16 * factor)
        .copyWith(
          color: context.furqan.ink,
          fontFamilyFallback: [?AppType.hadith.fontFamily],
        );
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
      child: SizedBox(
        width: double.infinity,
        child: Text.rich(
          TextSpan(
            children: [
              if (narrator.isNotEmpty && !_arabic.hasMatch(narrator))
                TextSpan(
                  text: '$narrator\n',
                  style: style.weight(FontWeight.w600),
                ),
              TextSpan(text: text),
            ],
          ),
          locale: const Locale('en'),
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.left,
          style: style,
        ),
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.state, required this.onTranslate});

  final HadithPageState state;
  final VoidCallback? onTranslate;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final hadith = state.hadith;
    final written = hadith != null && hadith.arabicHadith.trim().isNotEmpty;
    final bookmark = HadithBookmark(
      bookSlug: context.read<HadithPageCubit>().bookSlug,
      hadithNumber: state.entry?.number ?? hadith?.hadithNumber ?? state.number,
    );
    final saved = context.select(
      (HadithBookmarkCubit cubit) => cubit.state.contains(bookmark),
    );
    return DockActions(
      children: [
        DockAction(
          icon: AppIcons.language,
          label: s.hadith_translation,
          semanticsLabel: hadith != null && onTranslate == null
              ? s.hadith_noTranslation
              : null,
          dimmed: onTranslate == null,
          onTap: hadith == null
              ? null
              : onTranslate ??
                    () => showAppSnack(context, s.hadith_noTranslation),
        ),
        DockAction(
          icon: AppIcons.save,
          label: saved ? s.hadith_savedWord : s.hadith_save,
          semanticsLabel: s.hadith_save,
          selected: saved,
          onTap: () => _toggle(context, bookmark, saved: saved),
        ),
        DockAction(
          icon: AppIcons.copy,
          label: s.hadith_copy,
          onTap: written ? () => _copy(context, hadith) : null,
        ),
        DockAction(
          icon: AppIcons.share,
          label: s.hadith_share,
          onTap: written ? () => _share(context, hadith) : null,
        ),
      ],
    );
  }

  Future<void> _toggle(
    BuildContext context,
    HadithBookmark bookmark, {
    required bool saved,
  }) async {
    final done = await context.read<HadithBookmarkCubit>().toggle(
      bookmark,
      hadith: state.hadith,
    );
    if (done || !context.mounted) return;
    final s = PendingS.of(context);
    showAppSnack(context, saved ? s.hadith_removeFailed : s.hadith_saveFailed);
  }

  String _words(BuildContext context, Hadith hadith) {
    final cubit = context.read<HadithPageCubit>();
    final entry = state.entry;
    final grade = context.findAncestorWidgetOfExactType<HadithPage>()!.grades
        ? entry?.grade
        : null;
    return sharedHadith(
      context,
      bookSlug: cubit.bookSlug,
      hadith: hadith,
      kitab: entry == null ? null : cubit.book?.kitabOf(entry),
      grade: grade == null ? null : gradeName(context, grade),
    );
  }

  Future<void> _copy(BuildContext context, Hadith hadith) async {
    await Clipboard.setData(ClipboardData(text: _words(context, hadith)));
    if (!context.mounted) return;
    showAppSnack(context, PendingS.of(context).hadith_copied);
  }

  Future<void> _share(BuildContext context, Hadith hadith) async {
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null
        ? null
        : box.localToGlobal(Offset.zero) & box.size;
    try {
      await SharePlus.instance.share(
        ShareParams(text: _words(context, hadith), sharePositionOrigin: origin),
      );
    } catch (_) {
      if (!context.mounted) return;
      showAppSnack(context, PendingS.of(context).hadith_shareFailed);
    }
  }
}

bool _isWide(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= AppSpace.wide;

bool _stacksSteps(BuildContext context) =>
    !_isWide(context) && MediaQuery.textScalerOf(context).scale(1) >= 1.7;

class _Steps extends StatelessWidget {
  const _Steps(this.state);

  final HadithPageState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<HadithPageCubit>();
    Kitab? kitabAhead(HadithEntry? target) =>
        target == null || target.kitabId == state.entry?.kitabId
        ? null
        : cubit.book?.kitabOf(target);
    bool moving(HadithEntry? target) =>
        target != null && state.movingTo == target;
    final previous = StepButton(
      isNext: false,
      target: cubit.previous,
      newKitab: kitabAhead(cubit.previous),
      loading: moving(cubit.previous),
      onTap: cubit.goPrevious,
    );
    final next = StepButton(
      isNext: true,
      target: cubit.next,
      newKitab: kitabAhead(cubit.next),
      loading: moving(cubit.next),
      onTap: cubit.goNext,
    );
    return _stacksSteps(context)
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [next, previous],
          )
        : IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                Expanded(child: previous),
                Expanded(child: next),
              ],
            ),
          );
  }
}

class _Dock extends StatelessWidget {
  const _Dock({
    required this.state,
    required this.steps,
    required this.actions,
  });

  final HadithPageState state;
  final bool steps;
  final Widget? actions;

  @override
  Widget build(BuildContext context) {
    final steps = this.steps ? _Steps(state) : null;
    return HadithDock(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          if (state.missed case (:final entry, :final failure))
            _Missed(number: entry.number, failure: failure),
          if (state.movingTo case final target? when steps == null)
            AppButton(
              hadithLabel(context, target.number),
              kind: AppButtonKind.outline,
              loading: true,
              expand: true,
              onPressed: () {},
            ),
          if (_isWide(context))
            Row(
              spacing: 8,
              children: [
                if (actions case final actions?)
                  Expanded(flex: 3, child: actions),
                if (steps != null) Expanded(flex: 4, child: steps),
              ],
            )
          else ...[
            ?actions,
            ?steps,
          ],
        ],
      ),
    );
  }
}

class _Missed extends StatelessWidget {
  const _Missed({required this.number, required this.failure});

  final String number;
  final Failure failure;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final cubit = context.read<HadithPageCubit>();
    final words = Padding(
      padding: const EdgeInsetsDirectional.only(start: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(
            s.hadith_oneFailed(hadithLabel(context, number)),
            weight: FontWeight.w700,
          ),
          AppText(failure.message, role: TextRole.caption),
        ],
      ),
    );
    final retry = AppButton(
      s.common_retry,
      kind: AppButtonKind.text,
      small: true,
      onPressed: cubit.retryMove,
    );
    final close = AppIconButton(
      AppIcons.close,
      label: s.common_close,
      onPressed: cubit.forgetMissed,
    );
    return Semantics(
      container: true,
      liveRegion: true,
      child: context.largeText && !_isWide(context)
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                words,
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(child: retry),
                    close,
                  ],
                ),
              ],
            )
          : Row(
              spacing: 4,
              children: [
                Expanded(child: words),
                retry,
                close,
              ],
            ),
    );
  }
}
