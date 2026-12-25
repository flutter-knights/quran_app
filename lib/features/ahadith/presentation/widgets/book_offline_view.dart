import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/di/service_locator.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/localization/counted.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_hadith_books.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_local_hadith_texts.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/download_book_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/hadith_bookmark_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_names.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_routes.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/hadith_title.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/loading_stopped.dart';

class BookOfflineView extends StatelessWidget {
  const BookOfflineView({
    super.key,
    required this.book,
    required this.failure,
    required this.onRetry,
  });

  final HadithBook book;
  final Failure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final name = hadithBookTitle(context, book.slug);
    final downloads = context.watch<DownloadBookCubit>().state;
    final saved = context.select(
      (HadithBookmarkCubit cubit) => cubit.state.bookmarks.length,
    );
    final opened = sl<GetLocalHadithTexts>();
    final others = [
      for (final other in sl<GetHadithBooks>()())
        if (other.slug != book.slug) other,
    ];
    bool whole(HadithBook book) => downloads.of(book.slug) == BookDownload.done;
    return ListView(
      primary: true,
      padding: const EdgeInsets.only(bottom: AppSpace.s6),
      children: [
        HadithTitle.book(
          name,
          lines: [
            joined(context, [
              Counted.book.of(context, book.kutub.length),
              Counted.hadith.of(context, book.count),
            ]),
          ],
        ),
        LoadingStopped(
          title: s.hadith_textsUnavailable,
          message: s.hadith_offlineNotDownloaded,
          failure: failure,
          onRetry: onRetry,
        ),
        SectionHeading(s.hadith_availableNow, top: 6),
        RowGroup(
          children: [
            for (final other in others.where(whole))
              AppRow(
                icon: AppIcons.hadith,
                title: hadithBookTitle(context, other.slug),
                subtitle: s.hadith_wholeBook(
                  Counted.hadith.of(context, other.count),
                ),
                chevron: true,
                onTap: () => openHadithContents(context, other.slug),
              ),
            for (final other in others.where((b) => !whole(b)))
              if (opened.anyOf(other.slug))
                AppRow(
                  icon: AppIcons.read,
                  title: hadithBookTitle(context, other.slug),
                  subtitle: s.hadith_openedBefore,
                  chevron: true,
                  onTap: () => openHadithContents(context, other.slug),
                ),
            AppRow(
              icon: AppIcons.list,
              title: s.hadith_contentsOf(name),
              subtitle: s.hadith_contentsHint,
              chevron: true,
              onTap: () => openHadithContents(context, book.slug),
            ),
            if (saved > 0)
              AppRow(
                icon: AppIcons.save,
                title: s.hadith_saved,
                subtitle: Counted.hadith.of(context, saved),
                chevron: true,
                onTap: () => openSavedHadith(context),
              ),
          ],
        ),
      ],
    );
  }
}
