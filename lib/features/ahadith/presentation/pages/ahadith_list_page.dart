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
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/controls/search_field.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/layout/app_page.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_place.dart';
import 'package:quran_app/features/ahadith/domain/services/kitab_search.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_hadith_book.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/download_book_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/hadith_places_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_names.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_routes.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/download_news.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/download_sheet.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/hadith_dock.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/hadith_scope.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/hadith_title.dart';

class AhadithListPage extends StatelessWidget {
  const AhadithListPage({super.key, required this.bookSlug});

  final String bookSlug;

  @override
  Widget build(BuildContext context) {
    final book = sl<GetHadithBook>()(bookSlug);
    return HadithScope(
      child: book == null
          ? AppPage(
              title: hadithBookTitle(context, bookSlug),
              child: const SizedBox.shrink(),
            )
          : DownloadNews(child: _Contents(book: book)),
    );
  }
}

class _Contents extends StatefulWidget {
  const _Contents({required this.book});

  final HadithBook book;

  @override
  State<_Contents> createState() => _ContentsState();
}

class _ContentsState extends State<_Contents> {
  final _query = TextEditingController();
  var _titleHidden = false;

  HadithBook get book => widget.book;

  HadithEntry get _first =>
      book.entries.firstWhere((entry) => entry.numbers.first > 0);

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification notification) {
    final hidden = notification.metrics.pixels > 64;
    if (hidden != _titleHidden) setState(() => _titleHidden = hidden);
    return false;
  }

  void _onQuery(String _) {
    setState(() {});
    final scroll = PrimaryScrollController.maybeOf(context);
    if (scroll != null && scroll.hasClients) scroll.jumpTo(0);
  }

  void _read(HadithPlace? place) => context.push(
    AppRouter.kitabPath,
    extra: KitabArgs(
      bookSlug: book.slug,
      kitabId: place?.kitabId ?? _first.kitabId,
      number: place?.number ?? _first.number,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final name = hadithBookTitle(context, book.slug);
    final place = context.select(
      (HadithPlacesCubit places) => places.state.byBook[book.slug],
    );
    final query = _query.text;
    final number = hadithNumberIn(query);
    final answer = number == null ? null : book.entryOf(number);
    final kutub = searchKutub(book.kutub, query);
    final searching = query.trim().isNotEmpty;
    final low = context.lowScreen;
    final inline =
        low &&
        (!context.largeText ||
            MediaQuery.sizeOf(context).width >= AppSpace.wide);
    final field = SearchField(
      controller: _query,
      hint: s.hadith_jumpField,
      onChanged: _onQuery,
    );
    final read = AppButton(
      place == null
          ? s.hadith_startFrom(firstNumber(context, _first.number))
          : s.hadith_continueFrom(hadithInline(context, place.number)),
      expand: true,
      onPressed: () => _read(place),
    );
    return AppPage(
      title: _titleHidden ? name : null,
      actions: [
        AppIconButton(
          AppIcons.search,
          label: s.common_search,
          onPressed: () => searchHadith(context, book.slug),
        ),
        _DownloadAction(book: book),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              child: CustomScrollView(
                primary: true,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  if (!searching)
                    SliverToBoxAdapter(child: _Header(book: book)),
                  if (answer != null)
                    SliverToBoxAdapter(child: _Answer(book, answer)),
                  if (kutub.isEmpty && answer == null)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpace.s7),
                        child: Semantics(
                          liveRegion: true,
                          child: AppText(
                            s.hadith_jumpNoMatch,
                            align: TextAlign.center,
                            color: context.furqan.ink2,
                          ),
                        ),
                      ),
                    ),
                  SliverList.separated(
                    itemCount: kutub.length,
                    separatorBuilder: (_, _) => const RowDivider(),
                    itemBuilder: (context, index) => _KitabRow(
                      book: book,
                      kitab: kutub[index],
                      place: place?.kitabId == kutub[index].id ? place : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
          HadithDock(
            root: true,
            padding: EdgeInsets.symmetric(
              horizontal: AppSpace.gutter,
              vertical: low ? 4 : 12,
            ),
            child: Flex(
              direction: inline ? Axis.horizontal : Axis.vertical,
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: inline
                  ? CrossAxisAlignment.center
                  : CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                inline ? Expanded(child: field) : field,
                if (!searching) inline ? Flexible(child: read) : read,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.book});

  final HadithBook book;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final download = context.watch<DownloadBookCubit>().state;
    final failure = download.failed[book.slug];
    final status = download.of(book.slug);
    final line = switch (status) {
      BookDownload.done => s.hadith_onDevice,
      BookDownload.starting => s.hadith_downloadStarting,
      BookDownload.running => s.hadith_downloading(
        percent(context, download.percentOf(book.slug)),
      ),
      BookDownload.none || BookDownload.failed => null,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HadithTitle.book(
          hadithBookTitle(context, book.slug),
          lines: [
            joined(context, [
              Counted.book.of(context, book.kutub.length),
              Counted.hadith.of(context, book.count),
            ]),
            ?line,
          ],
        ),
        if (status == BookDownload.failed)
          _DownloadStopped(book: book, failure: failure),
      ],
    );
  }
}

class _DownloadStopped extends StatelessWidget {
  const _DownloadStopped({required this.book, required this.failure});

  final HadithBook book;
  final Failure? failure;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 8, 8),
      child: Semantics(
        liveRegion: true,
        container: true,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(s.hadith_downloadFailed, weight: FontWeight.w700),
                  if (failure case final failure?)
                    AppText(failure.message, role: TextRole.caption),
                ],
              ),
            ),
            AppButton(
              s.common_retry,
              kind: AppButtonKind.text,
              small: true,
              onPressed: () => context.read<DownloadBookCubit>().downloadBook(
                bookSlug: book.slug,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DownloadAction extends StatelessWidget {
  const _DownloadAction({required this.book});

  final HadithBook book;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final state = context.watch<DownloadBookCubit>().state;
    return switch (state.of(book.slug)) {
      BookDownload.done => const SizedBox.shrink(),
      BookDownload.none || BookDownload.failed => AppIconButton(
        AppIcons.download,
        label: s.hadith_downloadTitle(hadithBookTitle(context, book.slug)),
        onPressed: () => showDownloadSheet(context, book),
      ),
      BookDownload.starting || BookDownload.running => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppText(
            percent(context, state.percentOf(book.slug)),
            role: TextRole.label,
            tabular: true,
          ),
          AppIconButton(
            AppIcons.close,
            label: s.hadith_cancelDownload,
            onPressed: () =>
                context.read<DownloadBookCubit>().cancel(book.slug),
          ),
        ],
      ),
    };
  }
}

