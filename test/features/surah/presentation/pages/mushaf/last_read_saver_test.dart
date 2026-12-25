import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/surah/domain/entities/last_read.dart';
import 'package:quran_app/features/surah/presentation/pages/mushaf/last_read_saver.dart';

LastReadSaver _saver(
  List<LastRead> saved, {
  bool guarded = false,
  LastRead Function()? readCurrent,
  LastRead? Function()? readStored,
  DateTime Function()? now,
}) => LastReadSaver(
  readCurrent: readCurrent ?? () => const LastRead(page: 5),
  readStored: readStored ?? () => null,
  persist: (v) async => saved.add(v),
  guarded: guarded,
  now: now ?? DateTime.now,
);

void main() {
  test('schedule persists once after the debounce window', () {
    fakeAsync((async) {
      final saved = <LastRead>[];
      var page = 10;
      final saver = _saver(
        saved,
        guarded: false,
        readCurrent: () => LastRead(page: page),
      );

      saver.schedule();
      page = 11;
      saver.schedule();
      async.elapse(const Duration(milliseconds: 700));
      expect(saved, isEmpty);
      async.elapse(const Duration(milliseconds: 200));
      expect(saved.single.page, 11);
      expect(saved.single.updatedAt, isNotNull);
    });
  });

  test('flush persists immediately and cancels the pending timer', () {
    fakeAsync((async) {
      final saved = <LastRead>[];
      final saver = _saver(saved);
      saver.schedule();
      saver.flush();
      async.elapse(const Duration(seconds: 2));
      expect(saved.length, 1);
      expect(saved.single.page, 5);
    });
  });

  test('dispose cancels a pending timer, no save fires after dispose', () {
    fakeAsync((async) {
      final saved = <LastRead>[];
      final saver = _saver(saved);
      saver.schedule();
      saver.dispose();
      async.elapse(const Duration(seconds: 2));
      expect(saved, isEmpty);
    });
  });

  test('updatedAt comes from the injected clock', () {
    fakeAsync((async) {
      final saved = <LastRead>[];
      final stamp = DateTime(2026, 11, 21, 9, 40);
      final saver = _saver(saved, guarded: false, now: () => stamp);
      saver.flush();
      expect(saved.single.updatedAt, stamp);
    });
  });

  test('an unchanged place does not replace a newer one', () {
    var clock = DateTime(2026, 12, 25, 9);
    LastRead? stored = LastRead(page: 5, updatedAt: clock);
    final saved = <LastRead>[];
    final saver = _saver(saved, readStored: () => stored, now: () => clock);
    clock = clock.add(const Duration(minutes: 1));
    saver.flush();
    expect(saved, hasLength(1));
    stored = saved.single;
    clock = clock.add(const Duration(minutes: 1));
    saver.flush();
    expect(saved, hasLength(2));
    clock = clock.add(const Duration(minutes: 1));
    stored = LastRead(page: 312, updatedAt: clock);
    saver.flush();
    expect(saved, hasLength(2));
    saver
      ..schedule()
      ..flush();
    expect(saved, hasLength(3));
  });

  test('a jump writes a pending place first, then guards', () {
    fakeAsync((async) {
      final saved = <LastRead>[];
      final saver = _saver(saved);
      saver.schedule();
      async.elapse(const Duration(milliseconds: 300));
      saver.onJump();
      expect(saved.length, 1);
      expect(saver.guarded, isTrue);
      saver
        ..schedule()
        ..flush();
      async.elapse(const Duration(minutes: 5));
      expect(saved.length, 1);
    });
  });

  test('a manual turn opens the guard', () {
    final saver = _saver([], guarded: true);
    expect(saver.guarded, isTrue);
    saver.onManualTurn();
    expect(saver.guarded, isFalse);
  });

  group('jump arrival', () {
    test('never writes by itself, however long the page stays open', () {
      fakeAsync((async) {
        final saved = <LastRead>[];
        final saver = _saver(saved, guarded: true);
        saver
          ..schedule()
          ..flush();
        async.elapse(const Duration(minutes: 5));
        saver
          ..flush()
          ..dispose();
        expect(saved, isEmpty);
      });
    });

    test('manual turn then schedule writes after the debounce', () {
      fakeAsync((async) {
        final saved = <LastRead>[];
        final saver = _saver(saved, guarded: true);
        async.elapse(const Duration(seconds: 5));
        saver
          ..onManualTurn()
          ..schedule();
        async.elapse(const Duration(milliseconds: 800));
        expect(saved.length, 1);
        async.elapse(const Duration(seconds: 30));
        expect(saved.length, 1);
      });
    });
  });
}
