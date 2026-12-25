import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/search/domain/services/ayah_index.dart';
import 'package:quran_app/features/search/domain/services/match_words.dart';
import 'package:quran_app/features/search/presentation/utils/match_excerpt.dart';
import 'package:quran_app/features/search/presentation/utils/search_words.dart';

TextSpan _marked(
  BuildContext context,
  Iterable<String> words,
  Set<int> matched, {
  String before = '',
  String after = '',
  FontWeight weight = FontWeight.w700,
}) {
  final bold = TextStyle(fontWeight: weight, color: context.furqan.ink);
  final list = words.toList();
  return TextSpan(
    children: [
      if (before.isNotEmpty) TextSpan(text: before),
      for (final (i, word) in list.indexed) ...[
        TextSpan(text: word, style: matched.contains(i) ? bold : null),
        if (i + 1 < list.length)
          TextSpan(
            text: ' ',
            style: matched.contains(i) && matched.contains(i + 1) ? bold : null,
          ),
      ],
      if (after.isNotEmpty) TextSpan(text: after),
    ],
  );
}

class AyahMatchText extends StatefulWidget {
  const AyahMatchText({
    super.key,
    required this.ayah,
    required this.query,
    this.large = false,
  });

  final AyahIdentifier ayah;
  final String query;
  final bool large;

  @override
  State<AyahMatchText> createState() => _AyahMatchTextState();
}

class _AyahMatchTextState extends State<AyahMatchText> {
  late List<String> _words;
  late Set<int> _matched;

  @override
  void initState() {
    super.initState();
    _match();
  }

  @override
  void didUpdateWidget(AyahMatchText old) {
    super.didUpdateWidget(old);
    if (old.ayah != widget.ayah || old.query != widget.query) _match();
  }

  void _match() {
    _words = ayahWords(widget.ayah);
    _matched = KeyedWords(_words).matched(widget.query);
  }

  @override
  Widget build(BuildContext context) => Text.rich(
    _marked(context, _words, _matched),
    semanticsLabel: _words.join(' '),
    textDirection: TextDirection.rtl,
    locale: const Locale('ar'),
    textScaler: MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: TextRole.snippet.maxScale),
    style: AppType.snippet
        .scaled(widget.large ? 1.2 : 1.1)
        .copyWith(color: context.furqan.ink2),
  );
}

class TitleMatchText extends StatelessWidget {
  const TitleMatchText(this.titles, {super.key, required this.query});

  final String titles;
  final String query;

  @override
  Widget build(BuildContext context) {
    final words = titles.split(' ');
    return Text.rich(
      _marked(
        context,
        words,
        KeyedWords(words).matched(query),
        weight: FontWeight.w800,
      ),
      semanticsLabel: titles,
      style: AppType.caption.copyWith(color: context.furqan.ink2),
    );
  }
}

class HadithMatchText extends StatefulWidget {
  const HadithMatchText(this.text, {super.key, required this.query});

  final String text;
  final String query;

  @override
  State<HadithMatchText> createState() => _HadithMatchTextState();
}

class _HadithMatchTextState extends State<HadithMatchText> {
  static const _lines = 2;

  late Excerpt _excerpt = matchExcerpt(widget.text, widget.query);

  @override
  void didUpdateWidget(HadithMatchText old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text || old.query != widget.query) {
      _excerpt = matchExcerpt(widget.text, widget.query);
    }
  }

  @override
  Widget build(BuildContext context) {
    final arabic = readsArabic(context, widget.query);
    final direction = arabic ? TextDirection.rtl : TextDirection.ltr;
    final locale = arabic ? const Locale('ar') : const Locale('en');
    final style = DefaultTextStyle.of(context).style
        .merge(arabic ? AppType.snippet : AppType.body)
        .copyWith(color: context.furqan.ink2);
    final scaler = MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: TextRole.snippet.maxScale);
    final (:words, :matched, :cut) = _excerpt;
    List<String> upTo(int count) => words.sublist(0, wholeWords(words, count));
    TextSpan show(List<String> shown) => _marked(
      context,
      shown,
      matched,
      before: cut ? '…' : '',
      after: shown.length < words.length ? '…' : '',
    );

    return LayoutBuilder(
      builder: (context, box) {
        bool fits(int count) {
          final painter = TextPainter(
            text: TextSpan(style: style, children: [show(upTo(count))]),
            textDirection: direction,
            textScaler: scaler,
            locale: locale,
            maxLines: _lines,
          )..layout(maxWidth: box.maxWidth);
          final fits = !painter.didExceedMaxLines;
          painter.dispose();
          return fits;
        }

        var low = 1;
        var high = words.length;
        while (low < high) {
          final middle = (low + high + 1) ~/ 2;
          fits(middle) ? low = middle : high = middle - 1;
        }
        final shown = upTo(low);
        return SizedBox(
          width: double.infinity,
          child: Text.rich(
            show(shown),
            style: style,
            textScaler: scaler,
            textDirection: direction,
            locale: locale,
            semanticsLabel: shown.join(' '),
          ),
        );
      },
    );
  }
}
