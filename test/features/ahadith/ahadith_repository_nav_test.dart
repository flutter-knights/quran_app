import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/features/ahadith/data/datasources/local/ahadith_local_data_source.dart';
import 'package:quran_app/features/ahadith/data/datasources/remote/ahadith_remote_data_source.dart';
import 'package:quran_app/features/ahadith/data/repositories/ahadith_repository_impl.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_page.dart';

class _MockLocal extends Mock implements AhadithLocalDataSource {}

class _MockRemote extends Mock implements AhadithRemoteDataSource {}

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

/// A densely-numbered page: page p holds numbers (p-1)*100+1 .. p*100.
HadithPage _numericPage(int p) => HadithPage(
  ahadithList: [for (var i = (p - 1) * 100 + 1; i <= p * 100; i++) _h('$i')],
  currentPage: p,
  lastPage: false,
);

void main() {
  late _MockLocal local;
  late _MockRemote remote;
  late AhadithRepositoryImpl sut;

  setUp(() {
    local = _MockLocal();
    remote = _MockRemote();
    sut = AhadithRepositoryImpl(
      ahadithLocalDataSource: local,
      ahadithRemoteDataSource: remote,
      allChapters: const {},
    );
  });

  group('estimate fast path (bounded reads, no page-1 scan)', () {
    test('next of a deep hadith reads only a few pages', () async {
      var reads = 0;
      when(() => local.getCachedPage(any(), any())).thenAnswer((inv) {
        reads++;
        return _numericPage(inv.positionalArguments[0] as int);
      });

      final result = await sut.getNextHadith(
        bookSlug: 'sahih-bukhari',
        currentHadithNumber: '5000',
      );

      result.fold(
        (f) => fail('expected Right, got Left($f)'),
        (h) => expect(h?.hadithNumber, '5001'),
      );
      // Estimate page 50 (+ probe 49 + rollover 51) — nowhere near 50 pages.
      expect(reads, lessThanOrEqualTo(4));
    });

    test('previous of a deep hadith reads only a few pages', () async {
      var reads = 0;
      when(() => local.getCachedPage(any(), any())).thenAnswer((inv) {
        reads++;
        return _numericPage(inv.positionalArguments[0] as int);
      });

      final result = await sut.getPreviousHadith(
        bookSlug: 'sahih-bukhari',
        currentHadithNumber: '5000',
      );

      result.fold(
        (f) => fail('expected Right, got Left($f)'),
        (h) => expect(h?.hadithNumber, '4999'),
      );
      expect(reads, lessThanOrEqualTo(4));
    });
  });

  group('fallback full scan (estimate cannot apply)', () {
    test('non-numeric numbering still resolves the next hadith', () async {
      // Estimate can't be computed from '7b', so it must fall back to the scan.
      when(() => local.getCachedPage(1, 'sahih-bukhari')).thenReturn(
        HadithPage(
          ahadithList: [_h('7a'), _h('7b'), _h('7c')],
          currentPage: 1,
          lastPage: true,
        ),
      );

      final result = await sut.getNextHadith(
        bookSlug: 'sahih-bukhari',
        currentHadithNumber: '7b',
      );

      result.fold(
        (f) => fail('expected Right, got Left($f)'),
        (h) => expect(h?.hadithNumber, '7c'),
      );
    });

    test('non-numeric numbering still resolves the previous hadith', () async {
      when(() => local.getCachedPage(1, 'sahih-bukhari')).thenReturn(
        HadithPage(
          ahadithList: [_h('7a'), _h('7b'), _h('7c')],
          currentPage: 1,
          lastPage: true,
        ),
      );

      final result = await sut.getPreviousHadith(
        bookSlug: 'sahih-bukhari',
        currentHadithNumber: '7b',
      );

      result.fold(
        (f) => fail('expected Right, got Left($f)'),
        (h) => expect(h?.hadithNumber, '7a'),
      );
    });
  });

  group('errors and lookups', () {
    setUp(() => when(() => local.getCachedPage(any(), any())).thenReturn(null));

    test(
      'a network failure during the next scan is a Left, not the end',
      () async {
        when(
          () => remote.getAhadithPage(any(), any()),
        ).thenThrow(DioException(requestOptions: RequestOptions(path: '')));

        final next = await sut.getNextHadith(
          bookSlug: 'sahih-bukhari',
          currentHadithNumber: '5',
        );
        final previous = await sut.getPreviousHadith(
          bookSlug: 'sahih-bukhari',
          currentHadithNumber: '5',
        );

        expect(next.isLeft(), isTrue);
        expect(previous.isLeft(), isTrue);
      },
    );

    test('a non-Dio exception while fetching a page becomes a Left', () async {
      when(
        () => remote.getAhadithPage(any(), any()),
      ).thenThrow(StateError('x'));

      final result = await sut.getAhadithPage(1, 'sahih-bukhari');

      expect(result.isLeft(), isTrue);
    });

    test(
      'getHadithByNumber reads the local cache before the network',
      () async {
        when(
          () => local.getAhadithByNumbers(any(), any()),
        ).thenReturn((found: [_h('7')], missing: []));

        final result = await sut.getHadithByNumber(
          bookSlug: 'sahih-bukhari',
          hadithNumber: '7',
        );

        expect(result.getOrElse(() => null)?.hadithNumber, '7');
        verifyNever(() => remote.getAhadithByNumbers(any(), any()));
      },
    );

    test(
      'getHadithByNumber falls back to the network when not cached',
      () async {
        when(
          () => local.getAhadithByNumbers(any(), any()),
        ).thenReturn((found: [], missing: ['7']));
        when(
          () => remote.getAhadithByNumbers(any(), any()),
        ).thenAnswer((_) async => [_h('7')]);

        final result = await sut.getHadithByNumber(
          bookSlug: 'sahih-bukhari',
          hadithNumber: '7',
        );

        expect(result.getOrElse(() => null)?.hadithNumber, '7');
      },
    );

    test('getCachedBook returns every cached hadith of the book', () async {
      when(
        () => local.getBookHadiths('sahih-bukhari'),
      ).thenReturn([_h('1'), _h('2')]);

      final result = await sut.getCachedBook('sahih-bukhari');

      expect(result.getOrElse(() => []).map((h) => h.hadithNumber), ['1', '2']);
    });
  });
}
