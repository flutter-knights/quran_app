import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/config/theme/semantic_colors.dart';
import 'package:quran_app/features/quran_playback/domain/entities/pause_cause.dart';
import 'package:quran_app/features/quran_playback/domain/entities/playback_failure.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_state.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/mini_player.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/player_sheet.dart';

import '../player_harness.dart';

void main() {
  setUpAll(loadAppFonts);
  final mini = find.byType(MiniPlayer);

  testWidgets('takes no height when nothing plays', (tester) async {
    final h = PlayerHarness(state: const PlaybackState());
    await h.pump(tester);
    expect(tester.getSize(mini).height, 0);
    h.player.show(listening());
    await h.still(tester);
    expect(tester.getSize(mini).height, 64);
    expect(find.text('الكهف، الآية ١٠ من ١١٠'), findsOneWidget);
    expect(find.text('محمود خليل الحصري، مجوَّد'), findsOneWidget);
  });

  testWidgets('its buttons drive the recitation', (tester) async {
    final h = PlayerHarness();
    await h.pump(tester);
    await tester.tap(find.byTooltip('الآية التالية'));
    await tester.tap(find.byTooltip('الآية السابقة'));
    await tester.tap(find.byTooltip('إيقاف مؤقت'));
    await tester.pump();
    await tester.tap(find.byTooltip('متابعة التلاوة'));
    expect(h.player.log, ['next', 'previous', 'pause', 'resume']);
  });

  testWidgets('a failure is said and retried in place', (tester) async {
    final h = PlayerHarness(
      state: listening().copyWith(
        error: 'x',
        failure: PlaybackFailure.offline,
        requestedAyah: id(18, 11),
        isPlaying: false,
      ),
    );
    await h.pump(tester);
    expect(find.text('تعذّر تشغيل الآية ١١'), findsOneWidget);
    await tester.tap(find.byTooltip('إعادة المحاولة'));
    expect(h.player.log, ['retry']);
  });

  testWidgets('says why nothing sounds, and is silent while it does', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final h = PlayerHarness();
    await h.pump(tester);
    final live = find.semantics.byPredicate(
      (node) => node.flagsCollection.isLiveRegion,
    );
    Future<String?> said(PlaybackState state) async {
      h.player.show(state);
      await tester.pump();
      return live.evaluate().singleOrNull?.label;
    }

    expect(await said(listening()), isNull);
    expect(await said(listening(ayah: id(18, 11))), isNull);
    expect(
      await said(
        listening().copyWith(isWaiting: true, requestedAyah: id(18, 11)),
      ),
      'جارٍ تحميل الآية ١١',
    );
    expect(
      await said(
        listening().copyWith(
          error: 'x',
          failure: PlaybackFailure.offline,
          isPlaying: false,
        ),
      ),
      'تعذّر تشغيل الآية ١٠',
    );
    expect(
      await said(
        listening().copyWith(
          isPlaying: false,
          isPaused: true,
          pauseCause: const PauseCause(PauseReason.call),
        ),
      ),
      'توقّفت التلاوة لورود مكالمة، والمتابعة من الموضع نفسه',
    );
    expect(await said(listening()), isNull);
    handle.dispose();
  });

  testWidgets('its words open the player', (tester) async {
    final h = PlayerHarness();
    await h.pump(tester);
    await tester.tap(find.text('الكهف، الآية ١٠ من ١١٠'));
    await h.still(tester);
    expect(find.byType(PlayerSheet), findsOneWidget);
  });

  for (final look in AppLook.values) {
    for (final (locale, scale) in [('ar', 1.0), ('en', 2.0), ('ar', 2.0)]) {
      testWidgets('fits, ${look.name} $locale $scale', (tester) async {
        final handle = tester.ensureSemantics();
        final h = PlayerHarness(state: listening(ayah: id(2, 200)));
        await h.pump(tester, locale: locale, textScale: scale, look: look);
        expect(tester.takeException(), isNull);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        handle.dispose();
      });
    }
  }

  testWidgets('stops turning when motion is reduced', (tester) async {
    final h = PlayerHarness(state: listening().copyWith(isWaiting: true));
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await h.pump(tester);
    await tester.pumpAndSettle();
    expect(find.text('جارٍ تحميل الآية ١٠'), findsOneWidget);
  });
}
