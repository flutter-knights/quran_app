import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/semantic_colors.dart';
import 'package:quran_app/features/quran_playback/domain/entities/playback_failure.dart';
import 'package:quran_app/features/quran_playback/domain/entities/reciter.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_state.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_state.dart';
import 'package:quran_app/features/quran_playback/presentation/pages/reciters/reciters_page.dart';
import 'package:quran_app/features/surah/domain/entities/last_read.dart';

import '../player_harness.dart';

void main() {
  setUpAll(loadAppFonts);
  String key(int surah) => Reciter.alafasy.downloadKey(surah);

  Future<PlayerHarness> open(
    WidgetTester tester, {
    Map<String, SurahDownloadStatus> downloads = const {},
    LastRead? lastRead = const LastRead(page: 294),
    Size size = const Size(390, 844),
    String locale = 'ar',
    double textScale = 1,
    AppLook look = AppLook.light,
  }) async {
    final h = PlayerHarness(
      state: const PlaybackState(),
      downloads: downloads,
      lastRead: lastRead,
    );
    await h.pump(
      tester,
      size: size,
      locale: locale,
      textScale: textScale,
      look: look,
    );
    await h.open(tester, AppRouter.recitationsPath);
    return h;
  }

  final mixed = {
    key(17): const SurahDownloaded(),
    key(18): const SurahDownloading(.45),
    key(20): const SurahDownloadFailed(PlaybackFailure.offline),
    key(21): const SurahDownloadFailed(PlaybackFailure.server),
  };

  testWidgets('opens at the current surah and reaches both ends', (
    tester,
  ) async {
    final h = await open(tester);
    expect(h.downloads.log, ['refresh alafasy']);
    expect(find.text('الكهف'), findsOneWidget);
    expect(find.text('الفاتحة'), findsNothing);
    await tester.fling(find.text('الكهف'), const Offset(0, 6000), 9000);
    await tester.pumpAndSettle();
    expect(find.text('الفاتحة'), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, -6000),
        9000,
      );
      await tester.pumpAndSettle();
    }
    expect(find.text('الناس'), findsOneWidget);
  });

  testWidgets('starts at the first surah before any reading', (tester) async {
    await open(tester, lastRead: null);
    expect(find.text('الفاتحة'), findsOneWidget);
    expect(find.text('لا سور منزّلة بصوته'), findsOneWidget);
  });

  testWidgets('each state says itself and has its action', (tester) async {
    final h = await open(tester, downloads: mixed);
    expect(find.text('منزّلة، تُسمع دون اتصال'), findsOneWidget);
    expect(find.text('جارٍ التنزيل، ٤٥٪'), findsOneWidget);
    expect(find.text('٩٨ آية'), findsOneWidget);
    expect(find.text('تعذّر لعدم الاتصال بالإنترنت'), findsOneWidget);
    expect(find.textContaining('تعذّر التنزيل. '), findsOneWidget);
    for (final label in [
      'إلغاء تنزيل سورة الكهف',
      'تنزيل سورة مريم',
      'إعادة المحاولة، تنزيل سورة طه',
    ]) {
      await tester.tap(find.bySemanticsLabel(label));
    }
    expect(h.downloads.log.skip(1), [
      'cancel ${key(18)}',
      'download ${key(19)}',
      'download ${key(20)}',
    ]);
  });

  testWidgets('only a download that changes here is said aloud', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final h = await open(tester, downloads: mixed);
    Iterable<String> live() => find.semantics
        .byPredicate((node) => node.flagsCollection.isLiveRegion)
        .evaluate()
        .map((node) => node.label);

    expect(live(), isEmpty);
    h.downloads.show({key(19): const SurahDownloaded()});
    await tester.pump();
    expect(live(), isEmpty);
    h.downloads.show({key(20): const SurahDownloading(0)});
    await tester.pump();
    expect(live(), ['جارٍ التنزيل']);
    h.downloads.show({
      key(18): const SurahDownloaded(),
      key(20): const SurahDownloadFailed(PlaybackFailure.offline),
    });
    await tester.pump();
    expect(live(), ['منزّلة، تُسمع دون اتصال', 'تعذّر لعدم الاتصال بالإنترنت']);
    handle.dispose();
  });

  testWidgets('deleting asks first', (tester) async {
    final h = await open(tester, downloads: mixed);
    await tester.tap(find.bySemanticsLabel('حذف تنزيل سورة الإسراء'));
    await tester.pumpAndSettle();
    expect(find.text('حذف تنزيل سورة الإسراء؟'), findsOneWidget);
    await tester.tap(find.text('إلغاء').last);
    await tester.pumpAndSettle();
    expect(h.downloads.log, hasLength(1));
    await tester.tap(find.bySemanticsLabel('حذف تنزيل سورة الإسراء'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حذف التنزيل'));
    await tester.pumpAndSettle();
    expect(h.downloads.log.last, 'delete ${key(17)}');
    expect(find.text('تعذّر الحذف'), findsNothing);
  });

  testWidgets('a deletion that fails says so', (tester) async {
    final h = await open(tester, downloads: mixed);
    h.downloads.deletes = false;
    await tester.tap(find.bySemanticsLabel('حذف تنزيل سورة الإسراء'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حذف التنزيل'));
    await tester.pumpAndSettle();
    expect(find.text('تعذّر الحذف'), findsOneWidget);
  });

  testWidgets('search takes a name, a number, or nothing at all', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.byTooltip('بحث'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'انبياء');
    await tester.pumpAndSettle();
    expect(find.text('الأنبياء'), findsOneWidget);
    expect(find.text('الكهف'), findsNothing);
    await tester.enterText(find.byType(TextField), '٢');
    await tester.pumpAndSettle();
    expect(find.text('البقرة'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'قققق');
    await tester.pumpAndSettle();
    expect(find.text('لا توجد سورة بهذا الاسم'), findsOneWidget);
    await tester.tap(find.byTooltip('إغلاق'));
    await tester.pumpAndSettle();
    expect(find.text('الكهف'), findsOneWidget);
  });

  testWidgets('the reciter row leads to the reciters', (tester) async {
    final h = await open(tester, downloads: mixed);
    expect(h.downloads.isInView(Reciter.alafasy, 20), isTrue);
    expect(h.downloads.isInView(Reciter.husary, 20), isFalse);
    await tester.tap(find.text('مشاري راشد العفاسي'));
    await tester.pumpAndSettle();
    expect(find.byType(RecitersPage), findsOneWidget);
    expect(h.downloads.isInView(Reciter.alafasy, 20), isFalse);
  });

  for (final look in AppLook.values) {
    for (final (locale, scale) in [
      ('ar', 1.0),
      ('en', 1.0),
      ('ar', 2.0),
      ('en', 2.0),
    ]) {
      testWidgets('fits, ${look.name} $locale $scale', (tester) async {
        final handle = tester.ensureSemantics();
        await open(
          tester,
          downloads: mixed,
          size: phone,
          locale: locale,
          textScale: scale,
          look: look,
        );
        expect(tester.takeException(), isNull);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        handle.dispose();
      });
    }
  }

  for (final scale in [1.0, 1.3, 2.0]) {
    testWidgets('a surah stays in reach over the player on its side, $scale', (
      tester,
    ) async {
      await open(tester, size: const Size(800, 272), textScale: scale);
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(Scrollable).last).height,
        greaterThan(scale == 2 ? 32 : 48),
      );
    });
  }
}
