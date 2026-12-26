import 'dart:async';
import 'dart:ui' show BoxHeightStyle;

import 'package:dartz/dartz.dart' show Either, Left, Right;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/core/di/service_locator.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/helper%20functions/arabic_normalizer.dart';
import 'package:quran_app/core/utils/uthmani_text.dart';
import 'package:quran_app/features/adhkar/domain/entities/dhikr.dart';
import 'package:quran_app/features/adhkar/presentation/pages/widgets/dhikr_view.dart';
import 'package:quran_app/features/adhkar/presentation/pages/widgets/source_sheet.dart';
import 'package:quran_app/features/adhkar/presentation/pages/widgets/whole_lines.dart';
import 'package:quran_app/features/adhkar/presentation/utils/adhkar_labels.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_hadith_by_number.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_args.dart';
import 'package:quran_app/features/surah/presentation/widgets/mushaf_lines.dart';

import '../adhkar_fixture.dart';
import 'adhkar_harness.dart';

class _FakeLookup implements GetHadithByNumber {
  final results = <FutureOr<Either<Failure, Hadith?>>>[];
  final asked = <String>[];

  @override
  Future<Either<Failure, Hadith?>> call({
    required String bookSlug,
    required String hadithNumber,
  }) async {
    asked.add('$bookSlug $hadithNumber');
    return results.removeAt(0);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHadith implements Hadith {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  setUpAll(loadAppFonts);

  Future<BuildContext> contextIn(
    WidgetTester tester, {
    String locale = 'ar',
  }) async {
    await AdhkarHarness().pump(
      tester,
      const Scaffold(body: SizedBox(key: ValueKey('here'))),
      locale: locale,
    );
    return tester.element(find.byKey(const ValueKey('here')));
  }

  Future<String> shareText(
    WidgetTester tester,
    BuildContext context,
    String id,
  ) async => (await tester.runAsync(() => dhikrShareText(context, dhikr(id))))!;

  testWidgets('every count in the catalogue is written in words', (
    tester,
  ) async {
    final context = await contextIn(tester);
    expect(timesInWords(context, 34), 'أربعًا وثلاثين مرة');
    for (final count in {
      for (final d in allAdhkar.expand((c) => c.items)) d.count,
    }) {
      expect(
        timesInWords(context, count),
        isNot(contains(RegExp('[0-9٠-٩]'))),
        reason: '$count',
      );
    }
  });

  testWidgets('a verse is shared without its narration, with its place', (
    tester,
  ) async {
    final context = await contextIn(tester);
    final text = await shareText(tester, context, 'quran-duas-sulayman');
    expect(text, isNot(contains('فَتَبَسَّمَ')));
    expect(text, startsWith('﴿رَب'));
    expect(text, contains('النمل'));
    expect(text, contains('١٩'));
  });

  testWidgets('verses are shared letter for letter from the mushaf text', (
    tester,
  ) async {
    final context = await contextIn(tester);
    final textOf = (await tester.runAsync(loadUthmaniText))!;
    for (final item in allAdhkar.expand((category) => category.items)) {
      if (item.text != null) continue;
      final shared = await shareText(tester, context, item.id);
      for (final (index, verse) in item.passages.expand((p) => p).indexed) {
        final whole = textOf(verse.surah, verse.ayah);
        if (index > 0 || item.skip == 0) {
          expect(shared, contains(whole), reason: item.id);
          continue;
        }
        final dua = shared.substring(1).split(RegExp('[﴾(]')).first.trim();
        expect(whole, endsWith(' $dua'), reason: item.id);
        expect(
          normalizeArabic(dua.split(' ').first),
          normalizeArabic(verse.text.split(' ')[item.skip]),
          reason: item.id,
        );
      }
    }
  });

  testWidgets('several verses are shared with their numbers between them', (
    tester,
  ) async {
    final context = await contextIn(tester);
    final text = await shareText(tester, context, 'morning-ikhlas');
    expect('﴿'.allMatches(text), hasLength(1));
    for (final number in ['(١)', '(٢)', '(٣)', '(٤)']) {
      expect(text, contains(number));
    }
  });

  testWidgets('a hadith text is shared with its count and reference', (
    tester,
  ) async {
    final context = await contextIn(tester, locale: 'en');
    final text = await shareText(tester, context, 'morning-bismillah');
    expect(text, contains('(Three times)'));
    expect(text, endsWith('3388'));
  });

  Finder richTextWith(String part) => find.byWidgetPredicate(
    (w) => w is RichText && w.text.toPlainText().contains(part),
  );

  testWidgets('a verse is the page art, one block for a whole surah', (
    tester,
  ) async {
    final harness = AdhkarHarness();
    Future<List<(int, int, int)>> blocksOf(String id) async {
      await harness.pump(tester, Scaffold(body: DhikrView(dhikr: dhikr(id))));
      return [
        for (final lines in tester.widgetList<MushafLines>(
          find.byType(MushafLines),
        ))
          (lines.ayah.surah, lines.ayah.ayah, lines.maxLines),
      ];
    }

    expect(await blocksOf('evening-ikhlas'), [(112, 1, 2)]);
    expect(await blocksOf('sleep-last-two-baqarah'), [
      (2, 285, 4),
      (2, 286, 6),
    ]);
    expect(await blocksOf('sleep-three-surahs'), hasLength(3));
    expect(find.text('سورة الفلق'), findsOneWidget);
  });

  testWidgets('a whole surah is read out with its name and text', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await AdhkarHarness().pump(
      tester,
      Scaffold(body: DhikrView(dhikr: dhikr('evening-ikhlas'))),
    );
    final label = find.semantics
        .byLabel(RegExp('^سورة الإخلاص'))
        .evaluate()
        .single
        .label;
    for (final verse in dhikr('evening-ikhlas').passages.single) {
      expect(label, contains(verse.text));
    }
    handle.dispose();
  });

  testWidgets('large text sets the verse in type, with the narration muted', (
    tester,
  ) async {
    await AdhkarHarness().pump(
      tester,
      Scaffold(body: DhikrView(dhikr: dhikr('quran-duas-knowledge'))),
      textScale: 2,
    );
    expect(find.byType(MushafLines), findsNothing);
    final rich = tester.widget<RichText>(richTextWith('﴿'));
    final colours = <String, Color?>{};
    rich.text.visitChildren((span) {
      if (span is TextSpan && span.text != null) {
        colours[span.text!] = span.style?.color;
      }
      return true;
    });
    final narration = colours.keys.firstWhere((t) => t.contains('الْمَلِكُ'));
    final dua = colours.keys.firstWhere((t) => t.contains('زِدْنِي'));
    expect(colours[narration], isNotNull);
    expect(colours[dua], isNull);
    expect(rich.text.toPlainText(), contains('۝١١٤'));
  });

  testWidgets('a virtue names its source only when it is another hadith', (
    tester,
  ) async {
    final harness = AdhkarHarness();
    final named = [
      for (final item in allAdhkar.expand((c) => c.items))
        if (item.virtue?.source != null) item,
    ];
    expect(named, hasLength(6));
    await harness.pump(tester, Scaffold(body: DhikrView(dhikr: named.first)));
    expect(find.textContaining('الفضل، '), findsOneWidget);
    await harness.pump(
      tester,
      Scaffold(body: DhikrView(dhikr: dhikr('evening-tasbih'))),
    );
    expect(find.text('الفضل'), findsOneWidget);
  });

  testWidgets('every dhikr fits a narrow page at the largest text', (
    tester,
  ) async {
    final harness = AdhkarHarness()..prefs.setTextStep(4);
    for (final item in allAdhkar.expand((c) => c.items)) {
      await harness.pump(
        tester,
        Scaffold(body: DhikrView(dhikr: item, centered: true)),
        size: const Size(320, 480),
        textScale: 2,
      );
      expect(tester.takeException(), isNull, reason: item.id);
    }
  });

  testWidgets('long text ends on a whole line until its last one', (
    tester,
  ) async {
    await AdhkarHarness().pump(
      tester,
      Scaffold(body: DhikrView(dhikr: dhikr('evening-sayyid-istighfar'))),
      size: const Size(360, 300),
    );
    final clip = find.descendant(
      of: find.byType(WholeLines),
      matching: find.byWidgetPredicate(
        (w) => w is ClipRect && w.clipper != null,
      ),
    );
    Rect shown() =>
        tester.widget<ClipRect>(clip).clipper!.getClip(tester.getSize(clip));
    List<double> bottoms() {
      final text = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.byType(DhikrWords),
          matching: find.byType(RichText),
        ),
      );
      final top =
          text.localToGlobal(Offset.zero).dy - tester.getTopLeft(clip).dy;
      return [
        for (final box in text.getBoxesForSelection(
          TextSelection(
            baseOffset: 0,
            extentOffset: text.text.toPlainText().length,
          ),
          boxHeightStyle: BoxHeightStyle.max,
        ))
          top + box.bottom,
      ];
    }

    expect(shown().bottom, lessThan(300));
    expect(
      bottoms().any((bottom) => (bottom - shown().bottom).abs() < .5),
      isTrue,
    );
    await tester.drag(clip, const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(shown().bottom, 300);
  });

