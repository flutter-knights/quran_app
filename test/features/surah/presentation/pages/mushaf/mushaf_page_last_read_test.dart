import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/constants/mushaf_reading_mode.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/surah/domain/entities/last_read.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_args.dart';

import '../../../../../support/fonts.dart';
import 'mushaf_page_harness.dart';

AyahIdentifier id(int s, int a) => AyahIdentifier(surah: s, ayah: a);

void main() {
  setUpAll(loadAppFonts);
  setUp(setUpMushafHarness);

  final stored = LastRead(
    page: 100,
    ayah: id(4, 140),
    updatedAt: DateTime(2026, 11, 20),
  );

  Future<LastRead?> read(
    WidgetTester tester,
    MushafArgs args, {
    LastRead? last,
    MushafReadingMode mode = MushafReadingMode.page,
    Future<void> Function(MushafHarness h)? act,
  }) async {
    final h = await pumpMushafPage(
      tester,
      args,
      stored: last,
      settings: FakeSettings(mode: mode),
    );
    await act?.call(h);
    await closeReader(tester);
    return h.repo.saved;
  }

  Future<void> swipe(WidgetTester tester) async {
    await tester.fling(find.byType(PageView), const Offset(300, 0), 2000);
    await tester.pumpAndSettle();
  }

  Future<void> index(WidgetTester tester, String page) async {
    await tester.tap(find.byKey(const ValueKey('head-title')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), page);
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('index-go')));
    await tester.pumpAndSettle();
  }

  testWidgets('leaving saves the page and the chosen ayah with the time', (
    tester,
  ) async {
    final saved = await read(
      tester,
      const MushafArgs(page: 294),
      act: (h) async => h.mushaf.select(id(18, 10)),
    );
    expect(saved!.page, 294);
    expect(saved.ayah, id(18, 10));
    expect(saved.updatedAt, isNotNull);
  });

  testWidgets('the same page keeps the ayah saved before', (tester) async {
    final saved = await read(tester, const MushafArgs(page: 100), last: stored);
    expect(saved!.ayah, id(4, 140));
  });

  testWidgets('another page does not carry that ayah over', (tester) async {
    final saved = await read(
      tester,
      const MushafArgs(page: 100),
      last: stored,
      act: (_) => swipe(tester),
    );
    expect(saved!.page, 101);
    expect(saved.ayah, isNull);
  });

  testWidgets('a jump into the reader never moves متابعة القراءة', (
    tester,
  ) async {
    final saved = await read(
      tester,
      const MushafArgs(page: 294, origin: MushafOrigin.jump),
      last: stored,
      act: (h) async {
        h.mushaf.select(id(18, 10));
        await tester.pump(const Duration(minutes: 5));
      },
    );
    expect(saved, isNull);
  });

  testWidgets('a page turned by hand after a jump does', (tester) async {
    final saved = await read(
      tester,
      const MushafArgs(page: 294, origin: MushafOrigin.jump),
      last: stored,
      act: (_) => swipe(tester),
    );
    expect(saved!.page, 295);
  });

  testWidgets('a step of the tafsir to the next page does too', (tester) async {
    final saved = await read(
      tester,
      const MushafArgs(page: 294, origin: MushafOrigin.jump),
      last: stored,
      act: (h) async {
        h.mushaf.select(id(18, 15));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('slot-tafsir')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('tafsir-next')));
        await tester.pumpAndSettle();
      },
    );
    expect((saved!.page, saved.ayah), (295, id(18, 16)));
  });

  testWidgets('with nothing read yet a jump is the first place', (
    tester,
  ) async {
    final saved = await read(
      tester,
      const MushafArgs(page: 294, origin: MushafOrigin.jump),
    );
    expect(saved!.page, 294);
  });

  testWidgets('a jump inside the reader keeps the page before it', (
    tester,
  ) async {
    final saved = await read(
      tester,
      const MushafArgs(page: 100),
      last: stored,
      act: (_) async {
        await swipe(tester);
        await index(tester, '500');
        await tester.pump(const Duration(minutes: 5));
      },
    );
    expect(saved!.page, 101);
  });

  testWidgets('the way back does not write either', (tester) async {
    final saved = await read(
      tester,
      const MushafArgs(page: 294, origin: MushafOrigin.jump),
      last: stored,
      act: (_) async {
        await index(tester, '500');
        await tester.tap(find.byKey(const ValueKey('slot-return')));
        await tester.pumpAndSettle();
      },
    );
    expect(saved, isNull);
  });

  testWidgets('scrolling by hand writes, after a jump too', (tester) async {
    final saved = await read(
      tester,
      const MushafArgs(page: 294, origin: MushafOrigin.jump),
      last: stored,
      mode: MushafReadingMode.scroll,
      act: (_) async {
        await tester.drag(find.byType(ListView), const Offset(0, -650));
        await tester.pumpAndSettle();
      },
    );
    expect(saved!.page, 295);
  });

  group('a place read later in another reader', () {
    final later = LastRead(
      page: 312,
      updatedAt: DateTime.now().add(const Duration(minutes: 1)),
    );

    Future<LastRead?> after(
      WidgetTester tester, [
      Future<void> Function(MushafHarness h)? act,
      Future<void> Function(MushafHarness h)? before,
    ]) async {
      final h = await pumpMushafPage(
        tester,
        const MushafArgs(page: 100),
        stored: stored,
      );
      await before?.call(h);
      await tester.pump(const Duration(seconds: 1));
      h.repo
        ..saved = null
        ..changes.add(later);
      await tester.pump();
      await act?.call(h);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await closeReader(tester);
      return h.repo.saved;
    }

    testWidgets('stays when this one closes untouched', (tester) async {
      expect(await after(tester), isNull);
    });

    testWidgets('stays when an ayah was opened here before it', (tester) async {
      final saved = await after(tester, null, (h) async {
        for (final ayah in [140, 141]) {
          await tester.pump(const Duration(seconds: 1));
          h.mushaf.select(id(4, ayah));
          await tester.pumpAndSettle();
          h.mushaf.clearSelection();
          await tester.pumpAndSettle();
        }
      });
      expect(saved, isNull);
    });

    testWidgets('gives way to a page turned here', (tester) async {
      expect((await after(tester, (_) => swipe(tester)))!.page, 101);
    });

    testWidgets('gives way to an ayah chosen here', (tester) async {
      final saved = await after(tester, (h) async {
        h.mushaf.select(id(4, 141));
        await tester.pumpAndSettle();
      });
      expect(saved!.ayah, id(4, 141));
    });
  });

  group('under another page', () {
    Future<LastRead?> under(
      WidgetTester tester,
      Future<void> Function(MushafHarness h) act, {
      AyahIdentifier? chosen,
    }) async {
      final h = await pumpMushafPage(
        tester,
        const MushafArgs(page: 294),
        stored: stored,
      );
      if (chosen != null) {
        h.playback.recite(chosen);
        h.mushaf.select(chosen);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byKey(const ValueKey('head-search')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));
      h.repo.saved = null;
      await act(h);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));
      final saved = h.repo.saved;
      await closeReader(tester);
      return saved ?? h.repo.saved;
    }

    testWidgets('a recitation started there does not move the place', (
      tester,
    ) async {
      final saved = await under(tester, (h) async {
        h.playback.recite(id(67, 1));
      });
      expect(saved!.page, 294);
    });

    testWidgets('a page that catches up with its voice does not write over a '
        'later place, the next turn on screen does', (tester) async {
      final h = await pumpMushafPage(
        tester,
        const MushafArgs(page: 294),
        stored: stored,
      );
      h.playback.recite(id(18, 15));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('head-search')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));
      h.repo
        ..saved = null
        ..changes.add(
          LastRead(
            page: 312,
            updatedAt: DateTime.now().add(const Duration(minutes: 1)),
          ),
        );
      h.playback.recite(id(18, 16));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(h.mushaf.state.currentPage, 295);
      await tester.pump(const Duration(seconds: 1));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      expect(h.repo.saved, isNull);
      h.playback.recite(id(18, 21));
      await tester.pumpAndSettle();
      expect(h.mushaf.state.currentPage, 296);
      await tester.pump(const Duration(seconds: 1));
      expect(h.repo.saved!.page, 296);
      await closeReader(tester);
    });

    testWidgets('a chosen ayah that is recited does not write over a later '
        'place', (tester) async {
      final saved = await under(tester, chosen: id(18, 14), (h) async {
        h.repo.changes.add(
          LastRead(
            page: 312,
            updatedAt: DateTime.now().add(const Duration(minutes: 1)),
          ),
        );
        await tester.pump();
        h.playback.recite(id(18, 15));
        await tester.pumpAndSettle();
        h.playback.recite(id(18, 16));
      });
      expect(saved, isNull);
    });
  });

  testWidgets('an ayah of the next page is saved with its own page', (
    tester,
  ) async {
    final h = await pumpMushafPage(
      tester,
      const MushafArgs(page: 294),
      settings: FakeSettings(mode: MushafReadingMode.scroll),
    );
    h.mushaf.select(id(18, 16));
    await tester.pumpAndSettle();
    expect(h.mushaf.state.currentPage, 294);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect((h.repo.saved!.page, h.repo.saved!.ayah), (295, id(18, 16)));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await closeReader(tester);
  });

  testWidgets('going to the background writes at once', (tester) async {
    final h = await pumpMushafPage(tester, const MushafArgs(page: 294));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(h.repo.saved!.page, 294);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await closeReader(tester);
  });
}
