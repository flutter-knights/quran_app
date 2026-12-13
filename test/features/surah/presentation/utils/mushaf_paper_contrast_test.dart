import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/constants/mushaf_paper.dart';
import 'package:quran_app/features/bookmarks/domain/entities/fasil_slot.dart';
import 'package:quran_app/features/settings/domain/entities/settings.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_paper_colors.dart';

double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

void main() {
  for (final p in MushafPaper.values) {
    group(p.name, () {
      final c = p.colors;
      final accentTint = Color.alphaBlend(
        c.accent.withValues(alpha: 0.20),
        c.background,
      );
      final inkTint = Color.alphaBlend(
        c.ink.withValues(alpha: 0.15),
        c.background,
      );
      final stacked = Color.alphaBlend(
        c.accent.withValues(alpha: 0.20),
        inkTint,
      );

      test('the lowest brightness keeps reader text at least 3:1', () {
        Color dim(Color color) => Color.from(
          alpha: 1,
          red: color.r * Settings.minPageBrightness,
          green: color.g * Settings.minPageBrightness,
          blue: color.b * Settings.minPageBrightness,
        );
        final basmala = Color.alphaBlend(
          c.ink.withValues(alpha: 0.6),
          c.background,
        );
        expect(
          contrast(dim(basmala), dim(c.background)),
          greaterThanOrEqualTo(3),
        );
        expect(contrast(dim(c.ink2), dim(c.leaf)), greaterThanOrEqualTo(3));
        expect(contrast(dim(c.ink), dim(c.leaf)), greaterThanOrEqualTo(4.5));
      });

      test('ink on background is at least 7', () {
        expect(contrast(c.ink, c.background), greaterThanOrEqualTo(7));
      });

      test('ink2 on background is at least 4.5', () {
        expect(contrast(c.ink2, c.background), greaterThanOrEqualTo(4.5));
      });

      test('accent on background is at least 3', () {
        expect(contrast(c.accent, c.background), greaterThanOrEqualTo(3));
      });

      test('ink stays readable on the accent tint', () {
        expect(contrast(c.ink, accentTint), greaterThanOrEqualTo(4.5));
      });

      test('ink stays readable on the ink tint', () {
        expect(contrast(c.ink, inkTint), greaterThanOrEqualTo(4.5));
      });

      test('ink stays readable on both tints stacked', () {
        expect(contrast(c.ink, stacked), greaterThanOrEqualTo(4.5));
      });

      for (final s in FasilSlot.values) {
        test('ribbon ${s.name} on background is at least 3', () {
          expect(contrast(p.ribbon(s), c.background), greaterThanOrEqualTo(3));
        });

        test('tail text on ribbon ${s.name} is at least 4.5', () {
          expect(
            contrast(c.background, p.ribbon(s)),
            greaterThanOrEqualTo(4.5),
          );
        });
      }
    });
  }

  test('ribbons follow the paper darkness', () {
    expect(
      MushafPaper.night.ribbon(FasilSlot.hifz),
      fasilRibbon(FasilSlot.hifz, dark: true),
    );
    expect(
      MushafPaper.cream.ribbon(FasilSlot.hifz),
      fasilRibbon(FasilSlot.hifz, dark: false),
    );
  });
}
