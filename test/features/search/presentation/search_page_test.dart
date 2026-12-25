import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/semantic_colors.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/line/ink_line.dart';
import 'package:quran_app/core/widgets/type/big_name.dart';
import 'package:quran_app/features/adhkar/presentation/utils/adhkar_args.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_failures.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_routes.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/docked_mini_player.dart';
import 'package:quran_app/features/search/domain/entities/place.dart';
import 'package:quran_app/features/search/domain/services/place_parser.dart';
import 'package:quran_app/features/search/presentation/utils/search_words.dart';
import 'package:quran_app/features/search/presentation/widgets/hadith_rows.dart';
import 'package:quran_app/features/search/presentation/widgets/match_text.dart';
import 'package:quran_app/features/search/presentation/widgets/place_pad.dart';
import 'package:quran_app/features/search/presentation/widgets/search_results.dart';
import 'package:quran_app/features/surah/domain/entities/last_read.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_args.dart';
import 'package:quran_app/features/surah/presentation/widgets/mushaf_lines.dart';
import 'package:quran_app/features/tafsir/presentation/widgets/tafsir_panel.dart';

import '../../ahadith/hadith_fixture.dart';
import 'search_harness.dart';

void main() {
  setUpAll(loadAppFonts);

  final scroll = find.byWidgetPredicate(
    (w) => w is ListView && w.primary == true,
  );

  Future<void> reach(WidgetTester tester, Finder target) async {
    await tester.dragUntilVisible(target, scroll, const Offset(0, -120));
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
  }

  MushafArgs reader(SearchHarness h) =>
      h.pushed.lastWhere((visit) => visit.path == AppRouter.mushafPath).extra!
          as MushafArgs;

  Future<void> press(WidgetTester tester, String key) async {
    await tester.tap(
      find.descendant(of: find.byType(Center), matching: find.text(key)).last,
    );
    await tester.pump();
  }

  group('before typing', () {
    testWidgets('no history shows examples that run', (tester) async {
      final h = SearchHarness();
      await h.open(tester);
      expect(find.text('أمثلة لما يصل إليه البحث'), findsOneWidget);
      expect(find.text('عمليات البحث الأخيرة'), findsNothing);
      await tester.tap(find.text('٢:٢٥٥'));
      await h.answered(tester);
      expect(find.text('الآية ٢٥٥'), findsOneWidget);
      expect(h.recentQueries, ['٢:٢٥٥']);
    });

    testWidgets('recents show their kind and what they led to', (tester) async {
      final h = SearchHarness();
      h.recents
        ..record('دعاء أصحاب الكهف')
        ..record('صحيح البخاري ٦٤١٢')
        ..record('لدنك رحمة', total: 6)
        ..record('الملك ٥');
      await h.open(tester);
      for (final text in [
        'آية', 'الملك ٥', 'صفحة ٥٦٢', //
        'عبارة', 'لدنك رحمة', '٦ نتائج',
        'حديث', 'صحيح البخاري ٦٤١٢', 'كتاب الرقاق',
        'ذكر', 'دعاء أصحاب الكهف',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(find.text('أمثلة لما يصل إليه البحث'), findsNothing);
    });

    testWidgets('clearing recents can be undone', (tester) async {
      final h = SearchHarness();
      h.recents
        ..record('الكهف')
        ..record('٢:٢٥٥');
      await h.open(tester);
      await tester.tap(find.text('مسح'));
      await settle(tester);
      expect(h.recentQueries, isEmpty);
      expect(find.text('مُسحت عمليات البحث الأخيرة'), findsOneWidget);
      await tester.tap(find.text('تراجع'));
      await settle(tester);
      expect(h.recentQueries, ['٢:٢٥٥', 'الكهف']);
    });

    testWidgets('inside a book only what it can answer is offered', (
      tester,
    ) async {
      final h = SearchHarness();
      h.recents
        ..record('٢:٢٥٥')
        ..record('الكهف')
        ..record('دعاء أصحاب الكهف')
        ..record('صفحة ٢٩٤')
        ..record('صحيح مسلم ٥')
        ..record('٩٩٩٩')
        ..record('الصحة والفراغ', total: 3)
        ..record('٦٤١١')
        ..record('صحيح البخاري ٦٤١٢');
      await h.open(tester, extra: const HadithSearchScope('sahih-bukhari'));
      expect(find.text('كلمات من حديث أو رقمه'), findsOneWidget);
      expect(find.text('سورة أو آية أو ذكر أو حديث'), findsNothing);
      expect(
        [
          for (final row in tester.widgetList<AppRow>(find.byType(AppRow)))
            row.title,
        ],
        ['صحيح البخاري ٦٤١٢', '٦٤١١', 'الصحة والفراغ'],
      );
      await tester.tap(find.text('صحيح البخاري ٦٤١٢'));
      await h.answered(tester);
      expect(find.byType(HadithMatchRow), findsOneWidget);
    });

    testWidgets('clearing inside a book leaves the recents it hides', (
      tester,
    ) async {
      final h = SearchHarness();
      h.recents
        ..record('٢:٢٥٥')
        ..record('الصحة والفراغ')
        ..record('الكهف');
      await h.open(tester, extra: const HadithSearchScope('sahih-bukhari'));
      await tester.tap(find.text('مسح'));
      await settle(tester);
      expect(h.recentQueries, ['الكهف', '٢:٢٥٥']);
      expect(find.text('عمليات البحث الأخيرة'), findsNothing);
      await tester.tap(find.text('تراجع'));
      await settle(tester);
      expect(h.recentQueries, ['الكهف', 'الصحة والفراغ', '٢:٢٥٥']);
    });

    testWidgets('inside a book nothing is offered that it cannot answer', (
      tester,
    ) async {
      final h = SearchHarness();
      await h.open(tester, extra: const HadithSearchScope('sahih-bukhari'));
      expect(find.text('أمثلة لما يصل إليه البحث'), findsNothing);
      expect(find.byType(AppRow), findsNothing);
      await tester.tap(find.text('في صحيح البخاري'));
      await h.answered(tester);
      expect(find.text('أمثلة لما يصل إليه البحث'), findsOneWidget);
      expect(find.text('سورة أو آية أو ذكر أو حديث'), findsOneWidget);
    });
  });

  group('places', () {
    testWidgets('a surah name leads with the surah, then true counts', (
      tester,
    ) async {
      final h = SearchHarness()
        ..hadithCounts('الكهف', {'sahih-bukhari': 5, 'sahih-muslim': 7});
      await h.open(tester);
      await h.type(tester, 'الكهف');
      expect(find.byType(BigName), findsOneWidget);
      expect(find.text('سورة ١٨، ١١٠ آيات، مكية، صفحة ٢٩٣'), findsOneWidget);
      expect(find.byType(AyahMatchRow), findsNWidgets(2));
      expect(find.text('الكهف ٩، صفحة ٢٩٤'), findsOneWidget);
      await tester.tap(find.text('فتح السورة'));
      await settle(tester);
      final args = reader(h);
      expect((args.page, args.openedSurah), (293, 18));
      expect(args.origin, MushafOrigin.jump);
      expect(h.recentQueries, ['الكهف']);
      expect(h.recents.state.single.total, 4 + 1 + 12);
      h.router.pop();
      await settle(tester);
      expect(find.text('فتح السورة'), findsOneWidget);
      await reach(tester, find.text('صحيح مسلم'));
      expect(find.text('في كتابين'), findsOneWidget);
      expect(find.text('٧ أحاديث'), findsOneWidget);
    });

    testWidgets('listening to a surah plays it whole', (tester) async {
      final h = SearchHarness();
      await h.open(tester);
      await h.type(tester, 'الكهف');
      await tester.tap(find.text('استماع'));
      expect(h.playback.played, [
        (
          const AyahIdentifier(surah: 18, ayah: 1),
          const AyahIdentifier(surah: 18, ayah: 110),
        ),
      ]);
    });

    testWidgets('a reference shows the printed ayah and its surah', (
      tester,
    ) async {
      final h = SearchHarness();
      await h.open(tester);
      await h.type(tester, 'البقرة ٢٥٥');
      expect(find.text('الآية ٢٥٥'), findsOneWidget);
      expect(find.text('صفحة ٤٢، الجزء ٣'), findsOneWidget);
      expect(find.byType(MushafLines), findsOneWidget);
      expect(find.text('الآيات'), findsNothing);
      expect(h.world.hadith.asked, isEmpty);
      await tester.tap(find.text('التفسير'));
      await settle(tester);
      expect(find.text('شرح 2:255'), findsOneWidget);
      await tester.tap(find.byTooltip('إغلاق التفسير'));
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await settle(tester);
      expect(reader(h).focusAyah, const AyahIdentifier(surah: 2, ayah: 255));
      expect(reader(h).origin, MushafOrigin.jump);
    });

    testWidgets('the tafsir names its ayah and says each step', (tester) async {
      final handle = tester.ensureSemantics();
      final h = SearchHarness();
      await h.open(tester);
      await h.type(tester, '٢:٢٥٥');
      await tester.tap(find.text('التفسير'));
      await settle(tester);
      expect(find.text('البقرة ٢٥٥'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('tafsir-next')));
      await settle(tester);
      expect(find.text('البقرة ٢٥٥'), findsNothing);
      expect(
        tester.getSemantics(find.text('البقرة ٢٥٦')),
        isSemantics(label: 'البقرة ٢٥٦', isLiveRegion: true, isHeader: true),
      );
      expect(find.text('التفسير الميسر'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('the tafsir shows the printed ayah of each step', (
      tester,
    ) async {
      final h = SearchHarness();
      await h.open(tester);
      await h.type(tester, '٢:٢٥٥');
      await tester.tap(find.text('التفسير'));
      await settle(tester);
      final printed = find.descendant(
        of: find.byType(TafsirPanel),
        matching: find.byType(MushafLines),
      );
      AyahIdentifier shown() => tester.widget<MushafLines>(printed).ayah;
      expect(shown(), const AyahIdentifier(surah: 2, ayah: 255));
      expect(
        tester.getBottomLeft(printed).dy,
        lessThanOrEqualTo(tester.getTopLeft(find.text('شرح 2:255')).dy),
      );
      await tester.tap(find.byKey(const ValueKey('tafsir-next')));
      await settle(tester);
      expect(shown(), const AyahIdentifier(surah: 2, ayah: 256));
      expect(find.text('شرح 2:256'), findsOneWidget);
    });

    testWidgets('a long tafsir scrolls under its ayah when there is room', (
      tester,
    ) async {
      final h = SearchHarness()..tafsir.words = 'شرح طويل ' * 300;
      await h.open(tester, size: const Size(390, 844));
      await h.type(tester, '١٨:١٠');
      await tester.tap(find.text('التفسير'));
      await settle(tester);
      final printed = find.descendant(
        of: find.byType(TafsirPanel),
        matching: find.byType(MushafLines),
      );
      final before = tester.getRect(printed);
      await tester.drag(
        find.byKey(const ValueKey('tafsir-text')),
        const Offset(0, -200),
      );
      await settle(tester);
      expect(tester.getRect(printed), before);
    });

    for (final (size, scale, ayah) in [
      (const Size(360, 640), 1.0, '٢:٢٨٢'),
      (const Size(360, 640), 2.0, '٢:٢٥٥'),
      (const Size(360, 640), 2.0, '١١٢:١'),
      (const Size(800, 360), 1.0, '٢:٢٥٥'),
      (const Size(800, 360), 2.0, '٢:٢٨٢'),
    ]) {
      testWidgets('the tafsir of $ayah fits $size at $scale', (tester) async {
        final handle = tester.ensureSemantics();
        final h = SearchHarness()..tafsir.words = 'شرح طويل ' * 300;
        await h.open(tester, size: size, textScale: scale);
        await h.type(tester, ayah);
        await reach(tester, find.text('التفسير'));
        await tester.tap(find.text('التفسير'));
        await settle(tester);
        await expectUsable(tester);
        final sheet = tester.getRect(find.byType(TafsirPanel));
        if (size.height < 500) {
          expect(sheet.height, size.height - 60);
          expect(
            tester.widget<TafsirPanel>(find.byType(TafsirPanel)).compact,
            isTrue,
          );
        }
        final text = find.textContaining('شرح طويل');
        await tester.dragUntilVisible(
          find.text('المصدر: التفسير الميسر، مجمع الملك فهد').hitTestable(),
          find.byKey(const ValueKey('tafsir-text')),
          const Offset(0, -120),
          maxIteration: 200,
        );
        expect(text, findsOneWidget);
        handle.dispose();
      });
    }

    testWidgets('an ayah past the end keeps the surah on offer', (
      tester,
    ) async {
      final h = SearchHarness();
      await h.open(tester);
      await h.type(tester, '١٨:١١١');
      expect(find.text('سورة الكهف ١١٠ آيات.'), findsOneWidget);
      expect(find.text('فتح السورة'), findsOneWidget);
      expect(find.text('استماع'), findsNothing);
    });

    testWidgets('a page and a juz with their words', (tester) async {
      final h = SearchHarness();
      await h.open(tester);
      await h.type(tester, 'صفحة ٢٩٤');
      expect(find.text('صفحة ٢٩٤'), findsNWidgets(2));
      await tester.tap(find.text('فتح الصفحة'));
      await settle(tester);
      expect(reader(h).page, 294);
      h.router.pop();
      await settle(tester);
      await h.type(tester, 'جزء ٢٩');
      expect(find.text('الجزء ٢٩'), findsOneWidget);
      await tester.tap(find.text('فتح الجزء'));
      await settle(tester);
      expect(reader(h).page, 562);
    });

    testWidgets('a bare number has equal rows, only those that exist', (
      tester,
    ) async {
      final h = SearchHarness();
      await h.open(tester);
      await h.type(tester, '٢٩');
      for (final text in [
        'ثلاثة مواضع برقم ٢٩',
        'سورة البقرة، الجزء ٢',
        'يبدأ بسورة الملك، صفحة ٥٦٢',
        'السورة ٢٩، صفحة ٣٩٦، ٦٩ آية',
        'آية بعينها: رقم السورة ثم رقم الآية، مثل ٢٩:٤٥',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(find.byType(FilledButton), findsNothing);
      await h.type(tester, '١٠٠');
      expect(find.text('موضعان برقم ١٠٠'), findsOneWidget);
      await h.type(tester, '٣٠٠');
      expect(find.text('موضع واحد برقم ٣٠٠'), findsOneWidget);
      await h.type(tester, '٦٠٥');
      expect(
        find.text(
          'الصفحات من ١ إلى ٦٠٤، والأجزاء من ١ إلى ٣٠، والسور من ١ إلى ١١٤.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('several surahs are equal rows without a large answer', (
      tester,
    ) async {
      final h = SearchHarness();
      await h.open(tester);
      await h.type(tester, 'يو');
      expect(find.text('يونس'), findsOneWidget);
      expect(find.text('يوسف'), findsOneWidget);
      expect(find.byType(BigName), findsNothing);
      await tester.tap(find.text('يوسف'));
      await settle(tester);
      expect(reader(h).openedSurah, 12);
    });

    testWidgets('a hadith by its number opens it', (tester) async {
      final h = SearchHarness();
      await h.open(tester);
      await h.type(tester, 'البخاري ٦٤١٢');
      await tester.tap(find.byType(HadithMatchRow));
      await settle(tester);
      expect(
        h.pushed.last.extra,
        const HadithArgs(bookSlug: 'sahih-bukhari', number: '6412'),
      );
      expect(h.recentQueries, ['صحيح البخاري ٦٤١٢']);
    });

    testWidgets('a number opened inside a book is kept with its book', (
      tester,
    ) async {
      final h = SearchHarness();
      await h.open(tester, extra: const HadithSearchScope('sahih-bukhari'));
      await h.type(tester, '٣٠٠');
      await tester.tap(find.byType(HadithMatchRow));
      await settle(tester);
      expect(h.recentQueries, ['صحيح البخاري ٢٩٩']);
      h.router.pop();
      await settle(tester);
      await tester.tap(find.text('في صحيح البخاري'));
      await h.answered(tester);
      await h.type(tester, '');
      expect(find.text('حديث'), findsOneWidget);
      await tester.tap(find.text('صحيح البخاري ٢٩٩'));
      await h.answered(tester);
      await tester.tap(find.byType(HadithMatchRow));
      await settle(tester);
      expect(
        h.pushed.last.extra,
        const HadithArgs(bookSlug: 'sahih-bukhari', number: '299, 300, 301'),
      );
    });

    for (final locale in ['ar', 'en']) {
      testWidgets('the name of a hadith finds it again in $locale', (
        tester,
      ) async {
        final h = SearchHarness();
        await h.open(tester, locale: locale);
        final context = tester.element(find.byType(TextField));
        for (final slug in hadithBookSlugs) {
          final name = hadithName(context, slug, '5');
          expect(parsePlace(name), HadithPlace(slug, '5'), reason: name);
        }
      });
    }

    testWidgets('the introduction is named so and found again', (tester) async {
      final h = SearchHarness();
      await h.open(tester, extra: const HadithSearchScope('sahih-muslim'));
      await h.type(tester, '٠');
      await tester.tap(find.byType(HadithMatchRow));
      await settle(tester);
      expect(h.recentQueries, ['صحيح مسلم، المقدمة']);
    });
  });

  group('a phrase', () {
    testWidgets('every ayah is whole and the match is bold', (tester) async {
      final h = SearchHarness();
      await h.open(tester);
      await h.type(tester, 'لدنك رحمة');
      expect(find.byType(AyahMatchText), findsNWidgets(2));
      final text = tester.widget<Text>(
        find.descendant(
          of: find.byType(AyahMatchText).first,
          matching: find.byType(Text),
        ),
      );
      final bold = [
        for (final span in (text.textSpan! as TextSpan).children!)
          if (span.style?.fontWeight == FontWeight.w700)
            span.toPlainText().trim(),
      ].where((word) => word.isNotEmpty);
      expect(bold, hasLength(2));
      expect(find.text('الأذكار'), findsNothing);
      await reach(tester, find.text('دعاء أصحاب الكهف'));
      await tester.tap(find.text('دعاء أصحاب الكهف'));
      await settle(tester);
      final args = h.pushed.last.extra! as AdhkarReadingArgs;
      expect((args.ids.length, args.index), (2, 1));
    });

    testWidgets('more than three go to a page of their own', (tester) async {
      final h = SearchHarness();
      await h.open(tester);
      await h.type(tester, 'لدنك');
      expect(find.byType(AyahMatchText), findsWidgets);
      await tester.tap(find.text('عرض الكل'));
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
      expect(find.text('آيات فيها «لدنك»'), findsOneWidget);
      expect(find.text('٦ آيات بترتيب المصحف'), findsOneWidget);
      await tester.tap(find.byType(AyahMatchRow).first);
      await settle(tester);
      expect(reader(h).focusAyah, const AyahIdentifier(surah: 3, ayah: 8));
    });

    testWidgets('hadith are counted book by book', (tester) async {
      final h = SearchHarness()
        ..hadithCounts('لدنك رحمة', {'abu-dawood': 1, 'mishkat': 1});
      final gate = h.world.hadith.gates['ibn-e-majah'] = Completer();
      await h.open(tester);
      await h.type(tester, 'لدنك رحمة');
      await reach(tester, find.byType(SegmentLine));
      expect(find.text('اكتمل البحث في ٤ كتب من ٧'), findsOneWidget);
      expect(tester.widget<SegmentLine>(find.byType(SegmentLine)).done, 4);
      expect(find.textContaining('سنن أبي داود'), findsOneWidget);
      gate.complete();
      await h.answered(tester);
      expect(find.byType(SegmentLine), findsNothing);
      expect(find.text('في كتابين'), findsOneWidget);
    });

    testWidgets('a book opens in place, three hadith, then all', (
      tester,
    ) async {
      final h = SearchHarness()..hadithCounts('الكهف', {'sahih-bukhari': 5});
      await h.open(tester);
      await h.type(tester, 'الكهف');
      await reach(tester, find.text('صحيح البخاري'));
      final handle = tester.ensureSemantics();
      await tester.tap(find.text('صحيح البخاري'));
      await settle(tester);
      await settle(tester);
      await reach(tester, find.text('عرض الأحاديث الخمسة'));
      expect(find.byType(HadithMatchRow), findsNWidgets(3));
      expect(h.source.asked, hasLength(3));
      handle.dispose();
      await tester.tap(find.text('عرض الأحاديث الخمسة'));
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
      expect(find.text('الأحاديث المطابقة'), findsOneWidget);
      expect(find.text('٥ أحاديث'), findsOneWidget);
      expect(h.world.hadith.asked, hasLength(7));
    });

    testWidgets('hadith only is said in one line', (tester) async {
      final h = SearchHarness()
        ..hadithCounts('الصحة والفراغ', {'sahih-bukhari': 1, 'mishkat': 1});
      await h.open(tester);
      await h.type(tester, 'الصحة والفراغ');
      expect(
        find.text('لم ترد هذه العبارة في المصحف ولا في الأذكار.'),
        findsOneWidget,
      );
      expect(find.byType(AyahMatchText), findsNothing);
    });

    testWidgets('offline: the numbers stay and the cause is named', (
      tester,
    ) async {
      final h = SearchHarness()
        ..hadithCounts('الصحة والفراغ', {'sahih-bukhari': 2});
      h.source
        ..online = false
        ..failure = const NetworkFailure('');
      await h.open(tester);
      await h.type(tester, 'الصحة والفراغ');
      expect(find.text('لا يوجد اتصال بالإنترنت'), findsOneWidget);
      expect(
        find.text('نص الحديث يحتاج إلى اتصال. الرقم والكتاب متاحان من دونه.'),
        findsOneWidget,
      );
      await tester.tap(find.text('صحيح البخاري'));
      await settle(tester);
      await settle(tester);
      expect(find.text('نص هذا الحديث يحتاج إلى اتصال'), findsNWidgets(2));
      h.source
        ..online = true
        ..failure = null;
      await tester.tap(find.text('إعادة المحاولة'));
      await settle(tester);
      expect(find.text('لا يوجد اتصال بالإنترنت'), findsNothing);
      expect(find.byType(HadithMatchText), findsNWidgets(2));
    });

    testWidgets('another failure is named by its real cause', (tester) async {
      final h = SearchHarness()
        ..hadithCounts('الصحة والفراغ', {'sahih-bukhari': 2});
      h.source.failure = const TimeoutFailure('استغرق الخادم وقتًا');
      await h.open(tester);
      await h.type(tester, 'الصحة والفراغ');
      await tester.tap(find.text('صحيح البخاري'));
      await settle(tester);
      await settle(tester);
      expect(find.text('استغرق الخادم وقتًا'), findsOneWidget);
    });

    testWidgets('a book that cannot be read is named, not counted as none', (
      tester,
    ) async {
      final h = SearchHarness();
      h.world.hadith.failures['sunan-nasai'] = const HadithIndexFailure('خطأ');
      await h.open(tester);
      await h.type(tester, 'الصحة والفراغ');
      expect(find.text('تعذّر البحث في سنن النسائي'), findsOneWidget);
      expect(find.text('اكتمل البحث في ٦ كتب من ٧'), findsOneWidget);
      h.world.hadith.failures.clear();
      await tester.tap(find.text('إعادة المحاولة'));
      await settle(tester);
      expect(find.text('لا نتائج لهذه العبارة'), findsOneWidget);
    });

    testWidgets('unreadable adhkar are named', (tester) async {
      final h = SearchHarness();
      h.world.adhkar.failure = const CacheFailure('');
      await h.open(tester);
      await h.type(tester, 'لدنك رحمة');
      expect(find.text('تعذّر فتح الأذكار.'), findsOneWidget);
      expect(find.byType(AyahMatchText), findsNWidgets(2));
    });
  });

  group('when nothing is as typed', () {
    testWidgets('the same words in another order, then one word alone', (
      tester,
    ) async {
      final abu = bookOf('abu-dawood').entries;
      final h = SearchHarness()
        ..hadith('رحمة', {
          'abu-dawood': [abu[0].number, abu[1].number],
        })
        ..hadith('من', {
          'abu-dawood': [for (final entry in abu.take(4)) entry.number],
        })
        ..hadith('لدنك', {
          'abu-dawood': [abu[1].number, abu[2].number, abu[3].number],
        });
      await h.open(tester);
      await h.type(tester, 'رحمة من لدنك');
      expect(find.text('لا نتائج بهذا الترتيب'), findsOneWidget);
      expect(find.text('الكلمات نفسها وردت بترتيب آخر.'), findsOneWidget);
      expect(find.byType(AyahMatchText), findsNWidgets(2));
      await reach(tester, find.text('كلمة «لدنك» وحدها'));
      expect(find.text('٦ آيات، ٣ أذكار، ٣ أحاديث'), findsOneWidget);
      await tester.tap(find.text('كلمة «لدنك» وحدها'));
      await h.answered(tester);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'لدنك',
      );
    });

    testWidgets('one letter away from a surah name', (tester) async {
      final h = SearchHarness();
      await h.open(tester);
      await h.type(tester, 'الكهب');
      expect(find.text('لا نتائج لكلمة «الكهب»'), findsOneWidget);
      expect(
        find.text('شمل البحث المصحف والأذكار وكتب الحديث السبعة.'),
        findsOneWidget,
      );
      expect(find.text('أقرب اسم سورة إليها:'), findsOneWidget);
      await tester.tap(find.text('البحث عن «الكهف»'));
      await h.answered(tester);
      expect(find.text('فتح السورة'), findsOneWidget);
    });

    testWidgets('the search key does what the solid button does', (
      tester,
    ) async {
      final h = SearchHarness();
      await h.open(tester);
      Future<void> key() async {
        await tester.testTextInput.receiveAction(TextInputAction.search);
        await h.answered(tester);
      }

      await h.type(tester, 'الكهب');
      await key();
      expect(find.text('فتح السورة'), findsOneWidget);
      expect(h.recentQueries, ['الكهف']);
      await tester.showKeyboard(find.byType(TextField));
      await h.type(tester, 'خزعبلات قوقلية');
      await key();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '',
      );
      expect(tester.testTextInput.isVisible, isTrue);
      await h.type(tester, 'خزعبلات الكهف');
      expect(find.byType(FilledButton), findsNothing);
      await key();
      expect(tester.testTextInput.isVisible, isFalse);
      expect(find.text('لا نتائج لهذه العبارة'), findsOneWidget);
    });

    testWidgets('no close name: the field is cleared for a new search', (
      tester,
    ) async {
      final h = SearchHarness();
      await h.open(tester);
      await h.type(tester, 'خزعبلات قوقلية');
      expect(find.text('لا نتائج لهذه العبارة'), findsOneWidget);
      await tester.tap(find.text('بحث جديد'));
      await h.answered(tester);
      expect(find.text('أمثلة لما يصل إليه البحث'), findsOneWidget);
    });
  });

  group('starting points', () {
    testWidgets('words from the reader index are searched at once', (
      tester,
    ) async {
      final h = SearchHarness();
      await h.open(tester, extra: 'الفتية');
      expect(find.byType(AyahMatchText), findsOneWidget);
    });

    testWidgets('inside a book, then in all books', (tester) async {
      final h = SearchHarness()..hadithCounts('الكهف', {'sahih-bukhari': 5});
      await h.open(tester, extra: const HadithSearchScope('sahih-bukhari'));
      expect(find.text('في صحيح البخاري'), findsOneWidget);
      expect(find.text('سورة وآية'), findsNothing);
      await h.type(tester, 'الكهف');
      expect(find.text('٥ أحاديث'), findsOneWidget);
      expect(find.byType(HadithMatchRow), findsWidgets);
      expect(find.byType(AyahMatchText), findsNothing);
      await tester.tap(find.text('في صحيح البخاري'));
      await h.answered(tester);
      expect(find.text('فتح السورة'), findsOneWidget);
    });

    testWidgets(
      'inside a book a number shows the wording of the app language',
      (tester) async {
        final h = SearchHarness();
        h.source.texts['6412'] = textOf('6412', english: 'translated');
        await h.open(tester, extra: const HadithSearchScope('sahih-bukhari'));
        for (final number in ['٦٤١٢', '6412']) {
          await h.type(tester, number);
          expect(find.textContaining('نص 6412'), findsOneWidget);
          expect(find.textContaining('translated'), findsNothing);
        }
      },
    );

    testWidgets('inside a book: the total, no match and a failure', (
      tester,
    ) async {
      final h = SearchHarness()..hadithCounts('cave', {'sahih-bukhari': 3});
      h.world.hadith.totals['sahih-bukhari'] = 373;
      await h.open(tester, extra: const HadithSearchScope('sahih-bukhari'));
      await h.type(tester, 'cave');
      expect(find.text('٣ من ٣٧٣ حديثًا'), findsOneWidget);
      h.world.hadith.totals.clear();
      await h.type(tester, 'nothing');
      expect(find.text('لا توجد أحاديث مطابقة'), findsOneWidget);
      h.world.hadith.failures['sahih-bukhari'] = const NetworkFailure('بلا نت');
      await h.type(tester, 'offline');
      expect(find.text('بلا نت'), findsOneWidget);
    });

    testWidgets('inside a book: the same words in another order', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final book = bookOf('sahih-muslim').entries;
      final h = SearchHarness()
        ..hadith('نار', {
          'sahih-muslim': [for (final entry in book.take(4)) entry.number],
        })
        ..hadith('جنة', {
          'sahih-muslim': [book[1].number, book[2].number, book[6].number],
        });
      await h.open(tester, extra: const HadithSearchScope('sahih-muslim'));
      await h.type(tester, 'نار جنة');
      expect(find.text('لا توجد أحاديث مطابقة'), findsNothing);
      expect(find.text('لا نتائج بهذا الترتيب'), findsOneWidget);
      expect(find.text('الكلمات نفسها وردت بترتيب آخر.'), findsOneWidget);
      expect(find.text('حديثان'), findsOneWidget);
      expect(find.byType(HadithMatchRow), findsNWidgets(2));
      expect(
        tester.getSemantics(find.bySemanticsLabel('حديثان').first),
        isSemantics(label: 'حديثان', isLiveRegion: true),
      );
      await expectUsable(tester);
      handle.dispose();
    });

    testWidgets('from the adhkar their group comes first, whole', (
      tester,
    ) async {
      final h = SearchHarness();
      await h.open(tester, adhkar: true);
      await h.type(tester, 'لدنك رحمة');
      final adhkar = tester.getTopLeft(find.text('دعاء أصحاب الكهف')).dy;
      await reach(tester, find.byType(AyahMatchText).first);
      expect(adhkar, greaterThan(0));
    });
  });

  group('the pad', () {
    testWidgets('starts at the last place and opens another', (tester) async {
      final h = SearchHarness();
      h.lastRead.at(
        const LastRead(page: 294, ayah: AyahIdentifier(surah: 18, ayah: 10)),
      );
      await h.open(tester);
      await tester.tap(find.text('سورة وآية'));
      await settle(tester);
      expect(find.text('الآية ١٠، صفحة ٢٩٤، الجزء ١٥'), findsOneWidget);
      await press(tester, '٩');
      await press(tester, '٩');
      await press(tester, '٩');
      expect(find.text('سورة الكهف ١١٠ آيات.'), findsOneWidget);
      await tester.tap(find.text('فتح'));
      expect(h.pushed, isEmpty);
      await tester.tap(find.bySemanticsLabel('حذف رقم'));
      await tester.pump();
      await tester.tap(find.text('فتح'));
      await settle(tester);
      expect(reader(h).focusAyah, const AyahIdentifier(surah: 18, ayah: 99));
    });

    testWidgets('the surah slot swaps the keys for the list', (tester) async {
      final h = SearchHarness();
      await h.open(tester);
      await tester.tap(find.text('سورة وآية'));
      await settle(tester);
      await tester.tap(find.bySemanticsLabel('السورة، الفاتحة'));
      await tester.pump();
      expect(find.text('فتح'), findsNothing);
      await tester.tap(find.text('آل عمران'));
      await tester.pump();
      expect(find.text('الآية ١، صفحة ٥٠، الجزء ٣'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('الصفحة، ٥٠'));
      await tester.pump();
      await press(tester, '٢');
      expect(find.text('الآية ١، صفحة ٢، الجزء ١'), findsOneWidget);
    });

    testWidgets('back closes the pad first, the field brings the keyboard', (
      tester,
    ) async {
      final h = SearchHarness();
      await h.open(tester);
      await tester.tap(find.text('سورة وآية'));
      await settle(tester);
      expect(find.byType(PlacePad), findsOneWidget);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.byType(PlacePad), findsNothing);
      await tester.tap(find.text('سورة وآية'));
      await settle(tester);
      await tester.tap(find.byType(TextField));
      await settle(tester);
      expect(find.byType(PlacePad), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
      expect(find.text('under'), findsOneWidget);
    });
  });

  testWidgets('the search key acts on what is written, at once', (
    tester,
  ) async {
    final h = SearchHarness();
    await h.open(tester);
    await tester.enterText(find.byType(TextField), 'الكهف');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await settle(tester);
    expect(reader(h).openedSurah, 18);
    h.router.pop();
    await settle(tester);
    final asked = h.world.hadith.asked.length;
    await tester.showKeyboard(find.byType(TextField));
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await settle(tester);
    expect(h.world.hadith.asked, hasLength(asked));
    h.router.pop();
    await settle(tester);
    await h.type(tester, 'لدنك رحمة');
    final opened = h.pushed.length;
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await settle(tester);
    expect(h.pushed, hasLength(opened));
    expect(h.recentQueries, ['لدنك رحمة', 'الكهف']);
  });

  testWidgets('the search key opens no surah for part of its name', (
    tester,
  ) async {
    final h = SearchHarness();
    await h.open(tester);
    for (final query in ['عمر', 'أنس', 'عاد']) {
      await tester.enterText(find.byType(TextField), query);
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await settle(tester);
      expect(find.byType(BigName), findsNothing, reason: query);
    }
    expect(h.pushed, isEmpty);
  });

  testWidgets('a new query starts at the top of its results', (tester) async {
    final h = SearchHarness();
    await h.open(tester);
    await h.type(tester, 'رحمة');
    await tester.drag(scroll, const Offset(0, -300));
    await settle(tester);
    ScrollPosition position() => tester
        .state<ScrollableState>(
          find.descendant(of: scroll, matching: find.byType(Scrollable)),
        )
        .position;
    expect(position().pixels, greaterThan(0));
    await h.type(tester, 'الرحمة');
    expect(position().maxScrollExtent, greaterThan(0));
    expect(position().pixels, 0);
  });

  testWidgets('the hadith heading opens every match', (tester) async {
    final h = SearchHarness()
      ..hadithCounts('الصحة والفراغ', {'sahih-bukhari': 2, 'mishkat': 1});
    await h.open(tester);
    await h.type(tester, 'الصحة والفراغ');
    await tester.tap(find.text('في كتابين'));
    await settle(tester);
    expect(find.text('الأحاديث المطابقة'), findsOneWidget);
    expect(find.text('٣ أحاديث'), findsOneWidget);
  });

  testWidgets('English lines are written as English sentences', (tester) async {
    final h = SearchHarness();
    await h.open(tester, locale: 'en');
    await h.type(tester, '2:255');
    expect(find.text('Page 42, juz 3'), findsOneWidget);
    await h.type(tester, '29');
    expect(find.text('Surah 29, page 396, 69 ayat'), findsOneWidget);
  });

  testWidgets('the pad says the surah that a page brings', (tester) async {
    final handle = tester.ensureSemantics();
    final h = SearchHarness();
    await h.open(tester);
    await tester.tap(find.text('سورة وآية'));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel(RegExp('^الصفحة، ')));
    await tester.pump();
    await press(tester, '٥');
    await press(tester, '٠');
    expect(
      tester.getSemantics(
        find.bySemanticsLabel('آل عمران، الآية ١، صفحة ٥٠، الجزء ٣'),
      ),
      isSemantics(isLiveRegion: true),
    );
    handle.dispose();
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('landscape with a keyboard, then the pad: $scale', (
      tester,
    ) async {
      final h = SearchHarness();
      tester.view.viewInsets = const FakeViewPadding(bottom: 170);
      addTearDown(tester.view.resetViewInsets);
      await h.open(tester, size: const Size(800, 360), textScale: scale);
      expect(tester.takeException(), isNull);
      tester.view.resetViewInsets();
      await tester.pump();
      await tester.dragUntilVisible(
        find.text('سورة وآية'),
        scroll,
        const Offset(0, -80),
      );
      await settle(tester);
      await tester.tap(find.text('سورة وآية'));
      await settle(tester);
      expect(find.byType(PlacePad), findsOneWidget);
      expect(tester.getRect(find.text('فتح')).bottom, lessThan(360));
      await tester.tap(find.text('فتح'));
      await settle(tester);
      expect(reader(h).focusAyah, const AyahIdentifier(surah: 1, ayah: 1));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the mini player hides for the keyboard and the pad', (
    tester,
  ) async {
    final h = SearchHarness();
    h.playback.recite(const AyahIdentifier(surah: 18, ayah: 1));
    await h.open(tester);
    expect(find.byType(DockedMiniPlayer), findsOneWidget);
    await tester.tap(find.text('سورة وآية'));
    await settle(tester);
    expect(find.byType(DockedMiniPlayer), findsNothing);
    await tester.binding.handlePopRoute();
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await settle(tester);
    expect(find.byType(DockedMiniPlayer), findsNothing);
  });

  testWidgets('the counts are spoken once, after a pause', (tester) async {
    final handle = tester.ensureSemantics();
    final h = SearchHarness()
      ..hadithCounts('لدنك رحمة', {'abu-dawood': 1, 'mishkat': 1});
    await h.open(tester);
    await tester.enterText(find.byType(TextField), 'لدنك رحمة');
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.bySemanticsLabel(RegExp('^آيتان، ذكران')), findsNothing);
    await h.answered(tester);
    expect(find.bySemanticsLabel('آيتان، ذكران، حديثان'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('hadith in another order are spoken too', (tester) async {
    final handle = tester.ensureSemantics();
    final h = SearchHarness()
      ..hadithCounts('جار', {'abu-dawood': 3})
      ..hadithCounts('مؤمن', {'abu-dawood': 2, 'mishkat': 1})
      ..hadithCounts('طعام', {'abu-dawood': 4});
    await h.open(tester);
    await h.type(tester, 'جار مؤمن طعام');
    expect(find.text('لا نتائج بهذا الترتيب'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('حديثان').first),
      isSemantics(label: 'حديثان', isLiveRegion: true),
    );
    handle.dispose();
  });

  testWidgets('what is spoken belongs to the last query', (tester) async {
    final handle = tester.ensureSemantics();
    final h = SearchHarness()
      ..hadithCounts('لدنك رحمة', {'abu-dawood': 1, 'mishkat': 1});
    await h.open(tester);
    await h.type(tester, 'لدنك رحمة');
    final counts = find.bySemanticsLabel('آيتان، ذكران، حديثان');
    expect(counts, findsOneWidget);
    await tester.enterText(find.byType(TextField), '١٨:١٠');
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump();
    expect(counts, findsNothing);
    await tester.pump(const Duration(milliseconds: 800));
    Matcher spoken(String label) =>
        isSemantics(label: label, isLiveRegion: true);
    SemanticsNode region(String label) =>
        tester.getSemantics(find.bySemanticsLabel(label).first);
    expect(region('الكهف ١٠، صفحة ٢٩٤'), spoken('الكهف ١٠، صفحة ٢٩٤'));
    for (final query in ['خزعبلات قوقلية', 'قوقلية خزعبلات']) {
      await tester.enterText(find.byType(TextField), query);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump();
      expect(find.bySemanticsLabel('لا نتائج لهذا البحث'), findsNothing);
      await tester.pump(const Duration(milliseconds: 1200));
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.bySemanticsLabel('لا نتائج لهذا البحث'), findsOneWidget);
    }
    handle.dispose();
  });

  final states = <(String, Future<void> Function(WidgetTester, SearchHarness))>[
    ('examples', (_, _) async {}),
    (
      'recents',
      (tester, h) async {
        h.recents
          ..record('الكهف', total: 47)
          ..record('صحيح البخاري ٦٤١٢')
          ..record('٢:٢٥٥');
        await tester.pump();
      },
    ),
    ('a name', (tester, h) => h.type(tester, 'الكهف')),
    ('a reference', (tester, h) => h.type(tester, '٢:٢٥٥')),
    ('a number', (tester, h) => h.type(tester, '٢٩')),
    ('a phrase', (tester, h) => h.type(tester, 'لدنك رحمة')),
    ('another order', (tester, h) => h.type(tester, 'رحمة من لدنك')),
    ('nothing', (tester, h) => h.type(tester, 'الكهب')),
    ('English', (tester, h) => h.type(tester, 'kahf')),
    (
      'offline',
      (tester, h) async {
        h.source.online = false;
        await h.type(tester, 'الصحة والفراغ');
      },
    ),
    (
      'the pad',
      (tester, h) async {
        await tester.tap(find.byType(TextButton).last);
        await settle(tester);
      },
    ),
    (
      'the surah list',
      (tester, h) async {
        await tester.tap(find.byType(TextButton).last);
        await settle(tester);
        await tester.tap(find.bySemanticsLabel(RegExp('^(السورة|Surah)[،,] ')));
        await settle(tester);
      },
    ),
  ];
  for (final (name, reach) in states) {
    for (final (locale, look, scale) in [
      ('ar', AppLook.light, 1.0),
      ('en', AppLook.dark, 1.0),
      ('ar', AppLook.sepia, 2.0),
      ('en', AppLook.light, 2.0),
    ]) {
      testWidgets('$name fits: $locale, ${look.name}, $scale', (tester) async {
        final h = SearchHarness()
          ..hadithCounts('الكهف', {'sahih-bukhari': 5, 'mishkat': 1})
          ..hadithCounts('الصحة والفراغ', {'sahih-bukhari': 2, 'mishkat': 1});
        await h.open(tester, locale: locale, look: look, textScale: scale);
        await reach(tester, h);
        await expectUsable(tester);
        if (scroll.evaluate().isEmpty) return;
        await tester.drag(scroll, const Offset(0, -500));
        await settle(tester);
        await expectUsable(tester);
      });
    }
  }
}
