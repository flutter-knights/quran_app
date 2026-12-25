import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart' hide State;
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/feedback/app_skeleton.dart';
import 'package:quran_app/core/widgets/line/fasil_flag.dart';
import 'package:quran_app/features/bookmarks/domain/entities/fasil_slot.dart';
import 'package:quran_app/features/bookmarks/domain/entities/place.dart';
import 'package:quran_app/features/bookmarks/presentation/pages/bookmarks_page.dart';
import 'package:quran_app/features/bookmarks/presentation/pages/widgets/rename_field.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/surah/domain/entities/last_read.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_args.dart';
import 'package:quran_app/features/surah/presentation/widgets/mushaf_lines.dart';

import '../../../../../support/fonts.dart';
import '../../../../surah/presentation/pages/mushaf/mushaf_page_harness.dart';
import '../../../../surah/presentation/pages/surah_list/mushaf_tab_harness.dart';
import '../../../place_fakes.dart';

AyahIdentifier id(int s, int a) => AyahIdentifier(surah: s, ayah: a);
Finder key(String name) => find.byKey(ValueKey(name));

final today = DateTime.now();
final wird = fasilPlace(
  FasilSlot.wird,
  id(18, 10),
  at: DateTime(today.year, today.month, today.day, 5, 40),
);
final hifz = fasilPlace(
  FasilSlot.hifz,
  id(67, 5),
  at: DateTime(today.year, today.month, today.day - 1, 21, 15),
);
final kursi = savedPlace(id(2, 255), at: DateTime(2026, 11, 2));
final kahf = savedPlace(id(18, 10), at: DateTime(2026, 11, 3));
final last = LastRead(page: 294, ayah: id(18, 10), updatedAt: wird.updatedAt);

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

class _Waiting extends InMemoryPlacesRepository {
  @override
  Future<Either<Failure, List<Place>>> getAll() => Completer<Never>().future;
}

