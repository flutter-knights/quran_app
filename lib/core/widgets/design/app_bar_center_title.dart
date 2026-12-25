import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/color_scheme.dart';
import 'package:quran_app/config/theme/typography_styles.dart';

/// `[10sp uppercase label]` over `[15sp Cairo title]`, vertically centred.
class AppBarCenterTitle extends StatelessWidget {
  const AppBarCenterTitle({super.key, this.label, required this.title});

  final String? label;
  final String title;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null)
          Text(
            label!.toUpperCase(),
            style: TS.medium12.copyWith(color: scheme.onSurfaceVariant),
          ),
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TS.bold16.copyWith(color: scheme.onSurface),
        ),
      ],
    );
  }
}
