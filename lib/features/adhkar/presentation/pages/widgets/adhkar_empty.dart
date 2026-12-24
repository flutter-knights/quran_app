import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../../config/theme/color_scheme.dart';
import '../../../../../config/theme/typography_styles.dart';

class AdhkarEmpty extends StatelessWidget {
  const AdhkarEmpty({
    super.key,
    required this.icon,
    required this.title,
    this.body,
  });

  final List<List<dynamic>> icon;
  final String title;
  final String? body;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          spacing: 8,
          children: [
            HugeIcon(icon: icon, size: 32, color: scheme.secondary),
            Semantics(
              liveRegion: true,
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: TS.bold16.copyWith(color: scheme.onSurface),
              ),
            ),
            if (body case final body?)
              Text(
                body,
                textAlign: TextAlign.center,
                style: TS.regular14.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.6,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
