import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/constants/mushaf_paper.dart';
import 'package:quran_app/features/ayah_share/presentation/widgets/paper_swatches.dart';

import '../../../../support/app_harness.dart';

void main() {
  setUpAll(loadAppFonts);

  for (final scale in [1.0, 2.0]) {
    testWidgets('six real papers at $scale, the chosen one checked', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      MushafPaper? picked;
      await tester.pumpApp(
        Scaffold(
          body: PaperSwatches(
            selected: MushafPaper.sepia,
            onSelected: (paper) => picked = paper,
          ),
        ),
        textScale: scale,
      );
      await tester.pumpAndSettle();

      expect(sharePapers, isNot(contains(MushafPaper.automatic)));
      expect(sharePapers.toSet(), hasLength(6));
      for (final paper in sharePapers) {
        final swatch = find.byKey(ValueKey('share-paper-${paper.name}'));
        final size = tester.getSize(swatch);
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
        expect(
          tester.getSemantics(swatch),
          isSemantics(
            hasCheckedState: true,
            isChecked: paper == MushafPaper.sepia,
            isInMutuallyExclusiveGroup: true,
          ),
        );
      }
      await tester.tap(find.byKey(const ValueKey('share-paper-cream')));
      expect(picked, MushafPaper.cream);
      expect(tester.takeException(), isNull);
      handle.dispose();
    });
  }
}
