import '../../../../core/helper functions/arabic_normalizer.dart';
import '../entities/dhikr.dart';

typedef PhraseCuts = ({List<String> phrases, List<String> clauses});

const _clauseStarts = {'من', 'في', 'كم', 'علي'};
const _particles = {'ل', 'ول', 'ال', 'ان'};
const _clauseWords = 3;

final _end = RegExp(r'[،؛.:!؟]$');
final _tail = RegExp(r'[،؛.:!؟]+$');
final _stop = RegExp('[\u06D6-\u06D8\u06DA]');

PhraseCuts phraseCuts(String text) {
  final words = text.split(RegExp(r'\s+')).where((word) => word.isNotEmpty);
  final all = words.toList();
  String upTo(int count) => count == all.length
      ? all.join(' ')
      : '${all.take(count).join(' ').replaceFirst(_tail, '')}…';
  final phrases = [
    for (final (index, word) in all.indexed)
      if (_end.hasMatch(word) || index == all.length - 1) index + 1,
  ];
  return (
    phrases: [for (final count in phrases) upTo(count)],
    clauses: [
      for (var i = _clauseWords; i < (phrases.firstOrNull ?? 0); i++)
        if (_clauseStarts.contains(normalizeArabic(all[i])) &&
            !_particles.contains(normalizeArabic(all[i - 1])))
          upTo(i),
    ],
  );
}

PhraseCuts dhikrCuts(Dhikr dhikr) {
  if (dhikr.text case final text?) return phraseCuts(text);
  final words = dhikr.passages.first.first.text.split(' ').skip(dhikr.skip);
  return (
    phrases: [
      for (final (index, word) in words.indexed)
        if (index < words.length - 1 && _stop.hasMatch(word))
          '${words.take(index).join(' ')}…',
      words.join(' '),
    ],
    clauses: const [],
  );
}

String longestCut(PhraseCuts cuts, bool Function(String cut) fits) =>
    cuts.phrases.takeWhile(fits).lastOrNull ??
    cuts.clauses.takeWhile(fits).lastOrNull ??
    cuts.phrases.first;
