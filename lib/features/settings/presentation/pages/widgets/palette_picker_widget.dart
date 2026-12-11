import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/app_palette.dart';
import 'package:quran_app/config/theme/typography_styles.dart';
import 'package:quran_app/core/constants/color_palette.dart';
import 'package:quran_app/core/localization/pending_s.dart';

class PalettePickerWidget extends StatelessWidget {
  const PalettePickerWidget({
    super.key,
    required this.currentPalette,
    required this.onSelect,
  });

  final ColorPalette currentPalette;
  final ValueChanged<ColorPalette> onSelect;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 2.4,
      children: ColorPalette.values
          .map(
            (p) => _PaletteTile(
              palette: p,
              isSelected: p == currentPalette,
              onTap: () => onSelect(p),
            ),
          )
          .toList(),
    );
  }
}

class _PaletteTile extends StatelessWidget {
  const _PaletteTile({
    required this.palette,
    required this.isSelected,
    required this.onTap,
  });

  final ColorPalette palette;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ps = PendingS.of(context);
    final label = switch (palette) {
      ColorPalette.neutralDark => ps.palette_neutralDark,
      ColorPalette.neutralLight => ps.palette_neutralLight,
      ColorPalette.slateDark => ps.palette_slateDark,
      ColorPalette.slateLight => ps.palette_slateLight,
    };
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: palette.bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? palette.secondary : palette.surface,
            width: 2,
          ),
        ),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 30, 0),
              child: Text(
                label,
                style: TS.bold12.copyWith(color: palette.onSurface),
                maxLines: 2,
              ),
            ),
            if (isSelected)
              Positioned(
                top: 6,
                right: 6,
                child: Icon(
                  Icons.check_circle_rounded,
                  color: palette.secondary,
                  size: 14,
                ),
              ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                height: 4,
                decoration: BoxDecoration(
                  color: palette.primary,
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
