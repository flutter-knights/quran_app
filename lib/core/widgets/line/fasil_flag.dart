import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';

class FasilFlag extends StatelessWidget {
  const FasilFlag({
    super.key,
    required this.name,
    required this.color,
    required this.onColor,
    this.direction,
  }) : _mini = false;

  const FasilFlag.margin({super.key, required this.color, this.direction})
    : name = '',
      onColor = color,
      _mini = true;

  final String name;
  final Color color;
  final Color onColor;
  final TextDirection? direction;
  final bool _mini;

  @override
  Widget build(BuildContext context) {
    final direction = this.direction ?? Directionality.of(context);
    final flag = ClipPath(
      clipper: _FlagClipper(direction),
      child: ColoredBox(
        color: color,
        child: _mini
            ? const SizedBox(width: 28, height: 22)
            : ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 26),
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(9, 3, 16, 3),
                  child: Text(
                    name,
                    maxLines: 1,
                    textScaler: MediaQuery.textScalerOf(
                      context,
                    ).clamp(maxScaleFactor: TextRole.tab.maxScale),
                    style: AppType.tab.copyWith(
                      color: onColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
      ),
    );
    return Directionality(textDirection: direction, child: flag);
  }
}

class _FlagClipper extends CustomClipper<Path> {
  const _FlagClipper(this.direction);

  final TextDirection direction;

  @override
  Path getClip(Size size) {
    final Size(:width, :height) = size;
    return direction == TextDirection.rtl
        ? (Path()
            ..moveTo(width, 0)
            ..lineTo(0, 0)
            ..lineTo(8, height / 2)
            ..lineTo(0, height)
            ..lineTo(width, height)
            ..close())
        : (Path()
            ..moveTo(0, 0)
            ..lineTo(width, 0)
            ..lineTo(width - 8, height / 2)
            ..lineTo(width, height)
            ..lineTo(0, height)
            ..close());
  }

  @override
  bool shouldReclip(_FlagClipper old) => direction != old.direction;
}
