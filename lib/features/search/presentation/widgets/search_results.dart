import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/di/service_locator.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/counted.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/controls/app_tap.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/core/widgets/type/big_name.dart';
import 'package:quran_app/features/adhkar/domain/usecases/search_adhkar.dart';
import 'package:quran_app/features/adhkar/presentation/pages/widgets/dhikr_tile.dart';
import 'package:quran_app/features/adhkar/presentation/utils/adhkar_args.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_hadith_book.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/search/domain/entities/place.dart';
import 'package:quran_app/features/search/domain/entities/search_answer.dart';
import 'package:quran_app/features/search/domain/services/search_key.dart';
import 'package:quran_app/features/search/presentation/cubit/search_cubit.dart';
import 'package:quran_app/features/search/presentation/utils/search_routes.dart';
import 'package:quran_app/features/search/presentation/utils/search_words.dart';
import 'package:quran_app/features/search/presentation/widgets/hadith_group.dart';
import 'package:quran_app/features/search/presentation/widgets/hadith_rows.dart';
import 'package:quran_app/features/search/presentation/widgets/match_text.dart';
import 'package:quran_app/features/search/presentation/widgets/place_answer.dart';
import 'package:quran_app/features/search/presentation/widgets/result_heading.dart';

class SearchResults extends StatelessWidget {
  const SearchResults({
    super.key,
    required this.state,
    required this.adhkarFirst,
    required this.onOpened,
    required this.onRun,
    required this.onNew,
  });

  final SearchState state;
  final bool adhkarFirst;
  final VoidCallback onOpened;
  final ValueChanged<String> onRun;
  final VoidCallback onNew;

  SearchAnswer get _answer => state.answer!;

  @override
  Widget build(BuildContext context) {
    final place = _answer.place;
    final groups = [
      if (!_answer.searched)
        const <Widget>[]
      else if (adhkarFirst) ...[
        _allAdhkar(context),
        _ayat(context),
      ] else ...[
        _ayat(context),
        _adhkar(context),
      ],
      if (_answer.searched) _hadith(context),
    ].where((group) => group.isNotEmpty);
    final children = [
      if (place != null) PlaceAnswer(place, onOpened: onOpened),
      if (place case HadithPlace(:final bookSlug, :final number))
        _hadithPlace(context, bookSlug, number),
      if ((place is SurahsPlace || place is HadithPlace) && groups.isNotEmpty)
        const RowDivider(),
      if (state.isNothing)
        _Nothing(state: state, onRun: onRun, onNew: onNew)
      else ...[
        ..._opening(context),
        for (final (i, group) in groups.indexed) ...[
          if (i > 0) const RowDivider(),
          ...group,
        ],
        if (state.loneWord case final word? when place == null) ...[
          const RowDivider(),
          _LoneWordRow(word, onRun: onRun),
        ],
      ],
    ];
    return ListView.builder(
      primary: true,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom + 12,
      ),
      itemCount: children.length,
      itemBuilder: (_, i) => children[i],
    );
  }

  List<Widget> _opening(BuildContext context) {
    if (!_answer.searched || _answer.place != null) return const [];
    final s = PendingS.of(context);
    final settled = !state.isCounting && state.hadithTotal == 0;
    final other = _answer.reordered || state.reordered.isNotEmpty;
    return [
      if (_answer.adhkarFailed)
        SearchSaid(title: null, line: s.adhkar_unreadable)
      else if (!_answer.isExact)
        SearchSaid(
          title: other && settled ? s.search_otherOrder : null,
          line: other && settled
              ? s.search_otherOrderNote
              : hasArabic(_answer.query)
              ? s.search_hadithOnly
              : s.search_arabicAyat,
          more: other && !settled ? s.search_otherOrderNote : null,
        ),
      if (!_answer.isExact) const RowDivider(),
    ];
  }

  List<Widget> _ayat(BuildContext context) {
    final s = PendingS.of(context);
    final ayat = _answer.ayat;
    if (ayat.isEmpty) return const [];
    final shown = _answer.place == null || ayat.length < 4 ? 3 : 2;
    return [
      ResultHeading(
        s.search_ayat,
        count: ayat.length,
        counted: Counted.ayah,
        action: ayat.length > shown ? s.search_showAll : null,
        actionLabel: s.search_showAllOf(s.search_ayat),
        onAction: () {
          onOpened();
          context.push(
            AppRouter.searchAyatPath,
            extra: (query: _answer.query, ayat: ayat),
          );
        },
      ),
      RowGroup(
        children: [
          for (final ayah in ayat.take(shown))
            AyahMatchRow(
              ayah: ayah,
              query: _answer.query,
              onTap: () {
                onOpened();
                openAyah(context, ayah);
              },
            ),
        ],
      ),
    ];
  }

  List<Widget> _adhkar(BuildContext context) {
    final hits = _answer.adhkar;
    if (hits.isEmpty) return const [];
    if (_answer.place != null || _answer.reordered || hits.length > 3) {
      return [
        GroupRow(
          PendingS.of(context).tab_adhkar,
          count: hits.length,
          counted: Counted.dhikr,
          detail: TitleMatchText(
            joined(context, [
              for (final hit in hits.take(3))
                hit.dhikr.title.of(context.langCode),
            ]),
            query: _answer.query,
          ),
          onTap: () {
            onOpened();
            hits.length == 1
                ? _read(context, hits, 0)
                : context.push(
                    AppRouter.adhkarSearchPath,
                    extra: _answer.query,
                  );
          },
        ),
      ];
    }
    return [
      _adhkarHeading(context),
      RowGroup(
        children: [
          for (final (i, hit) in hits.indexed)
            AppRow(
              title: hit.dhikr.title.of(context.langCode),
              subtitle: hit.category.title.of(context.langCode),
              chevron: true,
              onTap: () {
                onOpened();
                _read(context, hits, i);
              },
            ),
        ],
      ),
    ];
  }

  List<Widget> _allAdhkar(BuildContext context) {
    final hits = _answer.adhkar;
    if (hits.isEmpty) return const [];
    return [
      _adhkarHeading(context),
      for (final (i, hit) in hits.indexed) ...[
        if (i > 0) const RowDivider(),
        DhikrTile(
          hit: hit,
          showCategory: true,
          onTap: () {
            onOpened();
            _read(context, hits, i);
          },
        ),
      ],
    ];
  }

  Widget _adhkarHeading(BuildContext context) => ResultHeading(
    PendingS.of(context).tab_adhkar,
    count: _answer.adhkar.length,
    counted: Counted.dhikr,
  );

  void _read(BuildContext context, List<DhikrHit> hits, int index) =>
      context.push(
        AppRouter.adhkarReadingPath,
        extra: AdhkarReadingArgs(
          ids: [for (final hit in hits) hit.dhikr.id],
          index: index,
        ),
      );

  List<Widget> _hadith(BuildContext context) {
    final found = state.found;
    if (state.isCounting || state.failed.isNotEmpty || found.isNotEmpty) {
      return [HadithGroup(state: state, onOpened: onOpened)];
    }
    final reordered = _answer.place == null ? state.reordered : const [];
    if (reordered.isEmpty) return const [];
    return [
      GroupRow(
        PendingS.of(context).tab_hadith,
        count: reordered.length,
        counted: Counted.hadith,
        detail: AppText(
          joined(context, [
            for (final (slug, entry) in reordered.take(3))
              hadithName(context, slug, entry.number),
          ]),
          role: TextRole.caption,
          color: context.furqan.ink2,
        ),
        onTap: () {
          onOpened();
          final (slug, entry) = reordered.first;
          reordered.length == 1
              ? openHadith(context, slug, entry.number)
              : context.push(
                  AppRouter.searchHadithPath,
                  extra: (query: _answer.query, bookSlug: null),
                );
        },
      ),
    ];
  }

  Widget _hadithPlace(BuildContext context, String bookSlug, String number) {
    final entry = sl<GetHadithBook>()(bookSlug)?.entryOf(number);
    if (entry == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const WordingNotice(),
        HadithMatchRow(
          key: ValueKey((bookSlug, number)),
          bookSlug: bookSlug,
          entry: entry,
          query: _answer.query,
          named: true,
          onTap: () {
            onOpened();
            openHadith(context, bookSlug, number);
          },
        ),
      ],
    );
  }
}

