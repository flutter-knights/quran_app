import 'package:dartz/dartz.dart' show Either, Left, Right;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/core/di/dependency_injection.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/adhkar/domain/entities/dhikr.dart';
import 'package:quran_app/features/adhkar/presentation/pages/widgets/dhikr_leaf.dart';
import 'package:quran_app/features/adhkar/presentation/pages/widgets/source_sheet.dart';
import 'package:quran_app/features/adhkar/presentation/utils/adhkar_labels.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_hadith_by_number.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_args.dart';

import '../adhkar_fixture.dart';
import 'adhkar_harness.dart';

class _FakeLookup implements GetHadithByNumber {
  final results = <Either<Failure, Hadith?>>[];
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
  setUpAll(loadAdhkarFonts);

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
    final text = dhikrShareText(context, dhikr('quran-duas-sulayman'));
    expect(text, isNot(contains('فَتَبَسَّمَ')));
    expect(text, startsWith('﴿رَب'));
    expect(text, contains('النمل'));
    expect(text, contains('١٩'));
  });

  testWidgets('several verses are shared with their numbers between them', (
    tester,
  ) async {
    final context = await contextIn(tester);
    final text = dhikrShareText(context, dhikr('morning-ikhlas'));
    expect('﴿'.allMatches(text), hasLength(1));
    for (final number in ['(١)', '(٢)', '(٣)', '(٤)']) {
      expect(text, contains(number));
    }
  });

  testWidgets('a hadith text is shared with its count and reference', (
    tester,
  ) async {
    final context = await contextIn(tester, locale: 'en');
    final text = dhikrShareText(context, dhikr('morning-bismillah'));
    expect(text, contains('(3 times)'));
    expect(text, endsWith('3388'));
  });

  Finder richTextWith(String part) => find.byWidgetPredicate(
    (w) => w is RichText && w.text.toPlainText().contains(part),
  );

  testWidgets('the narration before a du\'a is on the leaf, but muted', (
    tester,
  ) async {
    await AdhkarHarness().pump(
      tester,
      Scaffold(body: DhikrLeaf(dhikr: dhikr('quran-duas-knowledge'))),
    );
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

  testWidgets('a title shows only when the text does not open with it', (
    tester,
  ) async {
    final harness = AdhkarHarness();
    await harness.pump(
      tester,
      Scaffold(body: DhikrLeaf(dhikr: dhikr('morning-bika-asbahna'))),
    );
    expect(find.text('اللهم بك أصبحنا'), findsNothing);
    await harness.pump(
      tester,
      Scaffold(body: DhikrLeaf(dhikr: dhikr('morning-afiyah'))),
    );
    expect(find.text('سؤال العفو والعافية'), findsOneWidget);
  });

  testWidgets('every dhikr fits a narrow leaf at the largest text', (
    tester,
  ) async {
    final harness = AdhkarHarness()..prefs.setTextStep(4);
    for (final item in allAdhkar.expand((c) => c.items)) {
      await harness.pump(
        tester,
        Scaffold(body: DhikrLeaf(dhikr: item, showTimes: true)),
        size: const Size(320, 480),
        textScale: 2,
      );
      expect(tester.takeException(), isNull, reason: item.id);
    }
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
        const Left(NetworkFailure('لا يوجد اتصال بالإنترنت.')),
        Right(_FakeHadith()),
      ]);
      final harness = await open(tester, dhikr('evening-kalimat-tammat'));
      await tester.tap(find.text('صحيح مسلم ٦٨٨٠'));
      await tester.pumpAndSettle();
      expect(find.text('لا يوجد اتصال بالإنترنت.'), findsOneWidget);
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

    testWidgets('a verse opens the mushaf on its ayah', (tester) async {
      final harness = await open(tester, dhikr('distress-yunus'));
      await tester.tap(find.text('الآية'));
      await tester.pumpAndSettle();
      final args = harness.pushed.single.extra! as MushafArgs;
      expect(args.focusAyah, const AyahIdentifier(surah: 21, ayah: 87));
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
      await tester.tap(find.text('نسخ'));
      await tester.pumpAndSettle();
      expect(find.text('تم النسخ'), findsOneWidget);
      expect(copied, contains('مئة مرة'));
    });
  });
}
