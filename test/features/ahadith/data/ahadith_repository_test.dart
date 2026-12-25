import 'dart:io';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/ahadith/data/datasources/local/ahadith_local_data_source.dart';
import 'package:quran_app/features/ahadith/data/models/hadith_hive_model.dart';
import 'package:quran_app/features/ahadith/data/models/hadith_model.dart';
import 'package:quran_app/features/ahadith/data/repositories/ahadith_repository_impl.dart';
import 'package:quran_app/features/ahadith/domain/entities/download_progress.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';

import '../fake_source.dart';
import '../hadith_fixture.dart';

T right<T>(Either<Failure, T> result) =>
    result.fold((f) => fail('expected a value, got $f'), (value) => value);

void main() {
  late Box<HadithHiveModel> box;
  late FakeSource source;
  late AhadithRepositoryImpl repository;

  AhadithRepositoryImpl open() => AhadithRepositoryImpl(
    local: AhadithLocalDataSource(hadithBox: box),
    remote: source,
    catalog: hadithCatalog,
    retryDelay: Duration.zero,
  );

  setUp(() async {
    await openHive();
    box = await Hive.openBox('ahadithCache');
    source = FakeSource();
    repository = open();
  });

  final faith = bukhari.kutub[1];

  group('texts', () {
    test('come from whole pages, once, and are kept', () async {
      final entries = bukhari.entriesOf(kitabId: faith.id);
      final texts = right(await repository.getTexts('sahih-bukhari', entries));
      expect(texts.keys, entries.map((e) => e.number));
      expect(texts['8']!.chapter, faith.chapter);
      expect(source.asked, ['sahih-bukhari page 1']);

      await repository.getTexts('sahih-bukhari', entries);
      expect(source.asked, hasLength(1));
      expect(box.containsKey('sahih-bukhari_1_8'), isTrue);
      expect(open().localTexts('sahih-bukhari', ['8', '101']).keys, ['8']);
    });

    test('of one page are asked for once by two readers', () async {
      final entries = bukhari.entriesOf(kitabId: faith.id);
      await Future.wait([
        repository.getTexts('sahih-bukhari', entries),
        repository.getTexts('sahih-bukhari', entries),
      ]);
      expect(source.asked, ['sahih-bukhari page 1']);
    });

    test('on their way when their book is deleted are not kept', () async {
      final entries = bukhari.entriesOf(kitabId: faith.id);
      final texts = repository.getTexts('sahih-bukhari', entries);
      await repository.deleteBook('sahih-bukhari');
      await texts;
      expect(box.keys, isNot(contains('sahih-bukhari_1_8')));
    });

    test('fail with the real cause and lose nothing', () async {
      final entries = bukhari.entries.take(100).toList();
      await repository.getTexts('sahih-bukhari', entries);
      source.error = offline;
      final next = bukhari.entries.skip(100).take(20).toList();
      final result = await repository.getTexts('sahih-bukhari', next);
      expect(result.fold((f) => f, (_) => null), isA<NetworkFailure>());
      expect(
        right(await repository.getTexts('sahih-bukhari', entries)),
        hasLength(100),
      );
    });

    test('that the source does not have are left out', () async {
      source.absent.add('9');
      final texts = right(
        await repository.getTexts('sahih-bukhari', [
          bukhari.entryOf('8')!,
          bukhari.entryOf('9')!,
        ]),
      );
      expect(texts.keys, ['8']);
      expect(source.asked, ['sahih-bukhari page 1', 'sahih-bukhari hadith 9']);
    });

    test('missing from a cached page are asked for by number', () async {
      await box.put(
        'sahih-bukhari_1_8',
        storedByOldVersion('sahih-bukhari', '8'),
      );
      repository = open();
      final texts = right(
        await repository.getTexts('sahih-bukhari', [bukhari.entryOf('9')!]),
      );
      expect(texts.keys, ['9']);
      expect(source.asked, ['sahih-bukhari hadith 9']);
      expect(box.containsKey('sahih-bukhari_0_9'), isTrue);
    });
  });

  group('one hadith', () {
    test('is asked for alone and then read offline', () async {
      final hadith = right(
        await repository.getHadithByNumber(
          bookSlug: 'sahih-bukhari',
          hadithNumber: '300',
        ),
      );
      expect(hadith!.hadithNumber, '299, 300, 301');
      expect(source.asked, ['sahih-bukhari hadith 299, 300, 301']);
      source.error = offline;
      expect(
        right(
          await open().getHadithByNumber(
            bookSlug: 'sahih-bukhari',
            hadithNumber: '299',
          ),
        )?.hadithNumber,
        '299, 300, 301',
      );
    });

    test('kept alone does not make its page look complete', () async {
      await repository.getHadithByNumber(
        bookSlug: 'sahih-bukhari',
        hadithNumber: '9',
      );
      await repository.getTexts('sahih-bukhari', [bukhari.entryOf('10')!]);
      expect(source.asked.last, 'sahih-bukhari page 1');
      expect(box.containsKey('sahih-bukhari_0_9'), isFalse);
      expect(box.containsKey('sahih-bukhari_1_9'), isTrue);
    });

    test('that does not exist is nothing', () async {
      expect(
        right(
          await repository.getHadithByNumber(
            bookSlug: 'mishkat',
            hadithNumber: '1',
          ),
        ),
        isNull,
      );
    });
  });

  group('a download', () {
    Future<List<Either<Failure, DownloadProgress>>> download() =>
        repository.downloadBook('al-tirmidhi').toList();

    test('goes page by page to 100', () async {
      final steps = [for (final step in await download()) right(step).progress];
      expect(steps, hasLength(40));
      expect(steps.first, 2);
      expect(steps.last, 100);
      expect(source.asked, hasLength(40));
    });

    test('tries a page three times, then says why it stopped', () async {
      source.failing.add(3);
      final steps = await download();
      expect(steps, hasLength(3));
      expect(steps.last.fold((f) => f, (_) => null), isA<NetworkFailure>());
      expect(source.asked.where((a) => a.endsWith('page 3')), hasLength(3));
    });

    test('goes on from where it stopped', () async {
      source.failing.add(3);
      await download();
      source.failing.clear();
      source.asked.clear();
      await download();
      expect(source.asked.first, 'al-tirmidhi page 3');
      expect(source.asked, hasLength(38));
    });

    test('says that the space ended, without trying again', () async {
      source.error = const FileSystemException('', '', OSError('', 28));
      final steps = await download();
      expect(
        steps.single.fold((f) => f, (_) => null),
        isA<StorageFullFailure>(),
      );
      expect(source.asked, hasLength(1));
    });
  });

  group('space', () {
    test('is told for each book, whole or partly read', () async {
      expect(right(await repository.booksSpace()), isEmpty);
      await repository.downloadBook('al-tirmidhi').drain<void>();
      await repository.getTexts('sahih-bukhari', [bukhari.entryOf('8')!]);

      final space = right(await repository.booksSpace());
      expect(
        [for (final s in space) s.bookSlug],
        ['sahih-bukhari', 'al-tirmidhi'],
      );
      expect([for (final s in space) s.complete], [false, true]);
      expect([for (final s in space) s.texts], [100, 3956]);
      const oneToNine = 9 * (1 + 'words'.length + 'Narrated by one'.length + 5);
      expect(space.first.bytes, greaterThan(oneToNine));
      expect(space.last.bytes, greaterThan(space.first.bytes));
    });

    test('is given back by one book, then by all', () async {
      await repository.getTexts('sahih-bukhari', [bukhari.entryOf('8')!]);
      await repository.getTexts('ibn-e-majah', [ibnMajah.entryOf('8')!]);
      right(await repository.deleteBook('sahih-bukhari'));
      expect(repository.hasTexts('sahih-bukhari'), isFalse);
      expect(repository.hasTexts('ibn-e-majah'), isTrue);
      expect(open().hasTexts('sahih-bukhari'), isFalse);
      right(await repository.deleteAllBooks());
      expect(box.isEmpty, isTrue);
      expect(right(await repository.booksSpace()), isEmpty);
    });
  });

  group('a book deleted without space for a smaller file', () {
    Future<void> delete(String bookSlug) async => right(
      await withoutSpaceForACopy(() => repository.deleteBook(bookSlug)),
    );

    setUp(() async {
      await repository.getTexts('sahih-bukhari', [bukhari.entryOf('8')!]);
      await repository.getTexts('ibn-e-majah', [ibnMajah.entryOf('8')!]);
      source.asked.clear();
    });

    test('is gone, and its texts are asked for again', () async {
      await delete('sahih-bukhari');
      expect(repository.hasTexts('sahih-bukhari'), isFalse);
      expect(
        right(await repository.booksSpace()).single.bookSlug,
        'ibn-e-majah',
      );
      final texts = await repository.getTexts('sahih-bukhari', [
        bukhari.entryOf('8')!,
      ]);
      expect(right(texts).keys, ['8']);
      expect(source.asked, ['sahih-bukhari page 1']);
    });

    test('leaves no half copy that takes the last space', () async {
      await delete('sahih-bukhari');
      expect(File('${box.path}c').existsSync(), isFalse);
    });

    test('gives its space back when it is the last one', () async {
      await delete('sahih-bukhari');
      expect(File(box.path!).lengthSync(), greaterThan(0));
      await delete('ibn-e-majah');
      expect(File(box.path!).lengthSync(), 0);
    });
  });

  group('on a full phone', () {
    setUp(() {
      repository = AhadithRepositoryImpl(
        local: AhadithLocalDataSource(hadithBox: FullPhone(box)),
        remote: source,
        catalog: hadithCatalog,
        retryDelay: Duration.zero,
      );
    });

    test('a page is read, and again without a connection', () async {
      final entries = bukhari.entriesOf(kitabId: faith.id);
      Future<Iterable<String>> read() async =>
          right(await repository.getTexts('sahih-bukhari', entries)).keys;
      expect(await read(), entries.map((e) => e.number));
      source.error = offline;
      expect(await read(), entries.map((e) => e.number));
      expect(repository.localTexts('sahih-bukhari', ['8']).keys, ['8']);
      expect(repository.hasTexts('sahih-bukhari'), isFalse);
      expect(source.asked, ['sahih-bukhari page 1']);
    });

    test('one hadith is read, and again without a connection', () async {
      Future<Hadith?> read() async => right(
        await repository.getHadithByNumber(
          bookSlug: 'sahih-bukhari',
          hadithNumber: '9',
        ),
      );
      expect((await read())?.hadithNumber, '9');
      source.error = offline;
      expect((await read())?.hadithNumber, '9');
    });

    test('a download still says that the space ended', () async {
      final reading = repository.getTexts('al-tirmidhi', [
        bookOf('al-tirmidhi').entries.first,
      ]);
      final step = await repository.downloadBook('al-tirmidhi').single;
      expect(step.fold((f) => f, (_) => null), isA<StorageFullFailure>());
      expect(right(await reading), hasLength(1));
      final again = await repository.downloadBook('al-tirmidhi').single;
      expect(again.fold((f) => f, (_) => null), isA<StorageFullFailure>());
    });

    test('a deleted book is not read from memory', () async {
      await repository.getHadithByNumber(
        bookSlug: 'sahih-bukhari',
        hadithNumber: '9',
      );
      right(await repository.deleteBook('sahih-bukhari'));
      expect(repository.localTexts('sahih-bukhari', ['9']), isEmpty);
    });
  });

  group('what version 1.4.0 cached', () {
    setUp(() async {
      await box.putAll({
        for (final entry in bukhari.entries.where((e) => e.page == 1))
          'sahih-bukhari_1_${entry.number}': storedByOldVersion(
            'sahih-bukhari',
            entry.number,
            kitabId: entry.kitabId,
          ),
        for (final entry in bukhari.entries.where((e) => e.page == 73))
          'sahih-bukhari_73_${entry.number}_last': storedByOldVersion(
            'sahih-bukhari',
            entry.number,
            page: 73,
            kitabId: entry.kitabId,
          ),
      });
      await box.close();
      box = await Hive.openBox('ahadithCache');
      source.error = offline;
      repository = open();
    });

    test('is read without a connection', () async {
      final texts = right(
        await repository.getTexts('sahih-bukhari', [
          for (final entry in bukhari.entries)
            if (entry.page == 1 || entry.page == 73) entry,
        ]),
      );
      expect(texts, hasLength(176));
      expect(texts['1']!.arabicHadith, 'نص قديم');
      expect(source.asked, isEmpty);
    });

    test('counts as downloaded when it holds every page', () async {
      source.error = null;
      expect(right(await repository.booksSpace()).single.complete, isFalse);
      await repository.downloadBook('sahih-bukhari').drain<void>();
      expect(source.asked, hasLength(71));
      expect(right(await repository.booksSpace()).single.complete, isTrue);
    });
  });

  group('an unknown grade', () {
    test('of the source stays unknown', () {
      Hadith parse(Object? status) => HadithModel.fromJson({
        'hadithNumber': '1',
        'chapter': {'id': 1},
        'status': status,
      });
      expect(parse('Mawquf').status, isNull);
      expect(parse(null).status, isNull);
      expect(parse('Da`eef').status, HadithStatus.daeef);
    });

    test('stays unknown when kept and read again', () async {
      final model = HadithHiveModel.fromEntity(
        textOf('1', status: null),
        1,
        'sahih-bukhari',
      );
      await box.put('sahih-bukhari_1_1', model);
      await box.close();
      box = await Hive.openBox('ahadithCache');
      expect(box.get('sahih-bukhari_1_1')!.toEntity().status, isNull);
      expect(
        storedByOldVersion('a', '1', status: 'odd').toEntity().status,
        isNull,
      );
    });
  });
}
