import 'dart:async';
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
      expect(right(await texts).keys, entries.map((e) => e.number));
      expect(box.keys, isEmpty);
      expect(repository.hasTexts('sahih-bukhari'), isFalse);
      expect(source.asked, ['sahih-bukhari page 1']);
    });

    test('asked for one by one after their book is deleted are not '
        'kept', () async {
      source
        ..absent.add('9')
        ..gate = Future.value();
      final texts = repository.getTexts(
        'sahih-bukhari',
        bukhari.entries.take(200).toList(),
      );
      await repository.deleteBook('sahih-bukhari');
      expect(right(await texts), hasLength(199));
      expect(box.keys, isEmpty);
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

    test('missing from a page that was cut short bring all of it', () async {
      await box.put(
        'sahih-bukhari_1_8',
        storedByOldVersion('sahih-bukhari', '8'),
      );
      repository = open();
      final texts = right(
        await repository.getTexts('sahih-bukhari', [bukhari.entryOf('9')!]),
      );
      expect(texts.keys, ['9']);
      expect(source.asked, ['sahih-bukhari page 1']);
      expect(box.keys.where((k) => '$k'.contains('_1_')), hasLength(100));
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

    Future<bool> isWhole() async =>
        right(await repository.booksSpace()).single.complete;

    Future<void> restart() async {
      await box.close();
      box = await Hive.openBox('ahadithCache');
      source.asked.clear();
      repository = open();
    }

    test('asks again for a page that was cut while it was written', () async {
      await download();
      final file = File(box.path!);
      await box.close();
      final cut = await file.open(mode: FileMode.append);
      await cut.truncate(file.lengthSync() - 1000);
      await cut.close();
      box = await Hive.openBox('ahadithCache');
      source.asked.clear();
      repository = open();
      final stored = right(await repository.booksSpace()).single;
      expect(stored.texts, inExclusiveRange(3900, 3956));
      expect(stored.complete, isFalse);

      final steps = await download();
      expect(right(steps.last).progress, 100);
      expect(source.asked, ['al-tirmidhi page 40']);
      final space = right(await repository.booksSpace()).single;
      expect(space.texts, 3956);
      expect(space.complete, isTrue);
    });

    test('is whole without a hadith that the source does not have', () async {
      source.absent.addAll(['9', '3950']);
      expect(right((await download()).last).progress, 100);
      for (var i = 0; i < 2; i++) {
        expect(await isWhole(), isTrue);
        await restart();
        await download();
        expect(source.asked, isEmpty);
      }
      source.error = offline;
      final texts = right(
        await repository.getTexts(
          'al-tirmidhi',
          bookOf('al-tirmidhi').entries.where((e) => e.page == 1).toList(),
        ),
      );
      expect(texts, hasLength(99));
    });

    test('is not whole when such a page was cut', () async {
      source.absent.add('9');
      await download();
      await box.delete(
        box.keys.firstWhere((k) => '$k'.startsWith('al-tirmidhi_1_')),
      );
      await restart();
      expect(await isWhole(), isFalse);
      await download();
      expect(source.asked, ['al-tirmidhi page 1']);
      expect(await isWhole(), isTrue);
    });

    test('that got nothing for a page does not end as whole', () async {
      final last = bookOf('al-tirmidhi').entries.where((e) => e.page == 40);
      source.absent.addAll(last.map((e) => e.number));
      final steps = await download();
      expect(source.asked, hasLength(40));
      expect(steps.last.isLeft(), isTrue);
      expect(await isWhole(), isFalse);
    });

    test('started right after a deletion does not skip the page that was on '
        'its way', () async {
      final gate = Completer<void>();
      source.gate = gate.future;
      final before = repository.downloadBook('al-tirmidhi').listen((_) {});
      await pumpEventQueue();
      expect(source.asked, ['al-tirmidhi page 1']);
      unawaited(before.cancel());
      right(await repository.deleteBook('al-tirmidhi'));
      final steps = download();
      await pumpEventQueue();
      gate.complete();
      expect(right((await steps).last).progress, 100);
      expect(await isWhole(), isTrue);
      expect(open().localTexts('al-tirmidhi', ['1']), hasLength(1));
    });

    test('that tries again after its book was deleted keeps nothing', () async {
      final gate = Completer<void>();
      source
        ..gate = gate.future
        ..failingOnce.add(1);
      final before = repository.downloadBook('al-tirmidhi').listen((_) {});
      await pumpEventQueue();
      unawaited(before.cancel());
      right(await repository.deleteBook('al-tirmidhi'));
      gate.complete();
      await pumpEventQueue();
      expect(source.asked, hasLength(2));
      expect(box.keys, isEmpty);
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

    int size() => File(box.path!).lengthSync();

    Future<void> expectOtherWhole() async {
      for (var i = 0; i < 2; i++) {
        expect(right(await repository.booksSpace()).single.texts, 100);
        expect(
          repository.localTexts('ibn-e-majah', ['8'])['8']!.arabicHadith,
          'نص 8',
        );
        await box.close();
        box = await Hive.openBox('ahadithCache');
        repository = open();
      }
    }

    test('gives its space back, and the other book stays', () async {
      final before = size();
      await delete('sahih-bukhari');
      expect(size(), lessThan(before * 0.6));
      expect(File('${box.path}c').existsSync(), isFalse);
      await expectOtherWhole();
      await delete('ibn-e-majah');
      expect(size(), 0);
    });

    test('gives its space back when an earlier copy had failed', () async {
      await box.put(box.keys.first, box.values.first);
      await expectLater(
        withoutSpaceForACopy(box.compact),
        throwsA(isA<FileSystemException>()),
      );
      final before = size();
      right(await repository.deleteBook('sahih-bukhari'));
      expect(size(), lessThan(before * 0.6));
      await expectOtherWhole();
    });

    test('is not said to be freed when the copy fails for another '
        'reason', () async {
      final before = size();
      final result = await withoutSpaceForACopy(
        () => repository.deleteBook('sahih-bukhari'),
        errorCode: 5,
      );
      expect(result.fold((f) => f, (_) => null), isA<CacheFailure>());
      expect(size(), greaterThanOrEqualTo(before));
      expect(repository.hasTexts('sahih-bukhari'), isFalse);
      expect(File('${box.path}c').existsSync(), isFalse);
      await expectOtherWhole();
    });

    test('that has no texts writes nothing', () async {
      final before = File(box.path!).readAsBytesSync();
      await delete('mishkat');
      expect(File(box.path!).readAsBytesSync(), before);
    });
  });

  test('a deletion waits for the copy that runs already', () async {
    await box.putAll({
      for (final slug in ['sahih-bukhari', 'ibn-e-majah'])
        for (var number = 1; number <= 20; number++)
          '${slug}_1_$number': storedByOldVersion(slug, '$number'),
    });
    final phone = CopyingPhone(box);
    final busy = AhadithLocalDataSource(hadithBox: phone);
    await busy.deleteBook('sahih-bukhari');
    expect(phone.cleared, 0);
    expect(box.keys, everyElement(startsWith('ibn-e-majah')));
  });

  group('on a full phone', () {
    AhadithRepositoryImpl full({int errorCode = 28}) => AhadithRepositoryImpl(
      local: AhadithLocalDataSource(
        hadithBox: FullPhone(box, errorCode: errorCode),
      ),
      remote: source,
      catalog: hadithCatalog,
      retryDelay: Duration.zero,
    );

    setUp(() => repository = full());

    group('with two books', () {
      late Set<Object?> others;

      setUp(() async {
        await open().downloadBook('al-tirmidhi').drain<void>();
        await open().getTexts('sahih-bukhari', [bukhari.entryOf('8')!]);
        others = {
          for (final key in box.keys)
            if ('$key'.startsWith('al-tirmidhi')) key,
        };
        repository = full();
      });

      test('one can be deleted, and the other stays whole', () async {
        right(await repository.deleteBook('sahih-bukhari'));
        for (var i = 0; i < 2; i++) {
          final left = right(await repository.booksSpace()).single;
          expect(left.bookSlug, 'al-tirmidhi');
          expect(left.texts, 3956);
          expect(left.complete, isTrue);
          expect(box.keys.toSet(), others);
          expect(
            repository.localTexts('al-tirmidhi', ['1'])['1']!.arabicHadith,
            'نص 1',
          );
          await box.close();
          box = await Hive.openBox('ahadithCache');
          repository = open();
        }
      });

      test('nothing is touched when the write fails for another '
          'reason', () async {
        repository = full(errorCode: 5);
        final result = await repository.deleteBook('sahih-bukhari');
        expect(result.fold((f) => f, (_) => null), isA<CacheFailure>());
        expect(box, hasLength(4056));
        expect(right(await repository.booksSpace()), hasLength(2));
      });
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

    test('is asked for again when a page was cut', () async {
      source.error = null;
      await box.deleteAll(['sahih-bukhari_1_8', 'sahih-bukhari_73_6722_last']);
      expect(box, hasLength(174));
      repository = open();
      await repository.downloadBook('sahih-bukhari').drain<void>();
      expect(source.asked, hasLength(73));
      final space = right(await repository.booksSpace()).single;
      expect(space.complete, isTrue);
      expect(space.texts, 7276);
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
