import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/counted.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_chip.dart';
import 'package:quran_app/core/widgets/controls/search_field.dart';
import 'package:quran_app/core/widgets/feedback/state_view.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/layout/app_page.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/download_book_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_names.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_routes.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/docked_mini_player.dart';
import 'package:quran_app/features/search/domain/entities/place.dart';
import 'package:quran_app/features/search/presentation/cubit/hadith_wording_cubit.dart';
import 'package:quran_app/features/search/presentation/cubit/recent_searches_cubit.dart';
import 'package:quran_app/features/search/presentation/cubit/search_cubit.dart';
import 'package:quran_app/features/search/presentation/utils/search_routes.dart';
import 'package:quran_app/features/search/presentation/utils/search_words.dart';
import 'package:quran_app/features/search/presentation/widgets/hadith_rows.dart';
import 'package:quran_app/features/search/presentation/widgets/matching_hadith_list.dart';
import 'package:quran_app/features/search/presentation/widgets/place_pad.dart';
import 'package:quran_app/features/search/presentation/widgets/search_results.dart';
import 'package:quran_app/features/search/presentation/widgets/search_start.dart';
import 'package:quran_app/features/surah/presentation/cubit/last_read/last_read_cubit.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({
    super.key,
    this.query = '',
    this.bookSlug,
    this.adhkarFirst = false,
  });

  factory SearchPage.from(Object? extra, {bool adhkarFirst = false}) =>
      SearchPage(
        query: extra is String ? extra : '',
        bookSlug: extra is HadithSearchScope ? extra.bookSlug : null,
        adhkarFirst: adhkarFirst,
      );

  final String query;
  final String? bookSlug;
  final bool adhkarFirst;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  static const _speechPause = Duration(milliseconds: 700);

  late final _search = context.read<SearchCubit>();
  late final _field = TextEditingController(text: widget.query);
  late final _focus = FocusNode()..addListener(_onFocus);
  late String? _book = widget.bookSlug;
  bool _pad = false;
  String _spoken = '';
  String _shown = '';
  Timer? _speech;

  @override
  void initState() {
    super.initState();
    _search.limitTo(_book);
    if (widget.query.isNotEmpty) _search.search(widget.query, now: true);
  }

  @override
  void dispose() {
    _speech?.cancel();
    _field.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onFocus() {
    if (_focus.hasFocus && _pad) setState(() => _pad = false);
  }

  void _run(String query) {
    _field.text = query;
    _focus.unfocus();
    _search.search(query, now: true).then((_) => _record());
  }

  Future<void> _submit(String text) async {
    final query = text.trim();
    bool answered() => _search.state.answer?.query == query;
    final seen = answered();
    if (!seen) await _search.search(query, now: true);
    if (!mounted || !answered()) return;
    final state = _search.state;
    if (seen && _book == null && state.isNothing) {
      if (state.answer!.closest case final surah?) {
        return _run(surahDisplayName(context, surah));
      }
      if (state.loneWord == null) return _startAgain();
    }
    _record();
    opens(context, state.answer!.place)?.call();
  }

  void _startAgain() {
    _field.clear();
    _search.search('');
    _focus.requestFocus();
  }

  void _record() {
    if (!mounted || _search.state.isBlank) return;
    final state = _search.state;
    final answer = state.answer!;
    context.read<RecentSearchesCubit>().record(switch (answer.place) {
      HadithPlace(:final bookSlug, :final number) => hadithName(
        context,
        bookSlug,
        number.split(',').first,
      ),
      _ => answer.query,
    }, total: state.isCounting ? null : state.total);
  }

  void _openPad() {
    _focus.unfocus();
    setState(() => _pad = true);
  }

  void _everywhere() {
    setState(() => _book = null);
    _search
      ..limitTo(null)
      ..search(_field.text, now: true);
  }

  void _onState(BuildContext context, SearchState state) {
    _speech?.cancel();
    final asked = state.isBlank ? '' : state.answer!.query;
    if (asked != _shown) {
      setState(() {
        _spoken = '';
        _shown = asked;
      });
      final scroll = PrimaryScrollController.maybeOf(context);
      if (scroll != null && scroll.hasClients) scroll.jumpTo(0);
    }
    if (state.isBlank) return;
    _speech = Timer(_speechPause, () => _announce(state));
    if (state.isCounting) return;
    final recents = context.read<RecentSearchesCubit>();
    final query = state.answer!.query;
    if (recents.state.firstOrNull?.query == query) {
      recents.record(query, total: state.total);
    }
    final downloads = context.read<DownloadBookCubit>().state;
    if (state.found.any((slug) => downloads.of(slug) != BookDownload.done)) {
      context.read<HadithWordingCubit>().check();
    }
  }

  void _announce(SearchState state) {
    final answer = state.answer!;
    final s = PendingS.of(context);
    final hadith = state.hadithTotal > 0 || answer.place != null
        ? state.hadithTotal
        : state.reordered.length;
    setState(() {
      _spoken = state.isNothing
          ? s.adhkar_searchEmpty
          : joined(context, [
              if (answer.place case final place?) placeName(context, place),
              if (answer.ayat.isNotEmpty)
                Counted.ayah.of(context, answer.ayat.length),
              if (answer.adhkar.isNotEmpty)
                Counted.dhikr.of(context, answer.adhkar.length),
              if (!state.isCounting && hadith > 0)
                Counted.hadith.of(context, hadith),
            ]);
    });
  }

  AyahIdentifier get _padStart {
    final last = context.read<LastReadCubit>().state;
    return last?.ayah ?? firstAyahOn(last?.page ?? 1);
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    final playing = context.select((PlaybackCubit c) => c.state.isActive);
    return PopScope(
      canPop: !_pad,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) setState(() => _pad = false);
      },
      child: AppPage(
        big: true,
        titleWidget: SearchField(
          controller: _field,
          focusNode: _focus,
          hint: _book == null ? s.search_hint : s.search_hintBook,
          autofocus: widget.query.isEmpty,
          onChanged: _search.search,
          onSubmitted: _submit,
        ),
        bottom: playing && !typing && !_pad ? const DockedMiniPlayer() : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              container: true,
              liveRegion: true,
              label: _spoken,
              child: const SizedBox(height: 1),
            ),
            if (_book case final book? when !_pad) _bookChip(context, book),
            Expanded(
              child: BlocConsumer<SearchCubit, SearchState>(
                listener: _onState,
                builder: (context, state) => _pad
                    ? PlacePad(
                        start: _padStart,
                        onOpen: (ayah) => openAyah(context, ayah),
                      )
                    : state.isBlank
                    ? SearchStart(bookSlug: _book, onRun: _run, onPad: _openPad)
                    : _book != null && state.answer!.place == null
                    ? _BookResults(
                        state: state,
                        bookSlug: _book!,
                        onOpened: _record,
                      )
                    : SearchResults(
                        state: state,
                        adhkarFirst: widget.adhkarFirst,
                        onOpened: _record,
                        onRun: _run,
                        onNew: _startAgain,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bookChip(BuildContext context, String book) {
    final s = PendingS.of(context);
    final label = s.search_inBook(hadithBookTitle(context, book));
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        0,
        AppSpace.gutter,
        4,
      ),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: AppChip(
          label,
          selected: true,
          trailingIcon: AppIcons.close,
          semanticsLabel: joined(context, [label, s.search_searchAll]),
          onTap: _everywhere,
        ),
      ),
    );
  }
}

