import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../../config/theme/theme_context.dart';
import '../../../../../core/helper functions/locale_helpers.dart';
import '../../../domain/entities/dhikr.dart';

class SetName extends StatelessWidget {
  const SetName(this.title, {super.key});

  final LocalizedText title;

  static const _size = 62 / 72;
  static const _lineHeight = 1.3;
  static const _maxScale = 1.1;
  static const _stretched = {
    'الصباح': 'الصبـــاح',
    'المساء': 'المســـاء',
    'الصلاة': 'الصـــلاة',
    'النوم': 'النـــوم',
  };

  @override
  Widget build(BuildContext context) {
    final name = title.of(context.langCode);
    final style = AppType.name
        .scaled(_size)
        .copyWith(height: _lineHeight, color: context.furqan.ink);
    final scaler = MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: _maxScale);
    final direction = Directionality.of(context);
    double widthOf(String text) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: direction,
        textScaler: scaler,
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    }

    final cut = name.lastIndexOf(' ');
    final (first, last) = (name.substring(0, cut), name.substring(cut + 1));
    return Semantics(
      header: true,
      label: name,
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, box) {
          final long = '$first\n${_stretched[last] ?? last}';
          final whole = widthOf(long) <= box.maxWidth;
          final widest = name.split(' ').map(widthOf).reduce(math.max);
          return Text(
            whole
                ? context.largeText
                      ? '$first\n$last'
                      : long
                : name,
            textScaler: scaler,
            style: style.scaled(math.min(1, box.maxWidth / widest)),
          );
        },
      ),
    );
  }
}
