import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/localization/counted.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/controls/app_tap.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/layout/ease_size.dart';
import 'package:quran_app/core/widgets/line/ink_line.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_grades.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_names.dart';
import 'package:quran_app/features/search/domain/entities/book_answer.dart';
import 'package:quran_app/features/search/presentation/cubit/search_cubit.dart';
import 'package:quran_app/features/search/presentation/utils/search_routes.dart';
import 'package:quran_app/features/search/presentation/utils/search_words.dart';
import 'package:quran_app/features/search/presentation/widgets/hadith_rows.dart';
import 'package:quran_app/features/search/presentation/widgets/result_heading.dart';

class HadithGroup extends StatelessWidget {
  const HadithGroup({
    super.key,
    required this.state,
    required this.onOpened,
    this.grades = showHadithGrades,
  });

  final SearchState state;
  final VoidCallback onOpened;
  final bool grades;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final query = state.answer!.query;
    final unread = state.failed;
    final offline = unread.any(
      (slug) => state.books[slug]!.failure is NetworkFailure,
    );
    final open = state.isCounting || unread.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ResultHeading(
          s.tab_hadith,
          count: open ? null : state.hadithTotal,
          counted: Counted.hadith,
          caption: open
              ? null
              : s.search_inBooks(booksPhrase(context, state.found.length)),
          onTap: open
              ? null
              : () {
                  onOpened();
                  context.push(
                    AppRouter.searchHadithPath,
                    extra: (query: query, bookSlug: null),
                  );
                },
        ),
        if (open) _Counting(done: state.booksDone, all: state.slugs.length),
        if (offline)
          SearchNotice(
            title: s.search_offline,
            message: s.search_offlineEnglish,
            icon: AppIcons.offline,
            onRetry: context.read<SearchCubit>().retryBooks,
          )
        else
          for (final slug in unread)
            _Unread(slug: slug, cause: state.books[slug]!.failure!),
        if (state.found.isNotEmpty) ...[
          const WordingNotice(),
          for (final (i, slug) in state.found.indexed) ...[
            if (i > 0 || open) const RowDivider(),
            _BookRow(
              key: ValueKey((slug, query)),
              slug: slug,
              answer: state.books[slug]!,
              query: query,
              onOpened: onOpened,
              grades: grades,
            ),
          ],
          const OfflineBooks(),
        ],
      ],
    );
  }
}

class _Counting extends StatelessWidget {
  const _Counting({required this.done, required this.all});

  final int done;
  final int all;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpace.gutter, 0, AppSpace.gutter, 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 6),
        SegmentLine(count: all, done: done, height: 8),
        const SizedBox(height: 8),
        Semantics(
          liveRegion: true,
          child: AppText(
            booksDone(context, done, all),
            role: TextRole.caption,
            color: context.furqan.ink2,
          ),
        ),
      ],
    ),
  );
}

class _Unread extends StatelessWidget {
  const _Unread({required this.slug, required this.cause});

  final String slug;
  final Failure cause;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    return AppRow(
      title: s.search_bookFailed(hadithBookTitle(context, slug)),
      subtitle: cause.message,
      trailing: AppButton(
        s.common_retry,
        kind: AppButtonKind.text,
        small: true,
        onPressed: context.read<SearchCubit>().retryBooks,
      ),
    );
  }
}

class _BookRow extends StatefulWidget {
  const _BookRow({
    super.key,
    required this.slug,
    required this.answer,
    required this.query,
    required this.onOpened,
    required this.grades,
  });

  final String slug;
  final BookAnswer answer;
  final String query;
  final VoidCallback onOpened;
  final bool grades;

  @override
  State<_BookRow> createState() => _BookRowState();
}

class _BookRowState extends State<_BookRow> {
  static const _shown = 3;

  bool _open = false;

  void _read(HadithEntry entry) {
    widget.onOpened();
    openHadith(context, widget.slug, entry.number);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final _BookRow(:slug, :answer, :query, :grades) = widget;
    final title = hadithBookTitle(context, slug);
    if (answer.total == 1 && answer.entries.isNotEmpty) {
      final entry = answer.entries.single;
      return AppRow(
        title: hadithName(context, slug, entry.number),
        subtitle: kitabOf(context, slug, entry),
        value: grades && entry.grade != null
            ? gradeName(context, entry.grade)
            : null,
        chevron: true,
        onTap: () => _read(entry),
      );
    }
    final count = AppText(
      Counted.hadith.of(context, answer.total),
      weight: FontWeight.w600,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MergeSemantics(
          child: Semantics(
            button: true,
            expanded: _open,
            child: AppTap(
              onTap: () => setState(() => _open = !_open),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 54),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.gutter,
                    vertical: 8,
                  ),
                  child: Row(
                    spacing: 14,
                    children: [
                      Expanded(
                        child: context.largeText
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AppText(title, role: TextRole.row),
                                  count,
                                ],
                              )
                            : AppText(title, role: TextRole.row),
                      ),
                      if (!context.largeText) count,
                      AppIcon(
                        _open ? AppIcons.up : AppIcons.down,
                        size: 20,
                        color: c.ink2,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        EaseSize(
          child: !_open
              ? const SizedBox(width: double.infinity)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ColoredBox(
                      color: c.sunken,
                      child: Column(
                        children: [
                          const RowDivider(),
                          for (final entry in answer.entries.take(_shown)) ...[
                            HadithMatchRow(
                              bookSlug: slug,
                              entry: entry,
                              query: query,
                              grades: grades,
                              onTap: () => _read(entry),
                            ),
                            const RowDivider(),
                          ],
                        ],
                      ),
                    ),
                    if (answer.total > _shown)
                      AppRow(
                        title: allHadithOf(context, answer.total),
                        chevron: true,
                        onTap: () {
                          widget.onOpened();
                          context.push(
                            AppRouter.searchHadithPath,
                            extra: (query: query, bookSlug: slug),
                          );
                        },
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
