import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/primitives.dart';

enum AppLook { light, dark, sepia }

class FurqanColors extends ThemeExtension<FurqanColors> {
  const FurqanColors({
    required this.look,
    required this.page,
    required this.raised,
    required this.sunken,
    required this.ink,
    required this.ink2,
    required this.ink3,
    required this.line,
    required this.lineStrong,
    required this.solid,
    required this.onSolid,
    required this.wash,
    required this.onWash,
    required this.met,
    required this.onMet,
    required this.now,
    required this.nowText,
    required this.nowSoft,
    required this.wird,
    required this.onWird,
    required this.hifz,
    required this.onHifz,
    required this.muraja,
    required this.onMuraja,
    required this.ok,
    required this.okSoft,
    required this.warn,
    required this.warnSoft,
    required this.bad,
    required this.onBad,
    required this.badSoft,
    required this.focus,
    required this.skeleton,
    required this.scrim,
  });

  final AppLook look;
  final Color page;
  final Color raised;
  final Color sunken;
  final Color ink;
  final Color ink2;
  final Color ink3;
  final Color line;
  final Color lineStrong;
  final Color solid;
  final Color onSolid;
  final Color wash;
  final Color onWash;
  final Color met;
  final Color onMet;
  final Color now;
  final Color nowText;
  final Color nowSoft;
  final Color wird;
  final Color onWird;
  final Color hifz;
  final Color onHifz;
  final Color muraja;
  final Color onMuraja;
  final Color ok;
  final Color okSoft;
  final Color warn;
  final Color warnSoft;
  final Color bad;
  final Color onBad;
  final Color badSoft;
  final Color focus;
  final Color skeleton;
  final Color scrim;

  bool get isDark => look == AppLook.dark;

  static const light = FurqanColors(
    look: AppLook.light,
    page: Hibr.s50,
    raised: Hibr.s0,
    sunken: Hibr.s100,
    ink: Hibr.s900,
    ink2: Hibr.s600,
    ink3: Color(0xFF736863),
    line: Hibr.s200,
    lineStrong: Color(0xFF8E847F),
    solid: Hibr.s900,
    onSolid: Hibr.s50,
    wash: Hibr.s200,
    onWash: Hibr.s900,
    met: Hibr.s900,
    onMet: Hibr.s50,
    now: Zunjufr.s500,
    nowText: Zunjufr.s600,
    nowSoft: Zunjufr.s100,
    wird: Zinjar.s500,
    onWird: Hibr.s0,
    hifz: Zirnikh.s500,
    onHifz: Hibr.s950,
    muraja: Lazward.s500,
    onMuraja: Hibr.s0,
    ok: Zinjar.s600,
    okSoft: Zinjar.s100,
    warn: Zirnikh.s600,
    warnSoft: Zirnikh.s100,
    bad: Anbar.s500,
    onBad: Hibr.s0,
    badSoft: Anbar.s100,
    focus: Lazward.s500,
    skeleton: Hibr.s200,
    scrim: Hibr.s950,
  );

  static const dark = FurqanColors(
    look: AppLook.dark,
    page: Hibr.s950,
    raised: Color(0xFF1F1815),
    sunken: Color(0xFF19120F),
    ink: Color(0xFFEEE8E4),
    ink2: Color(0xFFBCB4AF),
    ink3: Color(0xFF9F9691),
    line: Color(0xFF342C28),
    lineStrong: Color(0xFF786E69),
    solid: Color(0xFFEEE8E4),
    onSolid: Hibr.s950,
    wash: Color(0xFF302824),
    onWash: Color(0xFFEEE8E4),
    met: Color(0xFF3D332F),
    onMet: Color(0xFFF3EFEC),
    now: Zunjufr.s400,
    nowText: Color(0xFFF58A75),
    nowSoft: Zunjufr.s800,
    wird: Zinjar.s300,
    onWird: Hibr.s950,
    hifz: Zirnikh.s300,
    onHifz: Hibr.s950,
    muraja: Lazward.s300,
    onMuraja: Hibr.s950,
    ok: Zinjar.s300,
    okSoft: Zinjar.s800,
    warn: Zirnikh.s300,
    warnSoft: Zirnikh.s800,
    bad: Anbar.s300,
    onBad: Hibr.s950,
    badSoft: Anbar.s800,
    focus: Lazward.s300,
    skeleton: Color(0xFF2D2623),
    scrim: Color(0xFF060302),
  );

  static const sepia = FurqanColors(
    look: AppLook.sepia,
    page: Raqq.s100,
    raised: Raqq.s50,
    sunken: Raqq.s200,
    ink: Raqq.s900,
    ink2: Raqq.s700,
    ink3: Raqq.s600,
    line: Raqq.s300,
    lineStrong: Raqq.s500,
    solid: Raqq.s900,
    onSolid: Raqq.s50,
    wash: Raqq.s200,
    onWash: Raqq.s900,
    met: Raqq.s900,
    onMet: Raqq.s50,
    now: Color(0xFFB83217),
    nowText: Color(0xFF97230B),
    nowSoft: Color(0xFFF4CCBE),
    wird: Zinjar.s600,
    onWird: Hibr.s0,
    hifz: Color(0xFFA77112),
    onHifz: Hibr.s950,
    muraja: Lazward.s600,
    onMuraja: Hibr.s0,
    ok: Color(0xFF15563F),
    okSoft: Color(0xFFC8DFC3),
    warn: Color(0xFF73480D),
    warnSoft: Color(0xFFF1D49B),
    bad: Color(0xFF871A3C),
    onBad: Hibr.s0,
    badSoft: Color(0xFFEFCCCF),
    focus: Lazward.s600,
    skeleton: Raqq.s300,
    scrim: Color(0xFF1A0F08),
  );

  static FurqanColors of(AppLook look) => switch (look) {
    AppLook.light => light,
    AppLook.dark => dark,
    AppLook.sepia => sepia,
  };

  @override
  FurqanColors copyWith() => this;

  @override
  FurqanColors lerp(FurqanColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return FurqanColors(
      look: t < 0.5 ? look : other.look,
      page: mix(page, other.page),
      raised: mix(raised, other.raised),
      sunken: mix(sunken, other.sunken),
      ink: mix(ink, other.ink),
      ink2: mix(ink2, other.ink2),
      ink3: mix(ink3, other.ink3),
      line: mix(line, other.line),
      lineStrong: mix(lineStrong, other.lineStrong),
      solid: mix(solid, other.solid),
      onSolid: mix(onSolid, other.onSolid),
      wash: mix(wash, other.wash),
      onWash: mix(onWash, other.onWash),
      met: mix(met, other.met),
      onMet: mix(onMet, other.onMet),
      now: mix(now, other.now),
      nowText: mix(nowText, other.nowText),
      nowSoft: mix(nowSoft, other.nowSoft),
      wird: mix(wird, other.wird),
      onWird: mix(onWird, other.onWird),
      hifz: mix(hifz, other.hifz),
      onHifz: mix(onHifz, other.onHifz),
      muraja: mix(muraja, other.muraja),
      onMuraja: mix(onMuraja, other.onMuraja),
      ok: mix(ok, other.ok),
      okSoft: mix(okSoft, other.okSoft),
      warn: mix(warn, other.warn),
      warnSoft: mix(warnSoft, other.warnSoft),
      bad: mix(bad, other.bad),
      onBad: mix(onBad, other.onBad),
      badSoft: mix(badSoft, other.badSoft),
      focus: mix(focus, other.focus),
      skeleton: mix(skeleton, other.skeleton),
      scrim: mix(scrim, other.scrim),
    );
  }
}
