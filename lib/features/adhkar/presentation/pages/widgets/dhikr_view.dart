import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/theme/theme_context.dart';
import '../../../../../core/helper functions/locale_helpers.dart';
import '../../../../../core/helper functions/numeral_helpers.dart';
import '../../../../../core/localization/pending_s.dart';
import '../../../../../core/widgets/type/app_text.dart';
import '../../../domain/entities/dhikr.dart';
import '../../cubit/adhkar_prefs_cubit.dart';
import '../../utils/adhkar_labels.dart';
import 'quran_words.dart';
import 'whole_lines.dart';

const dhikrMaxTextScale = 1.3;

class DhikrView extends StatelessWidget {
  const DhikrView({
    super.key,
    required this.dhikr,
    this.textKey,
    this.centered = false,
    this.reserved = 0,
    this.before = const [],
    this.afterWords = const [],
    this.beforeNote = const [],
    this.after = const [],
  });

  final Dhikr dhikr;
  final Key? textKey;
  final bool centered;
  final double reserved;
  final List<Widget> before;
  final List<Widget> afterWords;
  final List<Widget> beforeNote;
  final List<Widget> after;

  static const _short = 4;
  static const _padding = EdgeInsets.symmetric(vertical: 14);
  static const _gutter = EdgeInsets.symmetric(horizontal: AppSpace.gutter);

  bool get _isShort => dhikr.words.split(RegExp(r'\s+')).length <= _short;

  List<TextStyle> get _styles => [
    if (_isShort) AppType.dhikr.scaled(46 / 38),
    AppType.dhikr,
    AppType.dhikr.scaled(32 / 38),
    AppType.hadith.scaled(26 / 23),
  ];

  TextStyle _fitting(BuildContext context, Size room) {
    final scaler = MediaQuery.textScalerOf(context);
    final words = scaler.clamp(maxScaleFactor: dhikrMaxTextScale);
    double heightOf(String text, TextStyle style, TextScaler scaler) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: TextDirection.rtl,
        textScaler: scaler,
      )..layout(maxWidth: room.width);
      final height = painter.height;
      painter.dispose();
      return height;
    }

    final rest =
        reserved +
        (dhikr.virtue == null
            ? 0
            : heightOf(dhikr.virtue!.text, AppType.snippet, scaler) + 47) +
        (dhikr.note == null
            ? 0
            : heightOf(dhikr.note!.of(context.langCode), AppType.body, scaler) +
                  8);
    final styles = _styles;
    return styles.firstWhere(
      (style) => heightOf(dhikr.words, style, words) + rest <= room.height,
      orElse: () => styles.last,
    );
  }

  @override
  Widget build(BuildContext context) {
    final step = context.select((AdhkarPrefsCubit c) => c.state.textScale);
    final Dhikr(:virtue, :note) = dhikr;
    final c = context.furqan;
    return LayoutBuilder(
      builder: (context, box) {
        final style = _fitting(
          context,
          Size(
            box.maxWidth - _gutter.horizontal,
            box.maxHeight - _padding.vertical,
          ),
        ).scaled(step).copyWith(color: c.ink);
        return WholeLines(
          child: Padding(
            padding: _padding,
            child: Column(
              mainAxisAlignment: centered
                  ? MainAxisAlignment.center
                  : MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final widget in before)
                  Padding(padding: _gutter, child: widget),
                Padding(
                  padding: _gutter,
                  child: Semantics(
                    key: textKey,
                    container: true,
                    child: DhikrWords(
                      dhikr: dhikr,
                      style: style,
                      centered: centered && _isShort,
                    ),
                  ),
                ),
                for (final widget in afterWords)
                  Padding(padding: _gutter, child: widget),
                if (virtue != null)
                  Padding(padding: _gutter, child: _VirtueBlock(virtue)),
                for (final widget in beforeNote)
                  Padding(padding: _gutter, child: widget),
                if (note != null)
                  Padding(
                    padding: _gutter.copyWith(top: 8),
                    child: AppText(note.of(context.langCode), color: c.ink2),
                  ),
                ...after,
              ],
            ),
          ),
        );
      },
    );
  }
}

class DhikrWords extends StatelessWidget {
  const DhikrWords({
    super.key,
    required this.dhikr,
    required this.style,
    this.centered = false,
  });

  final Dhikr dhikr;
  final TextStyle style;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: dhikrMaxTextScale);
    final set = Text.rich(
      dhikr.text == null
          ? TextSpan(children: _verses(context.furqan.ink2))
          : TextSpan(text: dhikr.text),
      locale: const Locale('ar'),
      textDirection: TextDirection.rtl,
      textAlign: centered ? TextAlign.center : TextAlign.start,
      textScaler: scaler,
      style: style,
    );
    final step = context.select((AdhkarPrefsCubit c) => c.state.textScale);
    final enlarged = step * scaler.scale(1) >= dhikrMaxTextScale;
    return dhikr.text != null || enlarged
        ? set
        : QuranWords(dhikr: dhikr, fallback: set);
  }

  List<InlineSpan> _verses(Color dim) => [
    for (final (index, passage) in dhikr.passages.indexed) ...[
      if (index > 0) const TextSpan(text: '\n'),
      const TextSpan(text: '﴿'),
      for (final (place, verse) in passage.indexed)
        ..._verse(verse, skip: index == 0 && place == 0 ? dhikr.skip : 0, dim),
      const TextSpan(text: '﴾'),
    ],
  ];

  static Iterable<InlineSpan> _verse(
    DhikrVerse verse,
    Color dim, {
    required int skip,
  }) {
    final words = verse.text.split(' ');
    return [
      if (skip > 0)
        TextSpan(
          text: '${words.take(skip).join(' ')} ',
          style: TextStyle(color: dim),
        ),
      TextSpan(text: words.skip(skip).join(' ')),
      TextSpan(text: '\u00A0۝${'${verse.ayah}'.toIndicNumerals('ar')} '),
    ];
  }
}

class _VirtueBlock extends StatelessWidget {
  const _VirtueBlock(this.virtue);

  final Virtue virtue;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final c = context.furqan;
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText(
            virtue.source == null
                ? s.adhkar_roleVirtue
                : s.adhkar_virtueFrom(hadithLabel(context, virtue.source!)),
            role: TextRole.label,
          ),
          Text(
            '«${virtue.text}»',
            locale: const Locale('ar'),
            textDirection: TextDirection.rtl,
            style: AppType.snippet.copyWith(color: c.ink),
          ),
        ],
      ),
    );
  }
}
