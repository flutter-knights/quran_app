import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/router/now_playing_route.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_state.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_args.dart';

void main() {
  const playing = AyahIdentifier(surah: 3, ayah: 4);
  late GoRouter router;
  Object? extra;
  var mushafBuilds = 0;
  var resumes = 0;

  Future<void> pumpRouter(WidgetTester tester) async {
    extra = null;
    mushafBuilds = 0;
    resumes = 0;
    final resumeSub = nowPlayingResume.stream.listen((_) => resumes++);
    addTearDown(resumeSub.cancel);
    router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const Text('home')),
        GoRoute(
          path: AppRouter.mushafPath,
          builder: (_, state) {
            mushafBuilds++;
            extra = state.extra;
            return const Text('mushaf');
          },
        ),
        GoRoute(
          path: AppRouter.bookmarksPath,
          builder: (_, _) => const Text('bookmarks'),
        ),
        GoRoute(
          path: AppRouter.searchPath,
          builder: (_, _) =>
              const PopScope(canPop: false, child: Text('search')),
        ),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  }

  int depth() => router.routerDelegate.currentConfiguration.matches.length;

  testWidgets('from home it opens the playing page', (tester) async {
    await pumpRouter(tester);
    openNowPlaying(router, playing);
    await tester.pumpAndSettle();
    final args = extra as MushafArgs;
    expect(args.page, 50);
    expect(args.origin, MushafOrigin.jump);
    expect(args.focusAyah, isNull);
  });

  testWidgets(
    'on the reader it does not stack a second one and resumes follow',
    (tester) async {
      await pumpRouter(tester);
      router.push(AppRouter.mushafPath);
      await tester.pumpAndSettle();
      final before = depth();
      openNowPlaying(router, playing);
      await tester.pumpAndSettle();
      expect(depth(), before);
      expect(mushafBuilds, 1);
      expect(resumes, 1);
    },
  );

  testWidgets('over a route pushed from the reader it pops back to the '
      'reader and resumes follow', (tester) async {
    await pumpRouter(tester);
    router.push(AppRouter.mushafPath);
    await tester.pumpAndSettle();
    final readerDepth = depth();
    router.push(AppRouter.bookmarksPath);
    await tester.pumpAndSettle();
    expect(find.text('bookmarks'), findsOneWidget);
    openNowPlaying(router, playing);
    await tester.pumpAndSettle();
    expect(depth(), readerDepth);
    expect(find.text('bookmarks'), findsNothing);
    expect(find.text('mushaf'), findsOneWidget);
    expect(resumes, 1);
  });

  testWidgets('an open sheet over that route goes with it', (tester) async {
    await pumpRouter(tester);
    router.push(AppRouter.mushafPath);
    await tester.pumpAndSettle();
    final readerDepth = depth();
    router.push(AppRouter.bookmarksPath);
    await tester.pumpAndSettle();
    unawaited(
      showModalBottomSheet<void>(
        context: tester.element(find.text('bookmarks')),
        useRootNavigator: true,
        builder: (_) => const Text('sheet'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('sheet'), findsOneWidget);
    openNowPlaying(router, playing);
    await tester.pumpAndSettle();
    expect(depth(), readerDepth);
    expect(find.text('sheet'), findsNothing);
    expect(find.text('mushaf'), findsOneWidget);
    expect(resumes, 1);
  });

  Future<void> sheet(WidgetTester tester, Widget child) async {
    await pumpRouter(tester);
    router.push(AppRouter.mushafPath);
    await tester.pumpAndSettle();
    unawaited(
      showModalBottomSheet<void>(
        context: tester.element(find.text('mushaf')),
        useRootNavigator: true,
        builder: (_) => child,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a sheet that must not close stays and asks its own question', (
    tester,
  ) async {
    var asked = 0;
    await sheet(
      tester,
      PopScope(
        canPop: false,
        onPopInvokedWithResult: (popped, _) => asked++,
        child: const Text('preparing'),
      ),
    );
    openNowPlaying(router, playing);
    await tester.pumpAndSettle();
    expect(find.text('preparing'), findsOneWidget);
    expect((asked, resumes), (1, 0));
  });

  testWidgets('a sheet that is only one step in closes', (tester) async {
    var inside = true;
    await sheet(
      tester,
      StatefulBuilder(
        builder: (_, setState) => PopScope(
          canPop: !inside,
          onPopInvokedWithResult: (popped, _) {
            if (!popped) setState(() => inside = false);
          },
          child: const Text('options'),
        ),
      ),
    );
    openNowPlaying(router, playing);
    await tester.pumpAndSettle();
    expect(find.text('options'), findsNothing);
    expect(resumes, 1);
  });

  testWidgets('a page with an open part closes at once', (tester) async {
    await pumpRouter(tester);
    router.push(AppRouter.mushafPath);
    await tester.pumpAndSettle();
    router.push(AppRouter.searchPath);
    await tester.pumpAndSettle();
    openNowPlaying(router, playing);
    await tester.pumpAndSettle();
    expect(find.text('mushaf'), findsOneWidget);
    expect(resumes, 1);
  });

  testWidgets('from home it does not signal a resume', (tester) async {
    await pumpRouter(tester);
    openNowPlaying(router, playing);
    await tester.pumpAndSettle();
    expect(resumes, 0);
  });

  testWidgets('with nothing playing it stays put', (tester) async {
    await pumpRouter(tester);
    openNowPlaying(router, null);
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, '/');
    expect(mushafBuilds, 0);
  });

  group('listenNowPlaying', () {
    late StreamController<bool> clicks;
    late StreamSubscription<bool> sub;
    AyahIdentifier? current;
    PlaybackState? asked;

    setUp(() => asked = null);

    Future<void> start(WidgetTester tester) async {
      await pumpRouter(tester);
      clicks = StreamController<bool>();
      sub = listenNowPlaying(
        clicks.stream,
        router,
        () => asked ?? PlaybackState(currentAyah: current),
      );
      addTearDown(sub.cancel);
      addTearDown(clicks.close);
    }

    testWidgets('a false click does nothing', (tester) async {
      current = playing;
      await start(tester);
      clicks.add(false);
      await tester.pumpAndSettle();
      expect(mushafBuilds, 0);
    });

    testWidgets('a true click opens the page playing at that moment', (
      tester,
    ) async {
      current = null;
      await start(tester);
      current = playing;
      clicks.add(true);
      await tester.pumpAndSettle();
      expect((extra as MushafArgs).page, 50);
    });

    testWidgets('a click while a new surah loads opens the new surah', (
      tester,
    ) async {
      asked = const PlaybackState(
        currentAyah: AyahIdentifier(surah: 18, ayah: 15),
        requestedAyah: AyahIdentifier(surah: 67, ayah: 1),
        isLoading: true,
        isWaiting: true,
      );
      await start(tester);
      clicks.add(true);
      await tester.pumpAndSettle();
      expect((extra as MushafArgs).page, 562);
    });

    testWidgets('after cancel a click does nothing', (tester) async {
      current = playing;
      await start(tester);
      unawaited(sub.cancel());
      clicks.add(true);
      await tester.pumpAndSettle();
      expect(mushafBuilds, 0);
    });
  });
}
