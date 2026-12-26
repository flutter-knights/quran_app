import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/ahadith/domain/services/hadith_search_key.dart';

void main() {
  test('letters and digits stay, the rest is one space', () {
    expect(hadithSearchKey(' «كتب،  وكتب»\n(١٢).'), 'كتب وكتب ١٢');
    expect(hadithSearchKey('One;two\u00A0\u200F3'), 'one two 3');
    expect(hadithSearchKey('\uFD3Eكتب\uFD3F\uFEFF'), 'كتب');
    expect(hadithSearchKey('«،»…'), isEmpty);
    expect(hadithSearchKey(''), isEmpty);
  });

  test('marks and apostrophes go without a gap', () {
    expect(hadithSearchKey('كَـتَّبٰ\u0653'), 'كتب');
    expect(hadithSearchKey("Allah's Da`eef Qur’an ʿ"), 'allahs daeef quran');
  });

  test('spellings of one letter are one', () {
    expect(hadithSearchKey('أإآٱا'), 'ااااا');
    expect(hadithSearchKey('ةى'), 'هي');
    expect(hadithSearchKey('Zayd ĀḤÉ'), 'zayd āḥé');
    expect(hadithSearchKey('کتبی ہۃ'), 'كتبي هه');
    expect(
      hadithSearchKey('قالﷺكتب'),
      hadithSearchKey('قال صلى الله عليه وسلم كتب'),
    );
  });

  test('a quote mark after an Arabic letter ends the word', () {
    expect(hadithSearchKey('كتبَ‘وكتب’ ‘كتب'), 'كتب وكتب كتب');
    expect(hadithSearchKey('Qur‘an'), 'quran');
  });

  test('a particle that stands alone belongs to the next word', () {
    for (final (written, joined) in [
      ('الحسن و الحسين', 'الحسن والحسين'),
      ('الحسنِ وَ «الحسينِ»', 'الحسن والحسين'),
      ('و حدثنا', 'وحدثنا'),
      ('يقرأ ب الحمد', 'يقرأ بالحمد'),
      ('يقرأ بـ الحمد', 'يقرأ بالحمد'),
    ]) {
      expect(hadithSearchKey(written), hadithSearchKey(joined));
    }
    for (final kept in ['ك ف ر', 'الحسن و', 'و', 'ا لحسن', 'ابو الحسن']) {
      expect(hadithSearchKey(kept), kept);
    }
  });
}
