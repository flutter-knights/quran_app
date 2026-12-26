import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_state.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_args.dart';

import 'app_router.dart';

final nowPlayingResume = StreamController<void>.broadcast();

void openNowPlaying(GoRouter router, AyahIdentifier? playing) {
  if (playing != null) unawaited(_open(router, playing));
}

Future<void> _open(
  GoRouter router,
  AyahIdentifier playing, [
  Route<dynamic>? asked,
]) async {
  final matches = router.routerDelegate.currentConfiguration.matches;
  final reader = matches.lastIndexWhere(
    (m) => m.matchedLocation == AppRouter.mushafPath,
  );
  if (reader == -1) {
    unawaited(
      router.push(AppRouter.mushafPath, extra: MushafArgs.nowPlaying(playing)),
    );
    return;
  }
  final key = matches[reader].pageKey;
  final navigator = router.routerDelegate.navigatorKey.currentState!;
  Route<dynamic>? held;
  navigator.popUntil((route) {
    if (route.settings case final Page<dynamic> page) return page.key == key;
    if (route.popDisposition != RoutePopDisposition.doNotPop) return false;
    held = route;
    return true;
  });
  if (held == null) return nowPlayingResume.add(null);
  if (held == asked) return;
  await navigator.maybePop();
  await WidgetsBinding.instance.endOfFrame;
  if (navigator.mounted) await _open(router, playing, held);
}

StreamSubscription<bool> listenNowPlaying(
  Stream<bool> clicks,
  GoRouter router,
  PlaybackState Function() playback,
) => clicks
    .where((clicked) => clicked)
    .listen((_) => openNowPlaying(router, playback().displayedAyah));
