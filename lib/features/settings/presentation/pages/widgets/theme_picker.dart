import 'package:flutter/widgets.dart';
import 'package:quran_app/core/constants/app_theme_choice.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_segmented.dart';

class ThemePicker extends StatelessWidget {
  const ThemePicker({
    super.key,
    required this.selected,
    required this.onSelect,
  });

  final AppThemeChoice selected;
  final ValueChanged<AppThemeChoice> onSelect;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    return AppSegmented(
      options: [
        (AppThemeChoice.automatic, s.theme_automatic),
        (AppThemeChoice.light, s.theme_light),
        (AppThemeChoice.dark, s.theme_dark),
        (AppThemeChoice.sepia, s.theme_sepia),
      ],
      selected: selected,
      onChanged: onSelect,
    );
  }
}
