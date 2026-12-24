import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/features/adhkar/presentation/cubit/adhkar_catalog_cubit.dart';
import 'package:quran_app/features/adhkar/presentation/cubit/adhkar_prefs_cubit.dart';
import 'package:quran_app/features/adhkar/presentation/cubit/adhkar_progress_cubit.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';

import '../../notifications/presentation/alerts_test_harness.dart';
import '../adhkar_fixture.dart';

class FakeCatalog extends Cubit<AdhkarCatalogState>
    implements AdhkarCatalogCubit {
  FakeCatalog([AdhkarCatalogState? state])
    : super(state ?? AdhkarCatalogLoaded(allAdhkar));

  var loads = 0;

  @override
  Future<void> load() async => loads++;

  void show(AdhkarCatalogState state) => emit(state);
}

Future<void> loadAdhkarFonts() async {
  await loadAppFonts();
  final loader = FontLoader('ScheherazadeNew');
  for (final weight in ['Regular', 'Bold']) {
    final bytes = File(
      'assets/fonts/ScheherazadeNew-$weight.ttf',
    ).readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

class AdhkarHarness {
  AdhkarHarness({DateTime? now}) : now = now ?? DateTime(2026, 12, 24, 17, 30) {
    HydratedBloc.storage = MemStorage();
  }

  DateTime now;
  final catalog = FakeCatalog();
  final pushed = <({String path, Object? extra})>[];
  late final settings = SettingsCubit();
  late final prefs = AdhkarPrefsCubit();
  late final progress = AdhkarProgressCubit(clock: () => now);
  late GoRouter router;

  Future<void> pump(
    WidgetTester tester,
    Widget home, {
    Size size = const Size(360, 740),
    double textScale = 1,
    String locale = 'ar',
    MediaQueryData Function(MediaQueryData)? media,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    router = GoRouter(
      initialLocation: '/under/test',
      routes: [
        GoRoute(
          path: '/under',
          builder: (_, _) => const Scaffold(body: Text('under')),
          routes: [
            GoRoute(
              path: 'test',
              builder: (context, _) => media == null
                  ? home
                  : MediaQuery(
                      data: media(MediaQuery.of(context)),
                      child: home,
                    ),
            ),
          ],
        ),
        for (final path in [
          AppRouter.mushafPath,
          AppRouter.hadithPath,
          AppRouter.adhkarPath,
          AppRouter.adhkarCategoryPath,
          AppRouter.adhkarReadingPath,
          AppRouter.adhkarSessionPath,
          AppRouter.adhkarFavouritesPath,
          AppRouter.adhkarSearchPath,
        ])
          GoRoute(
            path: path,
            builder: (_, state) {
              final visit = (path: path, extra: state.extra);
              if (pushed.isEmpty || pushed.last != visit) pushed.add(visit);
              return Scaffold(body: Text('at $path'));
            },
          ),
      ],
    );
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AdhkarCatalogCubit>.value(value: catalog),
          BlocProvider.value(value: progress),
          BlocProvider.value(value: prefs),
        ],
        child: alertsRouterApp(
          settings: settings,
          router: router,
          locale: locale,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }
}
