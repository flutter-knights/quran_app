import 'package:flutter/widgets.dart';
import 'package:quran_app/config/theme/app_type.dart';

({double line, double word}) textWidths(
  BuildContext context,
  String text,
  TextRole role, {
  FontWeight? weight,
}) {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: weight == null ? role.style : role.style.weight(weight),
    ),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: role.maxScale),
  )..layout();
  final widths = (
    line: painter.maxIntrinsicWidth,
    word: painter.minIntrinsicWidth,
  );
  painter.dispose();
  return widths;
}
