import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/config/theme/paper_colors.dart';
import 'package:quran_app/core/constants/mushaf_paper.dart';
import 'package:quran_app/features/bookmarks/domain/entities/fasil_slot.dart';
import 'package:quran_app/features/bookmarks/presentation/utils/fasil_colors.dart';

double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

void main() {
  for (final paper in MushafPaper.values) {
    test('the three markers read on ${paper.name}', () {
      final c = paper.colors;
      for (final slot in FasilSlot.values) {
        final flag = slot.color(c.controls);
        expect(
          contrast(slot.onColor(c.controls), flag),
          greaterThanOrEqualTo(4.5),
          reason: slot.name,
        );
        expect(contrast(flag, c.background), greaterThan(2.9));
      }
      expect({
        for (final s in FasilSlot.values) s.color(c.controls),
      }, hasLength(3));
    });
  }
}
