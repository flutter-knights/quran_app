import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/ahadith/domain/entities/download_progress.dart';
import 'package:quran_app/features/ahadith/domain/usecases/delete_hadith_books.dart';
import 'package:quran_app/features/ahadith/domain/usecases/download_ahadith_book_use_case.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_local_hadith_texts.dart';

part 'download_book_state.dart';

class DownloadBookCubit extends HydratedCubit<DownloadBookState> {
  DownloadBookCubit({
    required this.downloadAhadithBookUseCase,
    required this.deleteHadithBooks,
    required this.localTexts,
  }) : super(const DownloadBookState());

  final DownloadAhadithBookUseCase downloadAhadithBookUseCase;
  final DeleteHadithBooks deleteHadithBooks;
  final GetLocalHadithTexts localTexts;
  final _running =
      <String, StreamSubscription<Either<Failure, DownloadProgress>>>{};
  final _finished = <String>{};

  void downloadBook({required String bookSlug}) {
    if (state.downloadedBooks.contains(bookSlug)) return;
    if (_running.containsKey(bookSlug)) return;
    _show(bookSlug, percent: 0);
    _running[bookSlug] = downloadAhadithBookUseCase(bookSlug).listen(
      (step) => step.fold(
        (failure) => _fail(bookSlug, failure),
        (step) => _show(bookSlug, percent: step.progress),
      ),
      onError: (Object error) => _fail(bookSlug, Failure.fromException(error)),
      onDone: () {
        if (_running.remove(bookSlug) == null || isClosed) return;
        _finished.add(bookSlug);
        _show(bookSlug, done: true);
      },
      cancelOnError: true,
    );
  }

  List<String> takeFinished() {
    final books = [
      for (final slug in _finished)
        if (state.of(slug) == BookDownload.done) slug,
    ];
    _finished.clear();
    return books;
  }

  void cancel(String bookSlug) {
    unawaited(_running.remove(bookSlug)?.cancel());
    _show(bookSlug);
  }

  Future<bool> delete(String bookSlug) async {
    cancel(bookSlug);
    final result = await deleteHadithBooks.one(bookSlug);
    if (isClosed) return result.isRight();
    if (result.isRight() || !localTexts.anyOf(bookSlug)) {
      _show(bookSlug, done: false);
    }
    return result.isRight();
  }

  Future<bool> deleteAll() async {
    [..._running.keys].forEach(cancel);
    final result = await deleteHadithBooks.all();
    if (!isClosed && result.isRight()) emit(const DownloadBookState());
    return result.isRight();
  }

  void _fail(String bookSlug, Failure failure) {
    unawaited(_running.remove(bookSlug)?.cancel());
    if (isClosed) return;
    _show(bookSlug, failure: failure);
  }

  void _show(String bookSlug, {int? percent, Failure? failure, bool? done}) {
    final wasDone = state.downloadedBooks.contains(bookSlug);
    emit(
      DownloadBookState(
        downloadedBooks: [
          for (final slug in state.downloadedBooks)
            if (slug != bookSlug) slug,
          if (done ?? wasDone) bookSlug,
        ],
        progress: {
          for (final MapEntry(:key, :value) in state.progress.entries)
            if (key != bookSlug) key: value,
          bookSlug: ?percent,
        },
        failed: {
          for (final MapEntry(:key, :value) in state.failed.entries)
            if (key != bookSlug) key: value,
          bookSlug: ?failure,
        },
      ),
    );
  }

  @override
  DownloadBookState fromJson(Map<String, dynamic> json) {
    final known = {
      ..._slugs(json['downloadedBooks']).where(localTexts.anyOf),
      ..._slugs(json['unfinishedBooks']),
    };
    return DownloadBookState(
      downloadedBooks: known.where(localTexts.allOf).toList(),
      failed: {
        for (final slug in known)
          if (!localTexts.allOf(slug)) slug: null,
      },
    );
  }

  static List<String> _slugs(Object? raw) =>
      raw is List ? raw.whereType<String>().toList() : const [];

  @override
  Map<String, dynamic> toJson(DownloadBookState state) => {
    'downloadedBooks': state.downloadedBooks,
    'unfinishedBooks': [...state.progress.keys, ...state.failed.keys],
  };

  @override
  Future<void> close() {
    for (final download in _running.values) {
      unawaited(download.cancel());
    }
    _running.clear();
    return super.close();
  }
}