class _BookResults extends StatelessWidget {
  const _BookResults({
    required this.state,
    required this.bookSlug,
    required this.onOpened,
  });

  final SearchState state;
  final String bookSlug;
  final VoidCallback onOpened;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final found = state.books[bookSlug];
    if (found == null) return const HadithSkeletons();
    if (found.failure case final failure?) {
      return ListView(
        primary: true,
        children: [
          SearchNotice(
            title: failure.message,
            message: s.search_bookFailed(hadithBookTitle(context, bookSlug)),
            onRetry: context.read<SearchCubit>().retryBooks,
          ),
        ],
      );
    }
    final inOrder = found.total > 0;
    final entries = inOrder ? found.entries : found.reordered;
    if (entries.isEmpty) {
      return StateView(icon: AppIcons.search, title: s.search_noHadith);
    }
    final total = Counted.hadith.of(
      context,
      inOrder ? found.total : entries.length,
    );
    return MatchingHadithList(
      entries: [for (final entry in entries) (bookSlug, entry)],
      query: state.answer!.query,
      onOpened: onOpened,
      lead: !inOrder
          ? SearchSaid(
              title: s.search_otherOrder,
              line: s.search_otherOrderNote,
              more: total,
            )
          : Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.gutter,
                8,
                AppSpace.gutter,
                4,
              ),
              child: AppText(
                entries.length < found.total
                    ? s.search_shownOf(
                        entries.length.toLocalized(context),
                        total,
                      )
                    : total,
                role: TextRole.heading,
                heading: true,
              ),
            ),
    );
  }
}
