import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/theme/app_theme.dart';
import 'package:quran_app/config/theme/semantic_colors.dart';
import 'package:quran_app/generated/l10n.dart';

export 'fonts.dart';

const phone = Size(360, 800);

const appDelegates = <LocalizationsDelegate<dynamic>>[
  S.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
];

extension AppHarness on WidgetTester {
  void useScreen(Size size) {
    view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    addTearDown(view.reset);
  }

  Future<void> pumpApp(
    Widget home, {
    String locale = 'ar',
    AppLook look = AppLook.light,
    double textScale = 1,
    Size size = phone,
    bool reduceMotion = false,
  }) {
    useScreen(size);
    return pumpWidget(
      MaterialApp(
        theme: furqanTheme(FurqanColors.of(look)),
        locale: Locale(locale),
        supportedLocales: S.delegate.supportedLocales,
        localizationsDelegates: appDelegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: reduceMotion,
          ),
          child: child!,
        ),
        home: home,
      ),
    );
  }

  Future<void> pumpRouter(
    GoRouter router, {
    String locale = 'ar',
    AppLook look = AppLook.light,
    double textScale = 1,
    Size size = phone,
  }) {
    useScreen(size);
    return pumpWidget(
      MaterialApp.router(
        theme: furqanTheme(FurqanColors.of(look)),
        locale: Locale(locale),
        supportedLocales: S.delegate.supportedLocales,
        localizationsDelegates: appDelegates,
        builder: (context, child) => MediaQuery.withClampedTextScaling(
          minScaleFactor: textScale,
          maxScaleFactor: textScale,
          child: child!,
        ),
        routerConfig: router,
      ),
    );
  }
}
