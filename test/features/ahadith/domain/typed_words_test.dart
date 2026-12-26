import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/ahadith/domain/services/typed_words.dart';

void main() {
  test('a short word stands alone, after و or ف, or with the article', () {
    for (final (typed, words) in [
      ('حج', 'حج وحج فحج الحج والحج فالحج بالحج كالحج للحج وللحج فللحج'),
      ('شر', 'شر وشر الشر بالشر للشر'),
      ('من', 'من ومن فمن المن'),
      ('له', 'له وله فله'),
      ('ذي', 'ذي وذي'),
      ('ان', 'ان وان فان'),
      ('يا', 'يا ويا فيا'),
      ('يس', 'يس ويس'),
    ]) {
      for (final word in words.split(' ')) {
        expect(isWholeWord(word, typed), isTrue, reason: '$typed $word');
      }
    }
  });

  test('a short word is not a part of another word', () {
    for (final (typed, words) in [
      ('حج', 'حجه حاج يحج بحج'),
      ('رب', 'ربه قرب العرب ضرب كرب'),
      ('يد', 'يده زيد سعيد الحديد كيد'),
      ('ان', 'كان لان بان الان والان'),
      ('بن', 'لبن'),
      ('كن', 'لكن'),
      ('عض', 'بعض'),
      ('هم', 'اللهم اموالهم'),
      ('له', 'الله والله بالله فوالله لله ولله فلله كله'),
      ('ذي', 'الذي والذي كالذي للذي'),
      ('يا', 'اليا عليا'),
      ('يس', 'اليس ليس'),
    ]) {
      for (final word in words.split(' ')) {
        expect(isWholeWord(word, typed), isFalse, reason: '$typed $word');
      }
    }
  });

  test('a text holds a long word anywhere and a short one as a word', () {
    expect(holdsWord('نزل من السماء', 'ماء'), isTrue);
    expect(holdsWord('قال الله له', 'له'), isTrue);
    expect(holdsWord('قال الله', 'له'), isFalse);
    expect(holdsWord('حج البيت', 'حج'), isTrue);
    expect(holdsWord('حجه البيت', 'حج'), isFalse);
  });
}
