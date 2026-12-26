import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/core/errors/exceptions.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/ahadith/data/datasources/local/ahadith_local_data_source.dart';
import 'package:quran_app/features/ahadith/data/datasources/local/hadith_bookmark_local_data_source.dart';
import 'package:quran_app/features/ahadith/data/models/hadith_hive_model.dart';
import 'package:quran_app/features/ahadith/data/repositories/ahadith_repository_impl.dart';
import 'package:quran_app/features/ahadith/data/repositories/hadith_bookmark_repository_impl.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_bookmark.dart';
import 'package:quran_app/features/ahadith/domain/entities/saved_hadith.dart';
import 'package:quran_app/features/ahadith/domain/usecases/delete_hadith_books.dart';

import '../fake_source.dart';
import '../hadith_fixture.dart';

const nine = HadithBookmark(bookSlug: 'sahih-bukhari', hadithNumber: '9');
const three = HadithBookmark(
  bookSlug: 'sahih-bukhari',
  hadithNumber: '299, 300, 301',
);
const weak = HadithBookmark(bookSlug: 'ibn-e-majah', hadithNumber: '1437');

class _FullBox extends Mock implements Box<List> {}

class _FullPhone extends HadithBookmarkLocalDataSource {
  _FullPhone({required super.box});

  @override
  Future<void> keepText(HadithBookmark bookmark, Hadith hadith) =>
      throw CacheException('no space');
}

