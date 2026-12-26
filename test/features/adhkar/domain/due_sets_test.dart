import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/adhkar/domain/entities/adhkar_category.dart';
import 'package:quran_app/features/adhkar/domain/entities/set_progress.dart';
import 'package:quran_app/features/adhkar/domain/usecases/due_sets.dart';

import '../adhkar_fixture.dart';

typedef _Row = ({AdhkarCategoryId id, int total, int? position, bool isDue});

void main() {
  DateTime clock(int hour, int minute) => DateTime(2026, 12, 24, hour, minute);

  SetProgress leftAt(AdhkarCategoryId id, int index, DateTime at) =>
      SetProgress(touchedAt: at, currentId: adhkarCategory(id).items[index].id);

  SetProgress finished(DateTime at) =>
      SetProgress(touchedAt: at, finishedAt: at);

  List<_Row> rows(
    DateTime now, [
    Map<AdhkarCategoryId, SetProgress> progress = const {},
  ]) => [
    for (final set in dueSets(allAdhkar, progress, momentAt(now)))
      (id: set.id, total: set.total, position: set.position, isDue: set.isDue),
  ];

  const morning = AdhkarCategoryId.morning;
  const evening = AdhkarCategoryId.evening;
  const sleep = AdhkarCategoryId.sleep;
  const afterPrayer = AdhkarCategoryId.afterPrayer;

  test('one set due gives its count', () {
    expect(rows(clock(12, 20)), [
      (id: afterPrayer, total: 10, position: null, isDue: true),
    ]);
    expect(rows(clock(9, 0)), [
      (id: morning, total: 13, position: null, isDue: true),
    ]);
  });

  test('one set due that was started gives its place', () {
    expect(rows(clock(9, 0), {morning: leftAt(morning, 6, clock(8, 50))}), [
      (id: morning, total: 13, position: 7, isDue: true),
    ]);
  });

  test('two sets due: after prayer first, then the timed set', () {
    expect(rows(clock(15, 10)), [
      (id: afterPrayer, total: 10, position: null, isDue: true),
      (id: evening, total: 12, position: null, isDue: true),
    ]);
    expect(rows(clock(19, 0)).map((row) => row.id), [afterPrayer, sleep]);
  });

  test('a finished set leaves its place', () {
    expect(
      rows(clock(15, 10), {afterPrayer: finished(clock(15, 5))}).single.id,
      evening,
    );
    expect(rows(clock(16, 30), {evening: finished(clock(16, 0))}), isEmpty);
  });

  test('after prayer finished at the last prayer is due again', () {
    expect(
      rows(clock(15, 10), {
        afterPrayer: finished(clock(12, 10)),
      }).map((row) => row.id),
      [afterPrayer, evening],
    );
  });

  test('another timed set in progress takes the free place, not due', () {
    final sleepLeft = {sleep: leftAt(sleep, 6, clock(0, 30))};
    expect(rows(clock(9, 0), sleepLeft), [
      (id: morning, total: 13, position: null, isDue: true),
      (id: sleep, total: 10, position: 7, isDue: false),
    ]);
    expect(rows(clock(12, 55), {evening: leftAt(evening, 2, clock(12, 0))}), [
      (id: evening, total: 12, position: 3, isDue: false),
    ]);
    expect(
      rows(clock(15, 10), {sleep: leftAt(sleep, 6, clock(4, 0))}),
      hasLength(2),
    );
  });

  test('nothing due gives nothing', () {
    expect(rows(clock(13, 30)), isEmpty);
    expect(
      rows(clock(13, 30), {
        AdhkarCategoryId.tasbih: leftAt(
          AdhkarCategoryId.tasbih,
          3,
          clock(13, 0),
        ),
      }),
      isEmpty,
    );
  });

  test('no prayer times or a list that failed give nothing', () {
    expect(
      dueSets(allAdhkar, {morning: leftAt(morning, 6, clock(8, 50))}, null),
      isEmpty,
    );
    expect(dueSets(const [], const {}, momentAt(clock(9, 0))), isEmpty);
  });

  test('stale progress is not a place', () {
    expect(
      rows(clock(18, 50), {
        morning: leftAt(morning, 6, clock(6, 0)),
      }).map((row) => row.id),
      [afterPrayer, sleep],
    );
  });

  group('while the list loads, room is kept only when a set can apply', () {
    bool may(
      DateTime now, [
      Map<AdhkarCategoryId, SetProgress> progress = const {},
    ]) => mayHaveDueSets(progress, momentAt(now));

    test('a due set that is not finished', () {
      expect(may(clock(9, 0)), isTrue);
      expect(may(clock(9, 0), {morning: finished(clock(8, 0))}), isFalse);
      expect(may(clock(12, 20)), isTrue);
      expect(may(clock(12, 20), {afterPrayer: finished(clock(5, 20))}), isTrue);
      expect(
        may(clock(12, 20), {afterPrayer: finished(clock(12, 10))}),
        isFalse,
      );
    });

    test('nothing due, unless a timed set is in progress', () {
      expect(may(clock(13, 30)), isFalse);
      expect(
        may(clock(13, 30), {evening: leftAt(evening, 2, clock(13, 0))}),
        isTrue,
      );
      expect(mayHaveDueSets(const {}, null), isFalse);
    });
  });
}
