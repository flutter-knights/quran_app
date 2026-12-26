import 'package:flutter/widgets.dart';
import 'package:quran_app/config/theme/app_type.dart';

TextPainter _painterOf(
  BuildContext context,
  String text,
  TextRole role, {
  FontWeight? weight,
  int? lines,
}) => TextPainter(
  text: TextSpan(
    text: text,
    style: weight == null ? role.style : role.style.weight(weight),
  ),
  textDirection: Directionality.of(context),
  textScaler: MediaQuery.textScalerOf(
    context,
  ).clamp(maxScaleFactor: role.maxScale),
  maxLines: lines,
);

({double line, double word}) textWidths(
  BuildContext context,
  String text,
  TextRole role, {
  FontWeight? weight,
}) {
  final painter = _painterOf(context, text, role, weight: weight)..layout();
  final widths = (
    line: painter.maxIntrinsicWidth,
    word: painter.minIntrinsicWidth,
  );
  painter.dispose();
  return widths;
}

bool fitsLines(
  BuildContext context,
  String text,
  TextRole role, {
  required int lines,
  required double width,
}) {
  final painter = _painterOf(context, text, role, lines: lines)
    ..layout(maxWidth: width);
  final fits = !painter.didExceedMaxLines;
  painter.dispose();
  return fits;
}
