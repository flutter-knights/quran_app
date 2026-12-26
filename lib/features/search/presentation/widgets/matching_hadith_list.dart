import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/feedback/app_skeleton.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_grades.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_names.dart';
import 'package:quran_app/features/search/presentation/cubit/search_cubit.dart';
import 'package:quran_app/features/search/presentation/utils/search_routes.dart';
import 'package:quran_app/features/search/presentation/widgets/hadith_rows.dart';

class MatchingHadithList extends StatelessWidget {
  const MatchingHadithList({
    super.key,
    required this.entries,
    required this.query,
    this.lead,
    this.named = false,
    this.grades = showHadithGrades,
    this.onOpened,
  });

  final List<(String, HadithEntry)> entries;
  final String query;
  final Widget? lead;
  final bool named;
  final bool grades;
  final VoidCallback? onOpened;

  @override
  Widget build(BuildContext context) => ListView.builder(
    primary: true,
    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
    padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + 12),
    itemCount: entries.length + 2,
    itemBuilder: (context, i) {
      if (i == 0) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ?lead,
            WordingNotice(
              grades: grades,
              offlineTitle: named
                  ? null
                  : PendingS.of(context).search_textsNeedNet,
            ),
          ],
        );
      }
      if (i > entries.length) return const OfflineBooks();
      final (slug, entry) = entries[i - 1];
      final row = DecoratedBox(
        decoration: BoxDecoration(
          border: i == 1
              ? null
              : Border(top: BorderSide(color: context.furqan.line)),
        ),
        child: HadithMatchRow(
          key: ValueKey((slug, entry.number)),
          bookSlug: slug,
          entry: entry,
          query: query,
          named: named,
          grades: grades,
          onTap: () {
            onOpened?.call();
            openHadith(context, slug, entry.number);
          },
        ),
      );
      if (i < entries.length && entries[i].$1 == slug) return row;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [row, _NextPage(slug)],
      );
    },
  );
}

class _NextPage extends StatelessWidget {
  const _NextPage(this.bookSlug);

  final String bookSlug;

  @override
  Widget build(BuildContext context) {
    final search = context.read<SearchCubit>();
    final (hasMore, failure) = context.select((SearchCubit cubit) {
      final book = cubit.state.books[bookSlug];
      return (book?.hasMore ?? false, book?.pageFailure);
    });
    if (!hasMore) return const SizedBox.shrink();
    if (failure != null) {
      return SearchNotice(
        title: failure.message,
        message: PendingS.of(
          context,
        ).search_bookFailed(hadithBookTitle(context, bookSlug)),
        icon: failure is NetworkFailure ? AppIcons.offline : null,
        onRetry: () => search.loadMore(bookSlug),
      );
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) search.loadMore(bookSlug);
    });
    return const AppSkeleton(child: HadithBones());
  }
}
