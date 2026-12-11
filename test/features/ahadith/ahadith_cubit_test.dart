import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_page.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_ahadith_page_use_case.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_book_chapters.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_book_statuses.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_cached_book.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_filtered_ahadith_page_use_case.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/ahadith_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_list_filter.dart';

class _MockPage extends Mock implements GetAhadithPageUseCase {}

class _MockFiltered extends Mock implements GetFilteredAhadithPageUseCase {}

class _MockChapters extends Mock implements GetBookChapters {}

class _MockStatuses extends Mock implements GetBookStatuses {}

class _MockCachedBook extends Mock implements GetCachedBook {}

Hadith _h(String number) => Hadith(
  hadithNumber: number,
  englishHadith: '',
  arabicHadith: '',
  englishNarrator: '',
  englishHeader: '',
  arabicHeader: '',
  status: HadithStatus.sahih,
  chapterId: 1,
);

HadithPage _page(String number, {bool last = false}) =>
    HadithPage(ahadithList: [_h(number)], currentPage: 1, lastPage: last);

void main() {
  late _MockPage pageUseCase;
  late _MockFiltered filteredUseCase;
  late _MockCachedBook cachedBook;
  late AhadithCubit cubit;

  setUpAll(
    () => registerFallbackValue(
      const AhadithPageParams(pageNumber: 1, bookSlug: 'b'),
    ),
  );

  setUp(() {
    pageUseCase = _MockPage();
    filteredUseCase = _MockFiltered();
    cachedBook = _MockCachedBook();
    final chapters = _MockChapters();
    final statuses = _MockStatuses();
    when(() => chapters.call(any())).thenReturn(const []);
    when(() => statuses.call(any())).thenReturn({HadithStatus.sahih});
    cubit = AhadithCubit(
      getAhadithPageUseCase: pageUseCase,
      getFilteredAhadithPageUseCase: filteredUseCase,
      getBookChapters: chapters,
      getBookStatuses: statuses,
      getCachedBook: cachedBook,
    );
  });

  tearDown(() => cubit.close());

  test('a page in flight when the filter changes is dropped', () async {
    final stale = Completer<Either<Failure, HadithPage>>();
    when(() => pageUseCase.call(any())).thenAnswer((_) => stale.future);
    when(
      () => filteredUseCase.call(
        pageNumber: any(named: 'pageNumber'),
        bookSlug: any(named: 'bookSlug'),
        status: any(named: 'status'),
        chapterId: any(named: 'chapterId'),
      ),
    ).thenAnswer((_) async => Right(_page('new', last: true)));

    final first = cubit.fetchAhadith(bookSlug: 'b');
    cubit.applyFilter(
      const HadithListFilter(status: HadithStatus.sahih),
      isDownloaded: false,
    );
    await pumpEventQueue();
    stale.complete(Right(_page('old')));
    await first;

    expect(cubit.ahadith.map((h) => h.hadithNumber), ['new']);
    expect(cubit.pageNumber, 2);
    expect(cubit.state, isA<AhadithLoaded>());
  });

  test(
    'a second fetch while one is loading does not repeat the page',
    () async {
      final pending = Completer<Either<Failure, HadithPage>>();
      when(() => pageUseCase.call(any())).thenAnswer((_) => pending.future);

      final first = cubit.fetchAhadith(bookSlug: 'b');
      await cubit.fetchAhadith(bookSlug: 'b');
      pending.complete(Right(_page('1')));
      await first;

      verify(() => pageUseCase.call(any())).called(1);
      expect(cubit.ahadith, hasLength(1));
    },
  );

  test('filtering a downloaded book loads it once and emits once', () async {
    when(
      () => pageUseCase.call(any()),
    ).thenAnswer((_) async => Right(_page('1')));
    when(
      () => cachedBook.call('b'),
    ).thenAnswer((_) async => Right([_h('1'), _h('2'), _h('3')]));

    await cubit.fetchAhadith(bookSlug: 'b');
    final states = <AhadithState>[];
    final sub = cubit.stream.listen(states.add);
    cubit.applyFilter(
      const HadithListFilter(status: HadithStatus.sahih),
      isDownloaded: true,
    );
    await pumpEventQueue();
    await sub.cancel();

    expect(states, hasLength(1));
    expect((states.single as AhadithLoaded).lastPage, isTrue);
    expect(cubit.ahadith, hasLength(3));
    verify(() => cachedBook.call('b')).called(1);
    verify(() => pageUseCase.call(any())).called(1);
  });

  test('a failed first page ends in a non-pagination error', () async {
    when(
      () => pageUseCase.call(any()),
    ).thenAnswer((_) async => const Left(UnknownFailure('boom')));

    await cubit.fetchAhadith(bookSlug: 'b');

    expect(cubit.state, isA<AhadithError>());
    expect((cubit.state as AhadithError).paginationError, isFalse);
  });
}