void main() {
  setUpAll(loadAppFonts);
  setUp(setUpMushafHarness);

  Future<TabHarness> open(
    WidgetTester tester, {
    Iterable<Place>? places,
    bool fail = false,
    bool use24h = false,
    String locale = 'ar',
    double textScale = 1,
    Size size = const Size(360, 1400),
  }) => pumpMushafTab(
    tester,
    page: const BookmarksPage(),
    last: last,
    places: places ?? [wird, hifz, kursi, kahf],
    placesFail: fail,
    use24h: use24h,
    locale: locale,
    textScale: textScale,
    size: size,
  );

  testWidgets('shows the place, the three markers and the saved ayat', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('صفحة ٢٩٤، اليوم ٥:٤٠ ص'), findsOneWidget);
    expect(find.text('الكهف، الآية ١٠'), findsOneWidget);
    expect(find.text('صفحة ٢٩٤، نُقل اليوم عند ٥:٤٠ ص'), findsOneWidget);
    expect(find.textContaining('نُقل أمس عند ٩:١٥ م'), findsOneWidget);
    expect(find.text('غير موضوع'), findsOneWidget);
    expect(find.text('ضغطة مطوّلة على آية، ثم «فاصل»'), findsOneWidget);
    expect(find.byType(FasilFlag), findsNWidgets(3));
    expect(find.text('آيتان'), findsOneWidget);
    expect(find.byType(MushafLines), findsNWidgets(2));
    final newest = tester.getTopLeft(find.text('الكهف، الآية ١٠، صفحة ٢٩٤'));
    final older = tester.getTopLeft(find.text('البقرة، الآية ٢٥٥، صفحة ٤٢'));
    expect(newest.dy, lessThan(older.dy));
  });

  testWidgets('a row opens its page with the ayah chosen, as a jump', (
    tester,
  ) async {
    final h = await open(tester);
    await tap(tester, find.text('البقرة، الآية ٢٥٥، صفحة ٤٢'));
    expect(h.pushed.last.$1, AppRouter.mushafPath);
    final args = h.pushed.last.$2! as MushafArgs;
    expect(args.page, 42);
    expect(args.focusAyah, id(2, 255));
    expect(args.origin, MushafOrigin.jump);
  });

  testWidgets('a placed marker goes, takes a name and leaves with undo', (
    tester,
  ) async {
    final h = await open(tester);
    await tap(tester, find.byTooltip('خيارات فاصل الورد'));
    expect(find.text('انتقال'), findsOneWidget);
    expect(find.text('تسمية'), findsOneWidget);
    await tap(tester, key('place-remove'));
    expect(h.fawasil.state.slots.containsKey(FasilSlot.wird), isFalse);
    expect(
      find.text('أُزيل فاصل الورد من الآية ١٠ من سورة الكهف'),
      findsOneWidget,
    );
    await tap(tester, find.text('تراجع'));
    expect(h.fawasil.state.slots[FasilSlot.wird], wird);
    await tap(tester, find.byTooltip('خيارات فاصل الورد'));
    await tap(tester, key('place-go'));
    expect((h.pushed.last.$2! as MushafArgs).focusAyah, id(18, 10));
  });

  testWidgets('a marker that is not placed can still be named', (tester) async {
    final h = await open(tester);
    await tap(tester, find.byTooltip('خيارات فاصل المراجعة'));
    expect(key('place-go'), findsNothing);
    expect(key('place-remove'), findsNothing);
    await tap(tester, key('place-rename'));
    expect(find.text('تسمية فاصل المراجعة'), findsOneWidget);
    expect(
      find.text('الاسم الفارغ يعيد الاسم الأصلي «المراجعة».'),
      findsOneWidget,
    );
    await tester.enterText(key('rename-field'), 'سبع القرآن');
    await tap(tester, key('rename-apply'));
    expect(h.fawasil.state.nameOf(FasilSlot.muraja), 'سبع القرآن');
    expect(find.text('سبع القرآن'), findsOneWidget);
    expect(find.text('غير موضوع'), findsOneWidget);
  });

  testWidgets('cancel keeps the name, the done key applies, empty restores', (
    tester,
  ) async {
    final h = await open(tester);
    Future<void> rename(String name) async {
      await tap(tester, find.byTooltip(RegExp('خيارات فاصل')).first);
      await tap(tester, key('place-rename'));
      await tester.enterText(key('rename-field'), name);
      await tester.pump();
    }

    await rename('ورد الفجر');
    await tap(tester, find.text('إلغاء'));
    expect(h.fawasil.state.nameOf(FasilSlot.wird), isNull);
    await rename('ورد الفجر');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(h.fawasil.state.nameOf(FasilSlot.wird), 'ورد الفجر');
    expect(h.fawasil.state.slots[FasilSlot.wird]!.ayah, id(18, 10));
    await rename('');
    await tap(tester, key('rename-apply'));
    expect(h.fawasil.state.nameOf(FasilSlot.wird), isNull);
    expect(find.text('الورد'), findsOneWidget);
  });

  testWidgets('a saved ayah leaves and undo brings its date and order', (
    tester,
  ) async {
    final h = await open(tester);
    await tap(tester, find.byTooltip('خيارات الكهف، الآية ١٠'));
    expect(find.text('مشاركة'), findsOneWidget);
    await tap(tester, key('place-remove'));
    expect(h.saved.state.items, [kursi]);
    expect(
      find.text('أُزيلت الآية ١٠ من سورة الكهف من الآيات المحفوظة'),
      findsOneWidget,
    );
    await tap(tester, find.text('تراجع'));
    expect(h.saved.state.items, [kahf, kursi]);
  });

  testWidgets('a failed write keeps the old place and says so', (tester) async {
    final h = await open(tester);
    await tap(tester, find.byTooltip('خيارات فاصل الورد'));
    h.places.failNext = true;
    await tap(tester, key('place-remove'));
    expect(h.fawasil.state.slots[FasilSlot.wird], wird);
    expect(find.textContaining('تعذّر الحفظ'), findsOneWidget);
  });

  testWidgets('an undo that cannot be written says so and can be retried', (
    tester,
  ) async {
    final h = await open(tester);
    Future<void> failUndo(String options) async {
      await tap(tester, find.byTooltip(options));
      await tap(tester, key('place-remove'));
      h.places.failNext = true;
      await tap(tester, find.text('تراجع'));
    }

    await failUndo('خيارات الكهف، الآية ١٠');
    expect(h.saved.state.items, [kursi]);
    expect(find.text('تعذّر التراجع'), findsOneWidget);
    await tap(tester, find.text('إعادة المحاولة'));
    expect(h.saved.state.items, [kahf, kursi]);
    await failUndo('خيارات فاصل الورد');
    expect(h.fawasil.state.slots.containsKey(FasilSlot.wird), isFalse);
    await tap(tester, find.text('إعادة المحاولة'));
    expect(h.fawasil.state.slots[FasilSlot.wird], wird);
  });

  testWidgets('the 24-hour clock writes two digits of the hour', (
    tester,
  ) async {
    await open(tester, use24h: true);
    expect(find.text('صفحة ٢٩٤، اليوم ٠٥:٤٠'), findsOneWidget);
    expect(find.text('صفحة ٢٩٤، نُقل اليوم عند ٠٥:٤٠'), findsOneWidget);
  });

  testWidgets('a place without an ayah says its page once', (tester) async {
    await pumpMushafTab(
      tester,
      page: const BookmarksPage(),
      last: LastRead(page: 294, updatedAt: wird.updatedAt),
    );
    expect(find.text('صفحة ٢٩٤'), findsOneWidget);
    expect(find.text('اليوم ٥:٤٠ ص'), findsOneWidget);
  });

  testWidgets('the name field lets go of its text when it closes', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, find.byTooltip('خيارات فاصل الورد'));
    await tap(tester, key('place-rename'));
    final name = tester
        .widget<RenameField>(find.byType(RenameField))
        .controller;
    await tap(tester, find.text('إلغاء'));
    expect(() => name.addListener(() {}), throwsFlutterError);
  });

  testWidgets('the first run explains by example', (tester) async {
    await open(tester, places: const []);
    expect(find.text('لا آيات محفوظة بعد.'), findsOneWidget);
    expect(find.text('تُضاف إلى الآيات المحفوظة'), findsOneWidget);
    expect(find.text('علامة باسمها، تُنقل مع القراءة'), findsOneWidget);
    expect(find.byType(MushafLines), findsOneWidget);
  });

  testWidgets('a marker without a saved ayah says how to save one', (
    tester,
  ) async {
    await open(tester, places: [wird]);
    expect(
      find.text('لا آيات محفوظة بعد.\nضغطة مطوّلة على آية، ثم «حفظ»'),
      findsOneWidget,
    );
  });

  testWidgets('places that cannot be read are never drawn as empty', (
    tester,
  ) async {
    await open(tester, fail: true);
    expect(find.text('تعذّر عرض الفواصل والآيات المحفوظة'), findsOneWidget);
    expect(find.textContaining('لم يُحذف منها شيء'), findsOneWidget);
    expect(find.text('غير موضوع'), findsNothing);
    expect(
      tester
          .widgetList<AppButton>(find.byType(AppButton))
          .where((b) => b.kind == AppButtonKind.solid),
      hasLength(1),
    );
    await tap(tester, key('places-retry'));
    expect(find.text('الكهف، الآية ١٠'), findsOneWidget);
  });

  testWidgets('while they load, rows stand in', (tester) async {
    await pumpMushafTab(
      tester,
      page: const BookmarksPage(),
      last: last,
      repository: _Waiting(),
    );
    expect(find.byType(SkeletonRows), findsOneWidget);
    expect(find.text('غير موضوع'), findsNothing);
    expect(key('continue-reading'), findsOneWidget);
  });

  testWidgets('a saved ayah of an old version shows no date', (tester) async {
    await open(tester, places: [savedPlace(id(36, 1), migrated: true)]);
    expect(find.text('يس، الآية ١، صفحة ٤٤٠'), findsOneWidget);
    expect(find.textContaining('نوفمبر'), findsNothing);
  });

  for (final (locale, scale) in [('ar', 2.0), ('en', 2.0), ('en', 1.0)]) {
    testWidgets('fits at ${scale}x in $locale', (tester) async {
      await open(tester, locale: locale, textScale: scale);
      expect(tester.takeException(), isNull);
      final more = find.byTooltip(
        RegExp(locale == 'ar' ? 'خيارات فاصل الورد' : 'Options for.*Wird'),
      );
      await tap(tester, more);
      expect(tester.takeException(), isNull);
      await tap(tester, key('place-rename'));
      expect(tester.takeException(), isNull);
      await open(tester, locale: locale, textScale: scale, places: const []);
      expect(tester.takeException(), isNull);
    });
  }

  for (final locale in ['ar', 'en']) {
    for (final scale in [1.0, 1.15, 1.3, 2.0]) {
      testWidgets('no word is broken at ${scale}x in $locale', (tester) async {
        await open(
          tester,
          places: [
            fasilPlace(FasilSlot.wird, id(60, 1), at: today),
            fasilPlace(FasilSlot.hifz, id(60, 1), at: today),
          ],
          locale: locale,
          textScale: scale,
        );
        for (final slot in FasilSlot.values) {
          final row = find.descendant(
            of: key('places-marker-${slot.name}'),
            matching: find.byType(RichText),
          );
          for (final text in tester.renderObjectList<RenderParagraph>(row)) {
            expect(
              text.size.width,
              greaterThanOrEqualTo(
                text.getMinIntrinsicWidth(double.infinity) - .01,
              ),
              reason: text.text.toPlainText(),
            );
          }
        }
      });
    }
  }

  testWidgets('targets are 48 and labelled', (tester) async {
    final handle = tester.ensureSemantics();
    await open(tester);
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    expect(
      find.bySemanticsLabel(RegExp('^فاصل الورد، الكهف، الآية ١٠')),
      findsOneWidget,
    );
    handle.dispose();
  });
}
