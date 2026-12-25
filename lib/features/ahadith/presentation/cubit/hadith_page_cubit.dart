import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_hadith_by_number.dart';

part 'hadith_page_state.dart';

class HadithPageCubit extends Cubit<HadithPageState> {
  HadithPageCubit({
    required this.bookSlug,
    required this.book,
    required this.getHadith,
    required String number,
    Hadith? hadith,
    this.grade,
  }) : super(
         HadithPageState(
           number: number,
           entry: book?.entryOf(number),
           hadith: hadith,
         ),
       );

  final String bookSlug;
  final HadithBook? book;
  final GetHadithByNumber getHadith;
  final HadithStatus? grade;

  HadithEntry? get next => _beside(1);
  HadithEntry? get previous => _beside(-1);

  HadithEntry? _beside(int by) {
    final entry = state.entry;
    final book = this.book;
    if (entry == null || book == null) return null;
    return by > 0
        ? book.next(entry, grade: grade)
        : book.previous(entry, grade: grade);
  }

  Future<void> load() async {
    if (state.hadith != null || state.loading || state.movingTo != null) return;
    final HadithPageState(:number, :entry) = state;
    emit(HadithPageState(number: number, entry: entry, loading: true));
    final result = await getHadith(bookSlug: bookSlug, hadithNumber: number);
    if (isClosed) return;
    result.fold(
      (failure) =>
          emit(HadithPageState(number: number, entry: entry, failure: failure)),
      (hadith) =>
          emit(HadithPageState(number: number, entry: entry, hadith: hadith)),
    );
  }

  Future<void> goNext() => _go(next);

  Future<void> goPrevious() => _go(previous);

  Future<void> retryMove() => _go(state.missed?.entry);

  void forgetMissed() {
    final HadithPageState(:number, :entry, :hadith, :failure) = state;
    emit(
      HadithPageState(
        number: number,
        entry: entry,
        hadith: hadith,
        failure: failure,
      ),
    );
  }

  Future<void> _go(HadithEntry? target) async {
    if (target == null || state.movingTo != null || state.loading) return;
    final HadithPageState(:number, :entry, :hadith, :failure) = state;
    HadithPageState stay({
      HadithEntry? movingTo,
      ({HadithEntry entry, Failure failure})? missed,
    }) => HadithPageState(
      number: number,
      entry: entry,
      hadith: hadith,
      failure: failure,
      movingTo: movingTo,
      missed: missed,
    );
    emit(stay(movingTo: target));
    final result = await getHadith(
      bookSlug: bookSlug,
      hadithNumber: target.number,
    );
    if (isClosed) return;
    result.fold(
      (failure) => emit(stay(missed: (entry: target, failure: failure))),
      (hadith) => emit(
        HadithPageState(number: target.number, entry: target, hadith: hadith),
      ),
    );
  }
}
