import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book_space.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_hadith_books_space.dart';
import 'package:quran_app/features/quran_playback/domain/entities/recitation_space.dart';
import 'package:quran_app/features/quran_playback/domain/entities/reciter.dart';
import 'package:quran_app/features/quran_playback/domain/repositories/quran_playback_repo.dart';
import 'package:quran_app/features/tafsir/domain/usecases/clear_tafsir.dart';
import 'package:quran_app/features/tafsir/domain/usecases/get_tafsir_space.dart';

part 'storage_state.dart';

class StorageCubit extends Cubit<StorageState> {
  StorageCubit({
    required this.playback,
    required this.booksSpace,
    required this.tafsirSpace,
    required this.clearTafsir,
  }) : super(const StorageState());

  final QuranPlaybackRepo playback;
  final GetHadithBooksSpace booksSpace;
  final GetTafsirSpace tafsirSpace;
  final ClearTafsir clearTafsir;
  var _round = 0;

  Future<void> measure() async {
    final round = ++_round;
    final (recitations, books, tafsir) = await (
      playback.recitationSpaces(),
      booksSpace(),
      tafsirSpace(),
    ).wait;
    if (isClosed || round != _round) return;
    emit(
      StorageState(
        recitations: recitations.getOrElse(() => state.recitations),
        books: books.getOrElse(() => state.books),
        tafsir: tafsir.getOrElse(() => state.tafsir),
        measured: true,
        failed: recitations.isLeft() || books.isLeft() || tafsir.isLeft(),
      ),
    );
  }

  Future<bool> deleteCachedAyat(Reciter reciter, Set<int> kept) async =>
      (await playback.deleteCachedAyat(reciter: reciter, kept: kept)).isRight();

  Future<bool> deleteTafsir() async => (await clearTafsir()).isRight();
}
