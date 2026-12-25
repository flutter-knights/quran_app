import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/config/theme/paper_colors.dart';
import 'package:quran_app/core/constants/mushaf_paper.dart';
import 'package:quran_app/features/ayah_share/domain/entities/reel_segment.dart';
import 'package:quran_app/features/ayah_share/presentation/utils/reel_frame_painter.dart';
import 'package:quran_app/features/ayah_share/presentation/utils/share_card_layout.dart';
import 'package:quran_app/features/ayah_share/presentation/utils/share_card_renderer.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';

import '../../../../support/app_harness.dart';
import '../../share_card_fixture.dart';

const _textWidth = (shareCardWidth - 2 * shareCardMargin) / reelUnit;
const _footer = 'مشاري راشد العفاسي\nالأنعام، الآية ٣١';

double _height(String text) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: reelTafsirStyle),
    textDirection: TextDirection.rtl,
  )..layout(maxWidth: _textWidth);
  final height = painter.height;
  painter.dispose();
  return height;
}

final _lineHeight = _height('ا');
final _longBody = List.generate(60, (i) => 'هذه جملة رقم $i.').join(' ');

ShareCardCrops _cropsOf(int surah, int ayah) => ShareCardCrops(
  ayah: AyahIdentifier(surah: surah, ayah: ayah),
  layout: layoutFor(surah, ayah),
  pieces: const [],
);

void main() {
  setUpAll(loadAppFonts);

  test('a tafsir that fits stays whole', () {
    expect(fitReelTafsir('جملة قصيرة.', maxHeight: 400), 'جملة قصيرة.');
  });

  test('a long tafsir is cut after the last full sentence that fits', () {
    final maxHeight = 5 * _lineHeight;
    final cut = fitReelTafsir(_longBody, maxHeight: maxHeight)!;
    expect(cut, endsWith('. …'));
    final prefix = cut.substring(0, cut.length - 2);
    expect(_longBody, startsWith(prefix));
    expect(_height(cut), lessThanOrEqualTo(maxHeight));
    final next = _longBody.indexOf('.', prefix.length) + 1;
    expect(
      _height('${_longBody.substring(0, next)} …'),
      greaterThan(maxHeight),
    );
  });

  test('fewer than three lines of room drops the tafsir', () {
    expect(fitReelTafsir(_longBody, maxHeight: 2.5 * _lineHeight), isNull);
  });

  test('a first sentence that is too long is left out, never cut inside', () {
    final body = '${List.generate(300, (i) => 'كلمة$i').join(' ')}.';
    expect(fitReelTafsir(body, maxHeight: 4 * _lineHeight), isNull);
  });

  test('tafsirFits tells a short ayah from one that fills the frame', () {
    final painter = ReelFramePainter();
    bool fits(int surah, int ayah) => painter.tafsirFits(
      _cropsOf(surah, ayah),
      footer: _footer,
      tafsir: _longBody,
    );
    expect(fits(6, 31), isTrue);
    expect(fits(2, 282), isFalse);
  });

  testWidgets('a frame has the name, both credits and the logo in the centre', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final colors = MushafPaper.night.colors;
      final frame = await Pixels.of(
        await ReelFramePainter().paint(
          _cropsOf(6, 31),
          colors: colors,
          footer: _footer,
        ),
      );
      expect((frame.width, frame.height), (1080, 1920));
      expect(frame.at(2, 2), colors.background);
      Rect inked(Color color, double top, double bottom) =>
          frame.boundsOf(color, within: Rect.fromLTRB(0, top, 1080, bottom))!;
      final name = inked(colors.ink, 150, 400);
      expect(name.center.dx, closeTo(540, 12));
      final logo = inked(colors.ink, 1600, 1920);
      expect(logo.center.dx, closeTo(540, 12));
      expect(logo.width, closeTo(330, 24));
      expect(logo.bottom, lessThanOrEqualTo(1800));
      final credits = inked(colors.note, 1300, 1660);
      expect(credits.center.dx, closeTo(540, 12));
      expect(credits.height, greaterThan(70));
      expect(credits.bottom, lessThan(logo.top));
      expect(
        frame.boundsOf(
          colors.note,
          within: const Rect.fromLTRB(0, 0, 1080, 1300),
        ),
        isNull,
      );
    });
  });

  testWidgets('the tallest ayah with a long tafsir still fits the frame', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final frame = await Pixels.of(
        await ReelFramePainter().paint(
          _cropsOf(2, 282),
          colors: MushafPaper.cream.colors,
          footer: _footer,
          tafsir: _longBody,
        ),
      );
      expect((frame.width, frame.height), (reelWidth, reelHeight));
      expect(frame.boundsOf(MushafPaper.cream.colors.accent), isNull);
    });
  });
}
