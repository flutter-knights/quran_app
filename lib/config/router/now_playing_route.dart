import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_args.dart';

import 'app_router.dart';

final nowPlayingResume = StreamController<void>.broadcast();

void openNowPlaying(GoRouter router, AyahIdentifier? playing) {
  if (playing == null) return;
  final matches = router.routerDelegate.currentConfiguration.matches;
  final reader = matches.lastIndexWhere(
    (m) => m.matchedLocation == AppRouter.mushafPath,
  );
  if (reader == -1) {
    router.push(AppRouter.mushafPath, extra: MushafArgs.nowPlaying(playing));
    return;
  }
  final key = matches[reader].pageKey;
  router.routerDelegate.navigatorKey.currentState!.popUntil((route) {
    final page = route.settings;
    return page is Page && page.key == key;
  });
  nowPlayingResume.add(null);
}

StreamSubscription<bool> listenNowPlaying(
  Stream<bool> clicks,
  GoRouter router,
  AyahIdentifier? Function() playing,
) => clicks
    .where((clicked) => clicked)
    .listen((_) => openNowPlaying(router, playing()));
