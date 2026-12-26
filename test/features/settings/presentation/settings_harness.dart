import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:quran_app/config/theme/semantic_colors.dart';

import '../../home/presentation/home_harness.dart';
import '../../notifications/presentation/alerts_test_harness.dart'
    show MemStorage;
import 'storage_harness.dart' show StorageWorld;
import 'package:quran_app/features/ahadith/presentation/cubit/download_book_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_cubit.dart';

export '../../home/presentation/home_harness.dart';

Future<void> prepareSettings() async {
  HydratedBloc.storage = MemStorage();
  registerHomeFallbacks();
  PackageInfo.setMockInitialValues(
    appName: '',
    packageName: '',
    version: '2.0.0',
    buildNumber: '7',
    buildSignature: '',
  );
  await loadAppFonts();
}

extension SettingsHarness on WidgetTester {
  Future<List<String>> pumpSettings(
    Widget page,
    HomeCubits cubits, {
    String locale = 'ar',
    AppLook look = AppLook.light,
    double textScale = 1,
    Size size = phone,
    StorageWorld? storage,
  }) async {
    final opened = <String>[];
    final world = storage ?? StorageWorld();
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (_, _) => page),
        GoRoute(
          path: '/:other',
          builder: (_, state) {
            opened.add(state.uri.path);
            return const Scaffold(body: BackButton());
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await pumpRouter(
      router,
      locale: locale,
      look: look,
      textScale: textScale,
      size: size,
      above: (_, app) => cubits.provide(
        MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => world.cubit()..measure()),
            BlocProvider<SurahDownloadCubit>.value(value: world.downloadCubit),
            BlocProvider<DownloadBookCubit>.value(value: world.books),
          ],
          child: app!,
        ),
      ),
    );
    await pump();
    await pump(const Duration(milliseconds: 100));
    return opened;
  }

  Future<void> choose(Finder finder) async {
    await ensureVisible(finder);
    await pumpAndSettle();
    await tap(finder);
    await pumpAndSettle();
  }
}

void fitsEverywhere(
  String name,
  Widget Function() page,
  HomeCubits Function() cubits,
) {
  for (final (locale, look, scale) in [
    ('ar', AppLook.sepia, 2.0),
    ('en', AppLook.dark, 2.0),
    ('en', AppLook.light, 1.0),
  ]) {
    testWidgets('$name fits 360 px in $locale at $scale', (tester) async {
      await tester.pumpSettings(
        page(),
        cubits(),
        locale: locale,
        look: look,
        textScale: scale,
        size: const Size(360, 3000),
      );
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });
  }
  for (final scale in [1.0, 1.3, 2.0]) {
    testWidgets('$name fits over the player on its side at $scale', (
      tester,
    ) async {
      await tester.pumpSettings(
        page(),
        cubits(),
        textScale: scale,
        size: const Size(800, 272),
      );
      expect(tester.takeException(), isNull);
    });
  }
}
