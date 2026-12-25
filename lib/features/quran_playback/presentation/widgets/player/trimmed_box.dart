import 'package:flutter/material.dart';

const playerSubRowTrim = 11.0;

class TrimmedBox extends StatelessWidget {
  const TrimmedBox({
    super.key,
    required this.height,
    this.top = 0,
    this.bottom = 0,
    required this.child,
  });

  final double height;
  final double top;
  final double bottom;
  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height - top - bottom,
    child: OverflowBox(
      minHeight: height,
      maxHeight: height,
      alignment: Alignment(
        0,
        top + bottom == 0 ? 0 : (top - bottom) / (top + bottom),
      ),
      child: child,
    ),
  );
}
