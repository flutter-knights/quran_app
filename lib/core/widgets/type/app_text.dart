import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/app_type.dart';

export 'package:quran_app/config/theme/app_type.dart';

class AppText extends StatelessWidget {
  const AppText(
    this.data, {
    super.key,
    this.role = TextRole.body,
    this.color,
    this.weight,
    this.align,
    this.maxLines,
    this.direction,
    this.tabular = false,
    this.heading = false,
    this.semanticsLabel,
  });

  final String data;
  final TextRole role;
  final Color? color;
  final FontWeight? weight;
  final TextAlign? align;
  final int? maxLines;
  final TextDirection? direction;
  final bool tabular;
  final bool heading;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final style = role.style.copyWith(color: color, fontWeight: weight);
    final text = Text(
      data,
      style: tabular ? style.tabular : style,
      textAlign: align,
      maxLines: maxLines,
      textDirection: direction,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
      semanticsLabel: semanticsLabel,
      textScaler: MediaQuery.textScalerOf(
        context,
      ).clamp(maxScaleFactor: role.maxScale),
    );
    return heading ? Semantics(header: true, child: text) : text;
  }
}
