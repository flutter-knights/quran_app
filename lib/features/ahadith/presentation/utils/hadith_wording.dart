import 'package:quran_app/features/ahadith/domain/services/kitab_search.dart';

const _joined = '\u00A0';
final _invisible = RegExp('[\u200E\u200F\u061C\uFEFF]+');
final _spaces = RegExp(r'[ \t\u00A0]+');
final _breaks = RegExp(r'[ \u00A0]*(\r\n|\r|\n)\s*');
final _beforeMark = RegExp(r' (?=[.،,؛;:؟?!»\)\]])');
final _afterOpening = RegExp(r'(?<=[«\(\[]) ');
final _beforeDash = RegExp(r' (?=[ـ\-–](?:\s|$))');
final _quoted = RegExp('«([^«»]+)»|"([^"]+)"');

String readable(String text) =>
    _tightQuotes(
          text
              .replaceAll(_invisible, '')
              .replaceAll(_spaces, ' ')
              .replaceAll(_breaks, '\n')
              .trim(),
        )
        .replaceAll(_beforeMark, '')
        .replaceAll(_afterOpening, '')
        .replaceAll(_beforeDash, _joined);

String _tightQuotes(String text) {
  final parts = text.split('"');
  if (parts.length.isEven) return text;
  return [
    for (final (i, part) in parts.indexed) i.isEven ? part : part.trim(),
  ].join('"');
}

String? quotedIn(String text) {
  final match = _quoted.firstMatch(readable(text));
  final words = (match?[1] ?? match?[2])?.trim();
  return words == null || words.isEmpty ? null : '«$words»';
}

String excerptOf(String text) => quotedIn(text) ?? readable(text);

final _whole = RegExp(
  '(?:صلي )?الله عليه (?:واله )?وسلم|'
  'صلي الله عليه|'
  'رضي الله (?:تعالي )?عن\\S+|'
  'رحمه الله(?: تعالي)?|'
  'علي\\S+ (?:الصلاه و)?السلام|'
  'عز وجل|جل وعلا|تبارك وتعالي|سبحانه وتعالي|الله تعالي',
);

String cutAt(List<String> words, int count) {
  if (count >= words.length) return words.join(' ');
  final folded = [for (final word in words) foldName(word)];
  final spans = <({int from, int to})>[];
  final text = folded.join(' ');
  final starts = <int>[];
  var at = 0;
  for (final word in folded) {
    starts.add(at);
    at += word.length + 1;
  }
  for (final match in _whole.allMatches(text)) {
    spans.add((
      from: starts.lastIndexWhere((start) => start <= match.start),
      to: starts.lastIndexWhere((start) => start < match.end),
    ));
  }
  bool splits(int cut) =>
      folded[cut].startsWith('الله') ||
      spans.any((span) => span.from < cut && cut <= span.to);
  var cut = count;
  while (cut > 1 && splits(cut)) {
    cut--;
  }
  return '${words.take(cut).join(' ')}…';
}
