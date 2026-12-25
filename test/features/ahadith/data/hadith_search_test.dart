import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/ahadith/data/datasources/local/ahadith_arabic_search_local_data_source.dart';
import 'package:quran_app/features/ahadith/data/datasources/local/ahadith_local_data_source.dart';
import 'package:quran_app/features/ahadith/data/repositories/ahadith_repository_impl.dart';
import 'package:quran_app/features/ahadith/data/repositories/ahadith_search_repository_impl.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_failures.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_matches.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_page.dart';
import 'package:quran_app/features/ahadith/domain/usecases/search_hadith_book.dart';

import '../fake_source.dart';
import '../hadith_fixture.dart';

class _NoAssets extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) => throw StateError('no $key');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeSource source;
  late AhadithLocalDataSource local;
  late SearchHadithBook search;

  SearchHadithBook open({AssetBundle? bundle}) => SearchHadithBook(
    AhadithSearchRepositoryImpl(
      index: AhadithArabicSearchLocalDataSource(bundle: bundle),
      local: local,
      remote: source,
      catalog: hadithCatalog,
    ),
  );

  setUp(() async {
    await openHive();
    source = FakeSource();
    local = AhadithLocalDataSource(
      hadithBox: await Hive.openBox('ahadithCache'),
    );
    search = open();
  });

  Future<HadithMatches> found(
    String query, {
    String slug = 'sahih-bukhari',
    HadithStatus? grade,
    int? kitabId,
  }) async => (await search(
    bookSlug: slug,
    query: query,
    grade: grade,
    kitabId: kitabId,
  )).getOrElse(() => fail('no result'));

  test(
    'Arabic words give every match of one book, without a network',
    () async {
      final all = await found('الصلاة');
      expect(all.total, greaterThan(300));
      expect(all.entries, hasLength(all.total));
      expect(
        await found('الصّلاة'),
        isA<HadithMatches>().having((m) => m.total, 'total', all.total),
      );
      expect(source.asked, isEmpty);
      final inKitab = await found('الصلاة', kitabId: bukhari.kutub[7].id);
      expect(
        inKitab.entries.every((e) => e.kitabId == bukhari.kutub[7].id),
        isTrue,
      );
      expect(
        inKitab.total,
        all.entries.where((e) => e.kitabId == bukhari.kutub[7].id).length,
      );
    },
  );

  group('a phrase', () {
    final said = bundledTexts('sahih-bukhari')['1']!.split('"')[1];
    final [first, second, ...] = said.split('،');

    for (final (where, words) in [
      ('over a comma', '$first $second'),
      ('in quotes', '«$first»'),
      ('with a full stop', '"$first".'),
      ('with vowels and wide spaces', first.trim().replaceAll(' ', 'ِ  ')),
    ]) {
      test('is found $where', () async {
        final matches = await found(words);
        expect(matches.entries.map((e) => e.number), contains('1'));
        expect(matches.total, matches.entries.length);
      });
    }

    test('is counted in every book that has its words in this order', () async {
      String letters(String text) =>
          text.replaceAll(RegExp('[^\u0621-\u063A\u0641-\u064A]+'), ' ');
      for (final slug in hadithBookSlugs) {
        final matches = await found('$first $second', slug: slug);
        expect(
          {for (final e in matches.entries) e.number},
          {
            for (final MapEntry(:key, :value) in bundledTexts(slug).entries)
              if (letters(value).contains(letters('$first $second'))) key,
          },
          reason: slug,
        );
      }
    });
  });

  test('one sign, or letters of another keyboard, find the same', () async {
    final written = await found('رسول الله صلى الله عليه وسلم');
    expect(written.total, greaterThan(1000));
    for (final query in [
      'رسول الله ﷺ',
      'رسول اللهﷺ',
      'رسول الله صلی الله علیه وسلم',
    ]) {
      expect((await found(query)).total, written.total, reason: query);
    }
  });

  test('one sign between English words does not make them Arabic', () async {
    source.found = const HadithPage(
      ahadithList: [],
      currentPage: 1,
      lastPage: true,
    );
    await found('the Prophet ﷺ', slug: 'al-tirmidhi');
    expect(source.asked, ['al-tirmidhi search the Prophet null null 1']);

    final entries = bookOf('al-tirmidhi').entries;
    for (var page = 1; page * 100 < entries.length + 100; page++) {
      await local.cachePage(
        HadithPage(
          ahadithList: [
            for (final entry in entries)
              if (entry.page == page)
                textOf(entry.number, english: 'the Prophet (ﷺ) spoke'),
          ],
          currentPage: page,
          lastPage: page * 100 >= entries.length,
        ),
        page,
        bookOf('al-tirmidhi'),
        deletions: local.deletionsOf('al-tirmidhi'),
      );
    }
    source.asked.clear();
    for (final query in ['the Prophet ﷺ', 'Prophet (ﷺ) spoke']) {
      final matches = await found(query, slug: 'al-tirmidhi');
      expect(matches.total, entries.length, reason: query);
    }
    expect((await found('ﷺ')).total, greaterThan(1000));
    expect(source.asked, isEmpty);
  });

  test('a letter of another keyboard in the text is found', () async {
    expect(bundledTexts('sahih-muslim')['5358'], contains('بالوحی'));
    final matches = await found('بالوحي', slug: 'sahih-muslim');
    expect(matches.entries.map((e) => e.number), contains('5358'));
  });

  test('two words with a quote mark between them are two', () async {
    final matches = await found('أهل البدع والدليل', slug: 'sahih-muslim');
    expect([for (final e in matches.entries) e.number], contains('1'));
  });

  test('a grade narrows the matches', () async {
    final weak = await found(
      'الصلاة',
      slug: 'ibn-e-majah',
      grade: HadithStatus.daeef,
    );
    expect(weak.total, greaterThan(0));
    expect(weak.entries.every((e) => e.grade == HadithStatus.daeef), isTrue);
  });

  test('words that match nothing and no words at all give zero', () async {
    expect((await found('قسطنطينوس')).total, 0);
    expect((await found('   ')).total, 0);
    expect((await found('ً')).total, 0);
    expect((await found('«،»')).total, 0);
    expect((await found('...')).total, 0);
    expect(source.asked, isEmpty);
  });

  test('an index that cannot be read is a failure, not zero', () async {
    search = open(bundle: _NoAssets());
    final result = await search(bookSlug: 'mishkat', query: 'الصلاة');
    expect(result.fold((f) => f, (_) => null), isA<HadithIndexFailure>());
  });

  test('English words ask the source and keep its real total', () async {
    source.found = HadithPage(
      ahadithList: [
        textOf('8', english: 'prayer'),
        textOf('300'),
      ],
      currentPage: 1,
      lastPage: false,
      total: 812,
    );
    final matches = await found('prayer', kitabId: bukhari.kutub[1].id);
    expect(matches.total, 812);
    expect(matches.hasMore, isTrue);
    expect([for (final e in matches.entries) e.number], ['8', '299, 300, 301']);
    expect(source.asked, ['sahih-bukhari search prayer null 2 1']);
    expect(local.text('sahih-bukhari', '8'), isNotNull);
  });

  test(
    'English words are searched on the phone in a downloaded book',
    () async {
      await AhadithRepositoryImpl(
        local: local,
        remote: source,
        catalog: hadithCatalog,
      ).downloadBook('al-tirmidhi').drain<void>();
      source
        ..asked.clear()
        ..error = offline;
      final matches = await found('WORDS', slug: 'al-tirmidhi');
      expect(matches.total, 3956);
      expect(source.asked, isEmpty);
      expect((await found('“words.”', slug: 'al-tirmidhi')).total, 3956);
    },
  );

  test('a book that lacks a page is searched at the source, and one that '
      'lacks what the source lacks on the phone', () async {
    final repository = AhadithRepositoryImpl(
      local: local,
      remote: source..absent.add('9'),
      catalog: hadithCatalog,
    );
    await repository.downloadBook('al-tirmidhi').drain<void>();
    source.asked.clear();
    expect((await found('words', slug: 'al-tirmidhi')).total, 3955);
    expect(source.asked, isEmpty);

    final box = local.hadithBox;
    await box.delete(box.keys.first);
    local = AhadithLocalDataSource(hadithBox: box);
    search = open();
    source.found = const HadithPage(
      ahadithList: [],
      currentPage: 1,
      lastPage: true,
      total: 3956,
    );
    expect((await found('words', slug: 'al-tirmidhi')).total, 3956);
    expect(source.asked, hasLength(1));
  });

  test(
    'English words found while their book is deleted are not kept',
    () async {
      source.found = HadithPage(
        ahadithList: [textOf('8', english: 'prayer')],
        currentPage: 1,
        lastPage: true,
        total: 1,
      );
      final matches = found('prayer');
      await local.deleteBook('sahih-bukhari');
      expect((await matches).entries.single.number, '8');
      expect(local.text('sahih-bukhari', '8'), isNotNull);
      expect(local.hadithBox.keys, isEmpty);
    },
  );

  test('Arabic punctuation does not make English words Arabic', () async {
    source.found = const HadithPage(
      ahadithList: [],
      currentPage: 1,
      lastPage: true,
    );
    await found('prayer؟');
    await found('Umar، Ali؛ prayer');
    expect(source.asked, [
      'sahih-bukhari search prayer null null 1',
      'sahih-bukhari search Umar, Ali; prayer null null 1',
    ]);
  });

  test('English words are found on a full phone', () async {
    local = AhadithLocalDataSource(hadithBox: FullPhone(local.hadithBox));
    search = open();
    source.found = HadithPage(
      ahadithList: [textOf('8', english: 'prayer')],
      currentPage: 1,
      lastPage: true,
      total: 1,
    );
    expect((await found('prayer')).entries.single.number, '8');
    expect(local.text('sahih-bukhari', '8'), isNotNull);
  });

  test('quotes around English words are not sent to the source', () async {
    source.found = const HadithPage(
      ahadithList: [],
      currentPage: 1,
      lastPage: true,
    );
    await found(' “Allah\'s prayer, now.” ');
    expect(source.asked, [
      "sahih-bukhari search Allah's prayer, now null null 1",
    ]);
  });

  test('English words without a connection say why', () async {
    source.error = offline;
    final result = await search(bookSlug: 'mishkat', query: 'prayer');
    expect(result.fold((f) => f, (_) => null), isA<NetworkFailure>());
  });
}
