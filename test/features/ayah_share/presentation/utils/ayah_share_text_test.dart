import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/features/ayah_share/presentation/utils/ayah_share_text.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/domain/entities/reciter.dart';
import 'package:quran_app/generated/l10n.dart';

void main() {
  testWidgets('ayahShareText quotes the verse and names it', (tester) async {
    late String text;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: const [
          S.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: S.delegate.supportedLocales,
        home: Builder(
          builder: (context) {
            text = ayahShareText(
              context,
              const AyahIdentifier(surah: 112, ayah: 1),
              'verse',
            );
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(text, 'verse — سورة الإخلاص، الآية ١');
  });

  testWidgets('reelShareLabel names one ayah or the range', (tester) async {
    late String one;
    late String plain;
    late String range;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: const [
          S.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: S.delegate.supportedLocales,
        home: Builder(
          builder: (context) {
            const first = AyahIdentifier(surah: 2, ayah: 255);
            one = reelShareLabel(context, first, 1);
            range = reelShareLabel(context, first, 3);
            plain = ayahLabel(context, first, S.of(context));
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(one, plain);
    expect(range, 'سورة ${quran.getSurahNameArabic(2)}، الآيات ٢٥٥–٢٥٧');
  });

  test('the reel footer credits the reciter with Arabic digits', () {
    expect(
      reelFooter(Reciter.alafasy, const AyahIdentifier(surah: 6, ayah: 31), 1),
      '${Reciter.alafasy.arabicName}\n${quran.getSurahNameArabic(6)}، الآية ٣١',
    );
    expect(
      reelFooter(Reciter.alafasy, const AyahIdentifier(surah: 2, ayah: 255), 3),
      endsWith('${quran.getSurahNameArabic(2)}، من الآية ٢٥٥ إلى الآية ٢٥٧'),
    );
  });
}