class AyahMatchRow extends StatelessWidget {
  const AyahMatchRow({
    super.key,
    required this.ayah,
    required this.query,
    required this.onTap,
    this.large = false,
  });

  final AyahIdentifier ayah;
  final String query;
  final VoidCallback onTap;
  final bool large;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      child: AppTap(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.gutter,
            9,
            AppSpace.gutter,
            11,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AyahMatchText(ayah: ayah, query: query, large: large),
              AppText(
                ayahLine(context, ayah),
                role: TextRole.caption,
                color: context.furqan.ink2,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class SearchSaid extends StatelessWidget {
  const SearchSaid({super.key, this.title, required this.line, this.more});

  final String? title;
  final String line;
  final String? more;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpace.gutter,
      14,
      AppSpace.gutter,
      12,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        if (title case final title?)
          AppText(title, role: TextRole.heading, heading: true),
        AppText(line, color: title == null ? null : context.furqan.ink2),
        if (more case final more?) AppText(more, color: context.furqan.ink2),
      ],
    ),
  );
}

class _LoneWordRow extends StatelessWidget {
  const _LoneWordRow(this.lone, {required this.onRun});

  final LoneWord lone;
  final ValueChanged<String> onRun;

  @override
  Widget build(BuildContext context) => AppRow(
    title: PendingS.of(context).search_wordAlone(lone.word),
    subtitle: joined(context, [
      if (lone.ayat > 0) Counted.ayah.of(context, lone.ayat),
      if (lone.adhkar > 0) Counted.dhikr.of(context, lone.adhkar),
      if (lone.hadith > 0) Counted.hadith.of(context, lone.hadith),
    ]),
    chevron: true,
    onTap: () => onRun(lone.word),
  );
}

class _Nothing extends StatelessWidget {
  const _Nothing({
    required this.state,
    required this.onRun,
    required this.onNew,
  });

  final SearchState state;
  final ValueChanged<String> onRun;
  final VoidCallback onNew;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final answer = state.answer!;
    final said = SearchSaid(
      title: answer.query.contains(' ')
          ? s.search_noPhrase
          : s.search_noWord(answer.query),
      line: [
        s.search_searched,
        if (!hasArabic(answer.query)) s.search_arabicAyat,
      ].join(' '),
    );
    final way = switch ((answer.closest, state.loneWord)) {
      (final surah?, _) => _closest(context, surah),
      (_, final word?) => _LoneWordRow(word, onRun: onRun),
      _ => Padding(
        padding: const EdgeInsets.all(AppSpace.gutter),
        child: AppButton(s.search_new, expand: true, onPressed: onNew),
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [said, const RowDivider(), way],
    );
  }

  Widget _closest(BuildContext context, int surah) {
    final s = PendingS.of(context);
    final name = surahDisplayName(context, surah);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        14,
        AppSpace.gutter,
        16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText(s.search_closest),
          BigName(name),
          const SizedBox(height: 14),
          AppButton(
            s.search_searchFor(name),
            expand: true,
            onPressed: () => onRun(name),
          ),
        ],
      ),
    );
  }
}
