import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/constants/mushaf_paper.dart';
import 'package:quran_app/features/ayah_share/domain/entities/reel_request.dart';
import 'package:quran_app/features/ayah_share/domain/entities/reel_segment.dart';
import 'package:quran_app/features/ayah_share/domain/entities/reel_stop.dart';
import 'package:quran_app/features/ayah_share/domain/entities/share_card_content.dart';
import 'package:quran_app/features/ayah_share/presentation/cubit/ayah_share_cubit.dart';
import 'package:quran_app/features/ayah_share/presentation/utils/share_labels.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';

import '../../../../support/app_harness.dart';

List<ReelAudio> _audio(int ms) => [
  ReelAudio(
    path: '/a.mp3',
    duration: Duration(milliseconds: ms),
  ),
];

ReelSegment _segment(int ayah, {int ms = 9000, String? tafsir}) => ReelSegment(
  content: ShareCardContent(
    ayah: AyahIdentifier(surah: 18, ayah: ayah),
    page: 295,
    pageBounds: const [],
  ),
  audio: _audio(ms),
  tafsir: tafsir,
);

AyahIdentifier _kahf(int ayah) => AyahIdentifier(surah: 18, ayah: ayah);

const _image = AyahShareState(paper: MushafPaper.cream);

final _reel = _image.copyWith(
  format: ShareFormat.reel,
  reelSegments: [
    _segment(10),
    _segment(11, tafsir: 'x'),
  ],
  next: ReelNext.ready,
  nextAudio: _audio(9000),
);

void main() {
  Future<BuildContext> context(WidgetTester tester, String locale) async {
    await tester.pumpApp(const SizedBox(), locale: locale);
    await tester.pumpAndSettle();
    return tester.element(find.byType(SizedBox).last);
  }

  testWidgets('the tafsir line says what is added, or why it is not', (
    tester,
  ) async {
    final ar = await context(tester, 'ar');
    String line(AyahShareState state) => tafsirLine(ar, state);
    final on = _reel.copyWith(
      includeTafsir: true,
      tafsir: 'x',
      tafsirStatus: ShareTafsirStatus.ready,
    );

    expect(line(_image), 'يُضاف نصه كاملًا تحت الآية');
    expect(line(_reel), 'يُضاف ما يتسع له الإطار');
    expect(
      line(_image.copyWith(tafsirStatus: ShareTafsirStatus.loading)),
      'جارٍ تحميل التفسير',
    );
    expect(
      line(_image.copyWith(tafsirStatus: ShareTafsirStatus.offline)),
      'تعذّر تحميل التفسير لعدم الاتصال بالإنترنت',
    );
    expect(
      line(_image.copyWith(tafsirStatus: ShareTafsirStatus.failed)),
      'تعذّر تحميل التفسير. الخادم لا يستجيب الآن.',
    );
    expect(
      line(on.copyWith(includeTafsir: false, tafsirNoRoom: () => _kahf(10))),
      'لا يتسع الإطار للتفسير مع هذه الآية',
    );
    expect(
      line(on.copyWith(tafsirNoRoom: () => _kahf(11))),
      'لا يتسع الإطار للتفسير مع الآية ١١',
    );
    expect(line(on), 'يُضاف ما يتسع له الإطار');
    expect(
      line(on.copyWith(reelSegments: [_segment(10), _segment(11)])),
      'تعذّر تحميل تفسير الآية ١١',
    );
    expect(
      line(
        on.copyWith(
          format: ShareFormat.image,
          reelSegments: [_segment(10), _segment(11)],
        ),
      ),
      'يُضاف نصه كاملًا تحت الآية',
    );
  });

  testWidgets('every closed plus has its own reason', (tester) async {
    final ar = await context(tester, 'ar');
    String? reason(AyahShareState state) => reelReason(ar, state);

    expect(reason(_reel), isNull);
    expect(
      reason(
        _reel.copyWith(
          reelSegments: [_segment(10, ms: 47200)],
          nextAudio: _audio(13400),
        ),
      ),
      'الآية ١١ مدتها ١٤ ثانية، وبها تتجاوز المدة ٦٠ ثانية.',
    );
    expect(
      reason(_reel.copyWith(next: ReelNext.measuring)),
      'جارٍ حساب مدة الآية ١٢',
    );
    expect(
      reason(_reel.copyWith(next: ReelNext.failed)),
      'تعذّر تحميل التلاوة',
    );
    expect(
      reason(_reel.copyWith(reelIssue: ReelIssue.audioFailed)),
      'تعذّر تحميل التلاوة',
    );
    expect(
      reason(_reel.copyWith(reelIssue: ReelIssue.renderFailed)),
      'تعذّر تجهيز الصورة',
    );
    expect(
      reason(
        _reel.copyWith(
          reelSegments: [for (var i = 0; i < 10; i++) _segment(10 + i, ms: 9)],
        ),
      ),
      'الحد ١٠ آيات',
    );
    expect(
      reason(_reel.copyWith(reelSegments: [_segment(110)])),
      'الآية ١١٠ آخر السورة',
    );
    expect(
      reason(_reel.copyWith(reelSegments: [_segment(10, ms: 60001)])),
      'قد تقصّ بعض التطبيقات الفيديو الأطول من ٦٠ ثانية.',
    );
  });

  testWidgets('seconds round up and percent rounds down, in both languages', (
    tester,
  ) async {
    final ar = await context(tester, 'ar');
    expect(secondsLabel(ar, const Duration(milliseconds: 28001)), '٢٩ ثانية');
    expect(percentLabel(ar, .409), '٤٠٪');
    final en = await context(tester, 'en');
    expect(secondsLabel(en, const Duration(milliseconds: 28001)), '29 seconds');
    expect(percentLabel(en, 1), '100%');
  });
}
