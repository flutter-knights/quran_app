part of 'storage_cubit.dart';

class StorageState extends Equatable {
  const StorageState({
    this.recitations = const [],
    this.books = const [],
    this.tafsir = 0,
    this.measured = false,
    this.failed = false,
  });

  final List<RecitationSpace> recitations;
  final List<HadithBookSpace> books;
  final int tafsir;
  final bool measured;
  final bool failed;

  int get booksTotal => books.fold(0, (sum, book) => sum + book.bytes);

  int get total => recitations.fold(
    booksTotal + tafsir,
    (sum, recitation) => sum + recitation.total,
  );

  @override
  List<Object?> get props => [recitations, books, tafsir, measured, failed];
}
