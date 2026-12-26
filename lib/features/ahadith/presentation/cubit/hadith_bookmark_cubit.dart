import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/hadith.dart';
import '../../domain/entities/hadith_bookmark.dart';
import '../../domain/usecases/get_hadith_bookmarks.dart';
import '../../domain/usecases/get_hadith_by_number.dart';
import '../../domain/usecases/remove_saved_hadith.dart';
import '../../domain/usecases/save_hadith.dart';
import 'hadith_bookmark_state.dart';

typedef RemovedHadith = ({HadithBookmark bookmark, int at, Hadith? hadith});

class HadithBookmarkCubit extends Cubit<HadithBookmarkState> {
  HadithBookmarkCubit({
    required this.getBookmarks,
    required this.saveHadith,
    required this.removeSaved,
    required this.getHadith,
  }) : super(const HadithBookmarkState()) {
    load();
  }

  final GetHadithBookmarks getBookmarks;
  final SaveHadith saveHadith;
  final RemoveSavedHadith removeSaved;
  final GetHadithByNumber getHadith;

  var _loadingTexts = false;

  Future<void> load() async {
    final result = await getBookmarks();
    if (isClosed) return;
    result.fold(
      (failure) => emit(state.copyWith(error: failure.message)),
      (saved) => emit(
        HadithBookmarkState(
          loaded: true,
          bookmarks: {for (final item in saved) item.bookmark},
          texts: {for (final item in saved) item.bookmark: ?item.hadith},
        ),
      ),
    );
  }

  Future<bool> toggle(HadithBookmark bookmark, {Hadith? hadith}) async {
    if (!state.loaded) return false;
    return state.contains(bookmark)
        ? await remove(bookmark) != null
        : await save(bookmark, hadith: hadith);
  }

  Future<bool> save(HadithBookmark bookmark, {Hadith? hadith, int? at}) async {
    final result = await saveHadith(bookmark, hadith: hadith, at: at);
    if (isClosed) return result.isRight();
    return result.fold(
      (failure) {
        emit(state.copyWith(error: failure.message));
        return false;
      },
      (_) {
        final others = [
          for (final other in state.bookmarks)
            if (other != bookmark) other,
        ];
        emit(
          state.copyWith(
            bookmarks: {
              ...others.take(at ?? others.length),
              bookmark,
              ...others.skip(at ?? others.length),
            },
            texts: {...state.texts, bookmark: ?hadith},
          ),
        );
        return true;
      },
    );
  }

  Future<RemovedHadith?> remove(HadithBookmark bookmark) async {
    final hadith = state.texts[bookmark];
    final result = await removeSaved(bookmark);
    if (isClosed) return null;
    return result.fold(
      (failure) {
        emit(state.copyWith(error: failure.message));
        return null;
      },
      (at) {
        emit(
          state.copyWith(
            bookmarks: {...state.bookmarks}..remove(bookmark),
            texts: {...state.texts}..remove(bookmark),
            withoutText: {...state.withoutText}..remove(bookmark),
          ),
        );
        return (bookmark: bookmark, at: at, hadith: hadith);
      },
    );
  }

  Future<bool> restore(RemovedHadith removed) async {
    final back = await save(
      removed.bookmark,
      hadith: removed.hadith,
      at: removed.at,
    );
    if (back && !isClosed) unawaited(_fillTexts());
    return back;
  }

  Future<void> loadTexts() async {
    if (state.withoutText.isNotEmpty) {
      emit(state.copyWith(withoutText: const {}));
    }
    await _fillTexts();
  }

  HadithBookmark? get _unanswered => state.bookmarks
      .where((b) => !state.texts.containsKey(b))
      .where((b) => !state.withoutText.containsKey(b))
      .firstOrNull;

  Future<void> _fillTexts() async {
    if (_loadingTexts) return;
    _loadingTexts = true;
    for (var next = _unanswered; next != null; next = _unanswered) {
      final bookmark = next;
      final result = await getHadith(
        bookSlug: bookmark.bookSlug,
        hadithNumber: bookmark.hadithNumber,
      );
      if (isClosed) return;
      final (hadith, failure) = result.fold(
        (failure) => (null, failure),
        (hadith) => (hadith, null),
      );
      if (!state.contains(bookmark)) continue;
      if (hadith == null) {
        emit(
          state.copyWith(
            withoutText: {...state.withoutText, bookmark: failure},
          ),
        );
        continue;
      }
      emit(state.copyWith(texts: {...state.texts, bookmark: hadith}));
      await saveHadith.text(bookmark, hadith);
      if (isClosed) return;
    }
    _loadingTexts = false;
  }
}