void main() {
  late Box<List> box;
  late Box<HadithHiveModel> cache;
  late HadithBookmarkRepositoryImpl repository;

  Future<void> reopen() async {
    if (Hive.isBoxOpen('hadith_bookmarks')) await box.close();
    if (Hive.isBoxOpen('ahadithCache')) await cache.close();
    box = await Hive.openBox('hadith_bookmarks');
    cache = await Hive.openBox('ahadithCache');
    repository = HadithBookmarkRepositoryImpl(
      dataSource: HadithBookmarkLocalDataSource(box: box),
      texts: AhadithLocalDataSource(hadithBox: cache),
    );
  }

  Future<List<SavedHadith>> saved() async =>
      (await repository.getAll()).getOrElse(() => fail('no saved hadith'));

  Future<List<HadithBookmark>> bookmarks() async => [
    for (final item in await saved()) item.bookmark,
  ];

  setUp(() async {
    await openHive();
    await reopen();
  });

  group('what version 1.4.0 saved', () {
    setUp(() async {
      await box.put('all', <String>[
        'sahih-bukhari:9',
        'sahih-bukhari:299, 300, 301',
        'ibn-e-majah:1437',
      ]);
    });

    test('is all there, in its order, before and after a restart', () async {
      expect(await bookmarks(), [nine, three, weak]);
      await reopen();
      expect(await bookmarks(), [nine, three, weak]);
      expect([for (final s in await saved()) s.hadith], [null, null, null]);
    });

    test('takes its text from the cache and keeps it as its own', () async {
      await cache.put(
        'sahih-bukhari_1_9',
        storedByOldVersion('sahih-bukhari', '9'),
      );
      await reopen();
      expect((await saved()).first.hadith!.arabicHadith, 'نص قديم');
      await cache.clear();
      await reopen();
      expect((await saved()).first.hadith!.arabicHadith, 'نص قديم');
      expect(box.get('all'), hasLength(3));
    });

    test('is all there when its texts cannot be copied', () async {
      await cache.put(
        'sahih-bukhari_1_9',
        storedByOldVersion('sahih-bukhari', '9'),
      );
      final texts = AhadithLocalDataSource(hadithBox: cache);
      final books = AhadithRepositoryImpl(
        local: texts,
        remote: FakeSource(),
        catalog: hadithCatalog,
      );
      repository = HadithBookmarkRepositoryImpl(
        dataSource: _FullPhone(box: box),
        texts: texts,
      );
      expect(await bookmarks(), [nine, three, weak]);
      expect((await saved()).first.hadith!.arabicHadith, 'نص قديم');

      final delete = DeleteHadithBooks(books, repository);
      expect((await delete.one('sahih-bukhari')).isLeft(), isTrue);
      expect((await delete.all()).isLeft(), isTrue);
      expect(cache.length, 1);
    });

    test('does not stop a deletion for a text that is not stored', () async {
      final texts = AhadithLocalDataSource(hadithBox: FullPhone(cache));
      repository = HadithBookmarkRepositoryImpl(
        dataSource: _FullPhone(box: box),
        texts: texts,
      );
      await texts.cacheTexts('sahih-bukhari', [textOf('9')], deletions: 0);
      expect((await saved()).first.hadith!.arabicHadith, 'نص 9');
      expect((await repository.keepLocalTexts()).isRight(), isTrue);
    });

    test('ignores broken entries', () async {
      await box.put('all', ['sahih-bukhari:9', 'garbage', 'muslim:', 42]);
      expect(await bookmarks(), [nine]);
    });

    test('keeps its text when the book is deleted', () async {
      await cache.put(
        'sahih-bukhari_1_9',
        storedByOldVersion('sahih-bukhari', '9'),
      );
      await reopen();
      final books = AhadithRepositoryImpl(
        local: AhadithLocalDataSource(hadithBox: cache),
        remote: FakeSource(),
        catalog: hadithCatalog,
      );
      await DeleteHadithBooks(books, repository).one('sahih-bukhari');
      expect(cache.isEmpty, isTrue);
      expect((await saved()).first.hadith, isNotNull);
    });
  });

  test('a new one is stored with its text and read after a restart', () async {
    await repository.save(nine, hadith: textOf('9', arabic: 'نص الحديث'));
    await repository.save(weak);
    await reopen();
    final all = await saved();
    expect([for (final s in all) s.bookmark], [nine, weak]);
    expect(all.first.hadith!.arabicHadith, 'نص الحديث');
    expect(all.last.hadith, isNull);
    expect(box.get('all'), ['sahih-bukhari:9', 'ibn-e-majah:1437']);
  });

  test('saving twice keeps one', () async {
    await repository.save(nine);
    await repository.save(nine, hadith: textOf('9'));
    expect(await bookmarks(), [nine]);
    expect((await saved()).single.hadith, isNotNull);
  });

  test(
    'a removed one goes with its text and comes back in its place',
    () async {
      for (final bookmark in [nine, three, weak]) {
        await repository.save(bookmark, hadith: textOf(bookmark.hadithNumber));
      }
      final at = (await repository.remove(three)).getOrElse(() => -1);
      expect(at, 1);
      expect(await bookmarks(), [nine, weak]);
      expect(box.containsKey(three.storageKey), isFalse);
      await repository.save(three, hadith: textOf('299'), at: at);
      expect(await bookmarks(), [nine, three, weak]);
    },
  );

  test('a text that arrives later is kept only while saved', () async {
    await repository.save(nine);
    await repository.keepText(nine, textOf('9'));
    await repository.keepText(weak, textOf('1437'));
    expect((await saved()).single.hadith, isNotNull);
    expect(box.containsKey(weak.storageKey), isFalse);
  });

  test('one that finds no space is not saved and says so', () async {
    final full = _FullBox();
    when(() => full.put(any(), any())).thenThrow(const FileSystemException());
    repository = HadithBookmarkRepositoryImpl(
      dataSource: HadithBookmarkLocalDataSource(box: full),
      texts: AhadithLocalDataSource(hadithBox: FullPhone(cache)),
    );
    final result = await repository.save(nine, hadith: textOf('9'));
    expect(result.fold((f) => f, (_) => null), isA<CacheFailure>());
    expect(await bookmarks(), isEmpty);
  });

  test('a write that fails says so', () async {
    await box.close();
    final result = await repository.save(nine);
    expect(result.fold((f) => f, (_) => null), isA<CacheFailure>());
    box = await Hive.openBox('hadith_bookmarks');
  });
}
