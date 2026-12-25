import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/semantic_colors.dart';
import 'package:quran_app/core/constants/mushaf_paper.dart';

class PaperColors {
  const PaperColors({
    required this.background,
    required this.ink,
    required this.accent,
    required this.played,
    required this.selected,
    required this.note,
    required this.controls,
  });

  final Color background;
  final Color ink;
  final Color accent;
  final Color played;
  final Color selected;
  final Color note;
  final FurqanColors controls;

  static const cream = PaperColors(
    background: Color(0xFFFBF7ED),
    ink: Color(0xFF18110B),
    accent: Color(0xFF9D4730),
    played: Color(0xFFFCD6CB),
    selected: Color(0xFFDDD8D0),
    note: Color(0xFF615448),
    controls: FurqanColors.light,
  );

  static const gray = PaperColors(
    background: Color(0xFFFFFFFF),
    ink: Color(0xFF110C09),
    accent: Color(0xFFAC4530),
    played: Color(0xFFFFDBD3),
    selected: Color(0xFFE3DFDC),
    note: Color(0xFF635853),
    controls: FurqanColors.light,
  );

  static const sepia = PaperColors(
    background: Color(0xFFF1E2CA),
    ink: Color(0xFF1B0E07),
    accent: Color(0xFF843B28),
    played: Color(0xFFF0BBA7),
    selected: Color(0xFFD1C4B2),
    note: Color(0xFF5D4434),
    controls: FurqanColors.sepia,
  );

  static const green = PaperColors(
    background: Color(0xFFE1F2E6),
    ink: Color(0xFF0A1610),
    accent: Color(0xFF215F48),
    played: Color(0xFFF3CBB5),
    selected: Color(0xFFC4D7CE),
    note: Color(0xFF3A5046),
    controls: FurqanColors.light,
  );

  static const night = PaperColors(
    background: Color(0xFF0E0B0A),
    ink: Color(0xFFDCD6CF),
    accent: Color(0xFFC27F6A),
    played: Color(0xFF4B231C),
    selected: Color(0xFF322D29),
    note: Color(0xFFA8A29B),
    controls: FurqanColors.dark,
  );

  static const slateNight = PaperColors(
    background: Color(0xFF11192A),
    ink: Color(0xFFD7DFE7),
    accent: Color(0xFF85AAD1),
    played: Color(0xFF5A2A28),
    selected: Color(0xFF303A50),
    note: Color(0xFFA5B1C0),
    controls: FurqanColors.dark,
  );
}

extension MushafPaperX on MushafPaper {
  MushafPaper resolve(AppLook look) => this != MushafPaper.automatic
      ? this
      : switch (look) {
          AppLook.light => MushafPaper.cream,
          AppLook.dark => MushafPaper.night,
          AppLook.sepia => MushafPaper.sepia,
        };

  bool get isDark =>
      this == MushafPaper.night || this == MushafPaper.slateNight;

  PaperColors get colors => switch (this) {
    MushafPaper.automatic || MushafPaper.cream => PaperColors.cream,
    MushafPaper.sepia => PaperColors.sepia,
    MushafPaper.green => PaperColors.green,
    MushafPaper.gray => PaperColors.gray,
    MushafPaper.night => PaperColors.night,
    MushafPaper.slateNight => PaperColors.slateNight,
  };
}