class _Answer extends StatelessWidget {
  const _Answer(this.book, this.entry);

  final HadithBook book;
  final HadithEntry entry;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      AppRow(
        title: joined(context, [
          hadithLabel(context, entry.number),
          if (book.kitabOf(entry) case final kitab? when !isIntro(entry.number))
            kitabLabel(context, kitab),
        ]),
        kufic: true,
        chevron: true,
        onTap: () => context.push(
          AppRouter.hadithPath,
          extra: HadithArgs(bookSlug: book.slug, number: entry.number),
        ),
      ),
      const RowDivider(),
    ],
  );
}

class _KitabRow extends StatelessWidget {
  const _KitabRow({
    required this.book,
    required this.kitab,
    required this.place,
  });

  final HadithBook book;
  final Kitab kitab;
  final HadithPlace? place;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final name = kitabName(context, kitab);
    final count = Counted.hadith.of(context, kitab.count);
    final last = switch (place) {
      null => null,
      final place => s.hadith_lastPlace(hadithInline(context, place.number)),
    };
    return AppRow(
      number: kitab.number == 0 ? '' : digits(context, kitab.number),
      title: name,
      kufic: true,
      value: count,
      subtitle: last,
      selected: place != null,
      semanticsLabel: joined(context, [name, count, ?last]),
      padding: EdgeInsets.symmetric(
        horizontal: AppSpace.gutter,
        vertical: place == null ? 6 : 10,
      ),
      onTap: () => context.push(
        AppRouter.kitabPath,
        extra: KitabArgs(bookSlug: book.slug, kitabId: kitab.id),
      ),
    );
  }
}
