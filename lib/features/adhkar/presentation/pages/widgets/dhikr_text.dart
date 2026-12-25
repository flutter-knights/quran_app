import 'package:flutter/material.dart';

import '../../../../../config/theme/color_scheme.dart';
import '../../../../../config/theme/typography_styles.dart';
import '../../../../../core/helper functions/numeral_helpers.dart';
import '../../../domain/entities/dhikr.dart';

class DhikrText extends StatelessWidget {
  const DhikrText({super.key, required this.dhikr, required this.scale});

  final Dhikr dhikr;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final words = dhikr.words.split(RegExp(r'\s+')).length;
    final size = words <= 4
        ? 40.0
        : words <= 16
        ? 34.0
        : 28.0;
    return Text.rich(
      dhikr.text == null
          ? TextSpan(
              children: [
                for (final (index, passage) in dhikr.passages.indexed) ...[
                  if (index > 0) const TextSpan(text: '\n'),
                  ..._passage(passage, scheme.onSurfaceVariant),
                ],
              ],
            )
          : TextSpan(text: dhikr.text),
      locale: const Locale('ar'),
      textDirection: TextDirection.rtl,
      textAlign: words <= 30 ? TextAlign.center : TextAlign.start,
      style: TS.regular16.scheherazade
          .sized(size * scale)
          .copyWith(color: scheme.onSurface, height: 1.9),
    );
  }

  List<InlineSpan> _passage(List<DhikrVerse> passage, Color muted) {
    final first = passage.first.text.split(' ');
    return [
      const TextSpan(text: '﴿'),
      if (dhikr.skip > 0)
        TextSpan(
          text: '${first.take(dhikr.skip).join(' ')} ',
          style: TS.regular16.scheherazade
              .sized(20 * scale)
              .copyWith(color: muted),
        ),
      for (final (index, verse) in passage.indexed) ...[
        if (index > 0) const TextSpan(text: ' '),
        TextSpan(
          text: index == 0 ? first.skip(dhikr.skip).join(' ') : verse.text,
        ),
        TextSpan(text: '\u00A0۝${'${verse.ayah}'.toIndicNumerals('ar')}'),
      ],
      const TextSpan(text: '﴾'),
    ];
  }
}
