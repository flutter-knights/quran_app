import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/config/theme/app_type.dart';
import 'package:quran_app/config/theme/paper_colors.dart';
import 'package:quran_app/core/constants/assets_dir.dart';
import 'package:quran_app/core/constants/mushaf_paper.dart';
import 'package:quran_app/features/ayah_share/presentation/utils/share_card_layout.dart';
import 'package:quran_app/features/ayah_share/presentation/utils/share_card_renderer.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_grid.dart';

import '../../../../support/app_harness.dart';
import '../../../surah/mushaf_bounds_fixture.dart';
import '../../share_card_fixture.dart';

class _Pages {
  final blocks = <String, List<Rect>>{};
  final asked = <String>[];
  final images = <ui.Image>[];

  Future<ui.Image> load(String asset) async {
    asked.add(asset);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    for (final block in blocks[asset] ?? const <Rect>[]) {
      canvas.drawRect(block, Paint()..color = const Color(0xFF000000));
    }
    final picture = recorder.endRecording();
    final image = await picture.toImage(1536, 2795);
    picture.dispose();
    images.add(image);
    return image;
  }
}

const _name = Rect.fromLTRB(0, 0, 1080, 150);

void main() {
  setUpAll(loadAppFonts);

  test('tafsirBodyStyle steps down past 600 characters', () {
    expect(tafsirBodyStyle('ا' * 600), AppType.body);
    expect(tafsirBodyStyle('ا' * 601).fontSize, AppType.caption.fontSize);
  });

  testWidgets('prepare reads only the page of the ayah, each layer once', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final pages = _Pages();
      final crops = await ShareCardRenderer(
        loadImage: pages.load,
      ).prepare(contentFor(6, 31));
      expect(pages.asked, [
        AssetsDir.mushafPage(131),
        AssetsDir.mushafPageAccent(131),
      ]);
      expect(pages.images.every((i) => i.debugDisposed), isTrue);
      crops.dispose();
    });
  });

  testWidgets('prepare disposes every page when a load fails', (tester) async {
    await tester.runAsync(() async {
      final pages = _Pages();
      final failing = AssetsDir.mushafPageAccent(131);
      final renderer = ShareCardRenderer(
        loadImage: (asset) => asset == failing
            ? Future.error(StateError('boom'))
            : pages.load(asset),
      );
      await expectLater(
        renderer.prepare(contentFor(6, 31)),
        throwsA(isA<StateError>()),
      );
      expect(pages.images, isNotEmpty);
      expect(pages.images.every((i) => i.debugDisposed), isTrue);
    });
  });

  Future<int Function(int x, int y)> alphaOf(
    ({ShareCardSlice slice, ui.Image image}) piece,
  ) async {
    final data = (await piece.image.toByteData())!;
    final src = piece.slice.src;
    return (x, y) => data.getUint8(
      (((y - src.top).round()) * piece.image.width + (x - src.left).round()) *
              4 +
          3,
    );
  }

  testWidgets('prepare keeps only the row line ink in each ink row', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final rect = linesOf(6, 31).first;
      final line = gridLineOf(rect);
      final band = gridBand(line);
      final pages = _Pages()
        ..blocks[AssetsDir.mushafPage(131)] = [
          Rect.fromLTRB(400, band.top - 50.0, 420, band.top - 30.0),
          Rect.fromLTRB(500, band.top - 15.0, 520, band.top + 40.0),
        ];
      final crops = await ShareCardRenderer(
        loadImage: pages.load,
      ).prepare(contentFor(6, 31));
      final row = crops.pieces.firstWhere((p) => p.slice.line == line);
      final alpha = await alphaOf(row);
      expect(alpha(410, band.top - 40), 0);
      expect(alpha(510, band.top - 10), 255);
      expect(alpha(510, band.top + 30), 255);
      crops.dispose();
    });
  });

  testWidgets('3:123 keeps the pause mark above its first row', (tester) async {
    await tester.runAsync(() async {
      final crops = await ShareCardRenderer().prepare(contentFor(3, 123));
      final rect = linesOf(3, 123).first;
      final cell = rowSource(rect, rowEdges(rect, pageRectsOf(66)));
      final band = gridBand(gridLineOf(rect));
      final alpha = await alphaOf(crops.pieces.first);
      var above = 0;
      var foreign = 0;
      for (var x = cell.left.round(); x < cell.right; x++) {
        for (var y = band.top - mushafInkMargin; y < cell.top; y++) {
          if (alpha(x, y) == 0) continue;
          if (y < band.top - 25) foreign++;
          above++;
        }
      }
      expect(above, greaterThan(100));
      expect(foreign, 0);
      crops.dispose();
    });
  });

  testWidgets('loadAssetImage decodes a bundled page', (tester) async {
    await tester.runAsync(() async {
      final image = await loadAssetImage(AssetsDir.mushafPage(1));
      expect((image.width, image.height), (1536, 2795));
      image.dispose();
    });
  });

  testWidgets(
    'the card has the surah name, the lines, the number and the logo',
    (tester) async {
      await tester.runAsync(() async {
        final renderer = ShareCardRenderer(loadImage: _Pages().load);
        final crops = await renderer.prepare(contentFor(6, 31));
        final colors = MushafPaper.cream.colors;
        final card = await Pixels.of(
          await renderer.compose(crops, colors: colors),
        );
        expect(card.width, 1080);
        expect(card.at(0, 0), colors.background);

        final name = card.boundsOf(colors.ink, within: _name)!;
        expect(name.right, greaterThan(1000));
        expect(name.left, greaterThan(540));

        final footTop = card.height - 110.0;
        final logo = card.boundsOf(
          colors.ink,
          within: Rect.fromLTRB(0, footTop, 540, card.height.toDouble()),
        )!;
        expect(logo.left, closeTo(shareCardMargin, 8));
        expect(logo.width, closeTo(204, 16));
        final number = card.boundsOf(
          colors.note,
          within: Rect.fromLTRB(540, footTop, 1080, card.height.toDouble()),
        )!;
        expect(number.right, closeTo(1080 - shareCardMargin, 12));
        crops.dispose();
      });
    },
  );

  testWidgets('ayah 1 leaves the basmala out', (tester) async {
    await tester.runAsync(() async {
      final renderer = ShareCardRenderer(loadImage: _Pages().load);
      Future<int> height(int surah, int ayah) async {
        final crops = await renderer.prepare(contentFor(surah, ayah));
        final card = await Pixels.of(
          await renderer.compose(crops, colors: MushafPaper.cream.colors),
        );
        final other = card.height - crops.layout.height.round();
        crops.dispose();
        return other;
      }

      expect(await height(6, 1), closeTo(await height(6, 31), 1));
    });
  });

  testWidgets('a recompose never loads a page again', (tester) async {
    await tester.runAsync(() async {
      final pages = _Pages();
      final renderer = ShareCardRenderer(loadImage: pages.load);
      final crops = await renderer.prepare(contentFor(6, 31));
      await renderer.compose(crops, colors: MushafPaper.cream.colors);
      await renderer.compose(crops, colors: MushafPaper.sepia.colors);
      expect(pages.asked, hasLength(2));
      crops.dispose();
    });
  });

  testWidgets('every paper gives its own ground and ink', (tester) async {
    await tester.runAsync(() async {
      final renderer = ShareCardRenderer(loadImage: _Pages().load);
      final crops = await renderer.prepare(contentFor(6, 31));
      for (final paper in MushafPaper.values.skip(1)) {
        final colors = paper.colors;
        final card = await Pixels.of(
          await renderer.compose(crops, colors: colors),
        );
        expect(card.at(0, 0), colors.background, reason: paper.name);
        expect(
          card.boundsOf(colors.ink, within: _name),
          isNotNull,
          reason: paper.name,
        );
      }
      crops.dispose();
    });
  });

  testWidgets('the tafsir goes under the ayah in its own inks', (tester) async {
    await tester.runAsync(() async {
      final renderer = ShareCardRenderer(loadImage: _Pages().load);
      final crops = await renderer.prepare(contentFor(6, 31));
      final colors = MushafPaper.cream.colors;
      final plain = await Pixels.of(
        await renderer.compose(crops, colors: colors),
      );
      final full = await Pixels.of(
        await renderer.compose(crops, colors: colors, tafsir: 'كلمة ' * 40),
      );
      expect(full.height, greaterThan(plain.height + 200));
      expect(plain.boundsOf(colors.accent), isNull);
      final heading = full.boundsOf(colors.accent)!;
      expect(heading.top, greaterThan(150 + crops.layout.height - 20));
      final body = full.boundsOf(
        colors.note,
        within: Rect.fromLTRB(0, heading.bottom, 1080, full.height - 120),
      )!;
      expect(body.left, greaterThanOrEqualTo(shareCardMargin - 4));
      expect(body.right, lessThanOrEqualTo(1080 - shareCardMargin + 4));
      crops.dispose();
    });
  });

  testWidgets('a very long card is scaled to 4096 px high and stays opaque', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final renderer = ShareCardRenderer(loadImage: _Pages().load);
      final crops = await renderer.prepare(contentFor(2, 282));
      final card = await Pixels.of(
        await renderer.compose(
          crops,
          colors: MushafPaper.cream.colors,
          tafsir: 'كلمة ' * 3000,
        ),
      );
      expect(card.height, 4096);
      expect(card.width, lessThan(1080));
      for (var y = 0; y < card.height; y++) {
        expect(card.at(card.width - 1, y).a, 1);
      }
      crops.dispose();
    });
  });

  testWidgets('dispose releases every crop and can run twice', (tester) async {
    await tester.runAsync(() async {
      final crops = await ShareCardRenderer(
        loadImage: _Pages().load,
      ).prepare(contentFor(6, 31));
      crops.dispose();
      expect(crops.pieces, isNotEmpty);
      expect(crops.pieces.every((p) => p.image.debugDisposed), isTrue);
      expect(crops.dispose, returnsNormally);
    });
  });
}
