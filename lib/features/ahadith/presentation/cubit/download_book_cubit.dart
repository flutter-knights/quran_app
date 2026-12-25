import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:quran_app/features/ahadith/domain/usecases/download_ahadith_book_use_case.dart';

part 'download_book_state.dart';

class DownloadBookCubit extends HydratedCubit<DownloadBookState> {
  final DownloadAhadithBookUseCase downloadAhadithBookUseCase;
  final Map<String, StreamSubscription> _subscriptions = {};
  DownloadBookCubit({required this.downloadAhadithBookUseCase})
    : super(DownloadBookInitial(downloadedBooks: []));

  Future<void> downloadBook({required String bookSlug}) async {
    if (state.downloadedBooks.contains(bookSlug)) return;
    if (_subscriptions.containsKey(bookSlug)) return;
    final result = downloadAhadithBookUseCase.call(bookSlug);
    emit(
      DownloadingBook(
        downloadedBooks: state.downloadedBooks,
        downloadingProgress: {},
      ),
    );
    _subscriptions[bookSlug] = result.listen(
      (downloadProgress) {
        final Map<String, int> currentProgress = state is DownloadingBook
            ? Map<String, int>.from(
                (state as DownloadingBook).downloadingProgress,
              )
            : {};
        currentProgress[bookSlug] = downloadProgress.progress;
        emit(
          DownloadingBook(
            downloadedBooks: state.downloadedBooks,
            downloadingProgress: currentProgress,
          ),
        );
      },
      onError: (e) {
        _subscriptions.remove(bookSlug);
        emit(
          DownloadFailure(e.toString(), downloadedBooks: state.downloadedBooks),
        );
      },
      onDone: () {
        _subscriptions.remove(bookSlug);
        emit(
          DownloadSuccess(
            downloadedBooks: [...state.downloadedBooks, bookSlug],
          ),
        );
      },
      cancelOnError: true,
    );
  }

  @override
  DownloadBookState? fromJson(Map<String, dynamic> json) {
    // Never throw here — a bad persisted entry would otherwise crash the app on
    // launch (this cubit rehydrates at startup). Fall back to "nothing
    // downloaded".
    try {
      final raw = json['downloadedBooks'];
      final downloadedBooks = raw is List
          ? raw.whereType<String>().toList()
          : <String>[];
      return DownloadBookInitial(downloadedBooks: downloadedBooks);
    } catch (_) {
      return DownloadBookInitial(downloadedBooks: const []);
    }
  }

  @override
  Map<String, dynamic>? toJson(DownloadBookState state) {
    return {'downloadedBooks': state.downloadedBooks};
  }

  @override
  Future<void> close() {
    _subscriptions.forEach((key, value) => value.cancel());
    return super.close();
  }
}
