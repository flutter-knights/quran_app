import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_failures.dart';
import 'package:quran_app/features/search/presentation/cubit/search_cubit.dart';

import '../search_fakes.dart';

void main() {
  late SearchWorld world;
  setUp(() => world = SearchWorld());

  void run(void Function(FakeAsync time, SearchCubit cubit) body) =>
      fakeAsync((time) {
        final cubit = world.cubit();
        body(time, cubit);
        cubit.close();
        time.flushMicrotasks();
      });

  test('typing answers after a pause and counts hadith after a longer one', () {
    run((time, cubit) {
      cubit.search('الكهف');
      time.elapse(const Duration(milliseconds: 100));
      expect(cubit.state.answer, isNull);
      time.elapse(const Duration(milliseconds: 100));
      expect(cubit.state.answer?.query, 'الكهف');
      expect(world.hadith.asked, isEmpty);
      time.elapse(const Duration(milliseconds: 300));
      expect(world.hadith.asked, [
        for (final slug in hadithBookSlugs) '$slug الكهف',
      ]);
      expect(cubit.state.isCounting, isFalse);
    });
  });

  test('the last answer stays until the next one is ready', () {
    run((time, cubit) {
      cubit.search('الكهف', now: true);
      time.elapse(Duration.zero);
      cubit.search('لدنك');
      time.elapse(const Duration(milliseconds: 60));
      expect(cubit.state.answer?.query, 'الكهف');
      time.elapse(const Duration(milliseconds: 100));
      expect(cubit.state.answer?.query, 'لدنك');
      expect(cubit.state.books, isEmpty);
    });
  });

  test('an older count never lands on a newer query', () {
    world.hadith.has('الكهف', {
      'sahih-muslim': [firstOf('sahih-muslim')],
    });
    run((time, cubit) {
      final gate = world.hadith.gates['sahih-muslim'] = Completer();
      cubit.search('الكهف', now: true);
      time.elapse(Duration.zero);
      expect(cubit.state.booksDone, 1);
      cubit.search('لدنك رحمة');
      time.elapse(const Duration(milliseconds: 200));
      gate.complete();
      time.flushMicrotasks();
      expect(cubit.state.answer?.query, 'لدنك رحمة');
      expect(cubit.state.books, isEmpty);
      expect(world.hadith.asked, hasLength(2));
    });
  });

  test('a new query stops the words of the older one', () {
    run((time, cubit) {
      final gate = world.hadith.gates['sahih-bukhari'] = Completer();
      cubit.search('نص طويل من كلمات كثيرة بترتيب آخر', now: true);
      time.elapse(Duration.zero);
      cubit.search('الكهف', now: true);
      time.elapse(Duration.zero);
      expect(world.hadith.asked, hasLength(2));
      gate.complete();
      time.elapse(const Duration(seconds: 1));
      expect(world.hadith.asked.skip(1), [
        for (final slug in hadithBookSlugs) '$slug الكهف',
      ]);
    });
  });

  test('leaving asks for no further word', () {
    run((time, cubit) {
      final gate = world.hadith.gates['sahih-bukhari'] = Completer();
      cubit.search('نص طويل من كلمات كثيرة', now: true);
      time.elapse(Duration.zero);
      cubit.close();
      gate.complete();
      time.elapse(const Duration(seconds: 1));
      expect(world.hadith.asked, hasLength(1));
    });
  });

  test('clearing the field forgets everything at once', () {
    run((time, cubit) {
      cubit.search('الكهف', now: true);
      time.elapse(Duration.zero);
      cubit.search(' ');
      expect(cubit.state, const SearchState());
      time.elapse(const Duration(seconds: 1));
      expect(cubit.state.isBlank, isTrue);
    });
  });

  test('a place without words counts no hadith', () {
    run((time, cubit) {
      cubit.search('٢:٢٥٥', now: true);
      time.elapse(const Duration(seconds: 1));
      expect(world.hadith.asked, isEmpty);
      expect(cubit.state.isCounting, isFalse);
    });
  });

  test('a repeated query is not counted twice', () {
    run((time, cubit) {
      cubit.search('الكهف', now: true);
      time.elapse(Duration.zero);
      cubit.search('الكهف', now: true);
      time.elapse(Duration.zero);
      expect(world.hadith.asked, hasLength(7));
      expect(cubit.state.isCounting, isFalse);
    });
  });

  test('a book that cannot be read stays open and is asked again', () {
    world.hadith.failures['sunan-nasai'] = const HadithIndexFailure('');
    run((time, cubit) {
      cubit.search('الكهف', now: true);
      time.elapse(Duration.zero);
      expect(cubit.state.booksDone, 6);
      expect(cubit.state.failed, ['sunan-nasai']);
      expect(cubit.state.isNothing, isFalse);
      world.hadith.failures.clear();
      world.hadith.has('الكهف', {
        'sunan-nasai': [firstOf('sunan-nasai')],
      });
      cubit.retryBooks();
      time.elapse(Duration.zero);
      expect(cubit.state.failed, isEmpty);
      expect(cubit.state.found, ['sunan-nasai']);
      expect(world.hadith.asked, hasLength(8));
    });
  });

  test('other word order: hadith are intersected and one word is counted', () {
    final [a, b, c, ...] = bukhariFive;
    world.hadith
      ..has('رحمة', {
        'sahih-bukhari': [a, b],
      })
      ..has('من', {'sahih-bukhari': bukhariFive})
      ..has('لدنك', {
        'sahih-bukhari': [b, c],
      });
    run((time, cubit) {
      cubit.search('رحمة من لدنك', now: true);
      time.elapse(Duration.zero);
      final state = cubit.state;
      expect(state.reordered, [('sahih-bukhari', entryOf('sahih-bukhari', b))]);
      expect(state.loneWord, (word: 'لدنك', ayat: 6, adhkar: 3, hadith: 2));
      expect(state.isNothing, isFalse);
      expect(state.total, 0);
    });
  });

  test('a word pasted with a small alef keeps its hadith count', () {
    final [a, b, c, ...] = bukhariFive;
    world.hadith
      ..has('رحمة', {
        'sahih-bukhari': [a, b],
      })
      ..has('لدنك', {
        'sahih-bukhari': [b, c],
      });
    run((time, cubit) {
      cubit.search('رحمة من لد\u0670نك', now: true);
      time.elapse(Duration.zero);
      expect(cubit.state.loneWord?.hadith, 2);
    });
  });

  test('nothing anywhere is said only when every book is searched', () {
    run((time, cubit) {
      final gate = world.hadith.gates['mishkat'] = Completer();
      cubit.search('الكهب', now: true);
      time.elapse(Duration.zero);
      expect(cubit.state.isNothing, isFalse);
      gate.complete();
      time.flushMicrotasks();
      expect(cubit.state.isNothing, isTrue);
    });
  });

  test('one book only searches that book', () {
    world.hadith.has('الكهف', {'sahih-bukhari': bukhariFive});
    run((time, cubit) {
      cubit
        ..limitTo('sahih-bukhari')
        ..search('الكهف', now: true);
      time.elapse(Duration.zero);
      expect(world.hadith.asked, ['sahih-bukhari الكهف']);
      expect(cubit.state.hadithTotal, 5);
      expect(cubit.state.answer?.ayat, isEmpty);
      cubit
        ..limitTo(null)
        ..search('الكهف', now: true);
      time.elapse(Duration.zero);
      expect(cubit.state.answer?.ayat, hasLength(4));
    });
  });

  test('a long remote list loads page after page', () {
    world.hadith
      ..has('cave', {'sahih-bukhari': bukhariFive})
      ..totals['sahih-bukhari'] = 5;
    run((time, cubit) {
      cubit
        ..limitTo('sahih-bukhari')
        ..search('cave', now: true);
      time.elapse(Duration.zero);
      expect(cubit.state.books['sahih-bukhari']!.entries, hasLength(3));
      cubit
        ..loadMore('sahih-bukhari')
        ..loadMore('sahih-bukhari');
      time.elapse(Duration.zero);
      expect(cubit.state.books['sahih-bukhari']!.entries, hasLength(5));
      expect(world.hadith.asked, hasLength(2));
      cubit.loadMore('sahih-bukhari');
      expect(world.hadith.asked, hasLength(2));
    });
  });

  test('a page that fails keeps the list, says why and is asked again', () {
    world.hadith
      ..has('cave', {'sahih-bukhari': bukhariFive})
      ..totals['sahih-bukhari'] = 5;
    run((time, cubit) {
      cubit
        ..limitTo('sahih-bukhari')
        ..search('cave', now: true);
      time.elapse(Duration.zero);
      world.hadith.failures['sahih-bukhari'] = const NetworkFailure('');
      cubit.loadMore('sahih-bukhari');
      time.elapse(Duration.zero);
      final failed = cubit.state.books['sahih-bukhari']!;
      expect(failed.entries, hasLength(3));
      expect(failed.failure, isNull);
      expect(failed.pageFailure, isA<NetworkFailure>());
      world.hadith.failures.clear();
      cubit.loadMore('sahih-bukhari');
      expect(cubit.state.books['sahih-bukhari']!.pageFailure, isNull);
      time.elapse(Duration.zero);
      expect(cubit.state.books['sahih-bukhari']!.entries, hasLength(5));
    });
  });

  test('a book that fails offline is not remembered as searched', () {
    world.hadith.failures['sahih-bukhari'] = const NetworkFailure('');
    run((time, cubit) {
      cubit.search('cave dwellers', now: true);
      time.elapse(Duration.zero);
      world.hadith.failures.clear();
      cubit.search('cave dwellers', now: true);
      time.elapse(Duration.zero);
      expect(cubit.state.booksDone, 7);
    });
  });

  test('leaving closes the open book', () {
    run((_, cubit) => cubit.close());
    expect(world.hadith.disposed, greaterThan(0));
  });
}
