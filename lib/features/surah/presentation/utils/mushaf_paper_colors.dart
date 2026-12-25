import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/paper_colors.dart';
import 'package:quran_app/config/theme/semantic_colors.dart';
import 'package:quran_app/core/constants/mushaf_paper.dart';
import 'package:quran_app/features/bookmarks/domain/entities/fasil_slot.dart';

export 'package:quran_app/config/theme/paper_colors.dart';

typedef MushafPaperColors = PaperColors;

Color fasilRibbon(FasilSlot slot, {required bool dark}) =>
    slot.color(dark ? FurqanColors.dark : FurqanColors.light);

extension FasilSlotColors on FasilSlot {
  Color color(FurqanColors c) => switch (this) {
    FasilSlot.wird => c.wird,
    FasilSlot.hifz => c.hifz,
    FasilSlot.muraja => c.muraja,
  };

  Color onColor(FurqanColors c) => switch (this) {
    FasilSlot.wird => c.onWird,
    FasilSlot.hifz => c.onHifz,
    FasilSlot.muraja => c.onMuraja,
  };
}

extension MushafRibbonX on MushafPaper {
  Color ribbon(FasilSlot slot) => slot.color(colors.controls);

  Color get ribbonShadow => const Color(0x33000000);
}

extension MushafPaperButtonX on PaperColors {
  Color get ink2 => note;
  Color get leaf => controls.raised;

  ButtonStyle paperButton({bool outlined = false}) => ButtonStyle(
    foregroundColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.disabled)
          ? ink.withValues(alpha: 0.38)
          : ink,
    ),
    overlayColor: WidgetStatePropertyAll(ink.withValues(alpha: 0.10)),
    side: outlined ? WidgetStatePropertyAll(BorderSide(color: accent)) : null,
  );
}
