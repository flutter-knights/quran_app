import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/ahadith/domain/entities/download_progress.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book_space.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_bookmark.dart';
import 'package:quran_app/features/ahadith/domain/entities/saved_hadith.dart';
import 'package:quran_app/features/ahadith/domain/repositories/ahadith_repository.dart';
import 'package:quran_app/features/ahadith/domain/repositories/daily_hadith_repository.dart';
import 'package:quran_app/features/ahadith/domain/repositories/hadith_bookmark_repository.dart';
import 'package:quran_app/features/ahadith/domain/usecases/delete_hadith_books.dart';
import 'package:quran_app/features/ahadith/domain/usecases/download_ahadith_book_use_case.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_daily_hadith.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_hadith_bookmarks.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_hadith_by_number.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_local_hadith_texts.dart';
import 'package:quran_app/features/ahadith/domain/usecases/load_hadith_texts.dart';
import 'package:quran_app/features/ahadith/domain/usecases/remove_saved_hadith.dart';
import 'package:quran_app/features/ahadith/domain/usecases/save_hadith.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/download_book_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/hadith_bookmark_cubit.dart';

import '../hadith_fixture.dart';

class FakeAhadith
    implements
        AhadithRepository,
        HadithBookmarkRepository,
        DailyHadithRepository {
  Failure? failure;
  Future<void>? gate;
  var online = true;
  var today = '10';
  var unreadable = false;
  var uncopied = false;
  final absent = <String>{};
  final asked = <String>[];
  final cached = <String, Map<String, Hadith>>{};
  final texts = <String, Hadith>{};
  final cut = <String>{};
  final deleted = <String>[];
  final days = <DateTime>[];
  final keptTexts = <HadithBookmark>[];
  var saved = <SavedHadith>[];
  Stream<Either<Failure, DownloadProgress>> download = const Stream.empty();

  void Function() downloadOpens() {
    final steps = StreamController<Either<Failure, DownloadProgress>>();
    download = steps.stream;
    return steps.close;
  }

  late final getHadith = GetHadithByNumber(this);
  late final loadTexts = LoadHadithTexts(this);
  late final daily = GetDailyHadith(this);

  DownloadBookCubit downloads() => DownloadBookCubit(
    downloadAhadithBookUseCase: DownloadAhadithBookUseCase(
      ahadithRepository: this,
    ),
    deleteHadithBooks: DeleteHadithBooks(this, this),
    localTexts: GetLocalHadithTexts(this),
  );

  HadithBookmarkCubit bookmarks() => HadithBookmarkCubit(
    getBookmarks: GetHadithBookmarks(this),
    saveHadith: SaveHadith(this),
    removeSaved: RemoveSavedHadith(this),
    getHadith: getHadith,
  );

  Either<Failure, T> _answer<T>(T value) {
    final failure = this.failure;
    return failure == null ? Right(value) : Left(failure);
  }

  Hadith? _text(String bookSlug, String number) {
    final entry = bookOf(bookSlug).entryOf(number);
    if (entry == null || absent.contains(entry.number)) return null;
    return texts[entry.number] ??
        textOf(entry.number, kitabId: entry.kitabId, status: entry.grade);
  }

  @override
  Map<String, Hadith> localTexts(String bookSlug, Iterable<String> numbers) => {
    for (final number in numbers) number: ?cached[bookSlug]?[number],
  };

  @override
  bool hasTexts(String bookSlug) => cached[bookSlug]?.isNotEmpty ?? false;

  @override
  bool hasWholeBook(String bookSlug) =>
      hasTexts(bookSlug) && !cut.contains(bookSlug);

  @override
  Future<Either<Failure, Map<String, Hadith>>> getTexts(
    String bookSlug,
    List<HadithEntry> entries,
  ) async {
    asked.add('$bookSlug ${entries.first.number}');
    await gate;
    return _answer({
      for (final entry in entries) entry.number: ?_text(bookSlug, entry.number),
    });
  }

  @override
  Future<Either<Failure, Hadith?>> getHadithByNumber({
    required String bookSlug,
    required String hadithNumber,
  }) async {
    asked.add('$bookSlug $hadithNumber');
    await gate;
    return _answer(_text(bookSlug, hadithNumber));
  }

  @override
  Stream<Either<Failure, DownloadProgress>> downloadBook(String bookSlug) =>
      download;

  @override
  Future<Either<Failure, List<HadithBookSpace>>> booksSpace() async =>
      _answer([]);

  @override
  Future<Either<Failure, Unit>> deleteBook(String bookSlug) async {
    deleted.add(bookSlug);
    return _answer(unit);
  }

  @override
  Future<Either<Failure, Unit>> deleteAllBooks() async {
    deleted.add('all');
    return _answer(unit);
  }

  @override
  Future<bool> isSourceReachable() async => online;

  @override
  Future<Either<Failure, List<SavedHadith>>> getAll() async =>
      unreadable ? const Left(CacheFailure('تعذّرت القراءة')) : Right(saved);

  @override
  Future<Either<Failure, Unit>> keepLocalTexts() async =>
      uncopied ? const Left(CacheFailure('')) : const Right(unit);

  @override
  Future<Either<Failure, Unit>> save(
    HadithBookmark bookmark, {
    Hadith? hadith,
    int? at,
  }) async => _answer(unit);

  @override
  Future<Either<Failure, int>> remove(HadithBookmark bookmark) async =>
      _answer(saved.indexWhere((s) => s.bookmark == bookmark));

  @override
  Future<Either<Failure, Unit>> keepText(
    HadithBookmark bookmark,
    Hadith hadith,
  ) async {
    keptTexts.add(bookmark);
    return _answer(unit);
  }

  @override
  Future<Either<Failure, ({Hadith hadith, String bookSlug})>> getDailyHadith(
    DateTime date,
  ) async {
    days.add(date);
    await gate;
    return _answer((
      hadith: _text('sahih-bukhari', today)!,
      bookSlug: 'sahih-bukhari',
    ));
  }
}
