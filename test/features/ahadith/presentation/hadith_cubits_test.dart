import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/ahadith/domain/entities/download_progress.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_bookmark.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_place.dart';
import 'package:quran_app/features/ahadith/domain/entities/saved_hadith.dart';
import 'package:quran_app/features/ahadith/domain/usecases/daily_hadith_selector.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/daily_hadith_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/download_book_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/hadith_bookmark_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/hadith_page_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/hadith_places_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/hadith_text_size_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/kitab_reader_cubit.dart';

import '../../notifications/presentation/alerts_test_harness.dart';
import '../hadith_fixture.dart';
import 'fake_ahadith.dart';

const offline = NetworkFailure('لا يوجد اتصال بالإنترنت.');

void main() {
  late FakeAhadith ahadith;
  setUp(() {
    HydratedBloc.storage = MemStorage();
    ahadith = FakeAhadith();
  });

  group('downloading a book', () {
    late StreamController<Either<Failure, DownloadProgress>> source;
    late DownloadBookCubit cubit;

    void step(int percent) => source.add(
      Right(DownloadProgress(bookSlug: 'mishkat', progress: percent)),
    );

    setUp(() {
      source = StreamController();
      ahadith.download = source.stream;
      cubit = ahadith.downloads();
      addTearDown(cubit.close);
    });

    test('starts, runs and ends', () async {
      expect(cubit.state.of('mishkat'), BookDownload.none);
      cubit.downloadBook(bookSlug: 'mishkat');
      expect(cubit.state.of('mishkat'), BookDownload.starting);
      step(40);
      await pumpEventQueue();
      expect(cubit.state.of('mishkat'), BookDownload.running);
      expect(cubit.state.percentOf('mishkat'), 40);
      unawaited(source.close());
      await pumpEventQueue();
      expect(cubit.state.of('mishkat'), BookDownload.done);
      expect(cubit.state.downloadedBooks, ['mishkat']);
    });

    test('that stops says why, and can go on', () async {
      cubit.downloadBook(bookSlug: 'mishkat');
      step(40);
      source.add(const Left(offline));
      unawaited(source.close());
      await pumpEventQueue();
      expect(cubit.state.of('mishkat'), BookDownload.failed);
      expect(cubit.state.failed['mishkat'], offline);
      expect(cubit.state.downloadedBooks, isEmpty);

      ahadith.download = const Stream.empty();
      cubit.downloadBook(bookSlug: 'mishkat');
      await pumpEventQueue();
      expect(cubit.state.of('mishkat'), BookDownload.done);
      expect(cubit.state.failed, isEmpty);
    });

    test('can be cancelled without a failure', () async {
      cubit.downloadBook(bookSlug: 'mishkat');
      step(40);
      await pumpEventQueue();
      cubit.cancel('mishkat');
      await pumpEventQueue();
      expect(cubit.state.of('mishkat'), BookDownload.none);
      expect(source.hasListener, isFalse);
    });

    test('leaves another book alone', () async {
      cubit.downloadBook(bookSlug: 'mishkat');
      step(40);
      await pumpEventQueue();
      ahadith.download = Stream.value(const Left(offline));
      cubit.downloadBook(bookSlug: 'al-tirmidhi');
      await pumpEventQueue();
      expect(cubit.state.percentOf('mishkat'), 40);
      expect(cubit.state.of('al-tirmidhi'), BookDownload.failed);
    });

    test('is deleted one by one or all together', () async {
      ahadith.download = const Stream.empty();
      cubit.downloadBook(bookSlug: 'mishkat');
      await pumpEventQueue();
      expect(await cubit.delete('mishkat'), isTrue);
      expect(cubit.state.of('mishkat'), BookDownload.none);
      expect(ahadith.deleted, ['mishkat']);
      cubit.downloadBook(bookSlug: 'mishkat');
      await pumpEventQueue();
      expect(await cubit.deleteAll(), isTrue);
      expect(cubit.state, const DownloadBookState());
      expect(ahadith.deleted.last, 'all');
    });

    test('that could not be deleted stays', () async {
      ahadith.download = const Stream.empty();
      cubit.downloadBook(bookSlug: 'mishkat');
      await pumpEventQueue();
      ahadith.cached['mishkat'] = {'1': textOf('1')};
      ahadith.failure = offline;
      expect(await cubit.delete('mishkat'), isFalse);
      expect(cubit.state.of('mishkat'), BookDownload.done);
      ahadith.cached.clear();
      expect(await cubit.delete('mishkat'), isFalse);
      expect(cubit.state.of('mishkat'), BookDownload.none);
    });

    test('is not deleted while saved texts could not be copied', () async {
      ahadith.download = const Stream.empty();
      cubit.downloadBook(bookSlug: 'mishkat');
      await pumpEventQueue();
      ahadith
        ..cached['mishkat'] = {'1': textOf('1')}
        ..uncopied = true;
      expect(await cubit.delete('mishkat'), isFalse);
      expect(await cubit.deleteAll(), isFalse);
      expect(ahadith.deleted, isEmpty);
      expect(cubit.state.of('mishkat'), BookDownload.done);
    });

    test('that was running when the app closed did not finish', () async {
      cubit.downloadBook(bookSlug: 'mishkat');
      step(40);
      await pumpEventQueue();
      final again = ahadith.downloads();
      addTearDown(again.close);
      expect(again.state.of('mishkat'), BookDownload.failed);
      expect(again.state.failed['mishkat'], isNull);
    });
  });

  group('what version 1.4.0 stored', () {
    test('about downloaded books is kept', () async {
      await HydratedBloc.storage.write('DownloadBookCubit', {
        'downloadedBooks': ['sahih-muslim', 'mishkat', 'mishkat'],
      });
      ahadith.cached.addAll({
        'sahih-muslim': {'1': textOf('1')},
        'mishkat': {'1': textOf('1')},
      });
      final cubit = ahadith.downloads();
      addTearDown(cubit.close);
      expect(cubit.state.downloadedBooks, ['sahih-muslim', 'mishkat']);
      expect(cubit.state.of('sahih-muslim'), BookDownload.done);
      expect(cubit.state.of('sahih-bukhari'), BookDownload.none);
    });

    test('about a book whose texts are gone is dropped', () async {
      await HydratedBloc.storage.write('DownloadBookCubit', {
        'downloadedBooks': ['sahih-muslim', 'mishkat'],
      });
      ahadith.cached['mishkat'] = {'1': textOf('1')};
      final cubit = ahadith.downloads();
      addTearDown(cubit.close);
      expect(cubit.state.of('sahih-muslim'), BookDownload.none);
      expect(cubit.state.of('mishkat'), BookDownload.done);
    });

    test('about a book that lacks texts goes on as unfinished', () async {
      await HydratedBloc.storage.write('DownloadBookCubit', {
        'downloadedBooks': ['sahih-muslim', 'mishkat'],
        'unfinishedBooks': ['al-tirmidhi'],
      });
      for (final slug in ['sahih-muslim', 'mishkat', 'al-tirmidhi']) {
        ahadith.cached[slug] = {'1': textOf('1')};
      }
      ahadith.cut.add('mishkat');
      final cubit = ahadith.downloads();
      addTearDown(cubit.close);
      expect(cubit.state.of('sahih-muslim'), BookDownload.done);
      expect(cubit.state.of('mishkat'), BookDownload.failed);
      expect(cubit.state.of('al-tirmidhi'), BookDownload.done);
      cubit.downloadBook(bookSlug: 'mishkat');
      await pumpEventQueue();
      expect(cubit.state.of('mishkat'), BookDownload.done);
    });

    test('that is broken starts from nothing', () async {
      await HydratedBloc.storage.write('DownloadBookCubit', {
        'downloadedBooks': 'odd',
      });
      final cubit = ahadith.downloads();
      addTearDown(cubit.close);
      expect(cubit.state, const DownloadBookState());
    });
  });

  group('the last place', () {
    test('is kept for each book and survives a restart', () {
      const ten = HadithPlace(
        bookSlug: 'sahih-bukhari',
        kitabId: 2,
        number: '10',
      );
      const other = HadithPlace(
        bookSlug: 'mishkat',
        kitabId: 7,
        number: '299, 300, 301',
      );
      HadithPlacesCubit()
        ..keep(other)
        ..keep(ten);
      final again = HadithPlacesCubit();
      expect(again.state.last, ten);
      expect(again.state.byBook, {'mishkat': other, 'sahih-bukhari': ten});
    });

    test('is nothing at first and after broken data', () async {
      expect(HadithPlacesCubit().state.last, isNull);
      await HydratedBloc.storage.write('HadithPlacesCubit', {
        'last': 3,
        'places': {'mishkat': 'odd'},
      });
      expect(HadithPlacesCubit().state, const HadithPlaces());
    });
  });

  test('the text size starts at medium and survives a restart', () {
    expect(
      [for (final s in HadithTextSize.values) s.pixels],
      [19, 21, 23, 27, 32],
    );
    final cubit = HadithTextSizeCubit();
    expect(cubit.state, HadithTextSize.medium);
    cubit.choose(HadithTextSize.large);
    expect(HadithTextSizeCubit().state, HadithTextSize.large);
  });

  group('reading a kitab', () {
    late KitabReaderCubit cubit;
    List<String> loaded() => [
      for (final entry in cubit.state.entries.sublist(
        cubit.state.start,
        cubit.state.end,
      ))
        entry.number,
    ];

    setUp(() {
      cubit = KitabReaderCubit(book: bukhari, loadTexts: ahadith.loadTexts);
      addTearDown(cubit.close);
    });

    test('starts at its first hadith and goes on into the next', () async {
      await cubit.open(kitabId: bukhari.kutub[1].id);
      expect(loaded().first, '8');
      expect(loaded().last, '100');
      expect(cubit.state.reachedStart, isTrue);
      await cubit.loadNext();
      expect(loaded().last, '200');
      expect(cubit.state.texts, contains('200'));
    });

    test('opens at the last place and reads back to the start', () async {
      await cubit.open(kitabId: bukhari.kutub[2].id, number: '110');
      expect(loaded().first, '110');
      expect(cubit.state.anchor, 110 - 59);
      await cubit.loadBefore();
      expect(loaded().first, '101');
      await cubit.loadBefore();
      expect(loaded().first, '59');
      expect(cubit.state.reachedStart, isTrue);
      expect(cubit.state.anchor, 110 - 59);
      await cubit.loadBefore();
      expect(loaded().first, '59');
    });

    test('stops with the cause, keeps the text, then goes on', () async {
      await cubit.open(kitabId: bukhari.kutub[1].id);
      ahadith.failure = offline;
      await cubit.loadNext();
      expect(cubit.state.failure, offline);
      expect(loaded().last, '100');
      ahadith.failure = null;
      await cubit.loadNext();
      expect(cubit.state.failure, isNull);
      expect(loaded().last, '200');
    });

    test('says so when the first texts fail', () async {
      ahadith.failure = offline;
      await cubit.open(kitabId: bukhari.kutub[1].id);
      expect(cubit.state.hasTexts, isFalse);
      expect(cubit.state.failure, offline);
    });

    test('ends at the last hadith of the book', () async {
      await cubit.open(kitabId: bukhari.kutub.last.id);
      while (!cubit.state.reachedEnd) {
        await cubit.loadNext();
      }
      expect(loaded().last, bukhari.entries.last.number);
      await cubit.loadNext();
      expect(cubit.state.reachedEnd, isTrue);
    });

    test('with a grade shows only it, across kutub', () async {
      cubit = KitabReaderCubit(book: ibnMajah, loadTexts: ahadith.loadTexts);
      final funerals = ibnMajah.kutub.firstWhere((k) => k.number == 8);
      await cubit.open(kitabId: funerals.id, grade: HadithStatus.daeef);
      expect(
        cubit.state.entries.every((e) => e.grade == HadithStatus.daeef),
        isTrue,
      );
      expect(cubit.state.entries.first.kitabId, funerals.id);
      expect(cubit.state.entries.last.kitabId, ibnMajah.kutub.last.id);
    });

    test('changing the grade stays near the place', () async {
      cubit = KitabReaderCubit(book: ibnMajah, loadTexts: ahadith.loadTexts);
      final funerals = ibnMajah.kutub.firstWhere((k) => k.number == 8);
      await cubit.open(
        kitabId: funerals.id,
        number: '1500',
        grade: HadithStatus.daeef,
      );
      final at = cubit.state.entries[cubit.state.anchor].numbers.first;
      expect(at, greaterThanOrEqualTo(1500));
      expect(at, lessThan(1530));
    });

    test('is empty when the kitab has none of the grade', () async {
      cubit = KitabReaderCubit(book: ibnMajah, loadTexts: ahadith.loadTexts);
      final none = ibnMajah.kutub.firstWhere(
        (k) => k.countOf(HadithStatus.daeef) == 0,
        orElse: () => ibnMajah.kutub.first,
      );
      await cubit.open(kitabId: none.id, grade: HadithStatus.hasan);
      expect(cubit.state.isEmpty, isTrue);
      expect(cubit.state.loading, isFalse);
    });

    test('an answer for a place that was left is dropped', () async {
      final slow = Completer<void>();
      ahadith.gate = slow.future;
      final first = cubit.open(kitabId: bukhari.kutub[1].id);
      ahadith.gate = null;
      await cubit.open(kitabId: bukhari.kutub[4].id);
      slow.complete();
      await first;
      expect(cubit.state.entries.first.kitabId, bukhari.kutub[4].id);
      expect(loaded().first, cubit.state.entries.first.number);
    });
  });

  group('one hadith', () {
    HadithPageCubit page(String number, {HadithStatus? grade, Hadith? hadith}) {
      final cubit = HadithPageCubit(
        bookSlug: 'sahih-bukhari',
        book: bukhari,
        getHadith: ahadith.getHadith,
        number: number,
        hadith: hadith,
        grade: grade,
      );
      addTearDown(cubit.close);
      return cubit;
    }

    test('with a number only is loaded', () async {
      final cubit = page('300');
      expect(cubit.state.entry!.number, '299, 300, 301');
      await cubit.load();
      expect(cubit.state.hadith!.hadithNumber, '299, 300, 301');
    });

    test('moves on and back, into the next kitab', () async {
      final cubit = page('58', hadith: textOf('58'));
      await cubit.load();
      expect(ahadith.asked, isEmpty);
      await cubit.goNext();
      expect(cubit.state.number, '59');
      expect(cubit.state.entry!.kitabId, bukhari.kutub[2].id);
      await cubit.goPrevious();
      expect(cubit.state.number, '58');
    });

    test('stays when the next one fails, and tries again', () async {
      final cubit = page('10', hadith: textOf('10'));
      ahadith.failure = offline;
      await cubit.goNext();
      expect(cubit.state.number, '10');
      expect(cubit.state.hadith, isNotNull);
      expect(cubit.state.missed!.entry.number, '11');
      ahadith.failure = null;
      await cubit.retryMove();
      expect(cubit.state.number, '11');
      expect(cubit.state.missed, isNull);
    });

    test('a retry while it moves on does not bring it back', () async {
      final cubit = page('10');
      ahadith.failure = const NetworkFailure('x');
      await cubit.load();
      ahadith.failure = null;
      final gate = Completer<void>();
      ahadith.gate = gate.future;
      final moved = cubit.goNext();
      final loaded = cubit.load();
      gate.complete();
      await (moved, loaded).wait;
      expect(cubit.state.number, '11');
    });

    test('keeps the cause when it cannot be loaded', () async {
      final cubit = page('10');
      ahadith.failure = offline;
      await cubit.load();
      expect(cubit.state.failure, offline);
      ahadith.failure = null;
      await cubit.load();
      expect(cubit.state.hadith, isNotNull);
    });

    test(
      'without a text in the source is neither loading nor failed',
      () async {
        ahadith.absent.add('10');
        final cubit = page('10');
        await cubit.load();
        expect(cubit.state.hadith, isNull);
        expect(cubit.state.failure, isNull);
        expect(cubit.state.loading, isFalse);
      },
    );

    test('has nothing beside it at the ends', () {
      expect(page('1').previous, isNull);
      expect(page(bukhari.entries.last.number).next, isNull);
      expect(page('99999').next, isNull);
    });
  });

  group('saved hadith', () {
    const nine = HadithBookmark(bookSlug: 'sahih-bukhari', hadithNumber: '9');
    const ten = HadithBookmark(bookSlug: 'sahih-bukhari', hadithNumber: '10');
    const eleven = HadithBookmark(
      bookSlug: 'sahih-bukhari',
      hadithNumber: '11',
    );
    late HadithBookmarkCubit cubit;

    setUp(() async {
      ahadith.saved = [
        SavedHadith(bookmark: nine, hadith: textOf('9')),
        const SavedHadith(bookmark: ten),
        SavedHadith(bookmark: eleven, hadith: textOf('11')),
      ];
      cubit = ahadith.bookmarks();
      addTearDown(cubit.close);
      await pumpEventQueue();
    });

    test('are loaded with the texts that are there', () {
      expect(cubit.state.bookmarks, {nine, ten, eleven});
      expect(cubit.state.texts.keys, {nine, eleven});
    });

    test('get the missing texts and keep them', () async {
      await cubit.loadTexts();
      expect(cubit.state.texts, contains(ten));
      expect(ahadith.keptTexts, [ten]);
    });

    test('say which text needs a connection, then try again', () async {
      ahadith.failure = offline;
      await cubit.loadTexts();
      expect(cubit.state.withoutText, {ten: offline});
      ahadith.failure = null;
      await cubit.loadTexts();
      expect(cubit.state.withoutText, isEmpty);
      expect(cubit.state.texts, contains(ten));
    });

    test('can be removed and put back in place', () async {
      final removed = await cubit.remove(ten);
      expect(cubit.state.bookmarks.toList(), [nine, eleven]);
      expect(await cubit.restore(removed!), isTrue);
      expect(cubit.state.bookmarks.toList(), [nine, ten, eleven]);
    });

    test('put back without a text say again what they need', () async {
      ahadith.failure = offline;
      await cubit.loadTexts();
      ahadith.failure = null;
      final removed = await cubit.remove(ten);
      ahadith.absent.add('10');
      expect(await cubit.restore(removed!), isTrue);
      await pumpEventQueue();
      expect(cubit.state.withoutText, {ten: null});
    });

    test('put back while the texts are loading get theirs too', () async {
      final gate = Completer<void>();
      ahadith.gate = gate.future;
      final loading = cubit.loadTexts();
      final removed = await cubit.remove(ten);
      gate.complete();
      await cubit.restore(removed!);
      await loading;
      await pumpEventQueue();
      expect(cubit.state.texts, contains(ten));
    });

    test('that could not be read are not an empty list', () async {
      ahadith.unreadable = true;
      final cubit = ahadith.bookmarks();
      addTearDown(cubit.close);
      await pumpEventQueue();
      expect(cubit.state.loaded, isFalse);
      expect(cubit.state.error, isNotNull);
      expect(await cubit.toggle(nine), isFalse);
      ahadith.unreadable = false;
      await cubit.load();
      expect(cubit.state.bookmarks, {nine, ten, eleven});
    });

    test('stay as they were when a write fails', () async {
      ahadith.failure = offline;
      expect(await cubit.remove(nine), isNull);
      expect(cubit.state.contains(nine), isTrue);
      expect(await cubit.toggle(nine), isFalse);
      const other = HadithBookmark(bookSlug: 'mishkat', hadithNumber: '2');
      expect(await cubit.save(other), isFalse);
      expect(cubit.state.contains(other), isFalse);
      expect(cubit.state.error, isNotNull);
    });
  });

  test('the hadith of the day follows the date of the phone', () async {
    var now = DateTime(2026, 5, 29, 0, 30);
    final cubit = DailyHadithCubit(
      getDailyHadith: ahadith.daily,
      now: () => now,
    );
    addTearDown(cubit.close);
    await cubit.load();
    expect(cubit.state, isA<DailyHadithLoaded>());
    expect(ahadith.days.map(DailyHadithSelector.dateKey), ['2026-05-29']);
    now = DateTime(2026, 5, 30, 0, 1);
    ahadith.failure = offline;
    await cubit.load();
    expect(cubit.state, const DailyHadithUnavailable());
    expect(ahadith.days.map(DailyHadithSelector.dateKey).last, '2026-05-30');
  });
}
