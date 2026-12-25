import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/semantic_colors.dart';
import 'package:quran_app/features/quran_playback/domain/entities/playback_failure.dart';
import 'package:quran_app/features/quran_playback/domain/entities/reciter.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_state.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_state.dart';

import '../player_harness.dart';

const _tall = Size(390, 1800);

void main() {
  setUpAll(loadAppFonts);

  Future<PlayerHarness> open(
    WidgetTester tester, {
    PlaybackState state = const PlaybackState(),
    Map<String, SurahDownloadStatus> downloads = const {},
    Size size = _tall,
    String locale = 'ar',
    double textScale = 1,
    AppLook look = AppLook.light,
  }) async {
    final h = PlayerHarness(state: state, downloads: downloads);
    await h.pump(
      tester,
      size: size,
      locale: locale,
      textScale: textScale,
      look: look,
    );
    await h.open(tester, AppRouter.recitersPath);
    return h;
  }

  testWidgets('every person is there once, by the number of styles', (
    tester,
  ) async {
    final h = await open(tester);
    expect(find.text('١٣ قارئًا، ١٧ تلاوة'), findsOneWidget);
    for (final person in ReciterPerson.values) {
      expect(
        find.text(person.arabicName),
        person == ReciterPerson.alafasy ? findsNWidgets(2) : findsOneWidget,
        reason: person.name,
      );
    }
    expect(find.text('معلِّم'), findsOneWidget);
    expect(find.text('مجوَّد'), findsNWidgets(3));
    expect(h.downloads.log, ['refresh 18']);
  });

  testWidgets('can be chosen before anything plays, and the page stays', (
    tester,
  ) async {
    final h = await open(tester);
    expect(find.textContaining('عند اختيار قارئ آخر'), findsNothing);
    await tester.tap(find.text('سعود الشريم'));
    await tester.pumpAndSettle();
    expect(h.player.state.reciter.person.arabicName, 'سعود الشريم');
    expect(find.text('سعود الشريم'), findsNWidgets(2));
    await tester.tap(find.text('معلِّم'));
    await tester.pumpAndSettle();
    expect(h.player.state.reciter, Reciter.husaryMuallim);
    expect(find.text('معلِّم، سورة الكهف غير منزّلة بصوته'), findsOneWidget);
  });

  testWidgets('says that the ayah restarts while something plays', (
    tester,
  ) async {
    await open(tester, state: listening());
    expect(
      find.text('عند اختيار قارئ آخر تُعاد الآية ١٠ من أولها بصوته.'),
      findsOneWidget,
    );
    expect(find.text('الكهف، الآية ١٠ من ١١٠'), findsOneWidget);
  });

  testWidgets('downloaded voices come first without a connection', (
    tester,
  ) async {
    final downloads = {
      Reciter.husaryMujawwad.downloadKey(18): const SurahDownloaded(),
    };
    final h = await open(tester, downloads: downloads);
    expect(find.text('سورة الكهف منزّلة، مجوَّد'), findsOneWidget);
    expect(find.text('تعمل دون اتصال'), findsNothing);
    h.player.show(
      listening(
        reciter: Reciter.alafasy,
      ).copyWith(error: 'x', failure: PlaybackFailure.offline),
    );
    await h.still(tester);
    expect(
      tester.getTopLeft(find.text('تعمل دون اتصال')).dy,
      lessThan(tester.getTopLeft(find.text('أكثر من أسلوب')).dy),
    );
    expect(find.text('محمود خليل الحصري'), findsOneWidget);
  });

  testWidgets('the choice is one group of radio marks', (tester) async {
    final handle = tester.ensureSemantics();
    await open(tester);
    expect(
      tester.getSemantics(find.text('سعود الشريم')),
      isSemantics(
        label: 'سعود الشريم',
        isInMutuallyExclusiveGroup: true,
        hasCheckedState: true,
        isChecked: false,
        hasTapAction: true,
      ),
    );
    handle.dispose();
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
          state: listening(),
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
}
