import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';

export 'package:quran_app/config/theme/theme_context.dart' show ThemeContext;

extension ColorSchemeExtension on BuildContext {
  List<BoxShadow> cardShadow({double alpha = 0.04, double blurRadius = 12}) =>
      const [];

  Border cardBorder({double alpha = 0.10}) =>
      Border.all(color: colorScheme.outlineVariant);
}
