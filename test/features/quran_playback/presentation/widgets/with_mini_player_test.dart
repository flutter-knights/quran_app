import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_state.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/mini_player.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/with_mini_player.dart';

import '../../../../support/app_harness.dart';
import '../player_harness.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<EdgeInsets> pump(WidgetTester tester, PlaybackState state) async {
    late EdgeInsets padding;
    tester.view.padding = const FakeViewPadding(bottom: 34);
    addTearDown(tester.view.reset);
    await tester.pumpApp(
      WithMiniPlayer(
        child: Scaffold(
          body: Builder(
            builder: (context) {
              padding = MediaQuery.paddingOf(context);
              return const SizedBox.expand();
            },
          ),
        ),
      ),
      above: (_, app) => MultiBlocProvider(
        providers: [
          BlocProvider<PlaybackCubit>.value(value: FakePlayer(state)),
        ],
        child: app!,
      ),
    );
    return padding;
  }

  testWidgets('sits under the page and takes its bottom padding', (
    tester,
  ) async {
    expect((await pump(tester, listening())).bottom, 0);
    final page = tester.getRect(find.byType(Scaffold));
    final player = tester.getRect(find.byType(MiniPlayer));
    expect(page.bottom, lessThanOrEqualTo(player.top));
    expect(player.bottom, phone.height - 34);
  });

  testWidgets('nothing playing leaves the page alone', (tester) async {
    expect((await pump(tester, const PlaybackState())).bottom, 34);
    expect(find.byType(MiniPlayer), findsNothing);
    expect(tester.getRect(find.byType(Scaffold)).height, phone.height);
  });

  testWidgets('gives way to the keyboard', (tester) async {
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await pump(tester, listening());
    expect(find.byType(MiniPlayer), findsNothing);
  });
}
