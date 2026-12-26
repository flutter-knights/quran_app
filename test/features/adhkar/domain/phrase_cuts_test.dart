import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/adhkar/domain/usecases/phrase_cuts.dart';

import '../adhkar_fixture.dart';

void main() {
  PhraseCuts cuts(String id) => phraseCuts(dhikr(id).text!);

  String words(String id, int from, int to) =>
      dhikr(id).text!.split(RegExp(r'\s+')).sublist(from, to).join(' ');

  test('a text ends at each of its phrases, whole only at the last', () {
    final text = dhikr('illness-visit').text!;
    expect(cuts('illness-visit').phrases, [
      '${words('illness-visit', 0, 1)} ${words('illness-visit', 1, 2).replaceAll('،', '')}…',
      text,
    ]);
    expect(cuts('illness-visit').clauses, isEmpty);
  });

  test('a long first phrase can also stop before a new clause', () {
    expect(cuts('illness-pain-refuge').phrases, [
      dhikr('illness-pain-refuge').text,
    ]);
    expect(cuts('illness-pain-refuge').clauses, [
      '${words('illness-pain-refuge', 0, 3)}…',
    ]);
    expect(
      cuts('morning-bismillah').clauses.last,
      '${words('morning-bismillah', 0, 8)}…',
    );
  });

  test('a verse is cut only at its stop signs, after its narration', () {
    final kursi = dhikr('sleep-ayat-al-kursi').passages.single.single.text;
    expect(dhikrCuts(dhikr('sleep-ayat-al-kursi')).clauses, isEmpty);
    expect(
      dhikrCuts(dhikr('sleep-ayat-al-kursi')).phrases.first,
      '${kursi.split(' ').take(7).join(' ')}…',
    );
    final sulayman = dhikr('quran-duas-sulayman');
    expect(dhikrCuts(sulayman).phrases, [
      sulayman.passages.single.single.text.split(' ').skip(5).join(' '),
    ]);
    expect(
      dhikrCuts(dhikr('morning-ikhlas')).phrases.last,
      dhikr('morning-ikhlas').passages.single.first.text,
    );
  });

  test('no cut breaks a word, and the shahada is never cut inside', () {
    for (final category in allAdhkar) {
      for (final dhikr in category.items) {
        final text = dhikr.text;
        if (text == null) continue;
        final flat = text.split(RegExp(r'\s+')).join(' ');
        final (:phrases, :clauses) = phraseCuts(text);
        expect(phrases.last, flat, reason: dhikr.id);
        for (final cut in [...phrases, ...clauses]) {
          final start = cut.replaceFirst('…', '');
          expect(flat.startsWith(start), isTrue, reason: dhikr.id);
          expect(
            cut == flat || RegExp(r'[\s،؛.:!؟]').hasMatch(flat[start.length]),
            isTrue,
            reason: '${dhikr.id}: $cut',
          );
          expect(
            RegExp(r'(لَا|إِلَهَ|إِلَّا|أَنْ|الَّذِي)…$').hasMatch(cut),
            isFalse,
            reason: '${dhikr.id}: $cut',
          );
        }
      }
    }
  });
}
