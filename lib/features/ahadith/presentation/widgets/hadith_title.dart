import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/core/widgets/type/big_name.dart';

class HadithTitle extends StatelessWidget {
  const HadithTitle(
    this.name, {
    super.key,
    this.label,
    this.largest = 72,
    required this.lines,
  });

  const HadithTitle.book(this.name, {super.key, required this.lines})
    : label = null,
      largest = 47;

  final String name;
  final String? label;
  final double largest;
  final List<String> lines;

  static const _smallest = 36.0;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpace.gutter, 0, AppSpace.gutter, 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(builder: _name),
        for (final line in lines)
          AppText(line, role: TextRole.caption, color: context.furqan.ink2),
      ],
    ),
  );

  Widget _name(BuildContext context, BoxConstraints box) {
    final style = AppType.name.scaled(largest / AppType.name.fontSize!);
    final scaler = MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: TextRole.name.maxScale);
    final painter = TextPainter(
      text: TextSpan(text: name, style: style),
      textDirection: Directionality.of(context),
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final fit = painter.width <= box.maxWidth
        ? 1.0
        : box.maxWidth / painter.width;
    painter.dispose();
    if (scaler.scale(largest) * fit < _smallest) {
      return AppText(
        name,
        role: TextRole.display,
        heading: true,
        semanticsLabel: label,
      );
    }
    if (largest == AppType.name.fontSize) {
      return label == null
          ? BigName(name)
          : Semantics(
              header: true,
              label: label,
              excludeSemantics: true,
              child: BigName(name),
            );
    }
    return Semantics(
      header: true,
      child: Text(
        name,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.visible,
        textScaler: scaler,
        style: style.copyWith(
          color: context.furqan.ink,
          fontSize: largest * fit * .995,
        ),
      ),
    );
  }
}
