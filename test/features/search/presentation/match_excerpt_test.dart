import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/search/presentation/utils/match_excerpt.dart';

void main() {
  String excerpt(String text, String query) {
    final (:words, :matched, :cut) = matchExcerpt(text, query);
    return '${cut ? '…' : ''}${[for (final (i, word) in words.indexed) matched.contains(i) ? '[$word]' : word].join(' ')}';
  }

  final narrators = [for (var i = 1; i <= 14; i++) 'راو$i'].join(' ');

  test('a match near the start keeps the whole start', () {
    expect(excerpt('قال كلمة ثم أخرى', 'كلمة'), 'قال [كلمة] ثم أخرى');
  });

  test('starts from the quoted words that hold the match', () {
    expect(
      excerpt('$narrators قال «أول الكلام، ثم كلمة» ثم سكت', 'كلمة'),
      '«أول الكلام، ثم [كلمة»] ثم سكت',
    );
  });

  test('starts from the clause when there is no quotation', () {
    expect(excerpt('$narrators، قال أول كلمة', 'كلمة'), '…قال أول [كلمة]');
  });

  test('never starts inside a salutation', () {
    final text = '$narrators صلى الله عليه وسلم و ز ح ط ي ك ل كلمة';
    expect(excerpt(text, 'كلمة'), startsWith('…صلى الله عليه وسلم'));
  });

  test('without a match it is the quoted words', () {
    expect(
      excerpt('$narrators قال «أول الكلام» ثم سكت', 'لا شيء'),
      '«أول الكلام»',
    );
  });
}
