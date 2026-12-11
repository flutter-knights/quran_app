import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/constants/mushaf_paper.dart';
import 'package:quran_app/features/surah/presentation/pages/mushaf/widgets/mushaf_page_ink.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_paper_colors.dart';

class _Gate extends ImageProvider<_Gate> {
  final completer = Completer<ImageInfo>();

  @override
  Future<_Gate> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(_Gate key, ImageDecoderCallback decode) =>
      OneFrameImageStreamCompleter(completer.future);
}

void main() {
  testWidgets('the page shows its text and ayah numbers together', (
    tester,
  ) async {
    final text = _Gate();
    final accent = _Gate();
    final ui.Image image = (await tester.runAsync(
      () => createTestImage(width: 2, height: 2),
    ))!;
    await tester.pumpWidget(
      MaterialApp(
        home: MushafPageInk(
          page: 3,
          colors: MushafPaper.cream.colors,
          imageFor: (path) => path.contains('accent') ? accent : text,
        ),
      ),
    );
    final skeleton = find.byKey(const ValueKey('page-skeleton'));
    expect(skeleton, findsOneWidget);

    accent.completer.complete(ImageInfo(image: image.clone()));
    await tester.pump();
    await tester.pump();
    expect(skeleton, findsOneWidget);
    expect(find.byType(Image), findsNothing);

    text.completer.complete(ImageInfo(image: image.clone()));
    await tester.pump();
    await tester.pump();
    expect(skeleton, findsNothing);
    expect(find.byType(Image), findsNWidgets(2));
  });
}
