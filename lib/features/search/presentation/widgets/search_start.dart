import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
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
  const SearchStart({super.key, required this.onRun, required this.onPad});

  final ValueChanged<String> onRun;
  final VoidCallback? onPad;

  static const _short = 240.0;

  @override
  Widget build(BuildContext context) {
    final recents = context.watch<RecentSearchesCubit>().state;
    final strip = onPad == null ? null : _PadStrip(onPad!);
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
                  ...recents.isEmpty
                      ? _examples(context)
                      : _recents(context, recents),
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
    void undoTo(String message) => showAppSnack(
      context,
      message,
      actionLabel: s.common_undo,
      onAction: () => cubit.restore(recents),
    );
    return [
      ResultHeading(
        s.search_recent,
        action: s.common_clear,
        actionLabel: joined(context, [s.common_clear, s.search_recent]),
        onAction: () {
          cubit.forget();
          undoTo(s.search_recentCleared);
        },
      ),
      for (final (i, search) in recents.indexed) ...[
        if (i > 0) const RowDivider(),
        _RecentRow(
          key: ValueKey(search.query),
          search: search,
          onTap: () => onRun(search.query),
          onRemove: () {
            cubit.remove(search);
            undoTo(s.search_recentRemoved);
          },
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

class _RecentRow extends StatelessWidget {
  const _RecentRow({
    super.key,
    required this.search,
    required this.onTap,
    required this.onRemove,
  });

  final RecentSearch search;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final (kind, detail) = _describe(context);
    return MergeSemantics(
      child: Semantics(
        customSemanticsActions: {
          CustomSemanticsAction(
            label: PendingS.of(context).search_recentRemove(search.query),
          ): onRemove,
        },
        child: Dismissible(
          key: ValueKey(search),
          onDismissed: (_) => onRemove(),
          background: ColoredBox(color: c.sunken),
          child: AppRow(
            title: search.query,
            subtitle: detail,
            lead: SizedBox(
              width: MediaQuery.textScalerOf(context).scale(52).clamp(52, 84),
              child: Text(
                kind,
                style: AppType.heading.scaled(.8).copyWith(color: c.ink2),
              ),
            ),
            onTap: onTap,
          ),
        ),
      ),
    );
  }

  (String, String?) _describe(BuildContext context) {
    final s = PendingS.of(context);
    final results = switch (search.total) {
      final total? when total > 0 => Counted.result.of(context, total),
      _ => null,
    };
    if (_category(context) case final category?) {
      return (s.search_kindDhikr, category);
    }
    return switch (parsePlace(search.query)) {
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

  String? _category(BuildContext context) {
    final catalog = context.read<AdhkarCatalogCubit>().state;
    if (catalog is! AdhkarCatalogLoaded) return null;
    for (final category in catalog.categories) {
      for (final dhikr in category.items) {
        if (dhikr.title.of(context.langCode) == search.query) {
          return category.title.of(context.langCode);
        }
      }
    }
    return null;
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
