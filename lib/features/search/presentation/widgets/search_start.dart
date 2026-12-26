import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/di/service_locator.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/counted.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/feedback/app_snack.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/adhkar/presentation/cubit/adhkar_catalog_cubit.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_hadith_book.dart';
import 'package:quran_app/features/search/domain/entities/place.dart';
import 'package:quran_app/features/search/domain/entities/recent_search.dart';
import 'package:quran_app/features/search/domain/services/place_parser.dart';
import 'package:quran_app/features/search/domain/services/search_key.dart';
import 'package:quran_app/features/search/presentation/cubit/recent_searches_cubit.dart';
import 'package:quran_app/features/search/presentation/utils/search_routes.dart';
import 'package:quran_app/features/search/presentation/utils/search_words.dart';
import 'package:quran_app/features/search/presentation/widgets/hadith_rows.dart';
import 'package:quran_app/features/search/presentation/widgets/result_heading.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_index.dart';

class SearchStart extends StatelessWidget {
  const SearchStart({
    super.key,
    required this.bookSlug,
    required this.onRun,
    required this.onPad,
  });

  final String? bookSlug;
  final ValueChanged<String> onRun;
  final VoidCallback onPad;

  static const _short = 240.0;

  bool _answers(BuildContext context, String query) {
    final bookSlug = this.bookSlug;
    if (bookSlug == null) return true;
    if (parsePlace(query, bookSlug: bookSlug) case HadithPlace(:final number)) {
      return sl<GetHadithBook>()(bookSlug)?.entryOf(number) != null;
    }
    return (parsePlace(query)?.named ?? true) &&
        _dhikrOf(context, query) == null;
  }

  @override
  Widget build(BuildContext context) {
    final recents = [
      for (final search in context.watch<RecentSearchesCubit>().state)
        if (_answers(context, search.query)) search,
    ];
    final strip = bookSlug == null ? _PadStrip(onPad) : null;
    return LayoutBuilder(
      builder: (context, box) {
        final docked = box.maxHeight > _short;
        return Column(
          children: [
            Expanded(
              child: ListView(
                primary: true,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.zero,
                children: [
                  if (recents.isNotEmpty)
                    ..._recents(context, recents)
                  else if (bookSlug == null)
                    ..._examples(context),
                  if (!docked) ?strip,
                ],
              ),
            ),
            if (docked) ?strip,
          ],
        );
      },
    );
  }

  List<Widget> _recents(BuildContext context, List<RecentSearch> recents) {
    final s = PendingS.of(context);
    final cubit = context.read<RecentSearchesCubit>();
    return [
      ResultHeading(
        s.search_recent,
        action: s.common_clear,
        actionLabel: joined(context, [s.common_clear, s.search_recent]),
        onAction: () {
          final before = cubit.state;
          cubit.forget(recents);
          showAppSnack(
            context,
            s.search_recentCleared,
            actionLabel: s.common_undo,
            onAction: () => cubit.restore(before),
          );
        },
      ),
      for (final (i, search) in recents.indexed) ...[
        if (i > 0) const RowDivider(),
        _RecentRow(
          key: ValueKey(search.query),
          search: search,
          inBook: bookSlug != null,
          onTap: () => onRun(search.query),
        ),
      ],
    ];
  }

  List<Widget> _examples(BuildContext context) {
    final s = PendingS.of(context);
    return [
      ResultHeading(s.search_examples),
      RowGroup(
        children: [
          for (final (query, note) in [
            (s.search_exampleSurah, s.search_exampleSurahNote),
            ('2:255'.toLocalized(context), s.search_exampleAyahNote),
            (pageLabel(context, 294), s.search_examplePageNote),
            (s.search_examplePhrase, s.search_examplePhraseNote),
          ])
            AppRow(
              title: query,
              kufic: true,
              subtitle: note,
              chevron: true,
              onTap: () => onRun(query),
            ),
        ],
      ),
    ];
  }
}

String? _dhikrOf(BuildContext context, String title) {
  final catalog = context.read<AdhkarCatalogCubit>().state;
  if (catalog is! AdhkarCatalogLoaded) return null;
  for (final category in catalog.categories) {
    for (final dhikr in category.items) {
      if (dhikr.title.of(context.langCode) == title) {
        return category.title.of(context.langCode);
      }
    }
  }
  return null;
}

class _RecentRow extends StatelessWidget {
  const _RecentRow({
    super.key,
    required this.search,
    required this.inBook,
    required this.onTap,
  });

  final RecentSearch search;
  final bool inBook;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (kind, detail) = _describe(context);
    return AppRow(
      title: search.query,
      subtitle: detail,
      lead: SizedBox(
        width: MediaQuery.textScalerOf(context).scale(52).clamp(52, 84),
        child: Text(
          kind,
          style: AppType.heading
              .scaled(.8)
              .copyWith(color: context.furqan.ink2),
        ),
      ),
      onTap: onTap,
    );
  }

  (String, String?) _describe(BuildContext context) {
    final s = PendingS.of(context);
    final results = switch (search.total) {
      final total? when total > 0 => Counted.result.of(context, total),
      _ => null,
    };
    if (_dhikrOf(context, search.query) case final category?) {
      return (s.search_kindDhikr, category);
    }
    return switch (parsePlace(search.query)) {
      SurahPlace(named: true) when inBook => (s.search_kindPhrase, results),
      SurahPlace(:final surah) => (
        s.search_kindSurah,
        results ?? pageLabel(context, quran.getPageNumber(surah, 1)),
      ),
      AyahPlace(:final ayah) => (
        s.search_kindAyah,
        hasLetters(search.query)
            ? pageLabel(context, quran.getPageNumber(ayah.surah, ayah.ayah))
            : ayahLine(context, ayah),
      ),
      PagePlace(:final page) => (
        s.search_kindPage,
        surahTitle(context, firstAyahOn(page).surah),
      ),
      JuzPlace(:final juz) => (
        s.search_kindJuz,
        pageLabel(context, MushafIndex.juzStart(juz).page),
      ),
      NumberPlace() ||
      AyahBeyondPlace() ||
      OutOfRangePlace() => (s.search_kindNumber, null),
      HadithPlace(:final bookSlug, :final number) => (
        s.search_kindHadith,
        switch (sl<GetHadithBook>()(bookSlug)?.entryOf(number)) {
          final entry? => kitabOf(context, bookSlug, entry),
          null => null,
        },
      ),
      SurahsPlace() || null => (s.search_kindPhrase, results),
    };
  }
}

class _PadStrip extends StatelessWidget {
  const _PadStrip(this.onPad);

  final VoidCallback onPad;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final c = context.furqan;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpace.gutter,
          8,
          AppSpace.gutter,
          8 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Row(
          spacing: 12,
          children: [
            Expanded(
              child: AppText(
                s.search_byNumber,
                role: TextRole.caption,
                color: c.ink2,
              ),
            ),
            AppButton(
              s.search_pad,
              kind: AppButtonKind.tonal,
              small: true,
              onPressed: onPad,
            ),
          ],
        ),
      ),
    );
  }
}
