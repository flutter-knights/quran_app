import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/counted.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_chip.dart';
import 'package:quran_app/core/widgets/feedback/state_view.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/layout/app_page.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_grades.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_names.dart';
import 'package:quran_app/features/search/presentation/cubit/search_cubit.dart';
import 'package:quran_app/features/search/presentation/utils/search_routes.dart';
import 'package:quran_app/features/search/presentation/widgets/hadith_rows.dart';
import 'package:quran_app/features/search/presentation/widgets/matching_hadith_list.dart';

class MatchingHadithPage extends StatefulWidget {
  const MatchingHadithPage({
    super.key,
    required this.args,
    this.grades = showHadithGrades,
  });

  final MatchingHadithArgs args;
  final bool grades;

  @override
  State<MatchingHadithPage> createState() => _MatchingHadithPageState();
}

class _MatchingHadithPageState extends State<MatchingHadithPage> {
  late String? _book = widget.args.bookSlug;
  HadithStatus? _grade;

  @override
  void initState() {
    super.initState();
    context.read<SearchCubit>().search(widget.args.query, now: true);
  }

  void _filter({String? book, HadithStatus? grade}) => setState(() {
    _book = book;
    _grade = grade;
  });

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final state = context.watch<SearchCubit>().state;
    final found = state.found.isEmpty
        ? {for (final (slug, _) in state.reordered) slug}.toList()
        : state.found;
    final all = state.found.isEmpty
        ? state.reordered
        : [
            for (final slug in found)
              for (final entry in state.books[slug]!.entries) (slug, entry),
          ];
    final entries = _where(all, _book, _grade);
    final ready = _book == null || state.books.containsKey(_book)
        ? !state.isCounting || entries.isNotEmpty
        : false;
    final total = _grade != null || state.found.isEmpty
        ? entries.length
        : _book == null
        ? state.hadithTotal
        : state.books[_book]?.total ?? 0;
    return AppPage(
      title: s.search_hadithTitle,
      subtitle: !ready
          ? null
          : entries.length < total
          ? s.search_shownOf(
              entries.length.toLocalized(context),
              Counted.hadith.of(context, total),
            )
          : Counted.hadith.of(context, total),
      bottom: found.length < 2 && !_hasGrades(all)
          ? null
          : _FilterDock(
              books: found,
              book: _book,
              grade: _grade,
              grades: _hasGrades(all) ? _gradesOf(all) : const [],
              onFilter: _filter,
            ),
      child: !ready
          ? const HadithSkeletons()
          : entries.isEmpty
          ? StateView(
              icon: AppIcons.filter,
              title: s.search_filteredEmpty,
              message: joined(context, [
                if (_book case final book?) hadithBookTitle(context, book),
                if (_grade case final grade?) gradeName(context, grade),
              ]),
              action: AppButton(s.search_clearFilter, onPressed: _filter),
            )
          : MatchingHadithList(
              entries: entries,
              query: widget.args.query,
              named: true,
              grades: widget.grades,
            ),
    );
  }

  bool _hasGrades(List<(String, HadithEntry)> all) =>
      widget.grades && _gradesOf(all).length > 1;

  List<HadithStatus> _gradesOf(List<(String, HadithEntry)> all) => [
    for (final grade in HadithStatus.values)
      if (all.any((hadith) => hadith.$2.grade == grade)) grade,
  ];

  List<(String, HadithEntry)> _where(
    List<(String, HadithEntry)> all,
    String? book,
    HadithStatus? grade,
  ) => [
    for (final hadith in all)
      if ((book == null || hadith.$1 == book) &&
          (grade == null || hadith.$2.grade == grade))
        hadith,
  ];
}

class _FilterDock extends StatelessWidget {
  const _FilterDock({
    required this.books,
    required this.book,
    required this.grade,
    required this.grades,
    required this.onFilter,
  });

  final List<String> books;
  final String? book;
  final HadithStatus? grade;
  final List<HadithStatus> grades;
  final void Function({String? book, HadithStatus? grade}) onFilter;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final c = context.furqan;
    final lines = [
      if (books.length > 1)
        [
          AppChip(
            s.search_allBooks,
            selected: book == null,
            onTap: () => onFilter(grade: grade),
          ),
          for (final slug in books)
            AppChip(
              hadithBookTitle(context, slug),
              selected: book == slug,
              onTap: () => onFilter(book: slug, grade: grade),
            ),
        ],
      if (grades.isNotEmpty)
        [
          for (final option in [null, ...grades])
            AppChip(
              gradeName(context, option),
              selected: grade == option,
              onTap: () => onFilter(book: book, grade: option),
            ),
        ],
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.raised,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 8),
            for (final chips in lines)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.gutter,
                ),
                child: !context.largeText || chips.length < 3
                    ? Row(spacing: 8, children: chips)
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final row in chips.slices(
                            (chips.length + 1) ~/ 2,
                          ))
                            Row(spacing: 8, children: row),
                        ],
                      ),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
