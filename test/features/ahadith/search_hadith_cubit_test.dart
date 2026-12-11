import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/repositories/ahadith_search_repository.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/download_book_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/search_hadith_cubit.dart';

class _MockDownload extends Mock implements DownloadBookCubit {}

class _MockSearchRepo extends Mock implements AhadithSearchRepository {}

void main() {
  test('a slow response does not overwrite a cleared query', () async {
    final download = _MockDownload();
    when(
      () => download.state,
    ).thenReturn(const DownloadBookInitial(downloadedBooks: []));
    final repo = _MockSearchRepo();
    final pending = Completer<Either<Failure, List<Hadith>>>();
    when(
      () => repo.searchHadiths(
        query: any(named: 'query'),
        bookSlug: any(named: 'bookSlug'),
        isDownloaded: any(named: 'isDownloaded'),
        status: any(named: 'status'),
        chapterId: any(named: 'chapterId'),
      ),
    ).thenAnswer((_) => pending.future);
    final cubit = SearchHadithCubit(
      downloadBookCubit: download,
      ahadithSearchRepository: repo,
    );

    await cubit.searchAhadith('abc', 'b');
    await Future<void>.delayed(const Duration(milliseconds: 350));
    expect(cubit.state, isA<SearchHadithLoading>());

    await cubit.searchAhadith('', 'b');
    pending.complete(const Right([]));
    await pumpEventQueue();

    expect(cubit.state, isA<SearchHadithInitial>());
    await cubit.close();
  });
}
