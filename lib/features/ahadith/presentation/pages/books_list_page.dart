import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/di/service_locator.dart';
import 'package:quran_app/core/localization/counted.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_icon_button.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/controls/app_tap.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/layout/app_page.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_place.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_hadith_books.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_local_hadith_texts.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/download_book_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/hadith_places_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_names.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_routes.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/download_news.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/hadith_dock.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/hadith_scope.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/hadith_text.dart';

class BooksListPage extends StatelessWidget {
  const BooksListPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    return HadithScope(
      child: DownloadNews(
        child: AppPage(
          title: s.tab_hadith,
          root: true,
          big: true,
          actions: [
            AppIconButton(
              AppIcons.save,
              label: s.hadith_saved,
              onPressed: () => context.push(AppRouter.savedHadithPath),
            ),
            AppIconButton(
              AppIcons.search,
              label: s.common_search,
              onPressed: () => searchHadith(context),
            ),
          ],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Expanded(child: _Books()),
              BlocSelector<HadithPlacesCubit, HadithPlaces, HadithPlace?>(
                selector: (places) => places.last,
                builder: (context, place) =>
                    place == null ? const SizedBox.shrink() : _LastPlace(place),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Books extends StatelessWidget {
  const _Books();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => SingleChildScrollView(
      primary: true,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: box.maxHeight),
        child: IntrinsicHeight(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, book) in sl<GetHadithBooks>()().indexed) ...[
                if (i > 0) const RowDivider(),
                Expanded(child: _Book(book)),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class _Book extends StatelessWidget {
  const _Book(this.book);

  final HadithBook book;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      child: AppTap(
        onTap: () => context.push(AppRouter.ahadithPath, extra: book.slug),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 62),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.gutter,
              vertical: 4,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  hadithBookTitle(context, book.slug),
                  role: TextRole.title,
                ),
                BlocSelector<DownloadBookCubit, DownloadBookState, String>(
                  selector: (downloads) => _state(context, downloads),
                  builder: (context, state) => AppText(
                    state,
                    role: TextRole.caption,
                    color: context.furqan.ink2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  String _state(BuildContext context, DownloadBookState downloads) {
    final s = PendingS.of(context);
    final counts = s.hadith_countInBook(
      Counted.hadith.of(context, book.count),
      Counted.book.of(context, book.kutub.length),
    );
    return switch (downloads.of(book.slug)) {
      BookDownload.none => counts,
      BookDownload.done => s.hadith_join(counts, s.hadith_downloaded),
      BookDownload.starting => s.hadith_downloadStarting,
      BookDownload.running => s.hadith_downloading(
        percent(context, downloads.percentOf(book.slug)),
      ),
      BookDownload.failed => s.hadith_downloadFailed,
    };
  }
}

class _LastPlace extends StatelessWidget {
  const _LastPlace(this.place);

  final HadithPlace place;

  @override
  Widget build(BuildContext context) {
    final HadithPlace(:bookSlug, :kitabId, :number) = place;
    final kitab = sl<GetHadithBook>()(bookSlug)?.kitab(kitabId);
    final low = context.lowScreen;
    final inline =
        low &&
        (!context.largeText ||
            MediaQuery.sizeOf(context).width >= AppSpace.wide);
    final text = context.largeText || low
        ? null
        : sl<GetLocalHadithTexts>()(bookSlug, [number])[number]?.arabicHadith;
    final label = AppText(
      placeLabel(context, bookSlug: bookSlug, number: number, kitab: kitab),
      role: TextRole.caption,
      weight: FontWeight.w600,
    );
    final button = AppButton(
      PendingS.of(context).hadith_continue,
      expand: !inline,
      onPressed: () => context.push(
        AppRouter.kitabPath,
        extra: KitabArgs(bookSlug: bookSlug, kitabId: kitabId, number: number),
      ),
    );
    return HadithDock(
      root: true,
      padding: EdgeInsets.symmetric(
        horizontal: AppSpace.gutter,
        vertical: low ? 4 : 12,
      ),
      child: inline
          ? Row(
              spacing: 12,
              children: [
                Expanded(child: label),
                button,
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                label,
                const SizedBox(height: 2),
                if (text != null && text.trim().isNotEmpty)
                  HadithExcerpt(text, lines: 2),
                const SizedBox(height: 8),
                button,
              ],
            ),
    );
  }
}
