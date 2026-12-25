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
  }) async {
    final opened = <String>[];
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
        BlocProvider(
          create: (_) => StorageWorld().cubit()..measure(),
          child: app,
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
}
