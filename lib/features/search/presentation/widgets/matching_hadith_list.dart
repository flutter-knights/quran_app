import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_grades.dart';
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
      if (i == entries.length) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) context.read<SearchCubit>().loadMore(slug);
        });
      }
      return DecoratedBox(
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
    },
  );
}
