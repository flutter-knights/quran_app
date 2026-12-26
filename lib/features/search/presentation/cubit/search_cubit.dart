import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/search/domain/entities/book_answer.dart';
import 'package:quran_app/features/search/domain/entities/search_answer.dart';
import 'package:quran_app/features/search/domain/usecases/find_answer.dart';
import 'package:quran_app/features/search/domain/usecases/find_in_book.dart';

part 'search_state.dart';

class SearchCubit extends Cubit<SearchState> {
  SearchCubit(this._find, this._findInBook) : super(const SearchState());

  static const answerPause = Duration(milliseconds: 120);
  static const hadithPause = Duration(milliseconds: 500);

  final FindAnswer _find;
  final FindInBook _findInBook;
  final _loading = <(int, String)>{};
  String? _bookSlug;
  Timer? _toAnswer;
  Timer? _toCount;
  int _asked = 0;

  void limitTo(String? bookSlug) => _bookSlug = bookSlug;

  Future<void> search(String text, {bool now = false}) async {
    final query = text.trim();
    final asked = ++_asked;
    _toAnswer?.cancel();
    _toCount?.cancel();
    if (query.isEmpty) return emit(const SearchState());
    if (now) {
      await _answer(query, asked);
      unawaited(_count(asked));
      return;
    }
    final answered = Completer<void>();
    _toAnswer = Timer(
      answerPause,
      () => answered.complete(_answer(query, asked)),
    );
    _toCount = Timer(
      hadithPause,
      () => answered.future.then((_) => _count(asked)),
    );
  }

  Future<void> _answer(String query, int asked) async {
    final answer = await _find(query, bookSlug: _bookSlug);
    if (_isStale(asked)) return;
    emit(
      SearchState(
        answer: answer,
        slugs: !answer.searched
            ? const []
            : _bookSlug == null
            ? hadithBookSlugs
            : [_bookSlug!],
      ),
    );
  }

  Future<void> retryBooks() async {
    emit(
      state.withBooks({
        for (final MapEntry(:key, :value) in state.books.entries)
          if (value.failure == null) key: value,
      }),
    );
    await _count(_asked);
  }

  Future<void> loadMore(String bookSlug) async {
    final known = state.books[bookSlug];
    final asked = _asked;
    if (known == null || !known.hasMore || !_loading.add((asked, bookSlug))) {
      return;
    }
    if (known.pageFailure != null) {
      emit(state.withBooks({...state.books, bookSlug: known.nextPage()}));
    }
    final more = await _findInBook.more(bookSlug, state.answer!.query, known);
    _loading.remove((asked, bookSlug));
    if (_isStale(asked)) return;
    emit(state.withBooks({...state.books, bookSlug: more}));
  }

  Future<void> _count(int asked) async {
    if (_isStale(asked)) return;
    final query = state.answer!.query;
    for (final slug in state.slugs) {
      if (state.books.containsKey(slug)) continue;
      final found = await _findInBook(slug, query);
      if (_isStale(asked)) return;
      emit(state.withBooks({...state.books, slug: found}));
    }
  }

  bool _isStale(int asked) => asked != _asked || isClosed;

  @override
  Future<void> close() {
    _toAnswer?.cancel();
    _toCount?.cancel();
    _findInBook.dispose();
    return super.close();
  }
}