  group('source sheet', () {
    late _FakeLookup lookup;

    setUp(() {
      lookup = _FakeLookup();
      sl.registerSingleton<GetHadithByNumber>(lookup);
    });
    tearDown(sl.reset);

    Future<AdhkarHarness> open(WidgetTester tester, Dhikr dhikr) async {
      final harness = AdhkarHarness();
      await harness.pump(
        tester,
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => SourceSheet.show(context, dhikr),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return harness;
    }

    testWidgets('a failed lookup says so in the sheet and can be retried', (
      tester,
    ) async {
      lookup.results.addAll([
        const Left(NetworkFailure('')),
        Right(_FakeHadith()),
      ]);
      final harness = await open(tester, dhikr('evening-kalimat-tammat'));
      await tester.tap(find.text('صحيح مسلم ٦٨٨٠'));
      await tester.pumpAndSettle();
      expect(
        find.text('تعذّر فتح الحديث لعدم الاتصال بالإنترنت.'),
        findsOneWidget,
      );
      expect(find.byType(SnackBar), findsNothing);
      await tester.tap(find.text('صحيح مسلم ٦٨٨٠'));
      await tester.pumpAndSettle();
      expect(lookup.asked, ['sahih-muslim 6880', 'sahih-muslim 6880']);
      expect(harness.pushed.single.path, AppRouter.hadithPath);
    });

    testWidgets('a hadith that is not found is not «coming soon»', (
      tester,
    ) async {
      lookup.results.add(const Right(null));
      await open(tester, dhikr('evening-kalimat-tammat'));
      await tester.tap(find.text('صحيح مسلم ٦٨٨٠'));
      await tester.pumpAndSettle();
      expect(find.text('نص هذا الحديث غير متاح الآن.'), findsOneWidget);
    });

    testWidgets('another failure gives its own reason', (tester) async {
      lookup.results.add(const Left(ServerFailure('حدث خطأ في الخادم.')));
      await open(tester, dhikr('evening-kalimat-tammat'));
      await tester.tap(find.text('صحيح مسلم ٦٨٨٠'));
      await tester.pumpAndSettle();
      expect(find.text('حدث خطأ في الخادم.'), findsOneWidget);
    });

    testWidgets('a verse opens the mushaf on its ayah', (tester) async {
      final harness = await open(tester, dhikr('distress-yunus'));
      await tester.tap(find.text('الآية'));
      await tester.pumpAndSettle();
      final args = harness.pushed.single.extra! as MushafArgs;
      expect(args.focusAyah, const AyahIdentifier(surah: 21, ayah: 87));
    });

    testWidgets('a hadith that arrives late does not cover the mushaf', (
      tester,
    ) async {
      final late = Completer<Either<Failure, Hadith?>>();
      lookup.results.add(late.future);
      final harness = await open(tester, dhikr('sleep-ayat-al-kursi'));
      await tester.tap(find.text('الحديث'));
      await tester.pump();
      await tester.tap(find.text('الآية'));
      await tester.pumpAndSettle();
      late.complete(Right(_FakeHadith()));
      await tester.pumpAndSettle();
      expect(harness.pushed.single.path, AppRouter.mushafPath);
    });

    testWidgets('a share window that does not open says so in the sheet', (
      tester,
    ) async {
      const channel = MethodChannel('dev.fluttercommunity.plus/share');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        (_) async => throw PlatformException(code: 'none'),
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );
      await open(tester, dhikr('morning-tasbih'));
      await tester.tap(find.text('مشاركة'));
      await tester.pumpAndSettle();
      expect(
        find.text('تعذّر فتح نافذة المشاركة').hitTestable(),
        findsOneWidget,
      );
    });

    testWidgets('copying says so on the button', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      await open(tester, dhikr('morning-tasbih'));
      await tester.tap(find.text('نسخ الذكر'));
      await tester.pumpAndSettle();
      expect(find.text('تم النسخ'), findsOneWidget);
      expect(copied, contains('مئة مرة'));
    });
  });
}
