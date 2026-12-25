import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/search/presentation/utils/match_excerpt.dart';

import '../../ahadith/hadith_fixture.dart';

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

  group('the words of a phrase are marked', () {
    final text = bundledTexts('sahih-bukhari')['1']!;
    final [first, second, ...] = text.split('"')[1].split('،');
    String markedBy(String query) {
      final (:words, :matched, cut: _) = matchExcerpt(text, query);
      return [
        for (final (i, word) in words.indexed)
          if (matched.contains(i)) word,
      ].join(' ');
    }

    test('over a comma', () {
      final both = '"${first.trim()}، ${second.trim()}،';
      expect(markedBy('$first $second'), both);
      expect(markedBy('«$first،$second»'), both);
    });

    test('when the query has marks and wide spaces', () {
      final one = '"${first.trim()}،';
      expect(markedBy('«${first.trim()}»'), one);
      expect(markedBy('" $first ".'), one);
      expect(markedBy(first.trim().replaceAll(' ', 'ِ  ')), one);
    });
  });

  test('a quote mark between two words and one sign are read as words', () {
    expect(excerpt('قال كلمة‘وأخرى ثم', 'كلمة وأخرى'), 'قال [كلمة‘وأخرى] ثم');
    expect(
      excerpt('قال صلى الله عليه وسلم ثم', 'قال ﷺ'),
      '[قال] [صلى] [الله] [عليه] [وسلم] ثم',
    );
  });

  test('a word of two letters is marked as a word', () {
    expect(
      excerpt('قال الله له رزق ولله الحمد', 'رزق له'),
      'قال الله [له] [رزق] ولله الحمد',
    );
    expect(excerpt('الله رزق', 'رزق له'), 'الله رزق');
  });

  test('a particle that stands alone is marked with its word', () {
    for (final (text, marked) in [
      ('قال أول و ثان', 'قال [أول] [و] [ثان]'),
      ('قال أول وثان', 'قال [أول] [وثان]'),
    ]) {
      for (final query in ['أول و ثان', 'أول وثان']) {
        expect(excerpt(text, query), marked);
      }
    }
  });

  test('without a match it is the quoted words', () {
    expect(
      excerpt('$narrators قال «أول الكلام» ثم سكت', 'لا شيء'),
      '«أول الكلام»',
    );
  });
}
