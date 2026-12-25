import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/config/theme/semantic_colors.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book_space.dart';
import 'package:quran_app/features/quran_playback/domain/entities/recitation_space.dart';
import 'package:quran_app/features/quran_playback/domain/entities/reciter.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_state.dart';

import '../../../quran_playback/playback_fakes.dart';
import '../storage_harness.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('shows the total and every group with its size', (tester) async {
    await StorageWorld().pump(tester);
    expect(find.text('١٠٣ ميغابايت'), findsOneWidget);
    expect(find.text('مشاري راشد العفاسي'), findsOneWidget);
    expect(find.text('سورتان'), findsOneWidget);
    expect(find.text('٦٨ ميغابايت'), findsOneWidget);
    expect(find.text('سورة واحدة'), findsOneWidget);
    expect(find.text('صحيح مسلم كاملًا، وأجزاء من كتابين'), findsOneWidget);
    expect(find.text('ميغابايتان'), findsOneWidget);
    expect(find.text('سورة يوسف'), findsNothing);
  });

  testWidgets('a recitation asks in place, then goes', (tester) async {
    final world = StorageWorld();
    await world.pump(tester);
    await tap(tester, find.text('مشاري راشد العفاسي'));
    expect(find.text('سورة يوسف'), findsOneWidget);
    await tap(tester, find.byTooltip('حذف تلاوة سورة الإسراء'));
    expect(find.text('حذف تلاوة سورة الإسراء؟'), findsOneWidget);
    expect(find.text('٢٨ ميغابايت، ويمكن تنزيلها من جديد.'), findsOneWidget);
    expect(world.downloads.log, isEmpty);
    await tap(tester, find.text('إلغاء'));
    expect(find.text('حذف تلاوة سورة الإسراء؟'), findsNothing);
    await tap(tester, find.byTooltip('حذف تلاوة سورة الإسراء'));
    await tester.ensureVisible(find.text('حذف التنزيل'));
    await tester.tap(find.text('حذف التنزيل'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(world.downloads.log, ['delete alafasy:17']);
    expect(
      find.text('حُذفت تلاوة سورة الإسراء، وتوفّرت مساحة ٢٨ ميغابايت'),
      findsOneWidget,
    );
    verify(() => world.playback.recitationSpaces()).called(greaterThan(1));
  });

  testWidgets('a failed delete keeps the row and says so', (tester) async {
    final world = StorageWorld()..downloads.deletes = false;
    await world.pump(tester);
    await tap(tester, find.text('مشاري راشد العفاسي'));
    await tap(tester, find.byTooltip('حذف تلاوة سورة يوسف'));
    await tester.tap(find.text('حذف التنزيل'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('تعذّر الحذف'), findsOneWidget);
    expect(find.text('سورة يوسف'), findsOneWidget);
  });

  testWidgets('ayat kept while listening have their own row', (tester) async {
    final world = StorageWorld();
    await world.pump(tester);
    await tap(tester, find.text('محمد صديق المنشاوي'));
    expect(find.text('آيات محفوظة أثناء الاستماع'), findsOneWidget);
    await tap(tester, find.byTooltip('حذف الآيات المحفوظة أثناء الاستماع'));
    await tap(tester, find.text('حذف التنزيل'));
    verify(
      () => world.playback.deleteCachedAyat(
        reciter: Reciter.minshawyMurattal,
        kept: {2},
      ),
    ).called(1);
  });

  testWidgets('downloads of a voice that was not opened yet are listed', (
    tester,
  ) async {
    final repo = FakePlaybackRepo()
      ..downloaded.add(Reciter.minshawyMurattal.downloadKey(2));
    final downloads = SurahDownloadCubit(repository: repo);
    addTearDown(downloads.close);
    final world = StorageWorld(downloadCubit: downloads);
    await world.pump(tester);
    expect(find.text('سورة واحدة'), findsOneWidget);
    await tap(tester, find.text('محمد صديق المنشاوي'));
    expect(find.text('سورة البقرة'), findsOneWidget);
    await tap(tester, find.byTooltip('حذف الآيات المحفوظة أثناء الاستماع'));
    await tap(tester, find.text('حذف التنزيل'));
    verify(
      () => world.playback.deleteCachedAyat(
        reciter: Reciter.minshawyMurattal,
        kept: {2},
      ),
    ).called(1);
  });

  testWidgets('a book and the tafsir can go too', (tester) async {
    final world = StorageWorld();
    await world.pump(tester);
    await tap(tester, find.text('كتب الحديث'));
    expect(find.text('كامل'), findsOneWidget);
    await tap(tester, find.byTooltip('حذف صحيح مسلم'));
    await tap(tester, find.text('حذف التنزيل'));
    expect(world.books.deleted, ['sahih-muslim']);
    await tap(tester, find.text('التفسير الميسر'));
    await tap(tester, find.byTooltip('حذف نص التفسير المحفوظ'));
    await tap(tester, find.text('حذف التنزيل'));
    verify(() => world.clearTafsir()).called(1);
  });

  testWidgets('a running download shows its progress and can be cancelled', (
    tester,
  ) async {
    final world = StorageWorld()
      ..downloads.show({
        'alafasy:18': const SurahDownloading(.4),
        'alafasy:19': const SurahDownloadFailed(),
      });
    await world.pump(tester);
    await tap(tester, find.text('مشاري راشد العفاسي'));
    expect(find.text('جارٍ التنزيل، ٤٠٪'), findsOneWidget);
    await tap(tester, find.text('إلغاء'));
    await tap(tester, find.text('إعادة المحاولة'));
    expect(world.downloads.log, ['cancel alafasy:18', 'download alafasy:19']);
  });

  testWidgets('a download that is cancelled or fails is measured again', (
    tester,
  ) async {
    final world = StorageWorld()
      ..downloads.show({
        'alafasy:18': const SurahDownloading(.4),
        'alafasy:19': const SurahDownloading(.1),
      });
    await world.pump(tester);
    clearInteractions(world.playback);
    world.downloads.show({
      'alafasy:18': const SurahNotDownloaded(),
      'alafasy:19': const SurahDownloading(.2),
    });
    await tester.pumpAndSettle();
    verify(() => world.playback.recitationSpaces()).called(1);
    world.downloads.show({'alafasy:19': const SurahDownloadFailed()});
    await tester.pumpAndSettle();
    verify(() => world.playback.recitationSpaces()).called(1);
  });

  testWidgets('the first download of all shows before anything is measured', (
    tester,
  ) async {
    final world = StorageWorld(recitations: [], books: [], tafsir: 0)
      ..downloads.show({'alafasy:18': const SurahDownloading(.4)});
    await world.pump(tester);
    expect(find.text('لا تنزيلات بعد'), findsNothing);
    await tester.tap(find.text('مشاري راشد العفاسي'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('جارٍ التنزيل، ٤٠٪'), findsOneWidget);
    expect(find.text('إلغاء'), findsOneWidget);
    expect(find.text('٠ كيلوبايت'), findsNothing);
    when(() => world.playback.recitationSpaces()).thenAnswer(
      (_) async => const Right([
        RecitationSpace(reciter: Reciter.alafasy, surahs: {18: 5 * mb}),
      ]),
    );
    world.downloads.show({'alafasy:18': const SurahDownloading(.6)});
    await tester.pumpAndSettle();
    expect(find.text('٥ ميغابايت'), findsWidgets);
  });

  testWidgets('the first book of all is measured as it arrives', (
    tester,
  ) async {
    final world = StorageWorld(recitations: [], books: [], tafsir: 0)
      ..books.show({'sahih-muslim': 0});
    await world.pump(tester);
    expect(find.text('لا تنزيلات بعد'), findsNothing);
    expect(find.text('٠ كيلوبايت'), findsNothing);
    when(() => world.booksSpace()).thenAnswer(
      (_) async => const Right([
        HadithBookSpace(
          bookSlug: 'sahih-muslim',
          bytes: 3 * mb,
          texts: 900,
          complete: false,
        ),
      ]),
    );
    world.books.show({'sahih-muslim': 12});
    await tester.pumpAndSettle();
    expect(find.text('٣ ميغابايت'), findsWidgets);
  });

  testWidgets('a part that failed is said beside the parts that are known', (
    tester,
  ) async {
    final world = StorageWorld();
    when(
      () => world.playback.recitationSpaces(),
    ).thenAnswer((_) async => const Left(UnknownFailure('x')));
    await world.pump(tester);
    expect(find.text('تعذّر حساب المساحة'), findsOneWidget);
    expect(find.text('المساحة المستخدمة'), findsNothing);
    expect(find.text('كتب الحديث'), findsOneWidget);
    await tap(tester, find.text('إعادة المحاولة'));
    verify(() => world.playback.recitationSpaces()).called(2);
  });

  testWidgets('nothing downloaded says the mushaf needs nothing', (
    tester,
  ) async {
    await StorageWorld(recitations: [], books: [], tafsir: 0).pump(tester);
    expect(find.text('لا تنزيلات بعد'), findsOneWidget);
    expect(find.textContaining('ولا يحتاجان إلى تنزيل'), findsOneWidget);
  });

  testWidgets('a failed measure offers another try', (tester) async {
    final world = StorageWorld(recitations: [], books: [], tafsir: 0);
    when(
      () => world.playback.recitationSpaces(),
    ).thenAnswer((_) async => const Left(UnknownFailure('x')));
    await world.pump(tester);
    expect(find.text('تعذّر حساب المساحة'), findsOneWidget);
    when(() => world.playback.recitationSpaces()).thenAnswer(
      (_) async => const Right([
        RecitationSpace(reciter: Reciter.alafasy, surahs: {17: mb}),
      ]),
    );
    await tap(tester, find.text('إعادة المحاولة'));
    expect(find.text('ميغابايت واحد'), findsWidgets);
  });

  testWidgets('sizes wait behind a skeleton', (tester) async {
    await StorageWorld().pump(tester, measure: false);
    expect(find.text('التلاوات'), findsNothing);
    expect(find.text('المساحة المستخدمة'), findsOneWidget);
  });

  for (final (locale, look, scale) in [
    ('ar', AppLook.sepia, 2.0),
    ('en', AppLook.dark, 2.0),
    ('en', AppLook.light, 1.0),
  ]) {
    testWidgets('fits 360 px in $locale at $scale', (tester) async {
      await StorageWorld().pump(
        tester,
        locale: locale,
        look: look,
        textScale: scale,
        size: const Size(360, 640),
      );
      final alafasy = find.text(
        locale == 'ar' ? 'مشاري راشد العفاسي' : 'Mishary Rashid Alafasy',
      );
      await tap(tester, alafasy);
      final bin = find.byTooltip(
        locale == 'ar'
            ? 'حذف تلاوة سورة الإسراء'
            : 'Delete the recitation of Surah ${quran.getSurahName(17)}',
      );
      await tap(tester, bin);
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    });
  }
}
