import 'package:flutter/material.dart';

import '../../../../../config/theme/theme_context.dart';
import '../../../../../core/helper functions/locale_helpers.dart';
import '../../../domain/usecases/phrase_cuts.dart';

class FirstWords extends StatelessWidget {
  const FirstWords(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final style = AppType.snippet.copyWith(
      height: 1.6,
      color: context.furqan.ink,
    );
    final scaler = MediaQuery.textScalerOf(context);
    final (:phrases, :clauses) = phraseCuts(text);
    return LayoutBuilder(
      builder: (context, box) {
        bool fits(String cut) {
          final painter = TextPainter(
            text: TextSpan(text: cut, style: style),
            textDirection: TextDirection.rtl,
            textScaler: scaler,
            locale: const Locale('ar'),
          )..layout();
          final width = painter.width;
          painter.dispose();
          return width <= box.maxWidth;
        }

        return Text(
          phrases.takeWhile(fits).lastOrNull ??
              clauses.takeWhile(fits).lastOrNull ??
              phrases.first,
          style: style,
          locale: const Locale('ar'),
          textDirection: TextDirection.rtl,
          textAlign: context.isArabic ? TextAlign.right : TextAlign.left,
        );
      },
    );
  }
}
