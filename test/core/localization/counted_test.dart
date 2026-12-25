import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/localization/counted.dart';

void main() {
  test('Arabic nouns agree with the number', () {
    String ayat(int n) => Counted.ayah.inLanguage('ar', n);
    expect(ayat(1), 'آية واحدة');
    expect(ayat(2), 'آيتان');
    expect(ayat(3), '٣ آيات');
    expect(ayat(10), '١٠ آيات');
    expect(ayat(11), '١١ آية');
    expect(ayat(99), '٩٩ آية');
    expect(ayat(100), '١٠٠ آية');
    expect(ayat(110), '١١٠ آيات');
    expect(ayat(286), '٢٨٦ آية');
  });

  test('a masculine noun takes tanwin after 11 to 99 and none after 100', () {
    expect(Counted.hadith.inLanguage('ar', 13), '١٣ حديثًا');
    expect(Counted.hadith.inLanguage('ar', 100), '١٠٠ حديث');
    expect(Counted.dhikr.inLanguage('ar', 10), '١٠ أذكار');
    expect(Counted.dhikr.inLanguage('ar', 33), '٣٣ ذكرًا');
  });

  test('English uses one form for 1 and another for the rest', () {
    expect(Counted.ayah.inLanguage('en', 1), '1 ayah');
    expect(Counted.ayah.inLanguage('en', 110), '110 ayat');
    expect(Counted.hadith.inLanguage('en', 7276), '7,276 hadith');
  });
}
