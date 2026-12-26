part of 'download_book_cubit.dart';

enum BookDownload { none, starting, running, failed, done }

class DownloadBookState extends Equatable {
  const DownloadBookState({
    this.downloadedBooks = const [],
    this.progress = const {},
    this.failed = const {},
  });

  final List<String> downloadedBooks;
  final Map<String, int> progress;
  final Map<String, Failure?> failed;

  BookDownload of(String slug) {
    if (progress[slug] case final percent?) {
      return percent == 0 ? BookDownload.starting : BookDownload.running;
    }
    if (downloadedBooks.contains(slug)) return BookDownload.done;
    return failed.containsKey(slug) ? BookDownload.failed : BookDownload.none;
  }

  int percentOf(String slug) => progress[slug] ?? 0;

  @override
  List<Object?> get props => [downloadedBooks, progress, failed];
}
