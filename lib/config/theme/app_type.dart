import 'package:flutter/painting.dart';

enum TextRole {
  name(AppType.name, 1.25),
  count(AppType.count, 1.15),
  display(AppType.display, 1.4),
  title(AppType.title, 1.6),
  screenTitle(AppType.screenTitle, 1.5),
  heading(AppType.heading, 2),
  row(AppType.row, 2),
  body(AppType.body, 2),
  label(AppType.label, 2),
  caption(AppType.caption, 2),
  tab(AppType.tab, 1.3),
  number(AppType.number, 1.5),
  dhikr(AppType.dhikr, 1.5),
  hadith(AppType.hadith, 2),
  snippet(AppType.snippet, 2);

  const TextRole(this.style, this.maxScale);

  final TextStyle style;
  final double maxScale;
}

abstract final class AppType {
  static const names = 'Kufam';
  static const interface = 'Fustat';
  static const naskh = 'ScheherazadeNew';

  static const _plain = [FontFeature.disable('liga')];
  static const _joined = [FontFeature.enable('liga')];
  static const _plainKufam = [
    FontFeature.disable('liga'),
    FontFeature.disable('calt'),
  ];

  static const name = TextStyle(
    fontFamily: names,
    fontSize: 72,
    height: 97 / 72,
    fontWeight: FontWeight.w800,
    letterSpacing: 0,
    wordSpacing: 0,
    fontFeatures: _joined,
  );
  static const display = TextStyle(
    fontFamily: names,
    fontSize: 38,
    height: 55 / 38,
    fontWeight: FontWeight.w800,
    letterSpacing: 0,
    fontFeatures: _plainKufam,
  );
  static const title = TextStyle(
    fontFamily: names,
    fontSize: 24,
    height: 36 / 24,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    fontFeatures: _plainKufam,
  );
  static const screenTitle = TextStyle(
    fontFamily: names,
    fontSize: 20,
    height: 29 / 20,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    fontFeatures: _plainKufam,
  );
  static const heading = TextStyle(
    fontFamily: names,
    fontSize: 19,
    height: 29 / 19,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    fontFeatures: _plainKufam,
  );
  static const count = TextStyle(
    fontFamily: interface,
    fontSize: 120,
    height: 1,
    fontWeight: FontWeight.w300,
    letterSpacing: 0,
    fontFeatures: _plain,
  );
  static const number = TextStyle(
    fontFamily: interface,
    fontSize: 30,
    height: 42 / 30,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    fontFeatures: _plain,
  );
  static const row = TextStyle(
    fontFamily: interface,
    fontSize: 17,
    height: 26 / 17,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    wordSpacing: -.85,
    fontFeatures: _plain,
  );
  static const body = TextStyle(
    fontFamily: interface,
    fontSize: 16,
    height: 26 / 16,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    wordSpacing: -.8,
    fontFeatures: _plain,
  );
  static const label = TextStyle(
    fontFamily: interface,
    fontSize: 16,
    height: 22 / 16,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    wordSpacing: -.8,
    fontFeatures: _plain,
  );
  static const caption = TextStyle(
    fontFamily: interface,
    fontSize: 14,
    height: 22 / 14,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    wordSpacing: -.7,
    fontFeatures: _plain,
  );
  static const tab = TextStyle(
    fontFamily: interface,
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    wordSpacing: -.65,
    fontFeatures: _plain,
  );
  static const dhikr = TextStyle(
    fontFamily: naskh,
    fontSize: 38,
    height: 67 / 38,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    wordSpacing: 0,
    fontFeatures: _joined,
  );
  static const hadith = TextStyle(
    fontFamily: naskh,
    fontSize: 23,
    height: 45 / 23,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    wordSpacing: 0,
    fontFeatures: _joined,
  );
  static const snippet = TextStyle(
    fontFamily: naskh,
    fontSize: 20,
    height: 36 / 20,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    wordSpacing: 0,
    fontFeatures: _joined,
  );
}

extension AppTypeX on TextStyle {
  TextStyle get tabular => copyWith(
    fontFeatures: [...?fontFeatures, const FontFeature.tabularFigures()],
    wordSpacing: fontSize == null ? null : fontSize! * -.38,
  );
  TextStyle weight(FontWeight weight) => copyWith(fontWeight: weight);
  TextStyle scaled(double factor) => copyWith(fontSize: fontSize! * factor);
}
