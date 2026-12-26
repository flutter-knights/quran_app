import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/app_motion.dart';
import 'package:quran_app/config/theme/semantic_colors.dart';

export 'package:quran_app/config/theme/app_motion.dart';
export 'package:quran_app/config/theme/app_space.dart';
export 'package:quran_app/config/theme/app_type.dart';
export 'package:quran_app/config/theme/semantic_colors.dart';

extension ThemeContext on BuildContext {
  ColorScheme get colorScheme => Theme.of(this).colorScheme;

  FurqanColors get furqan =>
      Theme.of(this).extension<FurqanColors>() ?? FurqanColors.light;

  AppMotion get motion =>
      AppMotion(reduced: MediaQuery.disableAnimationsOf(this));

  bool get largeText => MediaQuery.textScalerOf(this).scale(10) > 13;

  bool get lowScreen => MediaQuery.sizeOf(this).height < 500;
}
