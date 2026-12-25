import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/quran_playback/domain/entities/reciter.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_state.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_state.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/download_viewer.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/surah_download_listener.dart';

import '../player_harness.dart';

void main() {
  late FakePlayer playback;
  late FakeDownloads downloads;
  const failed = SurahDownloadFailed();

  setUp(() {
    playback = FakePlayer(const PlaybackState(reciter: Reciter.husary));
    downloads = FakeDownloads();
  });

  Future<void> pump(WidgetTester tester, {Widget home = const Text('home')}) =>
      tester.pumpApp(
        SurahDownloadListener(child: Scaffold(body: home)),
        above: (context, child) => MultiBlocProvider(
          providers: [
            BlocProvider<PlaybackCubit>.value(value: playback),
            BlocProvider<SurahDownloadCubit>.value(value: downloads),
          ],
          child: child!,
        ),
      );

  testWidgets('a failure names the surah once and can be retried', (
    tester,
  ) async {
    await pump(tester);
    downloads.show({'husary:2': failed});
    await tester.pumpAndSettle();
    expect(find.text('تعذّر تنزيل سورة البقرة'), findsOneWidget);
    downloads.show({'husary:3': const SurahDownloaded()});
    await tester.pumpAndSettle();
    expect(find.text('تعذّر تنزيل سورة البقرة'), findsOneWidget);
    await tester.tap(find.text('إعادة المحاولة'));
    expect(downloads.log, ['download husary:2']);
  });

  testWidgets('a second surah failing gets its own message', (tester) async {
    await pump(tester);
    downloads.show({'husary:2': failed});
    await tester.pumpAndSettle();
    downloads.show({'husary:3': failed});
    await tester.pumpAndSettle();
    expect(find.text('تعذّر تنزيل سورة آل عمران'), findsOneWidget);
  });

  testWidgets('nothing is said where the row itself is on the screen', (
    tester,
  ) async {
    await pump(
      tester,
      home: DownloadViewer(
        shows: (reciter, surah) => reciter == Reciter.husary && surah == 2,
        child: const Text('rows'),
      ),
    );
    downloads.show({'husary:2': failed});
    await tester.pumpAndSettle();
    expect(find.textContaining('تعذّر'), findsNothing);
    downloads.show({'alafasy:2': failed});
    await tester.pumpAndSettle();
    expect(find.text('تعذّر تنزيل سورة البقرة'), findsOneWidget);
  });

  testWidgets('a page above the rows makes the message needed again', (
    tester,
  ) async {
    await pump(
      tester,
      home: DownloadViewer(shows: (_, _) => true, child: const Text('rows')),
    );
    expect(downloads.isInView(Reciter.husary, 2), isTrue);
    Navigator.of(
      tester.element(find.text('rows')),
    ).push(MaterialPageRoute<void>(builder: (context) => const Text('above')));
    await tester.pumpAndSettle();
    expect(downloads.isInView(Reciter.husary, 2), isFalse);
  });

  testWidgets('a reciter change refreshes the statuses for that reciter', (
    tester,
  ) async {
    await pump(tester);
    expect(downloads.log, isEmpty);
    await playback.setReciter(Reciter.alafasy);
    await tester.pump();
    expect(downloads.log, ['refresh alafasy']);
  });
}
