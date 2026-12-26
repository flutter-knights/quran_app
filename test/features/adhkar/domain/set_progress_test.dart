import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/adhkar/domain/entities/adhkar_category.dart';
import 'package:quran_app/features/adhkar/domain/entities/set_progress.dart';

import '../adhkar_fixture.dart';

void main() {
  final now = DateTime(2026, 12, 24, 17);
  final evening = adhkarCategory(AdhkarCategoryId.evening);
  final afterPrayer = adhkarCategory(AdhkarCategoryId.afterPrayer);
  final hundred = dhikr('evening-tasbih');
  final once = dhikr('evening-tahlil');
  final empty = SetProgress(touchedAt: now);

  SetProgress countAll(SetProgress from, AdhkarCategory category) {
    var progress = from;
    for (final dhikr in category.items) {
      for (var i = 0; i < dhikr.count; i++) {
        progress = progress.count(dhikr, now).$1;
      }
    }
    return progress;
  }

  test('a hundred counts end once and then stop', () {
    var progress = empty;
    final steps = <CountStep>[];
    for (var i = 0; i < 103; i++) {
      final (next, step) = progress.count(hundred, now);
      progress = next;
      steps.add(step);
    }
    expect(steps.where((s) => s == CountStep.last), hasLength(1));
    expect(steps[99], CountStep.last);
    expect(steps.where((s) => s == CountStep.tenth), hasLength(9));
    expect(steps.sublist(100), everyElement(CountStep.none));
    expect(progress.countOf(hundred), 100);
    expect(progress.isComplete(hundred), isTrue);
  });

  test('what is left is every dhikr that is not fully counted', () {
    final items = afterPrayer.items;
    expect(empty.leftIn(items), isEmpty);
    expect(countAll(empty, afterPrayer).leftIn(items), isEmpty);
    final counted = [
      for (final (index, dhikr) in items.indexed)
        if (index != 5 && index != 6)
          for (var i = 0; i < dhikr.count; i++) dhikr,
    ].fold(empty, (progress, dhikr) => progress.count(dhikr, now).$1);
    expect(counted.count(items[5], now).$1.leftIn(items), [items[5], items[6]]);
  });

  test('undo takes one off, stops at zero and reopens a finished set', () {
    final counted = empty.count(once, now).$1.finish(now);
    final undone = counted.undo(once, now);
    expect(undone.countOf(once), 0);
    expect(undone.finishedAt, isNull);
    expect(undone.undo(once, now).countOf(once), 0);
  });

  test('counting reopens a set that was finished by reading', () {
    final read = empty.finish(now);
    final counted = read.count(evening.items.first, now).$1;
    expect(counted.finishedAt, isNull);
    expect(counted.endsSet(evening.items), isFalse);
  });

  test('the place is a dhikr id, and a removed id falls back', () {
    final items = evening.items;
    expect(empty.moveTo(items[4], now).positionIn(items), 4);
    final removed = SetProgress(
      currentId: 'gone',
      counts: {items.first.id: items.first.count},
      touchedAt: now,
    );
    expect(removed.positionIn(items), 1);
    expect(empty.positionIn(items), 0);
  });

  test('the end finishes a set counted whole or not counted at all', () {
    expect(empty.endsSet(evening.items), isTrue);
    expect(countAll(empty, evening).endsSet(evening.items), isTrue);
    final partly = empty.count(evening.items[2], now).$1;
    expect(partly.endsSet(evening.items), isFalse);
    expect(partly.firstIncompleteIn(evening.items), 0);
    expect(countAll(empty, evening).firstIncompleteIn(evening.items), isNull);
  });

  test('finishing again keeps the first time', () {
    final read = empty.finish(now);
    expect(read.finish(now.add(const Duration(hours: 1))).finishedAt, now);
  });

  group('freshness', () {
    final begun = DateTime(2026, 12, 24, 23, 50);
    final progress = SetProgress(touchedAt: begun).count(once, begun).$1;

    test('a set begun before midnight survives it and goes after 12 h', () {
      const id = AdhkarCategoryId.evening;
      expect(progress.isFresh(id, DateTime(2026, 12, 25, 0, 10)), isTrue);
      expect(progress.isFresh(id, DateTime(2026, 12, 25, 11, 49)), isTrue);
      expect(progress.isFresh(id, DateTime(2026, 12, 25, 11, 50)), isFalse);
    });

    test('after-prayer adhkar in progress go after an hour', () {
      const id = AdhkarCategoryId.afterPrayer;
      expect(progress.isFresh(id, DateTime(2026, 12, 25, 0, 49)), isTrue);
      expect(progress.isFresh(id, DateTime(2026, 12, 25, 0, 50)), isFalse);
    });

    test('looking at a finished set again does not renew it', () {
      const id = AdhkarCategoryId.morning;
      final looked = SetProgress(touchedAt: DateTime(2026, 12, 24, 9))
          .finish(DateTime(2026, 12, 24, 9))
          .moveTo(once, DateTime(2026, 12, 24, 19));
      expect(looked.isFresh(id, DateTime(2026, 12, 24, 20, 59)), isTrue);
      expect(looked.isFresh(id, DateTime(2026, 12, 24, 21)), isFalse);
    });

    test('a clock set back does not keep old progress alive', () {
      expect(
        progress.isFresh(AdhkarCategoryId.evening, DateTime(2026, 12, 20)),
        isFalse,
      );
    });
  });

  group('status', () {
    test('opening and leaving is not progress, a count or a move is', () {
      SetStatus status(SetProgress? p) => SetStatus.of(evening, p, now: now);
      expect(status(null), const SetUntouched());
      expect(status(empty), const SetUntouched());
      expect(
        status(empty.moveTo(evening.items.first, now)),
        const SetUntouched(),
      );
      expect(
        status(empty.count(evening.items.first, now).$1),
        const SetInProgress(1, 12),
      );
      expect(
        status(empty.moveTo(evening.items[6], now)),
        const SetInProgress(7, 12),
      );
      expect(status(empty.finish(now)), const SetFinished());
    });

    test('stale progress reads as untouched', () {
      final old = empty.moveTo(evening.items[6], now);
      expect(
        SetStatus.of(evening, old, now: now.add(const Duration(hours: 13))),
        const SetUntouched(),
      );
    });

    test('after-prayer stays finished until the next prayer', () {
      final done = SetProgress(
        touchedAt: DateTime(2026, 12, 24, 12, 20),
      ).finish(DateTime(2026, 12, 24, 12, 20));
      SetStatus at(int hour, int minute, DateTime? prayer) => SetStatus.of(
        afterPrayer,
        done,
        now: DateTime(2026, 12, 24, hour, minute),
        lastPrayerAt: prayer,
      );
      final dhuhr = DateTime(2026, 12, 24, 11, 52);
      final asr = DateTime(2026, 12, 24, 14, 55);
      expect(at(13, 30, dhuhr), const SetFinished());
      expect(at(14, 56, asr), const SetUntouched());
      expect(at(13, 0, null), const SetFinished());
      expect(at(13, 30, null), const SetUntouched());
    });

    test('after-prayer left half way starts clean at the next prayer', () {
      final left = SetProgress(
        touchedAt: DateTime(2026, 12, 24, 14, 20),
      ).moveTo(afterPrayer.items[3], DateTime(2026, 12, 24, 14, 20));
      SetStatus at(int hour, int minute, DateTime prayer) => SetStatus.of(
        afterPrayer,
        left,
        now: DateTime(2026, 12, 24, hour, minute),
        lastPrayerAt: prayer,
      );
      expect(
        at(14, 40, DateTime(2026, 12, 24, 11, 52)),
        const SetInProgress(4, 10),
      );
      expect(at(15, 10, DateTime(2026, 12, 24, 14, 55)), const SetUntouched());
    });
  });
}
