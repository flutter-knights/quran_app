import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/usecases/load_hadith_texts.dart';

part 'kitab_reader_state.dart';

class KitabReaderCubit extends Cubit<KitabReaderState> {
  KitabReaderCubit({required this.book, required this.loadTexts})
    : super(const KitabReaderState(entries: []));

  final HadithBook book;
  final LoadHadithTexts loadTexts;

  Future<void> open({int? kitabId, String? number, HadithStatus? grade}) {
    final kutub = [for (final kitab in book.kutub) kitab.id];
    final from = kitabId == null ? 0 : kutub.indexOf(kitabId);
    final nothing =
        from < 0 || book.countOf(kitabId: kitabId, grade: grade) == 0;
    final reachable = nothing ? const <int>{} : {...kutub.skip(from)};
    final entries = [
      for (final entry in book.entries)
        if (reachable.contains(entry.kitabId) &&
            (grade == null || entry.grade == grade))
          entry,
    ];
    final wanted = number == null ? null : book.entryOf(number);
    final place = wanted == null ? -1 : book.positionOf(wanted);
    final at = entries.indexWhere((entry) => book.positionOf(entry) >= place);
    final anchor = at < 0 ? 0 : at;
    emit(
      KitabReaderState(
        entries: entries,
        grade: grade,
        anchor: anchor,
        start: anchor,
        end: anchor,
        texts: state.texts,
        opening: state.opening + 1,
      ),
    );
    return loadNext();
  }

  Future<void> loadNext() async {
    if (state.loading || state.reachedEnd) return;
    final KitabReaderState(:end, :entries, :opening) = state;
    var last = end + 1;
    while (last < entries.length && entries[last].page == entries[end].page) {
      last++;
    }
    emit(state.copyWith(loading: true, failure: () => null));
    final result = await loadTexts(book.slug, entries.sublist(end, last));
    if (isClosed || state.opening != opening) return;
    result.fold(
      (failure) => emit(state.copyWith(loading: false, failure: () => failure)),
      (texts) => emit(
        state.copyWith(
          loading: false,
          end: last,
          texts: {...state.texts, ...texts},
        ),
      ),
    );
  }

  Future<void> loadBefore() async {
    if (state.loadingBefore || state.reachedStart || !state.hasTexts) return;
    final KitabReaderState(:start, :entries, :opening) = state;
    var first = start - 1;
    while (first > 0 && entries[first - 1].page == entries[start - 1].page) {
      first--;
    }
    emit(state.copyWith(loadingBefore: true, failureBefore: () => null));
    final result = await loadTexts(book.slug, entries.sublist(first, start));
    if (isClosed || state.opening != opening) return;
    result.fold(
      (failure) => emit(
        state.copyWith(loadingBefore: false, failureBefore: () => failure),
      ),
      (texts) => emit(
        state.copyWith(
          loadingBefore: false,
          start: first,
          texts: {...state.texts, ...texts},
        ),
      ),
    );
  }
}
