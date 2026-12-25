import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/config/theme/semantic_colors.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/domain/entities/pause_cause.dart';
import 'package:quran_app/features/quran_playback/domain/entities/playback_failure.dart';
import 'package:quran_app/features/quran_playback/domain/entities/reciter.dart';
import 'package:quran_app/features/quran_playback/domain/entities/repeat_pause.dart';
import 'package:quran_app/features/quran_playback/domain/entities/sleep_timer.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_state.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_state.dart';
import 'package:quran_app/features/quran_playback/presentation/pages/reciters/reciters_page.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/mini_player.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/player/range_line.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/player_sheet.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_args.dart';

import '../player_harness.dart';

final _sheet = find.byType(PlayerSheet);
Finder _in(Finder finder) => find.descendant(of: _sheet, matching: finder);
Finder _text(String text) => _in(find.text(text));
Finder _button(String label) => _in(find.byTooltip(label));

void main() {
  setUpAll(loadAppFonts);

  Future<PlayerHarness> open(
    WidgetTester tester, {
    PlaybackState? state,
    Map<String, SurahDownloadStatus> downloads = const {},
    String locale = 'ar',
    double textScale = 1,
    Size size = const Size(390, 844),
    bool choosesOnPage = false,
  }) async {
    final harness = PlayerHarness(state: state, downloads: downloads);
    await harness.pump(
      tester,
      locale: locale,
      textScale: textScale,
      size: size,
    );
    await harness.openSheet(tester, choosesOnPage: choosesOnPage);
    return harness;
  }

  const idle = PlaybackState();
  final waiting = listening().copyWith(
    isWaiting: true,
    requestedAyah: id(18, 11),
  );
  final failed = listening().copyWith(
    error: 'x',
    failure: PlaybackFailure.offline,
    requestedAyah: id(18, 11),
    isPlaying: false,
  );
  final repeating = listening().copyWith(
    rangeStart: id(18, 10),
    rangeEnd: id(18, 13),
    eachAyahRepeat: 5,
    rangeRepeat: 3,
    currentAyahPlayCount: 3,
  );

  group('while listening', () {
    testWidgets('names the place, the scope and the five options', (
      tester,
    ) async {
      await open(tester);
      for (final text in [
        'الآية ١٠ من ١١٠',
        'صفحة ٢٩٤',
        'حتى نهاية السورة',
        'محمود خليل الحصري، مجوَّد',
        'مرة واحدة',
        '١×',
        'بلا مؤقّت',
        'تنزيل السورة',
      ]) {
        expect(_text(text), findsOneWidget, reason: text);
      }
    });

    testWidgets('pauses, resumes and steps', (tester) async {
      final h = await open(tester);
      await tester.tap(_button('إيقاف مؤقت'));
      await tester.pump();
      expect(_text('متابعة'), findsOneWidget);
      await tester.tap(_button('متابعة التلاوة'));
      await tester.pump();
      await tester.tap(_button('الآية التالية'));
      await tester.tap(_button('الآية السابقة'));
      expect(h.player.log, ['pause', 'resume', 'next', 'previous']);
    });

    testWidgets('ending the recitation closes the sheet', (tester) async {
      final h = await open(tester);
      await tester.tap(_text('إنهاء التلاوة'));
      await tester.pumpAndSettle();
      expect(h.player.log, ['stop']);
      expect(_sheet, findsNothing);
      expect(isPlayerSheetOpen, isFalse);
    });

    testWidgets('the page link closes the sheet and opens the reader there', (
      tester,
    ) async {
      final h = await open(tester);
      await tester.tap(_text('صفحة ٢٩٤'));
      await tester.pumpAndSettle();
      expect(_sheet, findsNothing);
      expect(find.text('reader'), findsOneWidget);
      expect(h.opened.single, isA<MushafArgs>());
    });

    testWidgets('a second call does not stack another sheet', (tester) async {
      final h = await open(tester);
      await h.openSheet(tester);
      expect(_sheet, findsOneWidget);
    });
  });

  group('before playing', () {
    testWidgets('starts from the last place to the end of the surah', (
      tester,
    ) async {
      final h = await open(tester, state: idle);
      expect(_text('من الآية ١٠ إلى نهاية السورة'), findsOneWidget);
      expect(_text('إنهاء التلاوة'), findsNothing);
      await tester.tap(_text('بدء الاستماع'));
      await h.still(tester);
      expect(h.player.log, ['range 18:10-18:110']);
      expect(h.newPlays, 1);
      expect(_sheet, findsOneWidget);
      expect(_button('إيقاف مؤقت'), findsOneWidget);
    });

    testWidgets('starts from the place it is given', (tester) async {
      final h = PlayerHarness(state: idle);
      await h.pump(tester, size: const Size(390, 844));
      await h.openSheet(tester, from: id(2, 255), to: id(2, 257));
      expect(_text('من الآية ٢٥٥ إلى الآية ٢٥٧'), findsOneWidget);
      await tester.tap(_text('بدء الاستماع'));
      expect(h.player.log, ['range 2:255-2:257']);
    });

    testWidgets('a timer chosen now says when it will stop', (tester) async {
      await open(tester, state: idle);
      await tester.tap(_text('مؤقّت النوم'));
      await tester.pumpAndSettle();
      await tester.tap(_text('٣٠ دقيقة'));
      await tester.pump();
      expect(_in(find.textContaining('بعد اكتمال الآية')), findsOneWidget);
    });
  });

  group('status', () {
    final cases = {
      'جارٍ تحميل الآية ١١': waiting,
      'الاتصال بطيء، والتحميل مستمر': waiting.copyWith(isSlow: true),
      'المرة ٣ من ٥': repeating,
      'توقّفت التلاوة لبدء صوت آخر': listening().copyWith(
        isPlaying: false,
        isPaused: true,
        pauseCause: const PauseCause(PauseReason.otherSound),
      ),
      'مهلة للترديد': listening().copyWith(isRepeatPause: true),
      'حتى الآية ١٣': listening(end: id(18, 13)),
      'حتى الكهف ٤': listening(ayah: id(17, 105), end: id(18, 4)),
      'تعذّر تحميل الآية ١١': listening().copyWith(failedNext: id(18, 11)),
    };
    for (final MapEntry(key: text, value: state) in cases.entries) {
      testWidgets(text, (tester) async {
        await open(tester, state: state);
        expect(_in(find.textContaining(text)), findsWidgets);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('a failure explains itself and tries again', (tester) async {
      final h = await open(tester, state: failed);
      expect(_text('تعذّر تشغيل الآية ١١'), findsOneWidget);
      expect(_text('لا يوجد اتصال بالإنترنت.'), findsOneWidget);
      await tester.tap(_button('إعادة المحاولة'));
      expect(h.player.log, ['retry']);
    });

    testWidgets('nothing moves from one state to the next', (tester) async {
      final h = await open(tester);
      double place() => tester.getCenter(_text('القارئ')).dy;
      final before = place();
      for (final state in [waiting, repeating, failed, listening()]) {
        h.player.show(state);
        await h.still(tester);
        expect(place(), moreOrLessEquals(before, epsilon: .5));
      }
    });
  });

  group('options', () {
    testWidgets('a sleep timer leaves the count of the ayah', (tester) async {
      await open(
        tester,
        state: repeating.copyWith(sleepTimer: SleepTimer.endOfSurah),
      );
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is DecoratedBox &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).shape == BoxShape.circle &&
              (w.decoration as BoxDecoration).color == FurqanColors.light.now,
        ),
        findsOneWidget,
      );
    });

    testWidgets('speed swaps the lower part and applies at once', (
      tester,
    ) async {
      final h = await open(tester);
      await tester.tap(_text('السرعة'));
      await tester.pumpAndSettle();
      expect(_text('القارئ'), findsNothing);
      expect(find.bySemanticsLabel('السرعة ١٫٢٥'), findsOneWidget);
      await tester.tap(_text('١٫٢٥×'));
      await tester.pump();
      expect(h.player.state.speed, 1.25);
      await tester.tap(_button('رجوع إلى خيارات المشغّل'));
      await tester.pumpAndSettle();
      expect(_text('١٫٢٥×'), findsOneWidget);
    });

    testWidgets('back leaves a panel before it closes the sheet', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(_text('مؤقّت النوم'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(_text('القارئ'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(_sheet, findsNothing);
    });

    testWidgets('the end of the surah is offered only when it is reached', (
      tester,
    ) async {
      final h = await open(tester, state: repeating);
      await tester.tap(_text('مؤقّت النوم'));
      await tester.pumpAndSettle();
      await tester.tap(_text('نهاية السورة'), warnIfMissed: false);
      expect(h.player.state.sleepTimer, isNull);
      h.player.show(listening());
      await h.still(tester);
      await tester.tap(_text('نهاية السورة'));
      expect(h.player.state.sleepTimer, SleepTimer.endOfSurah);
    });

    testWidgets('the reciter opens a page above the sheet', (tester) async {
      final h = await open(tester);
      await tester.tap(_text('القارئ'));
      await tester.pumpAndSettle();
      expect(find.byType(RecitersPage), findsOneWidget);
      final mini = find.descendant(
        of: find.byType(RecitersPage),
        matching: find.byType(MiniPlayer),
      );
      await tester.tapAt(tester.getTopRight(mini) + const Offset(-60, 30));
      await tester.pumpAndSettle();
      expect(find.byType(RecitersPage), findsNothing);
      expect(_sheet, findsOneWidget);
      await tester.tap(_text('القارئ'));
      await tester.pumpAndSettle();
      h.player.show(const PlaybackState());
      await tester.pumpAndSettle();
      expect(find.byType(RecitersPage), findsOneWidget);
      h.router.pop();
      await tester.pumpAndSettle();
      expect(_sheet, findsNothing);
      expect(find.text('home'), findsOneWidget);
    });
  });

  group('download', () {
    final key = Reciter.husaryMujawwad.downloadKey(18);

    testWidgets('each state has its action', (tester) async {
      final h = await open(tester);
      final row = find.byKey(const ValueKey('player-download'));
      await tester.tap(row);
      h.downloads.show({key: const SurahDownloading(.45)});
      await tester.pump();
      expect(_in(find.textContaining('٤٥')), findsOneWidget);
      await tester.tap(row);
      h.downloads.show({
        key: const SurahDownloadFailed(PlaybackFailure.offline),
      });
      await tester.pump();
      expect(_text('تعذّر تنزيل السورة'), findsOneWidget);
      await tester.tap(row);
      expect(h.downloads.log, [
        'download $key',
        'cancel $key',
        'download $key',
      ]);
      expect(h.downloads.isInView(Reciter.husaryMujawwad, 18), isTrue);
      expect(h.downloads.isInView(Reciter.husaryMujawwad, 19), isFalse);
    });

    testWidgets('deleting asks in the same place', (tester) async {
      final h = await open(tester, downloads: {key: const SurahDownloaded()});
      final row = find.byKey(const ValueKey('player-download'));
      await tester.tap(row);
      await tester.pumpAndSettle();
      await tester.tap(_text('إلغاء'));
      await tester.pumpAndSettle();
      expect(h.downloads.log, isEmpty);
      await tester.tap(row);
      await tester.pumpAndSettle();
      await tester.tap(_text('حذف التنزيل'));
      await tester.pumpAndSettle();
      expect(h.downloads.log, ['delete $key']);
      expect(row, findsOneWidget);
    });

    testWidgets('the question stays with the surah it was asked for', (
      tester,
    ) async {
      final h = await open(tester, downloads: {key: const SurahDownloaded()});
      await tester.tap(find.byKey(const ValueKey('player-download')));
      await tester.pumpAndSettle();
      h.player.show(
        h.player.state.copyWith(
          currentAyah: const AyahIdentifier(surah: 19, ayah: 1),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(_text('حذف التنزيل'));
      await tester.pumpAndSettle();
      expect(h.downloads.log, ['delete $key']);
    });

    testWidgets('a deletion that fails says so in the same place', (
      tester,
    ) async {
      final h = await open(tester, downloads: {key: const SurahDownloaded()});
      h.downloads.deletes = false;
      await tester.tap(find.byKey(const ValueKey('player-download')));
      await tester.pumpAndSettle();
      await tester.tap(_text('حذف التنزيل'));
      await tester.pumpAndSettle();
      expect(_text('تعذّر الحذف'), findsOneWidget);
      expect(_text('حذف التنزيل'), findsOneWidget);
    });
  });

  group('repeat editor', () {
    Future<PlayerHarness> edit(
      WidgetTester tester, {
      PlaybackState? state,
      bool choosesOnPage = false,
      double textScale = 1,
    }) async {
      final h = await open(
        tester,
        state: state ?? repeating,
        choosesOnPage: choosesOnPage,
        textScale: textScale,
      );
      await tester.ensureVisible(_text('التكرار'));
      await tester.tap(_text('التكرار'));
      await tester.pumpAndSettle();
      return h;
    }

    Future<void> apply(WidgetTester tester) async {
      await tester.tap(_text('تطبيق'));
      await tester.pumpAndSettle();
    }

    testWidgets('shows the total and applies what was chosen', (tester) async {
      final h = await edit(tester);
      expect(_text('٤ آيات، ٦٠ تلاوة في المجموع'), findsOneWidget);
      expect(_text('إنهاء التلاوة'), findsNothing);
      expect(_button('إيقاف مؤقت'), findsOneWidget);
      await tester.tap(_button('تكرار كل آية، زيادة'));
      await tester.pump();
      await tester.ensureVisible(_text('بقدر الآية'));
      await tester.tap(_text('بقدر الآية'));
      await tester.pump();
      await apply(tester);
      final draft = h.player.applied!;
      expect((draft.eachAyah, draft.passage), (6, 3));
      expect(draft.pause, RepeatPause.ayahLength);
      expect(h.newPlays, 0);
      expect(_text('القارئ'), findsOneWidget);
    });

    testWidgets('a new passage counts as a new play', (tester) async {
      final h = await edit(tester);
      h.player.startsNewPlay = true;
      await tester.tap(_text('السورة كلها'));
      await tester.pump();
      await apply(tester);
      expect(h.player.applied!.isWholeSurah, isTrue);
      expect(h.newPlays, 1);
    });

    testWidgets('a typed number is taken in both kinds of digits', (
      tester,
    ) async {
      final h = await edit(tester);
      final fields = _in(find.byType(TextField));
      await tester.enterText(fields.at(0), '12');
      await tester.enterText(fields.at(1), '٢٠');
      await tester.enterText(fields.at(2), '');
      await apply(tester);
      final draft = h.player.applied!;
      expect((draft.start.ayah, draft.end.ayah), (12, 20));
      expect(draft.eachAyah, 5);
    });

    testWidgets('no end stops both counters of its row', (tester) async {
      final h = await edit(tester);
      await tester.tap(_text('المقطع'));
      await tester.pump();
      expect(_in(find.textContaining('حتى إنهاء التلاوة')), findsOneWidget);
      await apply(tester);
      expect(h.player.applied!.endless, RepeatTarget.range);
    });

    testWidgets('dragging a handle moves that end', (tester) async {
      final h = await edit(tester);
      final line = tester.getRect(find.byType(RangeLine));
      final step = (line.width - 56) / 10;
      double x(int slot) => line.right - 28 - slot * step;
      await tester.dragFrom(Offset(x(8), line.top + 24), Offset(-2 * step, 0));
      await tester.pump();
      await tester.tapAt(Offset(x(3), line.top + 24));
      await tester.pump();
      await apply(tester);
      final draft = h.player.applied!;
      expect((draft.start.ayah, draft.end.ayah), (8, 15));
    });

    testWidgets('a handle can be moved by a screen reader', (tester) async {
      final h = await edit(tester);
      final handle = tester.getSemantics(
        _in(find.bySemanticsLabel('نهاية المقطع')),
      );
      expect(handle.value, 'الآية ١٣');
      expect(handle.increasedValue, 'الآية ١٤');
      tester.semantics.increase(find.semantics.byLabel('نهاية المقطع'));
      await tester.pump();
      await apply(tester);
      expect(h.player.applied!.end.ayah, 14);
    });

    testWidgets('a passage over two surahs keeps its ends', (tester) async {
      await edit(
        tester,
        state: listening(
          ayah: id(17, 105),
          end: id(18, 4),
        ).copyWith(rangeStart: id(17, 105)),
      );
      expect(_text('من الإسراء ١٠٥ إلى الكهف ٤'), findsOneWidget);
      expect(find.byType(RangeLine), findsNothing);
      await tester.tap(_text('السورة كلها'));
      await tester.pump();
      expect(find.byType(RangeLine), findsOneWidget);
    });

    testWidgets('choosing on the page closes the sheet, then hands over', (
      tester,
    ) async {
      final h = await edit(tester, choosesOnPage: true);
      await tester.tap(_text('التحديد على الصفحة'));
      await tester.pumpAndSettle();
      expect(_sheet, findsNothing);
      expect(h.chosenOnPage!.start, id(18, 10));
      expect(h.chosenOnPage!.eachAyah, 5);
    });

    testWidgets('with no reader below, choosing on the page opens one', (
      tester,
    ) async {
      final h = await edit(tester);
      await tester.tap(_button('تكرار كل آية، زيادة'));
      await tester.pump();
      await tester.tap(_text('التحديد على الصفحة'));
      await tester.pumpAndSettle();
      expect(_sheet, findsNothing);
      final args = h.opened.last! as MushafArgs;
      expect(args.page, 294);
      expect((args.draft!.start, args.draft!.end), (id(18, 10), id(18, 13)));
      expect(args.draft!.eachAyah, 6);
    });

    testWidgets('fits at 200% text and opens at its own title', (tester) async {
      await edit(tester, textScale: 2, choosesOnPage: true);
      expect(tester.takeException(), isNull);
      expect(_text('تطبيق'), findsOneWidget);
      expect(_text('التكرار').hitTestable(), findsOneWidget);
    });
  });

  group('every size', () {
    final states = {
      'playing': listening(),
      'idle': idle,
      'failed': failed,
      'repeating': repeating,
      'waiting': waiting,
    };
    for (final MapEntry(key: name, value: state) in states.entries) {
      for (final (locale, scale, size) in [
        ('ar', 1.0, phone),
        ('en', 1.0, phone),
        ('ar', 2.0, phone),
        ('en', 2.0, phone),
        ('ar', 1.0, const Size(800, 360)),
      ]) {
        testWidgets('$name $locale $scale ${size.width}', (tester) async {
          final handle = tester.ensureSemantics();
          await open(
            tester,
            state: state,
            locale: locale,
            textScale: scale,
            size: size,
          );
          expect(tester.takeException(), isNull);
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          handle.dispose();
        });
      }
    }

    for (final panel in ['التكرار', 'السرعة', 'مؤقّت النوم']) {
      for (final (scale, size) in [
        (1.0, phone),
        (2.0, phone),
        (1.0, const Size(800, 360)),
      ]) {
        testWidgets('$panel $scale ${size.width}', (tester) async {
          final handle = tester.ensureSemantics();
          await open(tester, textScale: scale, size: size);
          await tester.ensureVisible(find.text(panel, skipOffstage: false));
          await tester.pump();
          await tester.tap(_text(panel));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          handle.dispose();
        });
      }
    }
  });
}
