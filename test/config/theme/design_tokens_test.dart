import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/config/theme/app_theme.dart';
import 'package:quran_app/config/theme/paper_colors.dart';
import 'package:quran_app/config/theme/semantic_colors.dart';
import 'package:quran_app/core/constants/app_theme_choice.dart';
import 'package:quran_app/core/constants/mushaf_paper.dart';

double contrast(Color a, Color b) {
  final (la, lb) = (a.computeLuminance(), b.computeLuminance());
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

Map<String, Color> tokens(FurqanColors c) => {
  'page': c.page,
  'raised': c.raised,
  'sunken': c.sunken,
  'ink': c.ink,
  'ink2': c.ink2,
  'ink3': c.ink3,
  'line': c.line,
  'lineStrong': c.lineStrong,
  'solid': c.solid,
  'onSolid': c.onSolid,
  'wash': c.wash,
  'onWash': c.onWash,
  'met': c.met,
  'onMet': c.onMet,
  'now': c.now,
  'nowText': c.nowText,
  'nowSoft': c.nowSoft,
  'wird': c.wird,
  'onWird': c.onWird,
  'hifz': c.hifz,
  'onHifz': c.onHifz,
  'muraja': c.muraja,
  'onMuraja': c.onMuraja,
  'ok': c.ok,
  'okSoft': c.okSoft,
  'warn': c.warn,
  'warnSoft': c.warnSoft,
  'bad': c.bad,
  'onBad': c.onBad,
  'badSoft': c.badSoft,
  'focus': c.focus,
  'skeleton': c.skeleton,
  'scrim': c.scrim,
};

const approved = {
  'page': (0xFFFCFAF9, 0xFF110C09, 0xFFF4E9D6),
  'raised': (0xFFFFFFFF, 0xFF1F1815, 0xFFFAF4E8),
  'sunken': (0xFFF5F1F0, 0xFF19120F, 0xFFEBDBC2),
  'ink': (0xFF1D1512, 0xFFEEE8E4, 0xFF291A12),
  'ink2': (0xFF635853, 0xFFBCB4AF, 0xFF584032),
  'ink3': (0xFF736863, 0xFF9F9691, 0xFF6F5442),
  'line': (0xFFE8E2E0, 0xFF342C28, 0xFFD8C2A4),
  'lineStrong': (0xFF8E847F, 0xFF786E69, 0xFF896C55),
  'solid': (0xFF1D1512, 0xFFEEE8E4, 0xFF291A12),
  'onSolid': (0xFFFCFAF9, 0xFF110C09, 0xFFFAF4E8),
  'wash': (0xFFE8E2E0, 0xFF302824, 0xFFEBDBC2),
  'onWash': (0xFF1D1512, 0xFFEEE8E4, 0xFF291A12),
  'met': (0xFF1D1512, 0xFF3D332F, 0xFF291A12),
  'onMet': (0xFFFCFAF9, 0xFFF3EFEC, 0xFFFAF4E8),
  'now': (0xFFC83820, 0xFFEE6C55, 0xFFB83217),
  'nowText': (0xFFAD2D17, 0xFFF58A75, 0xFF97230B),
  'nowSoft': (0xFFFEE7E2, 0xFF551D14, 0xFFF4CCBE),
  'wird': (0xFF1D755A, 0xFF6BCBA9, 0xFF16604A),
  'onWird': (0xFFFFFFFF, 0xFF110C09, 0xFFFFFFFF),
  'hifz': (0xFFB97F12, 0xFFF2C156, 0xFFA77112),
  'onHifz': (0xFF110C09, 0xFF110C09, 0xFF110C09),
  'muraja': (0xFF2C5BA8, 0xFF8EB6F1, 0xFF244990),
  'onMuraja': (0xFFFFFFFF, 0xFF110C09, 0xFFFFFFFF),
  'ok': (0xFF16604A, 0xFF6BCBA9, 0xFF15563F),
  'okSoft': (0xFFDBF4E9, 0xFF0E3629, 0xFFC8DFC3),
  'warn': (0xFF865812, 0xFFF2C156, 0xFF73480D),
  'warnSoft': (0xFFFBEDCD, 0xFF432E0F, 0xFFF1D49B),
  'bad': (0xFF97224D, 0xFFF49BB1, 0xFF871A3C),
  'onBad': (0xFFFFFFFF, 0xFF110C09, 0xFFFFFFFF),
  'badSoft': (0xFFFBE7EB, 0xFF4B1B29, 0xFFEFCCCF),
  'focus': (0xFF2C5BA8, 0xFF8EB6F1, 0xFF244990),
  'skeleton': (0xFFE8E2E0, 0xFF2D2623, 0xFFD8C2A4),
  'scrim': (0xFF110C09, 0xFF060302, 0xFF1A0F08),
};

const pairs = [
  ('ink', 'page', 4.5),
  ('ink', 'raised', 4.5),
  ('ink', 'sunken', 4.5),
  ('ink2', 'page', 4.5),
  ('ink2', 'raised', 4.5),
  ('ink2', 'sunken', 4.5),
  ('ink3', 'page', 4.5),
  ('ink3', 'raised', 4.5),
  ('ink3', 'sunken', 4.5),
  ('ink', 'wash', 4.5),
  ('ink2', 'wash', 4.5),
  ('onSolid', 'solid', 4.5),
  ('onMet', 'met', 4.5),
  ('nowText', 'page', 4.5),
  ('nowText', 'raised', 4.5),
  ('nowText', 'nowSoft', 4.5),
  ('ink', 'nowSoft', 4.5),
  ('now', 'page', 3),
  ('now', 'raised', 3),
  ('now', 'sunken', 3),
  ('lineStrong', 'page', 3),
  ('lineStrong', 'raised', 3),
  ('lineStrong', 'sunken', 3),
  ('wird', 'page', 3),
  ('wird', 'raised', 3),
  ('hifz', 'page', 3),
  ('hifz', 'raised', 3),
  ('muraja', 'page', 3),
  ('muraja', 'raised', 3),
  ('onWird', 'wird', 4.5),
  ('onHifz', 'hifz', 4.5),
  ('onMuraja', 'muraja', 4.5),
  ('ok', 'page', 4.5),
  ('ok', 'raised', 4.5),
  ('ok', 'okSoft', 4.5),
  ('warn', 'page', 4.5),
  ('warn', 'raised', 4.5),
  ('warn', 'warnSoft', 4.5),
  ('bad', 'page', 4.5),
  ('bad', 'raised', 4.5),
  ('bad', 'badSoft', 4.5),
  ('ink', 'okSoft', 4.5),
  ('ink', 'warnSoft', 4.5),
  ('ink', 'badSoft', 4.5),
  ('onBad', 'bad', 4.5),
  ('focus', 'page', 3),
  ('focus', 'raised', 3),
];

const papers = {
  MushafPaper.cream: [
    0xFFFBF7ED,
    0xFF18110B,
    0xFF9D4730,
    0xFFFCD6CB,
    0xFFDDD8D0,
    0xFF615448,
  ],
  MushafPaper.gray: [
    0xFFFFFFFF,
    0xFF110C09,
    0xFFAC4530,
    0xFFFFDBD3,
    0xFFE3DFDC,
    0xFF635853,
  ],
  MushafPaper.sepia: [
    0xFFF1E2CA,
    0xFF1B0E07,
    0xFF843B28,
    0xFFF0BBA7,
    0xFFD1C4B2,
    0xFF5D4434,
  ],
  MushafPaper.green: [
    0xFFE1F2E6,
    0xFF0A1610,
    0xFF215F48,
    0xFFF3CBB5,
    0xFFC4D7CE,
    0xFF3A5046,
  ],
  MushafPaper.night: [
    0xFF0E0B0A,
    0xFFDCD6CF,
    0xFFC27F6A,
    0xFF4B231C,
    0xFF322D29,
    0xFFA8A29B,
  ],
  MushafPaper.slateNight: [
    0xFF11192A,
    0xFFD7DFE7,
    0xFF85AAD1,
    0xFF5A2A28,
    0xFF303A50,
    0xFFA5B1C0,
  ],
};

void main() {
  test('every token has its approved value in the three themes', () {
    for (final MapEntry(key: name, value: (light, dark, sepia))
        in approved.entries) {
      for (final (colors, value) in [
        (FurqanColors.light, light),
        (FurqanColors.dark, dark),
        (FurqanColors.sepia, sepia),
      ]) {
        expect(
          tokens(colors)[name],
          Color(value),
          reason: '$name in ${colors.look.name}',
        );
      }
    }
  });

  for (final look in AppLook.values) {
    test('${look.name} pairs keep their measured contrast', () {
      final colors = tokens(FurqanColors.of(look));
      for (final (front, back, needed) in pairs) {
        expect(
          contrast(colors[front]!, colors[back]!),
          greaterThanOrEqualTo(needed),
          reason: '$front on $back',
        );
      }
    });

    test('${look.name} theme carries its tokens', () {
      final theme = furqanTheme(FurqanColors.of(look));
      expect(theme.extension<FurqanColors>()?.look, look);
      expect(theme.scaffoldBackgroundColor, FurqanColors.of(look).page);
      expect(
        theme.brightness,
        look == AppLook.dark ? Brightness.dark : Brightness.light,
      );
    });
  }

  test('every paper has its approved colours and reads at 7:1', () {
    for (final MapEntry(key: paper, value: colors) in papers.entries) {
      final c = paper.colors;
      expect(
        [c.background, c.ink, c.accent, c.played, c.selected, c.note],
        colors.map(Color.new).toList(),
        reason: paper.name,
      );
      for (final fill in [c.background, c.played, c.selected]) {
        expect(contrast(c.ink, fill), greaterThanOrEqualTo(7));
      }
      expect(contrast(c.note, c.background), greaterThanOrEqualTo(4.5));
    }
  });

  test('the automatic paper follows the look, a chosen one stays', () {
    expect(MushafPaper.automatic.resolve(AppLook.light), MushafPaper.cream);
    expect(MushafPaper.automatic.resolve(AppLook.dark), MushafPaper.night);
    expect(MushafPaper.automatic.resolve(AppLook.sepia), MushafPaper.sepia);
    expect(MushafPaper.green.resolve(AppLook.dark), MushafPaper.green);
  });

  test('controls inside the reader follow the paper', () {
    expect(MushafPaper.night.colors.controls.look, AppLook.dark);
    expect(MushafPaper.slateNight.colors.controls.look, AppLook.dark);
    expect(MushafPaper.sepia.colors.controls.look, AppLook.sepia);
    expect(MushafPaper.cream.colors.controls.look, AppLook.light);
  });

  test('only the automatic choice follows the phone', () {
    const day = Brightness.light;
    const night = Brightness.dark;
    expect(AppThemeChoice.automatic.look(day), AppLook.light);
    expect(AppThemeChoice.automatic.look(night), AppLook.dark);
    expect(AppThemeChoice.sepia.look(night), AppLook.sepia);
    expect(AppThemeChoice.automatic.mode, ThemeMode.system);
    expect(AppThemeChoice.sepia.mode, ThemeMode.light);
    expect(
      AppThemeChoice.sepia.light.extension<FurqanColors>()?.look,
      AppLook.sepia,
    );
  });
}
